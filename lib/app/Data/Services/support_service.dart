import 'package:fgtracker/app/Core/util/chat_navigation.dart';
import 'package:fgtracker/app/Core/util/http/http_util.dart';
import 'package:fgtracker/app/Core/values/Utils.dart';
import 'package:fgtracker/app/Core/values/loading.dart';
import 'package:fgtracker/app/Model/MemberDataRes.dart';
import 'package:flutter/material.dart';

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

  Future<void> openSupportChat(BuildContext context) async {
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
          countryCode: profile.countryCode,
          profileImage: profile.profileImage,
        );

        await ChatNavigation.openPrivateChat({
          'userData': member,
          'chatId': chatId,
          'source': 'support',
        });
      } else {
        Utils().fluttertoast('Unable to open live support right now.');
      }
    } catch (e) {
      Loading().dismissloading();
      Utils().fluttertoast('Unable to connect to FG Support.');
    }
  }
}
