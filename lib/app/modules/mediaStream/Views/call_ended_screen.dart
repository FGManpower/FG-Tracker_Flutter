import 'package:fgtracker/app/Core/constant/pref_res.dart';
import 'package:fgtracker/app/Core/values/global.dart';
import 'package:fgtracker/app/Data/Services/call_service.dart';
import 'package:fgtracker/app/modules/call/widget/call_widget.dart';
import 'package:fgtracker/app/modules/mediaStream/Services/call_entry.dart';
import 'package:fgtracker/app/routes/app_pages.dart';
import 'package:flutter/material.dart';
import 'package:fgtracker/app/Data/Repositories/call_repo.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:get/get.dart';
import 'package:fgtracker/l10n/l10n.dart';

/// WhatsApp-like end screen after an unanswered / declined / busy / failed
/// call: name, reason, Call again / Cancel (BUG-CALL-17, doc 02 §7).
class CallEndedScreen extends StatelessWidget {
  const CallEndedScreen({super.key, required this.info});

  final CallEndInfo info;

  static String reasonText(AppLocalizations l, CallEndOutcome o) {
    switch (o) {
      case CallEndOutcome.noAnswer:
        return l.call_endNoAnswer;
      case CallEndOutcome.declined:
        return l.call_endDeclined;
      case CallEndOutcome.busy:
        return l.call_onAnotherCall;
      case CallEndOutcome.unavailable:
        return l.call_endUnavailable;
      case CallEndOutcome.connectionLost:
        return l.call_endConnectionLost;
    }
  }

  void _close() {
    final NavigatorState? nav = Get.key.currentState;
    if (nav != null && nav.canPop()) {
      nav.pop();
    } else {
      Get.offAllNamed(Routes.Home_Screen);
    }
  }

  Future<void> _callAgain(BuildContext context) async {
    _close();
    final String me = Global.storageServices.get(PrefConst.userId).toString();
    await CallService().startOutGoingCall(
      context,
      callerId: me,
      remoteUserId: info.remoteUserId,
      is_video: info.isVideo,
      callerName: info.name,
      callerProfile: info.avatar,
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: CallColors.videoBg,
      body: SafeArea(
        child: Column(
          children: [
            const Spacer(flex: 2),
            // Same avatar as the call screens: photo (full URL or server
            // path) or the first letter of the name.
            CallAvatar(name: info.name, image: info.avatar, size: 96.r),
            SizedBox(height: 16.h),
            Text(
              info.name,
              textAlign: TextAlign.center,
              style: TextStyle(
                color: Colors.white,
                fontSize: 22.sp,
                fontWeight: FontWeight.w600,
              ),
            ),
            SizedBox(height: 8.h),
            Text(
              reasonText(appL10n, info.outcome),
              key: const ValueKey<String>('call_end_reason'),
              style: TextStyle(color: Colors.white70, fontSize: 15.sp),
            ),
            const Spacer(flex: 3),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceEvenly,
              children: [
                _action(
                  key: const ValueKey<String>('call_end_cancel'),
                  icon: Icons.close_rounded,
                  color: Colors.white24,
                  label: appL10n.common_cancel,
                  onTap: _close,
                ),
                _action(
                  key: const ValueKey<String>('call_end_again'),
                  icon: info.isVideo ? Icons.videocam_rounded : Icons.call_rounded,
                  color: CallColors.accept,
                  label: appL10n.call_callAgain,
                  onTap: () => _callAgain(context),
                ),
              ],
            ),
            if (info.callId != null && info.callId!.isNotEmpty) ...[
              SizedBox(height: 28.h),
              _CallQualityRatingWidget(callId: info.callId!),
            ],
            SizedBox(height: 48.h),
          ],
        ),
      ),
    );
  }

  Widget _action({
    required Key key,
    required IconData icon,
    required Color color,
    required String label,
    required VoidCallback onTap,
  }) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Material(
          color: color,
          shape: const CircleBorder(),
          child: InkWell(
            key: key,
            customBorder: const CircleBorder(),
            onTap: onTap,
            child: SizedBox(
              width: 64.r,
              height: 64.r,
              child: Icon(icon, color: Colors.white, size: 28.r),
            ),
          ),
        ),
        SizedBox(height: 8.h),
        Text(label, style: TextStyle(color: Colors.white, fontSize: 13.sp)),
      ],
    );
  }
}

class _CallQualityRatingWidget extends StatefulWidget {
  const _CallQualityRatingWidget({required this.callId});

  final String callId;

  @override
  State<_CallQualityRatingWidget> createState() =>
      _CallQualityRatingWidgetState();
}

class _CallQualityRatingWidgetState extends State<_CallQualityRatingWidget> {
  int _selected = 0;
  bool _submitted = false;

  Future<void> _submit(int stars) async {
    if (_submitted) return;
    setState(() {
      _selected = stars;
      _submitted = true;
    });
    await CallRepo.submitCallFeedback(callId: widget.callId, rating: stars);
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      key: const ValueKey<String>('call_quality_rating_bar'),
      padding: EdgeInsets.symmetric(horizontal: 16.w, vertical: 12.h),
      decoration: BoxDecoration(
        color: Colors.white.withOpacity(0.08),
        borderRadius: BorderRadius.circular(16.r),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            _submitted
                ? appL10n.call_feedbackSubmitted
                : appL10n.call_rateCallQuality,
            style: TextStyle(color: Colors.white70, fontSize: 13.sp),
          ),
          SizedBox(height: 6.h),
          Row(
            mainAxisSize: MainAxisSize.min,
            children: List<Widget>.generate(5, (int idx) {
              final int star = idx + 1;
              return IconButton(
                key: ValueKey<String>('call_rating_star_$star'),
                icon: Icon(
                  star <= _selected
                      ? Icons.star_rounded
                      : Icons.star_border_rounded,
                  color: star <= _selected ? Colors.amber : Colors.white38,
                  size: 26.r,
                ),
                onPressed: _submitted ? null : () => _submit(star),
              );
            }),
          ),
        ],
      ),
    );
  }
}
