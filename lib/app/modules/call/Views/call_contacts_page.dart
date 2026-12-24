import 'package:fgtracker/app/global_widget/app_back_button.dart';
import 'package:fgtracker/app/modules/call/Controller/call_controller.dart';
import 'package:fgtracker/app/modules/call/Views/call_contacts_tab.dart';
import 'package:fgtracker/app/modules/call/widget/call_dial_pad.dart';
import 'package:fgtracker/app/modules/call/widget/group_call_parity_sheets.dart';
import 'package:fgtracker/gen/fonts.gen.dart';
import 'package:fgtracker/l10n/l10n.dart';
import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:get/get.dart';

class CallContactsPage extends StatefulWidget {
  const CallContactsPage({super.key});

  @override
  State<CallContactsPage> createState() => _CallContactsPageState();
}

class _CallContactsPageState extends State<CallContactsPage> {
  final CallController controller = CallController.instance;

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
    } else {
      Get.back();
    }
  }

  @override
  Widget build(BuildContext context) {
    return Obx(() {
      final bool isDialOpen = controller.isDialPadOpen.value;

      return PopScope(
        canPop: !isDialOpen,
        onPopInvokedWithResult: (didPop, result) {
          if (didPop) return;
          _handleBack();
        },
        child: Scaffold(
          backgroundColor: const Color(0xFFF6F7FB),
          appBar: AppBar(
            backgroundColor: const Color(0xFFF6F7FB),
            surfaceTintColor: Colors.transparent,
            elevation: 0,
            scrolledUnderElevation: 0,
            toolbarHeight: 54.h,
            automaticallyImplyLeading: false,
            title: Row(
              children: [
                AppBackButton(onTap: _handleBack),
                SizedBox(width: 12.w),
                Text(
                  context.l10n.call_tabContacts,
                  style: TextStyle(
                    fontSize: 18.sp,
                    fontFamily: FontFamily.interBold,
                    color: Colors.black87,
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
                    padding: EdgeInsets.symmetric(horizontal: 16.w),
                    child: Row(
                      children: [
                        Expanded(
                          child: OutlinedButton.icon(
                            onPressed: () => showDirectGroupCallPicker(context),
                            icon: Icon(Icons.group_add_rounded, size: 16.sp),
                            label: FittedBox(
                              fit: BoxFit.scaleDown,
                              child: Text(
                                context.l10n.call_newGroupCall,
                                maxLines: 1,
                                style: TextStyle(
                                  fontSize: 12.5.sp,
                                  fontFamily: FontFamily.interSemiBold,
                                ),
                              ),
                            ),
                            style: OutlinedButton.styleFrom(
                              foregroundColor: const Color(0xFF4818F0),
                              backgroundColor: Colors.white,
                              minimumSize: Size(0, 40.h),
                              tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                              side: BorderSide(
                                color: const Color(0xFF4818F0)
                                    .withValues(alpha: 0.25),
                              ),
                              padding: EdgeInsets.symmetric(
                                horizontal: 10.w,
                                vertical: 8.h,
                              ),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(12.r),
                              ),
                            ),
                          ),
                        ),
                        SizedBox(width: 8.w),
                        Expanded(
                          child: OutlinedButton.icon(
                            onPressed: () => showScheduleCallSheet(context),
                            icon: Icon(
                              Icons.event_available_rounded,
                              size: 16.sp,
                            ),
                            label: FittedBox(
                              fit: BoxFit.scaleDown,
                              child: Text(
                                context.l10n.call_scheduledCalls,
                                maxLines: 1,
                                style: TextStyle(
                                  fontSize: 12.5.sp,
                                  fontFamily: FontFamily.interSemiBold,
                                ),
                              ),
                            ),
                            style: OutlinedButton.styleFrom(
                              foregroundColor: const Color(0xFF4818F0),
                              backgroundColor: Colors.white,
                              minimumSize: Size(0, 40.h),
                              tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                              side: BorderSide(
                                color: const Color(0xFF4818F0)
                                    .withValues(alpha: 0.25),
                              ),
                              padding: EdgeInsets.symmetric(
                                horizontal: 10.w,
                                vertical: 8.h,
                              ),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(12.r),
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                  const Expanded(child: CallContactsTab()),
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
                      color: const Color(0xFF4818F0),
                      shape: BoxShape.circle,
                      boxShadow: [
                        BoxShadow(
                          color:
                              const Color(0xFF4818F0).withValues(alpha: 0.4),
                          blurRadius: 18,
                          offset: const Offset(0, 6),
                        ),
                      ],
                    ),
                    child: Icon(
                      Icons.apps_rounded,
                      size: 26.sp,
                      color: Colors.white,
                    ),
                  ),
                ),
          floatingActionButtonLocation:
              FloatingActionButtonLocation.centerFloat,
        ),
      );
    });
  }
}
