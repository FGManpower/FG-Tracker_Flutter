import 'package:fgtracker/app/global_widget/app_back_button.dart';
import 'package:fgtracker/app/modules/call/Controller/call_controller.dart';
import 'package:fgtracker/app/modules/call/Controller/call_link_handler.dart';
import 'package:fgtracker/app/modules/call/Views/call_contacts_tab.dart';
import 'package:fgtracker/app/modules/call/widget/call_dial_pad.dart';
import 'package:fgtracker/app/modules/call/widget/group_call_parity_sheets.dart';
import 'package:fgtracker/gen/fonts.gen.dart';
import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:get/get.dart';

class CallContactsPage extends StatefulWidget {
  const CallContactsPage({super.key});

  @override
  State<CallContactsPage> createState() => _CallContactsPageState();
}

class _CallContactsPageState extends State<CallContactsPage> {
  static const Color _bg = Color(0xFFF4F1FA);
  static const Color _ink = Color(0xFF1E1B39);
  static const Color _secondary = Color(0xFF6B6880);
  static const Color _border = Color(0xFFECE9F4);

  final CallController controller = CallController.instance;
  final TextEditingController _searchCtrl = TextEditingController();
  bool _showSearch = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      if (controller.isDialPadOpen.value) {
        controller.isDialPadOpen.value = false;
      }
      controller.loadGroups();
    });
  }

  @override
  void dispose() {
    _searchCtrl.dispose();
    if (controller.isDialPadOpen.value) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        controller.isDialPadOpen.value = false;
      });
    }
    super.dispose();
  }

  void _handleBack() {
    if (controller.isDialPadOpen.value) {
      controller.isDialPadOpen.value = false;
      controller.clearDialNumber();
    } else if (_showSearch) {
      setState(() {
        _showSearch = false;
        _searchCtrl.clear();
      });
      controller.clearSearch();
    } else {
      Get.back();
    }
  }

  @override
  Widget build(BuildContext context) {
    return Obx(() {
      final bool isDialOpen = controller.isDialPadOpen.value;

      return PopScope(
        canPop: !isDialOpen && !_showSearch,
        onPopInvokedWithResult: (didPop, result) {
          if (didPop) return;
          _handleBack();
        },
        child: Scaffold(
          backgroundColor: _bg,
          appBar: AppBar(
            backgroundColor: _bg,
            surfaceTintColor: Colors.transparent,
            elevation: 0,
            scrolledUnderElevation: 0,
            toolbarHeight: 62.h,
            automaticallyImplyLeading: false,
            titleSpacing: 16.w,
            title: _showSearch
                ? Row(
                    children: [
                      AppBackButton(onTap: _handleBack),
                      SizedBox(width: 10.w),
                      Expanded(
                        child: TextField(
                          controller: _searchCtrl,
                          autofocus: true,
                          onChanged: controller.onSearchChanged,
                          style: TextStyle(
                            fontSize: 15.sp,
                            fontFamily: FontFamily.interMedium,
                            color: _ink,
                          ),
                          decoration: InputDecoration(
                            hintText: 'Search contacts',
                            hintStyle: TextStyle(
                              fontSize: 14.sp,
                              color: _secondary,
                            ),
                            filled: true,
                            fillColor: Colors.white,
                            isDense: true,
                            contentPadding: EdgeInsets.symmetric(
                              horizontal: 14.w,
                              vertical: 10.h,
                            ),
                            border: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(14.r),
                              borderSide: const BorderSide(color: _border),
                            ),
                            enabledBorder: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(14.r),
                              borderSide: const BorderSide(color: _border),
                            ),
                            suffixIcon: IconButton(
                              icon: const Icon(Icons.close_rounded, size: 18),
                              color: _secondary,
                              onPressed: _handleBack,
                            ),
                          ),
                        ),
                      ),
                    ],
                  )
                : Row(
                    children: [
                      AppBackButton(onTap: _handleBack),
                      SizedBox(width: 12.w),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Text(
                              'Calls',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                fontSize: 18.sp,
                                fontFamily: FontFamily.interBold,
                                color: _ink,
                              ),
                            ),
                            Text(
                              'Contacts',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                fontSize: 12.sp,
                                fontFamily: FontFamily.interMedium,
                                color: _secondary,
                              ),
                            ),
                          ],
                        ),
                      ),
                      GestureDetector(
                        onTap: () => setState(() => _showSearch = true),
                        child: Container(
                          width: 40.w,
                          height: 40.w,
                          decoration: BoxDecoration(
                            color: Colors.white,
                            borderRadius: BorderRadius.circular(12.r),
                            border: Border.all(color: _border),
                          ),
                          child: Icon(
                            Icons.search_rounded,
                            size: 20.sp,
                            color: _ink,
                          ),
                        ),
                      ),
                    ],
                  ),
          ),
          body: Stack(
            children: [
              Column(
                children: [
                  Padding(
                    padding: EdgeInsets.fromLTRB(16.w, 6.h, 16.w, 10.h),
                    child: Row(
                      children: [
                        _QuickActionTile(
                          icon: Icons.group_add_rounded,
                          iconColor: const Color(0xFF4A2EEA),
                          iconBg: const Color(0xFFEDE9FF),
                          label: 'New group call',
                          onTap: () => showDirectGroupCallPicker(context),
                        ),
                        SizedBox(width: 10.w),
                        _QuickActionTile(
                          icon: Icons.event_available_rounded,
                          iconColor: const Color(0xFF0F7B4A),
                          iconBg: const Color(0xFFE3F4EB),
                          label: 'Schedule',
                          onTap: () => showScheduleCallSheet(context),
                        ),
                        SizedBox(width: 10.w),
                        _QuickActionTile(
                          icon: Icons.link_rounded,
                          iconColor: const Color(0xFFC2410C),
                          iconBg: const Color(0xFFFFF0E6),
                          label: 'Call link',
                          onTap: () =>
                              CallLinkHandler.createAndPresentSheet(context),
                        ),
                      ],
                    ),
                  ),
                  Padding(
                    padding: EdgeInsets.fromLTRB(16.w, 0, 16.w, 10.h),
                    child: Material(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(15.r),
                      child: InkWell(
                        onTap: () => showScheduleCallSheet(context),
                        borderRadius: BorderRadius.circular(15.r),
                        child: Container(
                          padding: EdgeInsets.symmetric(
                            horizontal: 14.w,
                            vertical: 12.h,
                          ),
                          decoration: BoxDecoration(
                            borderRadius: BorderRadius.circular(15.r),
                            border: Border.all(color: _border),
                          ),
                          child: Row(
                            children: [
                              Container(
                                width: 38.w,
                                height: 38.w,
                                decoration: BoxDecoration(
                                  color: const Color(0xFFEDE9FF),
                                  borderRadius: BorderRadius.circular(11.r),
                                ),
                                child: Icon(
                                  Icons.calendar_today_rounded,
                                  size: 18.sp,
                                  color: const Color(0xFF4A2EEA),
                                ),
                              ),
                              SizedBox(width: 12.w),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      'Scheduled calls',
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: TextStyle(
                                        fontSize: 14.sp,
                                        fontFamily: FontFamily.interSemiBold,
                                        color: _ink,
                                      ),
                                    ),
                                    SizedBox(height: 1.h),
                                    Text(
                                      'No upcoming calls',
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: TextStyle(
                                        fontSize: 12.sp,
                                        color: _secondary,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              Icon(
                                Icons.chevron_right_rounded,
                                size: 22.sp,
                                color: _secondary,
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ),
                  const Expanded(
                    child: CallContactsTab(showCreateLinkTile: false),
                  ),
                ],
              ),
              Positioned(
                left: 0,
                right: 0,
                bottom: 0,
                child: isDialOpen
                    ? const CallDialPad()
                    : const SizedBox.shrink(),
              ),
            ],
          ),
          floatingActionButton: isDialOpen
              ? const SizedBox.shrink()
              : GestureDetector(
                  onTap: controller.toggleDialPad,
                  child: Container(
                    width: 56.w,
                    height: 56.w,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      gradient: const LinearGradient(
                        begin: Alignment.topLeft,
                        end: Alignment.bottomRight,
                        colors: [Color(0xFF5B3DF5), Color(0xFF3F25D8)],
                      ),
                      boxShadow: [
                        BoxShadow(
                          color:
                              const Color(0xFF4A2EEA).withValues(alpha: 0.34),
                          blurRadius: 16,
                          offset: const Offset(0, 6),
                        ),
                      ],
                    ),
                    child: Icon(
                      Icons.dialpad_rounded,
                      size: 24.sp,
                      color: Colors.white,
                    ),
                  ),
                ),
          floatingActionButtonLocation:
              FloatingActionButtonLocation.endFloat,
        ),
      );
    });
  }
}

class _QuickActionTile extends StatelessWidget {
  const _QuickActionTile({
    required this.icon,
    required this.iconColor,
    required this.iconBg,
    required this.label,
    required this.onTap,
  });

  final IconData icon;
  final Color iconColor;
  final Color iconBg;
  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: Material(
        color: Colors.white,
        borderRadius: BorderRadius.circular(15.r),
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(15.r),
          child: Container(
            padding: EdgeInsets.symmetric(horizontal: 8.w, vertical: 12.h),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(15.r),
              border: Border.all(color: const Color(0xFFECE9F4)),
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  width: 38.w,
                  height: 38.w,
                  decoration: BoxDecoration(
                    color: iconBg,
                    borderRadius: BorderRadius.circular(11.r),
                  ),
                  child: Icon(icon, size: 19.sp, color: iconColor),
                ),
                SizedBox(height: 8.h),
                Text(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontSize: 12.sp,
                    fontFamily: FontFamily.interSemiBold,
                    color: const Color(0xFF1E1B39),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
