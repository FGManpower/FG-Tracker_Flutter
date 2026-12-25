import 'dart:io';

import 'package:fgtracker/app/Data/Repositories/trial_overview_repo.dart';
import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:url_launcher/url_launcher.dart';

/// Displays an Auto-Renew status badge and a Cancel Auto-Renew action.
/// - On Android: calls `POST /api/razorpay-subscriptions/cancel-auto-renew`.
/// - On iOS: opens Apple's native Manage Subscriptions page.
class AutoRenewManageRow extends StatefulWidget {
  final String module; // walkie | attendance | safe_zone | safe_route
  final int subscriptionId;
  final bool autoRenew;
  final VoidCallback? onCancelled;
  final bool lightOnDark;

  const AutoRenewManageRow({
    super.key,
    required this.module,
    required this.subscriptionId,
    required this.autoRenew,
    this.onCancelled,
    this.lightOnDark = false,
  });

  @override
  State<AutoRenewManageRow> createState() => _AutoRenewManageRowState();
}

class _AutoRenewManageRowState extends State<AutoRenewManageRow> {
  bool _busy = false;

  Future<void> _handleCancel() async {
    if (_busy) return;
    if (Platform.isIOS) {
      final uri = Uri.parse('https://apps.apple.com/account/subscriptions');
      if (await canLaunchUrl(uri)) {
        await launchUrl(uri, mode: LaunchMode.externalApplication);
      }
      return;
    }

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Cancel Auto-Renew?'),
        content: const Text(
          'Your current plan will remain active until its expiry date, and you will not be billed next month.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: const Text('Keep Auto-Renew'),
          ),
          ElevatedButton(
            onPressed: () => Navigator.of(ctx).pop(true),
            style: ElevatedButton.styleFrom(
              backgroundColor: const Color(0xFFDC2626),
              foregroundColor: Colors.white,
            ),
            child: const Text('Cancel Auto-Renew'),
          ),
        ],
      ),
    );

    if (confirmed != true || !mounted) return;
    setState(() => _busy = true);
    try {
      await TrialOverviewRepo.cancelAutoRenew(
        module: widget.module,
        subscriptionId: widget.subscriptionId,
      );
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Auto-renew cancelled. Your plan remains active until expiry.'),
          ),
        );
        widget.onCancelled?.call();
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(e.toString())),
        );
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final bool isOn = widget.autoRenew;
    final Color badgeBg = widget.lightOnDark
        ? Colors.white.withValues(alpha: 0.18)
        : (isOn ? const Color(0xFFDCFCE7) : const Color(0xFFF1F5F9));
    final Color badgeFg = widget.lightOnDark
        ? Colors.white
        : (isOn ? const Color(0xFF15803D) : const Color(0xFF64748B));

    return Row(
      children: [
        Container(
          padding: EdgeInsets.symmetric(horizontal: 8.w, vertical: 4.h),
          decoration: BoxDecoration(
            color: badgeBg,
            borderRadius: BorderRadius.circular(8.r),
          ),
          child: Text(
            isOn ? 'Auto-Renew: ON' : 'Auto-Renew: OFF',
            style: TextStyle(
              fontSize: 11.sp,
              fontWeight: FontWeight.w600,
              color: badgeFg,
            ),
          ),
        ),
        if (isOn) ...[
          const Spacer(),
          TextButton(
            onPressed: _busy ? null : _handleCancel,
            style: TextButton.styleFrom(
              foregroundColor:
                  widget.lightOnDark ? Colors.white : const Color(0xFFDC2626),
              padding: EdgeInsets.symmetric(horizontal: 8.w, vertical: 4.h),
              minimumSize: Size.zero,
              tapTargetSize: MaterialTapTargetSize.shrinkWrap,
            ),
            child: _busy
                ? SizedBox(
                    width: 14.w,
                    height: 14.w,
                    child: CircularProgressIndicator(
                      strokeWidth: 2,
                      color: widget.lightOnDark
                          ? Colors.white
                          : const Color(0xFFDC2626),
                    ),
                  )
                : Text(
                    Platform.isIOS ? 'Manage in App Store' : 'Cancel Auto-Renew',
                    style: TextStyle(
                      fontSize: 11.5.sp,
                      fontWeight: FontWeight.w600,
                      decoration: TextDecoration.underline,
                      decorationColor: widget.lightOnDark
                          ? Colors.white
                          : const Color(0xFFDC2626),
                    ),
                  ),
          ),
        ],
      ],
    );
  }
}
