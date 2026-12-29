import 'dart:convert';
import 'dart:ui';

import 'package:fgtracker/l10n/l10n.dart';

import '../../../Core/constant/const_res.dart';

int _toInt(dynamic value, [int fallback = 0]) {
  if (value is int) return value;
  if (value is num) return value.toInt();
  return int.tryParse(value?.toString() ?? "") ?? fallback;
}

double? _toDouble(dynamic value) {
  if (value == null) return null;
  if (value is num) return value.toDouble();
  return double.tryParse(value.toString());
}

String? _nonEmpty(dynamic value) {
  final str = value?.toString().trim();
  return (str == null || str.isEmpty || str == "null") ? null : str;
}

DateTime? _toDate(dynamic value) {
  if (value == null) return null;
  if (value is DateTime) return value.toLocal();
  final str = value.toString().trim();
  if (str.isEmpty || str == "null" || str == "undefined") return null;
  final numVal = int.tryParse(str);
  if (numVal != null) {
    return DateTime.fromMillisecondsSinceEpoch(
      numVal > 10000000000 ? numVal : numVal * 1000,
      isUtc: true,
    ).toLocal();
  }
  if (!str.endsWith('Z') && str.contains('-') && (str.contains(' ') || str.contains('T'))) {
    final isoStr = str.replaceFirst(' ', 'T');
    final withZ = isoStr.endsWith('Z') ? isoStr : '${isoStr}Z';
    final dt = DateTime.tryParse(withZ);
    if (dt != null) return dt.toLocal();
  }
  return DateTime.tryParse(str)?.toLocal();
}

String? formatAttendanceTime(String? rawTime) {
  if (rawTime == null || rawTime.trim().isEmpty) return null;
  final t = rawTime.trim();
  if (t.toUpperCase().contains("AM") || t.toUpperCase().contains("PM")) return t;
  try {
    final parts = t.split(":");
    if (parts.length >= 2) {
      final hour = int.tryParse(parts[0]);
      final minute = int.tryParse(parts[1]);
      if (hour != null && minute != null) {
        final period = hour >= 12 ? 'PM' : 'AM';
        final h = hour % 12 == 0 ? 12 : hour % 12;
        final hStr = h.toString().padLeft(2, '0');
        final mStr = minute.toString().padLeft(2, '0');
        return '$hStr:$mStr $period';
      }
    }
  } catch (_) {}
  return t;
}

Map<String, dynamic>? _asMap(dynamic value) {
  if (value is Map) return Map<String, dynamic>.from(value);
  if (value is String && value.trim().startsWith("{")) {
    try {
      final decoded = jsonDecode(value);
      if (decoded is Map) return Map<String, dynamic>.from(decoded);
    } catch (_) {}
  }
  return null;
}

/// Builds a full URL from the relative paths the attendance API returns
/// (e.g. "uploads/Attendance/Photos/xxx.jpg"). Local file paths and absolute
/// URLs are returned unchanged.
String? attendanceMediaUrl(String? path) {
  if (path == null || path.isEmpty) return null;
  if (path.startsWith("http://") || path.startsWith("https://")) return path;
  if (path.startsWith("/data/") || path.startsWith("/storage/") ||
      path.startsWith("/var/") || path.startsWith("/private/")) {
    return path;
  }
  final clean = path.startsWith("/") ? path.substring(1) : path;
  return "${ConstRes.aImageBaseUrl}$clean";
}

Color? _parseHexColor(String? hex) {
  if (hex == null) return null;
  var value = hex.replaceFirst("#", "");
  if (value.length == 6) value = "FF$value";
  final parsed = int.tryParse(value, radix: 16);
  return parsed != null ? Color(parsed) : null;
}

class AttendanceOption {
  final String id;
  final String label;
  final int order;
  final String? color;
  final String? icon;

  const AttendanceOption({
    required this.id,
    required this.label,
    this.order = 0,
    this.color,
    this.icon,
  });

  /// Option color from the API, falling back to green/red for
  /// Present/Absent-style labels and the app accent otherwise.
  Color get displayColor {
    final parsed = _parseHexColor(color);
    if (parsed != null) return parsed;
    final l = label.toLowerCase();
    if (l == "present") return const Color(0xFF22C55E);
    if (l == "absent") return const Color(0xFFEF4444);
    return const Color(0xFF5A3EFE);
  }

  factory AttendanceOption.fromJson(Map<String, dynamic> json) =>
      AttendanceOption(
        id: json["id"]?.toString() ?? "",
        label: json["label"]?.toString() ?? "",
        order: _toInt(json["order"]),
        color: _nonEmpty(json["color"]),
        icon: _nonEmpty(json["icon"]),
      );
}

class AttendanceLocation {
  final double? lat;
  final double? lng;
  final String? name;
  final double? accuracy;
  final String? photoUrl;
  final DateTime? capturedAt;

  const AttendanceLocation({
    this.lat,
    this.lng,
    this.name,
    this.accuracy,
    this.photoUrl,
    this.capturedAt,
  });

  bool get hasCoordinates => lat != null && lng != null;

  String? get photoFullUrl => attendanceMediaUrl(photoUrl);

  static AttendanceLocation? fromJson(dynamic raw) {
    final json = _asMap(raw);
    if (json == null) return null;
    final loc = AttendanceLocation(
      lat: _toDouble(json["lat"] ?? json["latitude"]),
      lng: _toDouble(json["lng"] ?? json["longitude"]),
      name: _nonEmpty(json["name"] ?? json["locationName"]),
      accuracy: _toDouble(json["accuracy"]),
      photoUrl: _nonEmpty(json["photoUrl"]),
      capturedAt: _toDate(json["capturedAt"]),
    );
    return (loc.hasCoordinates || loc.name != null || loc.photoUrl != null)
        ? loc
        : null;
  }
}

/// The current user's vote (`myVote`).
class AttendanceVote {
  final String optionId;
  final String? workMode;
  final List<AttendanceLocation> fieldLocations;
  final DateTime? votedAt;
  final String? photoUrl;
  final AttendanceLocation? location;

  const AttendanceVote({
    required this.optionId,
    this.workMode,
    this.fieldLocations = const [],
    this.votedAt,
    this.photoUrl,
    this.location,
  });

  String? get photoFullUrl => attendanceMediaUrl(photoUrl);

  static AttendanceVote? fromJson(dynamic raw) {
    final json = _asMap(raw);
    final optionId = _nonEmpty(json?["optionId"]);
    if (json == null || optionId == null) return null;
    final rawFieldLocs = json["fieldLocations"];
    final fieldLocs = <AttendanceLocation>[];
    if (rawFieldLocs is List) {
      for (final item in rawFieldLocs) {
        final loc = AttendanceLocation.fromJson(item);
        if (loc != null) fieldLocs.add(loc);
      }
    }
    return AttendanceVote(
      optionId: optionId,
      workMode: _nonEmpty(json["workMode"]),
      fieldLocations: fieldLocs,
      votedAt: _toDate(json["votedAt"]),
      photoUrl: _nonEmpty(json["photoUrl"]),
      location: AttendanceLocation.fromJson(json["location"]),
    );
  }
}

/// A row in the voters list (admin detail screen).
class AttendanceVoter {
  final String userId;
  final String name;
  final String? phone;
  final String? profileImage;
  final String? optionId;
  final String? optionLabel;
  final String? workMode;
  final List<AttendanceLocation> fieldLocations;
  final DateTime? votedAt;
  final String? photoUrl;
  final AttendanceLocation? location;

  const AttendanceVoter({
    required this.userId,
    required this.name,
    this.phone,
    this.profileImage,
    this.optionId,
    this.optionLabel,
    this.workMode,
    this.fieldLocations = const [],
    this.votedAt,
    this.photoUrl,
    this.location,
  });

  bool get hasVoted => optionId != null;

  String get time =>
      votedAt != null ? appDateFormat("hh:mm a").format(votedAt!) : "";

  String? get photoFullUrl => attendanceMediaUrl(photoUrl);

  String? get profileImageUrl => attendanceMediaUrl(profileImage);

  /// Accepts flat rows and rows with a nested `user` (camelCase or the
  /// PascalCase `UserId/Name/ProfileImage` this backend uses elsewhere).
  factory AttendanceVoter.fromJson(Map<String, dynamic> json) {
    final user = _asMap(json["user"]) ?? _asMap(json["User"]) ?? const {};
    dynamic pick(List<String> keys) {
      for (final k in keys) {
        if (_nonEmpty(json[k]) != null) return json[k];
        if (_nonEmpty(user[k]) != null) return user[k];
      }
      return null;
    }

    final location = AttendanceLocation.fromJson(json["location"]) ??
        AttendanceLocation.fromJson({
          "lat": json["latitude"],
          "lng": json["longitude"],
          "name": json["locationName"],
          "accuracy": json["locationAccuracy"],
        });

    return AttendanceVoter(
      userId: pick(["userId", "UserId", "id", "Id"])?.toString() ?? "",
      name: _nonEmpty(pick(["name", "Name", "userName", "fullName"])) ??
          appL10n.chatList_memberFallback,
      phone: _nonEmpty(pick(["phone", "mobileNo", "MobileNo", "phoneNumber"])),
      // Same key variants the rest of the app's models accept. Not
      // "photoUrl": that is the attendance selfie, not the profile picture.
      profileImage: _nonEmpty(pick([
        "profileImage",
        "ProfileImage",
        "profile_image",
        "profilePic",
        "profile_pic",
        "userImage",
        "senderImage",
        "avatar",
        "avatarUrl",
        "image",
        "imageUrl",
      ])),
      optionId: _nonEmpty(json["optionId"]),
      optionLabel: _nonEmpty(json["optionLabel"]),
      workMode: _nonEmpty(json["workMode"]),
      fieldLocations: (json["fieldLocations"] is List)
          ? (json["fieldLocations"] as List)
              .map(AttendanceLocation.fromJson)
              .whereType<AttendanceLocation>()
              .toList()
          : const [],
      votedAt: _toDate(json["votedAt"] ?? json["createdAt"]),
      photoUrl: _nonEmpty(json["photoUrl"]),
      location: location,
    );
  }
}

class AttendanceScheduleModel {
  final int id;
  final int groupId;
  final String title;
  final String? description;
  final String startDate;
  final String endDate;
  final String startTime;
  final String endTime;
  final int notifyBeforeMinutes;
  final String status;
  final String? lastGeneratedDate;
  final String? fixedLocationName;

  const AttendanceScheduleModel({
    required this.id,
    required this.groupId,
    required this.title,
    this.description,
    required this.startDate,
    required this.endDate,
    required this.startTime,
    required this.endTime,
    this.notifyBeforeMinutes = 30,
    this.status = 'active',
    this.lastGeneratedDate,
    this.fixedLocationName,
  });

  factory AttendanceScheduleModel.fromJson(Map<String, dynamic> json) {
    return AttendanceScheduleModel(
      id: _toInt(json['id']),
      groupId: _toInt(json['groupId']),
      title: json['title']?.toString() ?? 'Daily Attendance',
      description: _nonEmpty(json['description']),
      startDate: json['startDate']?.toString() ?? '',
      endDate: json['endDate']?.toString() ?? '',
      startTime: json['startTime']?.toString() ?? '',
      endTime: json['endTime']?.toString() ?? '',
      notifyBeforeMinutes: _toInt(json['notifyBeforeMinutes'], 30),
      status: json['status']?.toString() ?? 'active',
      lastGeneratedDate: _nonEmpty(json['lastGeneratedDate']),
      fixedLocationName: _nonEmpty(json['fixedLocationName']),
    );
  }
}

class AttendancePoll {
  final int id;
  final int? groupId;
  final int? messageId;
  final String title;
  final String? description;

  /// "YYYY-MM-DD"
  final String? eventDate;
  final String? eventTime;
  final String? location;
  final bool safeZoneEnabled;
  final String? safeZoneName;
  final double? safeZoneLat;
  final double? safeZoneLng;
  final int? safeZoneRadiusMeters;
  final List<AttendanceOption> options;
  final String? photoRequiredOptionId;
  final bool allowVoteChange;
  final String voterVisibility;
  final DateTime? deadlineAt;

  /// "open" | "closed"
  final String status;
  final int totalVotes;
  final Map<String, int> countsByOption;
  final int version;
  final String? createdBy;
  final DateTime? createdAt;
  final AttendanceVote? myVote;

  /// False when the payload had no `counts` (partial socket updates), so a
  /// merge must keep the local counts instead of zeroing them.
  final bool hasCounts;

  /// Top-level keys present in the payload. A partial socket update only
  /// overrides fields it actually carries (see [mergeServer]).
  final Set<String> fields;

  const AttendancePoll({
    required this.id,
    this.groupId,
    this.messageId,
    this.title = "",
    this.description,
    this.eventDate,
    this.eventTime,
    this.location,
    this.safeZoneEnabled = false,
    this.safeZoneName,
    this.safeZoneLat,
    this.safeZoneLng,
    this.safeZoneRadiusMeters,
    this.options = const [],
    this.photoRequiredOptionId,
    this.allowVoteChange = true,
    this.voterVisibility = "admin",
    this.deadlineAt,
    this.status = "open",
    this.totalVotes = 0,
    this.countsByOption = const {},
    this.version = 0,
    this.createdBy,
    this.createdAt,
    this.myVote,
    this.hasCounts = true,
    this.fields = const {},
  });

  bool get isOpen {
    if (status != "open") return false;
    if (deadlineAt != null && !deadlineAt!.isAfter(DateTime.now())) {
      return false;
    }
    if (eventDate != null && eventDate!.isNotEmpty) {
      final parsed = DateTime.tryParse(eventDate!);
      if (parsed != null) {
        final now = DateTime.now();
        final today = DateTime(now.year, now.month, now.day);
        final pollDay = DateTime(parsed.year, parsed.month, parsed.day);
        if (pollDay.isBefore(today)) return false;
      }
    }
    return true;
  }

  bool get isClosed => !isOpen;

  int countFor(String optionId) => countsByOption[optionId] ?? 0;

  AttendanceOption? optionById(String? optionId) {
    for (final o in options) {
      if (o.id == optionId) return o;
    }
    return null;
  }

  bool requiresPhoto(String? optionId) =>
      optionId != null && optionId == photoRequiredOptionId;

  /// "11 Sep" style label.
  String get shortDate {
    final parsed = _toDate(eventDate) ?? DateTime.tryParse(eventDate ?? "");
    return parsed != null ? appDateFormat("dd MMM").format(parsed) : "";
  }

  /// "11 Sep 2026" style label.
  String get longDate {
    final parsed = _toDate(eventDate) ?? DateTime.tryParse(eventDate ?? "");
    return parsed != null ? appDateFormat("dd MMM yyyy").format(parsed) : "";
  }

  /// Formatted 12-hour event time with AM/PM (e.g. "02:30 PM").
  String? get formattedEventTime => formatAttendanceTime(eventTime);

  /// Parses a poll summary. Accepts `{poll, myVote}` envelopes or a bare poll.
  static AttendancePoll? fromJson(dynamic raw) {
    final outer = _asMap(raw);
    if (outer == null) return null;
    final json = _asMap(outer["poll"]) ?? outer;
    final id = _toInt(json["id"] ?? json["pollId"]);
    if (id <= 0) return null;

    final rawOptions = json["options"];
    final options = <AttendanceOption>[];
    if (rawOptions is List) {
      for (final o in rawOptions) {
        final m = _asMap(o);
        if (m != null) options.add(AttendanceOption.fromJson(m));
      }
    }
    options.sort((a, b) => a.order.compareTo(b.order));

    final counts = _asMap(json["counts"]) ?? const {};
    final byOption = <String, int>{};
    final rawByOption = _asMap(counts["byOption"]);
    rawByOption?.forEach((k, v) => byOption[k] = _toInt(v));

    return AttendancePoll(
      id: id,
      groupId: json["groupId"] != null ? _toInt(json["groupId"]) : null,
      messageId: json["messageId"] != null ? _toInt(json["messageId"]) : null,
      title: json["title"]?.toString() ?? "",
      description: _nonEmpty(json["description"]),
      eventDate: _nonEmpty(json["eventDate"]),
      eventTime: _nonEmpty(json["eventTime"]),
      location: _nonEmpty(json["location"]),
      safeZoneEnabled: json["safeZoneEnabled"] == true,
      safeZoneName: _nonEmpty(json["safeZoneName"]),
      safeZoneLat: _toDouble(json["safeZoneLat"]),
      safeZoneLng: _toDouble(json["safeZoneLng"]),
      safeZoneRadiusMeters: json["safeZoneRadiusMeters"] != null
          ? _toInt(json["safeZoneRadiusMeters"])
          : null,
      options: options,
      photoRequiredOptionId: _nonEmpty(json["photoRequiredOptionId"]),
      allowVoteChange: json["allowVoteChange"] is bool
          ? json["allowVoteChange"] as bool
          : true,
      voterVisibility: json["voterVisibility"]?.toString() ?? "admin",
      deadlineAt: _toDate(json["deadlineAt"]),
      status: json["status"]?.toString() ?? "open",
      totalVotes: _toInt(counts["total"]),
      countsByOption: byOption,
      version: _toInt(json["version"]),
      createdBy: _nonEmpty(json["createdBy"]),
      createdAt: _toDate(json["createdAt"]),
      myVote: AttendanceVote.fromJson(outer["myVote"] ?? json["myVote"]),
      hasCounts: json["counts"] is Map,
      fields: json.keys.map((k) => k.toString()).toSet(),
    );
  }

  AttendancePoll copyWith({
    String? status,
    int? totalVotes,
    Map<String, int>? countsByOption,
    int? version,
    AttendanceVote? myVote,
    bool clearMyVote = false,
  }) {
    return AttendancePoll(
      id: id,
      groupId: groupId,
      messageId: messageId,
      title: title,
      description: description,
      eventDate: eventDate,
      eventTime: eventTime,
      location: location,
      safeZoneEnabled: safeZoneEnabled,
      safeZoneName: safeZoneName,
      safeZoneLat: safeZoneLat,
      safeZoneLng: safeZoneLng,
      safeZoneRadiusMeters: safeZoneRadiusMeters,
      options: options,
      photoRequiredOptionId: photoRequiredOptionId,
      allowVoteChange: allowVoteChange,
      voterVisibility: voterVisibility,
      deadlineAt: deadlineAt,
      status: status ?? this.status,
      totalVotes: totalVotes ?? this.totalVotes,
      countsByOption: countsByOption ?? this.countsByOption,
      version: version ?? this.version,
      createdBy: createdBy,
      createdAt: createdAt,
      myVote: clearMyVote ? null : (myVote ?? this.myVote),
    );
  }

  /// Applies a server snapshot. Group broadcasts don't carry `myVote`, so the
  /// local one is kept unless the snapshot has its own.
  AttendancePoll mergeServer(AttendancePoll server, {bool hasMyVoteField = false}) {
    return AttendancePoll(
      id: id,
      groupId: server.groupId ?? groupId,
      messageId: server.messageId ?? messageId,
      title: server.title.isNotEmpty ? server.title : title,
      description: server.description ?? description,
      eventDate: server.eventDate ?? eventDate,
      eventTime: server.eventTime ?? eventTime,
      location: server.location ?? location,
      safeZoneEnabled: server.fields.contains("safeZoneEnabled")
          ? server.safeZoneEnabled
          : safeZoneEnabled,
      safeZoneName: server.safeZoneName ?? safeZoneName,
      safeZoneLat: server.safeZoneLat ?? safeZoneLat,
      safeZoneLng: server.safeZoneLng ?? safeZoneLng,
      safeZoneRadiusMeters:
          server.safeZoneRadiusMeters ?? safeZoneRadiusMeters,
      options: server.options.isNotEmpty ? server.options : options,
      photoRequiredOptionId:
          server.photoRequiredOptionId ?? photoRequiredOptionId,
      allowVoteChange: server.fields.contains("allowVoteChange")
          ? server.allowVoteChange
          : allowVoteChange,
      voterVisibility: server.fields.contains("voterVisibility")
          ? server.voterVisibility
          : voterVisibility,
      deadlineAt: server.deadlineAt ?? deadlineAt,
      status: server.fields.contains("status") ? server.status : status,
      totalVotes: server.hasCounts ? server.totalVotes : totalVotes,
      countsByOption: server.hasCounts ? server.countsByOption : countsByOption,
      version: server.version > version ? server.version : version,
      createdBy: server.createdBy ?? createdBy,
      createdAt: server.createdAt ?? createdAt,
      myVote: hasMyVoteField ? server.myVote : (server.myVote ?? myVote),
    );
  }
}
