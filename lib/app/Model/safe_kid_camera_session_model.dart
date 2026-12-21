
class SafeKidCameraSessionModel {
  final String sessionId;
  final int groupId;
  final int parentId;
  final int childId;
  final String status;
  final String cameraState;
  final DateTime? startedAt;
  final DateTime? connectedAt;
  final DateTime? endedAt;
  final String? endReason;

  const SafeKidCameraSessionModel({
    required this.sessionId,
    required this.groupId,
    required this.parentId,
    required this.childId,
    required this.status,
    required this.cameraState,
    this.startedAt,
    this.connectedAt,
    this.endedAt,
    this.endReason,
  });

  factory SafeKidCameraSessionModel.fromJson(
      Map<String, dynamic> json,
      ) {
    return SafeKidCameraSessionModel(
      sessionId: _string(json["sessionId"]),
      groupId: _int(json["groupId"]),
      parentId: _int(json["parentId"]),
      childId: _int(json["childId"]),
      status: _string(
        json["status"],
        fallback: "IDLE",
      ).toUpperCase(),
      cameraState: _string(
        json["cameraState"],
        fallback: "OFF",
      ).toUpperCase(),
      startedAt: _date(json["startedAt"]),
      connectedAt: _date(json["connectedAt"]),
      endedAt: _date(json["endedAt"]),
      endReason: json["endReason"]?.toString(),
    );
  }

  SafeKidCameraSessionModel copyWith({
    String? status,
    String? cameraState,
    DateTime? connectedAt,
    DateTime? endedAt,
    String? endReason,
  }) {
    return SafeKidCameraSessionModel(
      sessionId: sessionId,
      groupId: groupId,
      parentId: parentId,
      childId: childId,
      status: status ?? this.status,
      cameraState: cameraState ?? this.cameraState,
      startedAt: startedAt,
      connectedAt: connectedAt ?? this.connectedAt,
      endedAt: endedAt ?? this.endedAt,
      endReason: endReason ?? this.endReason,
    );
  }

  String get cameraLabel {
    switch (cameraState) {
      case "FRONT":
        return "Front Camera";
      case "BACK":
        return "Rear Camera";
      default:
        return "Camera Off";
    }
  }

  bool get isActive {
    return status == "ACTIVE" &&
        cameraState != "OFF";
  }

  static String _string(
      dynamic value, {
        String fallback = "",
      }) {
    final result = value?.toString();

    if (result == null || result.isEmpty) {
      return fallback;
    }

    return result;
  }

  static int _int(dynamic value) {
    return int.tryParse(value?.toString() ?? "") ?? 0;
  }

  static DateTime? _date(dynamic value) {
    if (value == null) {
      return null;
    }

    return DateTime.tryParse(value.toString());
  }
}