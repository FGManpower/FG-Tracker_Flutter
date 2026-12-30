import 'package:fgtracker/app/Core/values/Utils.dart';
import 'package:fgtracker/app/global_widget/auto_fit_text.dart';
import 'package:fgtracker/app/modules/Group/controller/QrController.dart';
import 'package:fgtracker/gen/fonts.gen.dart';
import 'package:fgtracker/l10n/l10n.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:get/get.dart';
import 'package:pretty_qr_code/pretty_qr_code.dart';
import 'package:screenshot/screenshot.dart';
import '../../../../gen/assets.gen.dart';

class QrCodeBottomSheet extends StatefulWidget {
  final String groupName;
  final String groupCode;

  const QrCodeBottomSheet({
    super.key,
    required this.groupName,
    required this.groupCode,
  });

  static void show(
    BuildContext context, {
    required String groupName,
    required String groupCode,
  }) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (context) => QrCodeBottomSheet(
        groupName: groupName,
        groupCode: groupCode,
      ),
    );
  }

  @override
  State<QrCodeBottomSheet> createState() => _QrCodeBottomSheetState();
}

class _QrCodeBottomSheetState extends State<QrCodeBottomSheet>
    with SingleTickerProviderStateMixin, WidgetsBindingObserver {
  final controller = Get.put(QrController());
  late AnimationController _animationController;
  late Animation<double> _scaleAnimation;
  bool _waitingForDownloadPermission = false;

  final Color primaryPurple = const Color(0xFF4A3BD1);
  final Color bgColor = const Color(0xFFF7F7FA);

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    controller.initializeNotifications();
    controller.groupCode.value = widget.groupCode;
    _animationController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 600),
    );
    _scaleAnimation = CurvedAnimation(
        parent: _animationController, curve: Curves.easeOutBack);

    _animationController.forward();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _animationController.dispose();
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state != AppLifecycleState.resumed) return;
    if (!_waitingForDownloadPermission) return;
    _waitingForDownloadPermission = false;
    _recheckAndContinueDownload();
  }

  Future<void> _recheckAndContinueDownload() async {
    final granted = await controller.hasDownloadPermission();
    if (!mounted || !granted) return;
    await controller.downloadQrCode(context);
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      decoration: BoxDecoration(
        color: bgColor,
        borderRadius: BorderRadius.only(
          topLeft: Radius.circular(25.r),
          topRight: Radius.circular(25.r),
        ),
      ),
      child: SafeArea(
        child: Padding(
          padding: EdgeInsets.symmetric(horizontal: 20.w, vertical: 15.h),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 40.w,
                height: 4.h,
                decoration: BoxDecoration(
                  color: Colors.grey.withValues(alpha: 0.4),
                  borderRadius: BorderRadius.circular(10.r),
                ),
              ),
              SizedBox(height: 15.h),
              Stack(
                alignment: Alignment.center,
                children: [
                  Align(
                    alignment: Alignment.center,
                    child: Text(
                      widget.groupName,
                      style: TextStyle(
                        fontSize: 18.sp,
                        fontFamily: FontFamily.interSemiBold,
                        color: Colors.black,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                  Align(
                    alignment: Alignment.centerRight,
                    child: InkWell(
                      onTap: () => Get.back(),
                      child: Container(
                        padding: EdgeInsets.all(8.r),
                        decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(10.r),
                          border: Border.all(
                              color: Colors.grey.withValues(alpha: 0.2), width: 1),
                        ),
                        child: Icon(Icons.close,
                            size: 18.sp, color: primaryPurple),
                      ),
                    ),
                  )
                ],
              ),
              SizedBox(height: 5.h),
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Text(
                    appL10n.group_teamCodeLabel,
                    style: TextStyle(
                      fontSize: 14.sp,
                      color: Colors.grey.shade600,
                      fontFamily: FontFamily.interRegular,
                    ),
                  ),
                  Text(
                    controller.groupCode.toString(),
                    style: TextStyle(
                      fontSize: 14.sp,
                      color: primaryPurple,
                      fontFamily: FontFamily.interSemiBold,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  SizedBox(width: 5.w),
                  GestureDetector(
                    onTap: () {
                      Clipboard.setData(
                          ClipboardData(text: controller.groupCode.toString()));
                      Utils().fluttertoast(appL10n.group_codeCopied);
                    },
                    child: Icon(Icons.copy, size: 16.sp, color: primaryPurple),
                  ),
                ],
              ),
              SizedBox(height: 25.h),
              controller.groupCode.isNotEmpty
                  ? ScaleTransition(
                      scale: _scaleAnimation,
                      child: Container(
                        decoration: BoxDecoration(
                          borderRadius: BorderRadius.circular(20.r),
                          boxShadow: [
                            BoxShadow(
                              color: primaryPurple.withValues(alpha: 0.05),
                              blurRadius: 20,
                              spreadRadius: 5,
                              offset: const Offset(0, 5),
                            ),
                          ],
                        ),
                        child: ClipRRect(
                          borderRadius: BorderRadius.circular(20.r),
                          child: Screenshot(
                            controller: controller.screenshotController,
                            child: Container(
                              width: double.infinity,
                              color: Colors.white,
                              padding: EdgeInsets.symmetric(
                                  vertical: 28.h, horizontal: 24.w),
                              child: Column(
                                children: [
                                  SizedBox(
                                    width: 200.w,
                                    height: 200.w,
                                    child: PrettyQrView.data(
                                      data: controller.groupCode.toString(),
                                      errorCorrectLevel: QrErrorCorrectLevel.H,
                                      decoration: PrettyQrDecoration(
                                        shape: PrettyQrRoundedSymbol(
                                          color: Colors.black,
                                          borderRadius:
                                              BorderRadius.circular(5.r),
                                        ),
                                        image: PrettyQrDecorationImage(
                                          image: AssetImage(
                                              Assets.icons.appIcon.path),
                                          padding: const EdgeInsets.all(5),
                                        ),
                                      ),
                                    ),
                                  ),
                                  SizedBox(height: 24.h),
                                  Text(
                                    appL10n.group_scanToJoin,
                                    style: TextStyle(
                                      fontSize: 13.sp,
                                      color: Colors.grey.shade600,
                                      fontFamily: FontFamily.interMedium,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ),
                      ),
                    )
                  : Padding(
                      padding: EdgeInsets.symmetric(vertical: 50.h),
                      child: Text(
                        appL10n.group_noGroupCode,
                        style: TextStyle(
                          fontSize: 16.sp,
                          fontWeight: FontWeight.w500,
                          color: Colors.grey.shade600,
                        ),
                      ),
                    ),
              SizedBox(height: 30.h),
              Obx(() {
                final busy =
                    controller.isSharing.value || controller.isDownloading.value;
                return Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Builder(
                      builder: (btnCtx) => _buildActionButton(
                        icon: Icons.share_outlined,
                        title: appL10n.group_shareQr,
                        loading: controller.isSharing.value,
                        disabled: busy,
                        onTap: () => controller.shareQrCode(
                            btnCtx, controller.groupCode.toString()),
                      ),
                    ),
                    SizedBox(width: 10.w),
                    _buildActionButton(
                      icon: Icons.download_outlined,
                      title: appL10n.group_download,
                      loading: controller.isDownloading.value,
                      disabled: busy,
                      onTap: () => controller.downloadQrCode(
                        context,
                        onOpenedSettings: () =>
                            _waitingForDownloadPermission = true,
                      ),
                    ),
                  ],
                );
              }),
              SizedBox(height: 10.h),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildActionButton({
    required IconData icon,
    required String title,
    required VoidCallback onTap,
    bool loading = false,
    bool disabled = false,
  }) {
    return Expanded(
      child: InkWell(
        onTap: disabled ? null : onTap,
        borderRadius: BorderRadius.circular(10.r),
        child: Opacity(
          opacity: disabled && !loading ? 0.55 : 1.0,
          child: Container(
            padding: EdgeInsets.symmetric(vertical: 12.h),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(10.r),
              border: Border.all(
                  color: Colors.grey.withValues(alpha: 0.15), width: 1),
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                if (loading)
                  SizedBox(
                    width: 16.sp,
                    height: 16.sp,
                    child: CircularProgressIndicator(
                      strokeWidth: 2,
                      color: primaryPurple,
                    ),
                  )
                else
                  Icon(icon, size: 16.sp, color: primaryPurple),
                SizedBox(width: 5.w),
              Flexible(
                child: AutoFitText(
                  title,
                  style: TextStyle(
                    fontSize: 12.sp,
                    color: primaryPurple,
                    fontFamily: FontFamily.interSemiBold,
                    fontWeight: FontWeight.w600,
                  ),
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
