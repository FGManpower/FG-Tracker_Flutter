import 'package:fgtracker/app/Core/constant/pref_res.dart';
import 'package:fgtracker/app/Core/values/Utils.dart';
import 'package:fgtracker/app/Core/values/global.dart';
import 'package:fgtracker/app/Data/Repositories/call_repo.dart';
import 'package:fgtracker/l10n/l10n.dart';
import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';

/// Persisted WhatsApp-style Call Privacy preferences (`Protect IP` TURN relay
/// and `Silence unknown callers`).
class CallPrivacyHelper {
  CallPrivacyHelper._();

  static Future<bool> isRelayOnly() async {
    try {
      return await Global.storageServices.getBool(PrefConst.callRelayOnly);
    } catch (_) {
      return false;
    }
  }

  static Future<bool> isSilenceUnknown() async {
    try {
      return await Global.storageServices
          .getBool(PrefConst.silenceUnknownCallers);
    } catch (_) {
      return false;
    }
  }

  static Future<void> setRelayOnly(bool val) async {
    try {
      await Global.storageServices.setBool(PrefConst.callRelayOnly, val);
    } catch (_) {}
  }

  static Future<void> setSilenceUnknown(bool val) async {
    try {
      await Global.storageServices
          .setBool(PrefConst.silenceUnknownCallers, val);
    } catch (_) {}
  }

  static Future<void> syncFromServer() async {
    final resp = await CallRepo.getCallPrivacy();
    if (resp['status'] == true && resp['data'] is Map) {
      final data = Map<String, dynamic>.from(resp['data'] as Map);
      await setRelayOnly(data['callsRelayOnly'] == true);
      await setSilenceUnknown(data['silenceUnknownCallers'] == true);
    }
  }

  static Future<void> showPrivacySheet(BuildContext context) async {
    bool relayOnly = await isRelayOnly();
    bool silenceUnknown = await isSilenceUnknown();
    bool loadedRemote = false;

    if (!context.mounted) return;
    await showModalBottomSheet<void>(
      context: context,
      backgroundColor: const Color(0xFF1E1F2B),
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (BuildContext sheetCtx) => StatefulBuilder(
        builder: (BuildContext ctx, StateSetter setSheetState) {
          if (!loadedRemote) {
            loadedRemote = true;
            CallRepo.getCallPrivacy().then((resp) {
              if (resp['status'] == true && resp['data'] is Map && ctx.mounted) {
                final d = Map<String, dynamic>.from(resp['data'] as Map);
                setSheetState(() {
                  relayOnly = d['callsRelayOnly'] == true;
                  silenceUnknown = d['silenceUnknownCallers'] == true;
                });
                setRelayOnly(relayOnly);
                setSilenceUnknown(silenceUnknown);
              }
            });
          }

          return SafeArea(
            child: Padding(
              key: const ValueKey<String>('call_privacy_sheet'),
              padding: EdgeInsets.all(20.w),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      const Icon(Icons.shield_outlined, color: Colors.white),
                      SizedBox(width: 10.w),
                      Text(
                        appL10n.call_privacyTitle,
                        style: TextStyle(
                          color: Colors.white,
                          fontSize: 18.sp,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ],
                  ),
                  SizedBox(height: 14.h),
                  SwitchListTile.adaptive(
                    key: const ValueKey<String>('call_privacy_relay_switch'),
                    contentPadding: EdgeInsets.zero,
                    value: relayOnly,
                    activeColor: const Color(0xFF6B4DFF),
                    title: Text(
                      appL10n.call_protectIpTitle,
                      style: const TextStyle(color: Colors.white),
                    ),
                    subtitle: Text(
                      appL10n.call_protectIpSubtitle,
                      style: const TextStyle(
                        color: Colors.white60,
                        fontSize: 12,
                      ),
                    ),
                    onChanged: (bool next) async {
                      setSheetState(() => relayOnly = next);
                      await setRelayOnly(next);
                      final r =
                          await CallRepo.updateCallPrivacy(callsRelayOnly: next);
                      if (r['status'] != true) {
                        Utils().fluttertoast('Saved locally');
                      }
                    },
                  ),
                  const Divider(color: Colors.white12),
                  SwitchListTile.adaptive(
                    key: const ValueKey<String>('call_privacy_silence_switch'),
                    contentPadding: EdgeInsets.zero,
                    value: silenceUnknown,
                    activeColor: const Color(0xFF6B4DFF),
                    title: Text(
                      appL10n.call_silenceUnknownTitle,
                      style: const TextStyle(color: Colors.white),
                    ),
                    subtitle: Text(
                      appL10n.call_silenceUnknownSubtitle,
                      style: const TextStyle(
                        color: Colors.white60,
                        fontSize: 12,
                      ),
                    ),
                    onChanged: (bool next) async {
                      setSheetState(() => silenceUnknown = next);
                      await setSilenceUnknown(next);
                      await CallRepo.updateCallPrivacy(
                        silenceUnknownCallers: next,
                      );
                    },
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }
}

