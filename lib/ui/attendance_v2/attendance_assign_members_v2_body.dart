import 'package:fgtracker/app/modules/Safe_Zone/Widgets/safe_common_widgets.dart';
import 'package:fgtracker/ui/attendance_v2/attendance_v2_theme.dart';
import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:skeletonizer/skeletonizer.dart';

/// UI-only v2 presentation body for Assign Attendance Members (Screenshots 02 & 05).
class AttendanceAssignMembersV2Body extends StatelessWidget {
  final bool loading;
  final bool saving;
  final int purchasedSeats;
  final int topupSeats;
  final int? subscriptionId;
  final List<Map<String, dynamic>> members;
  final Set<int> assignedIds;
  final int? Function(Map<String, dynamic>) extractId;
  final String Function(Map<String, dynamic>) extractName;
  final void Function(int uid, bool? val) onToggleMember;
  final VoidCallback? onDecrementTopup;
  final VoidCallback onIncrementTopup;
  final VoidCallback onOpenTopupSummary;
  final VoidCallback onSaveAssignments;
  final VoidCallback onBackNoSeats;

  const AttendanceAssignMembersV2Body({
    super.key,
    required this.loading,
    required this.saving,
    required this.purchasedSeats,
    required this.topupSeats,
    required this.subscriptionId,
    required this.members,
    required this.assignedIds,
    required this.extractId,
    required this.extractName,
    required this.onToggleMember,
    required this.onDecrementTopup,
    required this.onIncrementTopup,
    required this.onOpenTopupSummary,
    required this.onSaveAssignments,
    required this.onBackNoSeats,
  });

  String _initials(String name) {
    final parts = name.trim().split(RegExp(r'\s+')).where((p) => p.isNotEmpty).toList();
    if (parts.isEmpty) return 'M';
    if (parts.length == 1) return parts.first[0].toUpperCase();
    return '${parts[0][0]}${parts[1][0]}'.toUpperCase();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AttendanceV2Theme.pageBg,
      appBar: SafeAppBar(
        title: 'Assign Attendance Members',
        subtitle: 'Only assigned members can mark attendance',
        backgroundColor: AttendanceV2Theme.pageBg,
        onBack: () => Navigator.of(context).maybePop(),
      ),
      body: loading
          ? _buildSkeleton()
          : Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 600),
                child: Column(
                  children: [
                    Padding(
                      padding: EdgeInsets.fromLTRB(16.w, 6.h, 16.w, 10.h),
                      child: _buildSeatUsageCard(),
                    ),
                    Expanded(
                      child: members.isEmpty
                          ? _buildEmptyState()
                          : _buildMembersList(),
                    ),
                    _buildBottomBar(context),
                  ],
                ),
              ),
            ),
    );
  }

  Widget _buildSkeleton() {
    return Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 600),
        child: Skeletonizer(
          enabled: true,
          child: ListView(
            padding: EdgeInsets.fromLTRB(16.w, 6.h, 16.w, 20.h),
            children: [
              Container(
                height: 82.h,
                decoration: AttendanceV2Theme.cardDecoration(),
              ),
              SizedBox(height: 12.h),
              for (int i = 0; i < 4; i++) ...[
                Container(
                  height: 68.h,
                  decoration: AttendanceV2Theme.cardDecoration(),
                ),
                SizedBox(height: 8.h),
              ],
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildSeatUsageCard() {
    final double ratio = purchasedSeats > 0
        ? (assignedIds.length / purchasedSeats).clamp(0.0, 1.0)
        : 0.0;

    return Container(
      padding: EdgeInsets.all(16.w),
      decoration: AttendanceV2Theme.cardDecoration(),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Seat Usage',
                      style: TextStyle(
                        fontWeight: FontWeight.w600,
                        fontSize: 14.5.sp,
                        color: AttendanceV2Theme.textPrimary,
                      ),
                    ),
                    SizedBox(height: 2.h),
                    Text(
                      'Only assigned members can mark attendance',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        color: AttendanceV2Theme.textSecondary,
                        fontSize: 11.5.sp,
                        fontWeight: FontWeight.w400,
                      ),
                    ),
                  ],
                ),
              ),
              SizedBox(width: 8.w),
              Flexible(
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  child: Container(
                    padding:
                        EdgeInsets.symmetric(horizontal: 10.w, vertical: 5.h),
                    decoration: BoxDecoration(
                      color: AttendanceV2Theme.tint,
                      borderRadius: BorderRadius.circular(20.r),
                    ),
                    child: Text(
                      '${assignedIds.length} / $purchasedSeats seats',
                      style: TextStyle(
                        color: AttendanceV2Theme.primary,
                        fontWeight: FontWeight.w600,
                        fontSize: 12.5.sp,
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ),
          SizedBox(height: 12.h),
          ClipRRect(
            borderRadius: BorderRadius.circular(6.r),
            child: LinearProgressIndicator(
              value: ratio,
              minHeight: 7.h,
              backgroundColor: AttendanceV2Theme.tintDeep,
              valueColor: const AlwaysStoppedAnimation<Color>(
                AttendanceV2Theme.primary,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildEmptyState() {
    if (purchasedSeats == 0) {
      return Center(
        child: SingleChildScrollView(
          padding: EdgeInsets.all(24.w),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Wrap(
                spacing: 10.w,
                runSpacing: 10.h,
                alignment: WrapAlignment.center,
                children: List.generate(6, (i) {
                  final filled = i < 3;
                  return Container(
                    width: 48.w,
                    height: 48.w,
                    decoration: BoxDecoration(
                      color: filled ? AttendanceV2Theme.primary : Colors.white,
                      borderRadius: BorderRadius.circular(14.r),
                      border: Border.all(
                        color: filled
                            ? AttendanceV2Theme.primary
                            : AttendanceV2Theme.cardBorder,
                      ),
                      boxShadow: AttendanceV2Theme.softCardShadow,
                    ),
                    child: Icon(
                      Icons.event_seat_rounded,
                      size: 22.sp,
                      color: filled
                          ? Colors.white
                          : AttendanceV2Theme.textSecondary
                              .withValues(alpha: 0.45),
                    ),
                  );
                }),
              ),
              SizedBox(height: 20.h),
              Text(
                'Buy seats to start',
                style: TextStyle(
                  fontSize: 17.sp,
                  fontWeight: FontWeight.w600,
                  color: AttendanceV2Theme.textPrimary,
                ),
              ),
              SizedBox(height: 6.h),
              Text(
                'Each seat lets one person from your groups mark attendance.',
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: 12.5.sp,
                  color: AttendanceV2Theme.textSecondary,
                ),
              ),
            ],
          ),
        ),
      );
    }

    return Center(
      child: Padding(
        padding: EdgeInsets.all(24.w),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              Icons.group_outlined,
              size: 48.sp,
              color: AttendanceV2Theme.textSecondary.withValues(alpha: 0.5),
            ),
            SizedBox(height: 10.h),
            Text(
              'No co-group members found.',
              style: TextStyle(
                color: AttendanceV2Theme.textPrimary,
                fontWeight: FontWeight.w600,
                fontSize: 14.sp,
              ),
            ),
            SizedBox(height: 4.h),
            Text(
              'Members from all your groups appear here.',
              style: TextStyle(
                color: AttendanceV2Theme.textSecondary,
                fontSize: 12.sp,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildMembersList() {
    return ListView.separated(
      physics: const BouncingScrollPhysics(),
      padding: EdgeInsets.fromLTRB(16.w, 2.h, 16.w, 12.h),
      itemCount: members.length,
      separatorBuilder: (_, __) => SizedBox(height: 8.h),
      itemBuilder: (_, i) {
        final m = members[i];
        final uid = extractId(m);
        if (uid == null) return const SizedBox.shrink();
        final assigned = assignedIds.contains(uid);
        final name = extractName(m);

        return Container(
          decoration: AttendanceV2Theme.cardDecoration(
            radius: 18,
            borderColor: assigned
                ? AttendanceV2Theme.primary.withValues(alpha: 0.45)
                : AttendanceV2Theme.cardBorder,
          ),
          child: CheckboxListTile(
            value: assigned,
            activeColor: AttendanceV2Theme.primary,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(18.r),
            ),
            checkboxShape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(6.r),
            ),
            secondary: Container(
              width: 40.w,
              height: 40.w,
              decoration: BoxDecoration(
                color: assigned
                    ? AttendanceV2Theme.tintDeep
                    : AttendanceV2Theme.pageBg,
                shape: BoxShape.circle,
              ),
              alignment: Alignment.center,
              child: Text(
                _initials(name),
                style: TextStyle(
                  fontSize: 13.sp,
                  fontWeight: FontWeight.w600,
                  color: assigned
                      ? AttendanceV2Theme.primary
                      : AttendanceV2Theme.textSecondary,
                ),
              ),
            ),
            title: Text(
              name,
              style: TextStyle(
                fontWeight: FontWeight.w600,
                fontSize: 13.5.sp,
                color: AttendanceV2Theme.textPrimary,
              ),
            ),
            subtitle: Text(
              assigned
                  ? 'Assigned · Can mark attendance'
                  : 'Not assigned · No attendance access',
              style: TextStyle(
                fontSize: 11.5.sp,
                color: assigned
                    ? AttendanceV2Theme.successHero
                    : AttendanceV2Theme.textSecondary,
              ),
            ),
            onChanged: (val) => onToggleMember(uid, val),
          ),
        );
      },
    );
  }

  Widget _buildBottomBar(BuildContext context) {
    final disableAnim = MediaQuery.disableAnimationsOf(context);
    return AttendanceV2BottomBar(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  'Need more seats?',
                  style: TextStyle(
                    fontWeight: FontWeight.w600,
                    fontSize: 12.5.sp,
                    color: AttendanceV2Theme.textPrimary,
                  ),
                ),
              ),
              IconButton(
                onPressed: onDecrementTopup,
                icon: Icon(
                  Icons.remove_circle_outline_rounded,
                  color: onDecrementTopup != null
                      ? AttendanceV2Theme.textPrimary
                      : AttendanceV2Theme.textSecondary.withValues(alpha: 0.4),
                ),
              ),
              AnimatedSwitcher(
                duration: disableAnim
                    ? Duration.zero
                    : const Duration(milliseconds: 140),
                child: Text(
                  '+$topupSeats',
                  key: ValueKey<int>(topupSeats),
                  style: TextStyle(
                    fontWeight: FontWeight.w600,
                    fontSize: 14.sp,
                    color: AttendanceV2Theme.textPrimary,
                  ),
                ),
              ),
              IconButton(
                onPressed: onIncrementTopup,
                icon: const Icon(
                  Icons.add_circle_outline_rounded,
                  color: AttendanceV2Theme.primary,
                ),
              ),
              SizedBox(width: 4.w),
              AttendanceV2OutlineButton(
                height: 38,
                label: subscriptionId == null ? 'Buy Seats' : 'Top Up',
                onPressed: onOpenTopupSummary,
              ),
            ],
          ),
          SizedBox(height: 10.h),
          SizedBox(
            width: double.infinity,
            child: AttendanceV2PrimaryButton(
              label: saving
                  ? 'Saving...'
                  : purchasedSeats == 0
                      ? 'Buy a Plan First to Assign Seats'
                      : 'Save Member Assignments',
              onPressed: saving
                  ? null
                  : (purchasedSeats == 0 ? onBackNoSeats : onSaveAssignments),
            ),
          ),
        ],
      ),
    );
  }
}
