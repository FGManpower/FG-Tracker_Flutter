import 'package:fgtracker/app/global_widget/default_profile_avatar.dart';
import 'package:fgtracker/app/modules/Safe_Zone/Widgets/safe_common_widgets.dart';
import 'package:fgtracker/l10n/l10n.dart';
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
  final List<Map<String, dynamic>> subscriptions;
  final ValueChanged<int>? onSelectSubscription;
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
    this.subscriptions = const [],
    this.onSelectSubscription,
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
        title: context.l10n.att_assignAttendanceMembers,
        subtitle: context.l10n.att_onlyAssignedCanMark,
        backgroundColor: AttendanceV2Theme.pageBg,
        onBack: () => Navigator.of(context).maybePop(),
      ),
      body: loading
          ? _buildSkeleton()
          : Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 600),
                child: purchasedSeats == 0
                    ? _buildZeroSeatsView(context)
                    : Column(
                        children: [
                          if (subscriptions.length > 1)
                            SingleChildScrollView(
                              scrollDirection: Axis.horizontal,
                              padding: EdgeInsets.fromLTRB(16.w, 6.h, 16.w, 4.h),
                              child: Row(
                                children: subscriptions.map((s) {
                                  final sid = (s['id'] as num?)?.toInt();
                                  final selected = sid == subscriptionId;
                                  return Padding(
                                    padding: EdgeInsets.only(right: 8.w),
                                    child: ChoiceChip(
                                      selected: selected,
                                      label: Text(
                                        '${s['planName'] ?? context.l10n.att_plan} (${s['seatsUsed'] ?? 0}/${s['purchasedSeats'] ?? 0})',
                                        style: TextStyle(fontSize: 11.5.sp),
                                      ),
                                      onSelected: sid != null
                                          ? (_) => onSelectSubscription?.call(sid)
                                          : null,
                                    ),
                                  );
                                }).toList(),
                              ),
                            ),
                          Padding(
                            padding:
                                EdgeInsets.fromLTRB(16.w, 6.h, 16.w, 10.h),
                            child: _buildSeatUsageCard(context),
                          ),
                          Expanded(
                            child: members.isEmpty
                                ? _buildEmptyState(context)
                                : _buildMembersList(context),
                          ),
                          _buildBottomBar(context),
                        ],
                      ),
              ),
            ),
    );
  }

  Widget _buildZeroSeatsView(BuildContext context) {
    final disableAnim = MediaQuery.disableAnimationsOf(context);
    final int filledCount = topupSeats.clamp(1, 6);

    return Column(
      children: [
        Expanded(
          child: Center(
            child: SingleChildScrollView(
              physics: const BouncingScrollPhysics(),
              padding: EdgeInsets.fromLTRB(20.w, 16.h, 20.w, 16.h),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  SizedBox(
                    width: 210.w,
                    child: Wrap(
                      spacing: 14.w,
                      runSpacing: 14.h,
                      alignment: WrapAlignment.center,
                      children: List.generate(6, (i) {
                        final filled = i < filledCount;
                        return AnimatedContainer(
                          duration: disableAnim
                              ? Duration.zero
                              : const Duration(milliseconds: 180),
                          width: 56.w,
                          height: 56.w,
                          decoration: BoxDecoration(
                            color: filled
                                ? AttendanceV2Theme.primary
                                : Colors.white.withValues(alpha: 0.7),
                            borderRadius: BorderRadius.circular(16.r),
                            border: Border.all(
                              color: filled
                                  ? AttendanceV2Theme.primary
                                  : const Color(0xFFD7D2F2),
                              width: 1.4,
                            ),
                            boxShadow: filled
                                ? AttendanceV2Theme.primaryButtonShadow
                                : null,
                          ),
                          child: Icon(
                            Icons.event_seat_rounded,
                            size: 24.sp,
                            color: filled
                                ? Colors.white
                                : AttendanceV2Theme.textSecondary
                                    .withValues(alpha: 0.45),
                          ),
                        );
                      }),
                    ),
                  ),
                  SizedBox(height: 24.h),
                  Text(
                    context.l10n.att_buySeatsToStart,
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      fontSize: 20.sp,
                      fontWeight: FontWeight.w600,
                      color: AttendanceV2Theme.textPrimary,
                    ),
                  ),
                  SizedBox(height: 8.h),
                  Padding(
                    padding: EdgeInsets.symmetric(horizontal: 12.w),
                    child: Text(
                      context.l10n.att_eachSeatLetsOnePerson,
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        fontSize: 13.sp,
                        fontWeight: FontWeight.w400,
                        color: AttendanceV2Theme.textSecondary,
                        height: 1.4,
                      ),
                    ),
                  ),
                  SizedBox(height: 28.h),
                  Container(
                    padding: EdgeInsets.all(16.w),
                    decoration: AttendanceV2Theme.cardDecoration(),
                    child: Row(
                      children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                context.l10n.att_howMany,
                                style: TextStyle(
                                  fontSize: 15.sp,
                                  fontWeight: FontWeight.w600,
                                  color: AttendanceV2Theme.textPrimary,
                                ),
                              ),
                              SizedBox(height: 8.h),
                              Row(
                                children: [
                                  _miniAvatar(
                                    AttendanceV2Theme.tint,
                                    AttendanceV2Theme.primary,
                                  ),
                                  SizedBox(width: 4.w),
                                  _miniAvatar(
                                    const Color(0xFFE9FBF3),
                                    AttendanceV2Theme.successHero,
                                  ),
                                  SizedBox(width: 4.w),
                                  _miniAvatar(
                                    const Color(0xFFFEF3C7),
                                    const Color(0xFFD97706),
                                  ),
                                ],
                              ),
                            ],
                          ),
                        ),
                        Container(
                          padding: EdgeInsets.symmetric(
                              horizontal: 6.w, vertical: 4.h),
                          decoration: BoxDecoration(
                            color: AttendanceV2Theme.tint,
                            borderRadius: BorderRadius.circular(18.r),
                            border:
                                Border.all(color: AttendanceV2Theme.cardBorder),
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              _zeroStepBtn(
                                icon: Icons.remove_rounded,
                                onTap: onDecrementTopup,
                                filled: false,
                              ),
                              SizedBox(
                                width: 34.w,
                                child: Center(
                                  child: AnimatedSwitcher(
                                    duration: disableAnim
                                        ? Duration.zero
                                        : const Duration(milliseconds: 140),
                                    child: Text(
                                      '$topupSeats',
                                      key: ValueKey<int>(topupSeats),
                                      style: TextStyle(
                                        fontWeight: FontWeight.w600,
                                        fontSize: 15.5.sp,
                                        color: AttendanceV2Theme.textPrimary,
                                      ),
                                    ),
                                  ),
                                ),
                              ),
                              _zeroStepBtn(
                                icon: Icons.add_rounded,
                                onTap: onIncrementTopup,
                                filled: true,
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
        AttendanceV2BottomBar(
          child: Row(
            children: [
              Expanded(
                flex: 4,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      context.l10n.att_selected,
                      style: TextStyle(
                        fontSize: 11.5.sp,
                        color: AttendanceV2Theme.textSecondary,
                        fontWeight: FontWeight.w400,
                      ),
                    ),
                    SizedBox(height: 2.h),
                    Text(
                      context.l10n.att_seatsCount(topupSeats),
                      style: TextStyle(
                        fontSize: 17.sp,
                        fontWeight: FontWeight.w600,
                        color: AttendanceV2Theme.textPrimary,
                      ),
                    ),
                  ],
                ),
              ),
              SizedBox(width: 12.w),
              Expanded(
                flex: 6,
                child: AttendanceV2PrimaryButton(
                  label: context.l10n.common_continue,
                  trailingIcon: Icons.arrow_forward_rounded,
                  onPressed: onOpenTopupSummary,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _miniAvatar(Color bg, Color fg) {
    return Container(
      width: 24.w,
      height: 24.w,
      decoration: BoxDecoration(color: bg, shape: BoxShape.circle),
      child: Icon(Icons.person_outline_rounded, size: 13.sp, color: fg),
    );
  }

  Widget _zeroStepBtn({
    required IconData icon,
    required VoidCallback? onTap,
    required bool filled,
  }) {
    final enabled = onTap != null;
    return Material(
      color: filled
          ? (enabled ? AttendanceV2Theme.primary : AttendanceV2Theme.tintDeep)
          : Colors.white,
      shape: const CircleBorder(),
      child: InkWell(
        onTap: onTap,
        customBorder: const CircleBorder(),
        child: SizedBox(
          width: 32.w,
          height: 32.w,
          child: Icon(
            icon,
            size: 18.sp,
            color: filled
                ? Colors.white
                : (enabled
                    ? AttendanceV2Theme.textPrimary
                    : AttendanceV2Theme.textSecondary.withValues(alpha: 0.4)),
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

  Widget _buildSeatUsageCard(BuildContext context) {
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
                      context.l10n.att_seatUsage,
                      style: TextStyle(
                        fontWeight: FontWeight.w600,
                        fontSize: 14.5.sp,
                        color: AttendanceV2Theme.textPrimary,
                      ),
                    ),
                    SizedBox(height: 2.h),
                    Text(
                      context.l10n.att_onlyAssignedCanMark,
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
                      context.l10n.att_seatsUsedTotal(
                        assignedIds.length,
                        purchasedSeats,
                      ),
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

  Widget _buildEmptyState(BuildContext context) {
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
                context.l10n.att_buySeatsToStart,
                style: TextStyle(
                  fontSize: 17.sp,
                  fontWeight: FontWeight.w600,
                  color: AttendanceV2Theme.textPrimary,
                ),
              ),
              SizedBox(height: 6.h),
              Text(
                context.l10n.att_eachSeatLetsOnePerson,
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
              context.l10n.att_noCoGroupMembersFound,
              style: TextStyle(
                color: AttendanceV2Theme.textPrimary,
                fontWeight: FontWeight.w600,
                fontSize: 14.sp,
              ),
            ),
            SizedBox(height: 4.h),
            Text(
              context.l10n.att_membersFromAllGroupsAppear,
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

  Widget _buildMembersList(BuildContext context) {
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
        final isAssignedElsewhere = m['isAssignedElsewhere'] == true && !assigned;
        final assignedElsewhereBy = m['assignedElsewhereBy']?.toString();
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
            secondary: DefaultProfileAvatar(
              size: 40.w,
              iconSize: 22.sp,
            ),
            title: Text(
              name,
              style: TextStyle(
                fontWeight: FontWeight.w600,
                fontSize: 13.5.sp,
                color: isAssignedElsewhere
                    ? AttendanceV2Theme.textSecondary
                    : AttendanceV2Theme.textPrimary,
              ),
            ),
            subtitle: Text(
              isAssignedElsewhere
                  ? 'Already assigned by ${assignedElsewhereBy ?? "another admin"}'
                  : assigned
                      ? context.l10n.att_assignedCanMark
                      : context.l10n.att_notAssignedNoAccess,
              style: TextStyle(
                fontSize: 11.5.sp,
                color: isAssignedElsewhere
                    ? const Color(0xFFD97706)
                    : assigned
                        ? AttendanceV2Theme.successHero
                        : AttendanceV2Theme.textSecondary,
              ),
            ),
            onChanged: isAssignedElsewhere
                ? null
                : (val) => onToggleMember(uid, val),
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
                  context.l10n.att_needMoreSeats,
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
                label: subscriptionId == null
                    ? context.l10n.att_buySeats
                    : context.l10n.att_topUp,
                onPressed: onOpenTopupSummary,
              ),
            ],
          ),
          SizedBox(height: 10.h),
          SizedBox(
            width: double.infinity,
            child: AttendanceV2PrimaryButton(
              label: saving
                  ? context.l10n.att_saving
                  : purchasedSeats == 0
                      ? context.l10n.att_buyPlanFirstToAssign
                      : members.isEmpty
                          ? context.l10n.att_noMembersAvailable
                          : assignedIds.isEmpty
                              ? context.l10n.att_saveZeroRevokeAll
                              : context.l10n
                                  .att_saveMembersCount(assignedIds.length),
              onPressed: saving
                  ? null
                  : purchasedSeats == 0
                      ? onBackNoSeats
                      : members.isEmpty
                          ? null
                          : onSaveAssignments,
            ),
          ),
        ],
      ),
    );
  }
}
