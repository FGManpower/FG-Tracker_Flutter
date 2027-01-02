import 'package:fgtracker/app/Core/constant/pref_res.dart';
import 'package:fgtracker/app/Core/util/chat_navigation.dart';
import 'package:fgtracker/app/Core/util/http/http_util.dart';
import 'package:fgtracker/app/Core/values/Utils.dart';
import 'package:fgtracker/app/Core/values/global.dart';
import 'package:fgtracker/app/Core/values/loading.dart';
import 'package:fgtracker/app/Model/MemberDataRes.dart';
import 'package:fgtracker/app/modules/Messages/Controller/chat_list_controller.dart';
import 'package:fgtracker/app/modules/home/Controller/home_controller.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';

class SupportProfile {
  final int userId;
  final String name;
  final String supportTitle;
  final String mobileNo;
  final String countryCode;
  final String? profileImage;
  final bool isVerified;
  final bool callsDisabled;

  const SupportProfile({
    required this.userId,
    required this.name,
    required this.supportTitle,
    required this.mobileNo,
    required this.countryCode,
    this.profileImage,
    this.isVerified = true,
    this.callsDisabled = true,
  });

  factory SupportProfile.fromJson(Map<String, dynamic> json) {
    return SupportProfile(
      userId: int.tryParse((json['UserId'] ?? json['userId'] ?? 0).toString()) ?? 0,
      name: (json['Name'] ?? json['name'] ?? 'FG Official Support').toString(),
      supportTitle: (json['supportTitle'] ?? json['Name'] ?? 'FG Official Support').toString(),
      mobileNo: (json['MobileNo'] ?? json['mobileNo'] ?? '8097555785').toString(),
      countryCode: (json['countryCode'] ?? '+91').toString(),
      profileImage: json['ProfileImage']?.toString(),
      isVerified: json['isVerified'] == true || json['isSupportAccount'] == true,
      callsDisabled: json['callsDisabled'] != false,
    );
  }
}

class SupportService {
  SupportService._();
  static final SupportService instance = SupportService._();

  static const String fallbackSupportDigits = '8097555785';

  SupportProfile? _cachedProfile;

  SupportProfile? get cachedProfile => _cachedProfile;

  String _digitsOnly(String? raw) {
    if (raw == null) return '';
    return raw.replaceAll(RegExp(r'\D'), '');
  }

  bool isSupportUser({dynamic userId, String? mobileNo}) {
    final uid = int.tryParse((userId ?? '').toString());
    if (uid != null && _cachedProfile != null && _cachedProfile!.userId == uid) {
      return true;
    }

    final digits = _digitsOnly(mobileNo);
    final cachedDigits = _digitsOnly(_cachedProfile?.mobileNo);
    if (digits.isNotEmpty) {
      if (cachedDigits.isNotEmpty &&
          (digits == cachedDigits || digits.endsWith(cachedDigits))) {
        return true;
      }
      if (digits == fallbackSupportDigits ||
          digits.endsWith(fallbackSupportDigits)) {
        return true;
      }
    }
    return false;
  }

  Future<SupportProfile?> fetchSupportProfile({bool force = false}) async {
    if (!force && _cachedProfile != null && _cachedProfile!.userId > 0) {
      return _cachedProfile;
    }
    try {
      final res = await HttpUtil().get('/support/profile');
      if (res is Map && res['status'] == true && res['data'] is Map) {
        _cachedProfile = SupportProfile.fromJson(
          Map<String, dynamic>.from(res['data'] as Map),
        );
        return _cachedProfile;
      }
    } catch (_) {}
    return _cachedProfile;
  }

  /// Returns formatted user details lines (`User`, `Phone`, `Email`, `User ID`)
  /// from [HomeController] with [PrefConst] fallbacks.
  List<String> buildUserDetailsLines() {
    String? clean(dynamic raw) {
      final s = raw?.toString().trim() ?? '';
      if (s.isEmpty || s.toLowerCase() == 'null') return null;
      return s;
    }

    String? userName;
    String? userPhone;
    String? userEmail;
    String? userId;
    try {
      if (Get.isRegistered<HomeController>()) {
        final user = Get.find<HomeController>().userData.value;
        userName = clean(user.name);
        userPhone = clean(user.mobileNo);
        userEmail = clean(user.email);
        userId = clean(user.userId);
      }
      userName ??= clean(Global.storageServices.get(PrefConst.userName));
      userPhone ??= clean(Global.storageServices.get(PrefConst.userPhone));
      userEmail ??= clean(Global.storageServices.get(PrefConst.userEmail));
      userId ??= clean(Global.storageServices.get(PrefConst.userId));
    } catch (_) {}

    return <String>[
      if (userName != null) 'User: $userName',
      if (userPhone != null) 'Phone: $userPhone',
      if (userEmail != null) 'Email: $userEmail',
      if (userId != null) 'User ID: $userId',
    ];
  }

  Future<void> openSupportChat(
    BuildContext context, {
    String? initialMessage,
  }) async {
    final String? effectiveInitialMessage =
        (initialMessage != null && initialMessage.trim().isNotEmpty)
            ? initialMessage
            : () {
                final details = buildUserDetailsLines();
                if (details.isEmpty) return null;
                return '${details.join('\n')}\n\n';
              }();

    try {
      Loading().showloading();
      final res = await HttpUtil().post('/support/chat/open');
      Loading().dismissloading();

      if (res is Map && res['status'] == true && res['data'] is Map) {
        final data = Map<String, dynamic>.from(res['data'] as Map);
        final chatId = data['chatId']?.toString() ?? '';
        final suJson = data['supportUser'] is Map
            ? Map<String, dynamic>.from(data['supportUser'] as Map)
            : <String, dynamic>{};

        final profile = SupportProfile.fromJson(suJson);
        if (profile.userId > 0) {
          _cachedProfile = profile;
        }

        final member = MemberData(
          userId: profile.userId,
          name: profile.name,
          mobileNo: profile.mobileNo,
          profileImage: profile.profileImage,
        );

        await ChatNavigation.openPrivateChat({
          'userData': member,
          'chatId': chatId,
          'source': 'support',
          if (effectiveInitialMessage != null)
            'initialMessage': effectiveInitialMessage,
        });
        return;
      }
    } catch (_) {
      Loading().dismissloading();
    }

    // Fallback when /support/chat/open is not available (e.g. 404 on staging):
    // reuse an existing support chat from ChatListController or cached/profile lookup.
    MemberData? fallbackMember;
    String fallbackChatId = '';

    if (Get.isRegistered<ChatListController>()) {
      final chatListCtrl = Get.find<ChatListController>();
      for (final chat in chatListCtrl.privateChats) {
        if (isSupportUser(userId: chat.userId, mobileNo: chat.phone)) {
          fallbackMember = MemberData(
            userId: chat.userId,
            name: (chat.name != null && chat.name!.trim().isNotEmpty)
                ? chat.name
                : 'FG Official Support',
            mobileNo: chat.phone ?? fallbackSupportDigits,
            profileImage: chat.image,
          );
          fallbackChatId =
              (chat.chatId ?? chat.conversationId ?? chat.id ?? '').toString();
          break;
        }
      }
    }

    if (fallbackMember == null) {
      final profile = _cachedProfile ?? await fetchSupportProfile();
      if (profile != null && profile.userId > 0) {
        fallbackMember = MemberData(
          userId: profile.userId,
          name: profile.name,
          mobileNo: profile.mobileNo,
          profileImage: profile.profileImage,
        );
      }
    }

    fallbackMember ??= await _lookupSupportUserViaContacts();

    if (fallbackMember != null && (fallbackMember.userId ?? 0) > 0) {
      await ChatNavigation.openPrivateChat({
        'userData': fallbackMember,
        'chatId': fallbackChatId,
        'source': 'support',
        if (effectiveInitialMessage != null)
          'initialMessage': effectiveInitialMessage,
      });
    } else {
      Utils().fluttertoast('Unable to open live support right now.');
    }
  }

  /// Looks up the FG Support account via `/contacts` or `/sync-contacts`
  /// when `/support/chat/open` and `/support/profile` are not available.
  Future<MemberData?> _lookupSupportUserViaContacts() async {
    MemberData? parseContact(Map<String, dynamic> c) {
      final uid = int.tryParse(
        (c['userId'] ?? c['UserId'] ?? c['id'] ?? 0).toString(),
      );
      if (uid == null || uid <= 0) return null;
      final phone = (c['phone'] ??
              c['mobileNo'] ??
              c['MobileNo'] ??
              fallbackSupportDigits)
          .toString();
      if (!isSupportUser(userId: uid, mobileNo: phone)) return null;
      final name = (c['name'] ?? c['Name'] ?? 'FG Official Support').toString();
      final img =
          (c['profileImage'] ?? c['ProfileImage'] ?? c['image'])?.toString();
      _cachedProfile = SupportProfile(
        userId: uid,
        name: name.isNotEmpty ? name : 'FG Official Support',
        supportTitle: name.isNotEmpty ? name : 'FG Official Support',
        mobileNo: phone,
        countryCode: '+91',
        profileImage: img,
      );
      return MemberData(
        userId: uid,
        name: _cachedProfile!.name,
        mobileNo: phone,
        profileImage: img,
      );
    }

    try {
      final getRes =
          await HttpUtil().get('/contacts?search=$fallbackSupportDigits');
      if (getRes is Map &&
          getRes['status'] == true &&
          getRes['data'] is List) {
        for (final item in (getRes['data'] as List).whereType<Map>()) {
          final member = parseContact(Map<String, dynamic>.from(item));
          if (member != null) return member;
        }
      }
    } catch (_) {}

    try {
      final syncRes = await HttpUtil().post(
        '/sync-contacts',
        data: {
          'contacts': [
            {
              'name': 'FG Official Support',
              'phone': fallbackSupportDigits,
            },
          ],
          'replaceMissing': false,
        },
      );
      if (syncRes is Map &&
          syncRes['status'] == true &&
          syncRes['data'] is Map &&
          (syncRes['data'] as Map)['contacts'] is List) {
        final list = (syncRes['data'] as Map)['contacts'] as List;
        for (final item in list.whereType<Map>()) {
          final member = parseContact(Map<String, dynamic>.from(item));
          if (member != null) return member;
        }
      }
    } catch (_) {}

    return null;
  }
}
