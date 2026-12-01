import 'package:flutter/material.dart';
import 'package:fgtracker/l10n/l10n.dart';
import 'package:fgtracker/app/Core/constant/BottomSheet/attendance_sheet.dart';
import 'package:fgtracker/app/modules/Safe_Zone/Widgets/safe_common_widgets.dart';

class AttendanceView extends StatelessWidget {
  final int groupId;
  final List<dynamic>? groupMembers;
  const AttendanceView({super.key, required this.groupId, this.groupMembers});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF8F7FF),
      appBar: SafeAppBar(
        title: context.l10n.attendance_createTitle,
        onBack: () => Navigator.of(context).maybePop(),
      ),
      body: AttendanceSheet(groupId: groupId, groupMembers: groupMembers),
    );
  }
}
