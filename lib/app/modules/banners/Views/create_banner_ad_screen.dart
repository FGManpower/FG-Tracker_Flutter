import 'dart:io';

import 'package:cached_network_image/cached_network_image.dart';
import 'package:fgtracker/app/Core/values/colors.dart';
import 'package:fgtracker/app/Data/Repositories/banner_Repo.dart';
import 'package:fgtracker/app/Model/paid_banner_models.dart';
import 'package:fgtracker/app/config/themes_data.dart';
import 'package:fgtracker/app/global_widget/app_back_button.dart';
import 'package:fgtracker/app/modules/banners/Views/banner_payment_success_screen.dart';
import 'package:fgtracker/app/modules/banners/Widgets/banner_step_indicator.dart';
import 'package:fgtracker/gen/fonts.gen.dart';
import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:fluttertoast/fluttertoast.dart';
import 'package:get/get.dart';
import 'package:image_cropper/image_cropper.dart';
import 'package:image_picker/image_picker.dart';
import 'package:intl/intl.dart';
import 'package:razorpay_flutter/razorpay_flutter.dart';

/// Step enum for the 4-step booking flow.
enum _BookStep { slot, banner }

class CreateBannerAdScreen extends StatefulWidget {
  final BannerPlanModel plan;
  final UserBannerAdModel? renewBanner;

  const CreateBannerAdScreen({
    super.key,
    required this.plan,
    this.renewBanner,
  });

  @override
  State<CreateBannerAdScreen> createState() => _CreateBannerAdScreenState();
}

class _CreateBannerAdScreenState extends State<CreateBannerAdScreen> {
  final _formKey = GlobalKey<FormState>();
  final _titleCtrl = TextEditingController();
  final _descCtrl = TextEditingController();
  final _urlCtrl = TextEditingController();
  final _ctaCtrl = TextEditingController();
  final _picker = ImagePicker();

  late Razorpay _razorpay;

  _BookStep _currentStep = _BookStep.slot;

  DateTime get _tomorrowDate {
    final now = DateTime.now();
    return DateTime(now.year, now.month, now.day).add(const Duration(days: 1));
  }

  late DateTime _startDate = _tomorrowDate;
  bool _loadingSlots = true;
  SlotAvailabilityResponse? _availability;
  int? _selectedSlot;
  File? _pickedImage;
  bool _isSubmitting = false;
  String _ctaType = 'website'; // 'none', 'website', 'whatsapp', 'phone'

  bool get _isRenew => widget.renewBanner != null;

  String? _buildNormalizedTargetUrl() {
    if (_ctaType == 'none') return null;
    final raw = _urlCtrl.text.trim();
    if (raw.isEmpty) return null;

    if (_ctaType == 'whatsapp') {
      if (raw.startsWith('http://') || raw.startsWith('https://')) {
        return raw;
      }
      final digits = raw.replaceAll(RegExp(r'[^0-9]'), '');
      return digits.isNotEmpty ? 'https://wa.me/$digits' : raw;
    }

    if (_ctaType == 'phone') {
      if (raw.startsWith('tel:')) return raw;
      final cleaned = raw.replaceAll(RegExp(r'\s+'), '');
      return 'tel:$cleaned';
    }

    if (!raw.startsWith('http://') && !raw.startsWith('https://')) {
      return 'https://$raw';
    }
    return raw;
  }

  @override
  void initState() {
    super.initState();
    _razorpay = Razorpay();
    _razorpay.on(Razorpay.EVENT_PAYMENT_SUCCESS, _onRazorpaySuccess);
    _razorpay.on(Razorpay.EVENT_PAYMENT_ERROR, _onRazorpayError);

    if (_isRenew) {
      _titleCtrl.text = widget.renewBanner!.title;
      _descCtrl.text = widget.renewBanner!.description ?? '';
      _urlCtrl.text = widget.renewBanner!.targetUrl ?? '';
      _ctaCtrl.text = widget.renewBanner!.ctaText ?? '';
    }
    _fetchSlots();
  }

  @override
  void dispose() {
    _razorpay.clear();
    _titleCtrl.dispose();
    _descCtrl.dispose();
    _urlCtrl.dispose();
    _ctaCtrl.dispose();
    super.dispose();
  }

  String get _formattedDate => DateFormat('yyyy-MM-dd').format(_startDate);
  String get _formattedDateDisplay => DateFormat('d MMM').format(_startDate);
  String get _endDateDisplay {
    final end = _startDate.add(Duration(days: widget.plan.durationDays - 1));
    return DateFormat('d MMM').format(end);
  }

  Future<void> _fetchSlots() async {
    setState(() {
      _loadingSlots = true;
      _selectedSlot = null;
    });
    try {
      final resp = await BannerRepo.getSlotAvailability(
        planId: widget.plan.id,
        startDate: _formattedDate,
      );
      if (mounted) {
        setState(() {
          _availability = resp;
          final firstFree = resp.slots.where((s) => s.available).toList();
          if (firstFree.isNotEmpty) _selectedSlot = firstFree.first.slotNumber;
          _loadingSlots = false;
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() => _loadingSlots = false);
        Fluttertoast.showToast(msg: 'Failed to check slots: $e');
      }
    }
  }

  Future<void> _pickDate() async {
    final minDate = _tomorrowDate;
    final maxDate = minDate.add(const Duration(days: 180));
    final initial = _startDate.isBefore(minDate) ? minDate : _startDate;
    final picked = await showDatePicker(
      context: context,
      initialDate: initial,
      firstDate: minDate,
      lastDate: maxDate,
    );
    if (picked != null) {
      setState(() => _startDate = picked);
      await _fetchSlots();
    }
  }

  Future<void> _pickAndCropImage() async {
    final xfile = await _picker.pickImage(
      source: ImageSource.gallery,
      imageQuality: 90,
      maxWidth: 1600,
    );
    if (xfile == null) return;

    final cropped = await ImageCropper().cropImage(
      sourcePath: xfile.path,
      aspectRatio: const CropAspectRatio(ratioX: 2, ratioY: 1),
      uiSettings: [
        AndroidUiSettings(
          toolbarTitle: 'Crop Banner (2:1)',
          toolbarColor: ToggleThemeData.darkPurple,
          toolbarWidgetColor: AppColors.white,
          lockAspectRatio: true,
        ),
        IOSUiSettings(
          title: 'Crop Banner (2:1)',
          aspectRatioLockEnabled: true,
        ),
      ],
    );

    if (cropped != null && mounted) {
      setState(() => _pickedImage = File(cropped.path));
    }
  }

  Future<void> _startCheckout() async {
    if (_selectedSlot == null) {
      Fluttertoast.showToast(msg: 'Please select an available slide slot');
      return;
    }
    if (!_isRenew && _pickedImage == null) {
      Fluttertoast.showToast(msg: 'Please upload a banner image');
      return;
    }
    if (!_isRenew && !_formKey.currentState!.validate()) return;

    setState(() => _isSubmitting = true);
    try {
      final int bannerId = _isRenew
          ? await BannerRepo.renewBanner(
              bannerId: widget.renewBanner!.id,
              planId: widget.plan.id,
              slotNumber: _selectedSlot!,
              startDate: _formattedDate,
            )
          : await BannerRepo.createDraft(
              planId: widget.plan.id,
              slotNumber: _selectedSlot!,
              startDate: _formattedDate,
              title: _titleCtrl.text,
              description: _descCtrl.text,
              targetUrl: _buildNormalizedTargetUrl(),
              ctaText: _ctaType == 'none' ? null : _ctaCtrl.text,
              imageFile: _pickedImage!,
            );

      final order = await BannerRepo.createOrder(bannerId);

      final Map<String, dynamic> options = {
        'key': order.keyId,
        'amount': order.amountMinorUnits,
        'currency': order.currency,
        'name': 'FG Tracker Banner Ads',
        'description': '${widget.plan.name} - Slide ${order.slotNumber}',
        'order_id': order.razorpayOrderId,
        'prefill': {
          if (order.customerName != null) 'name': order.customerName,
          if (order.customerEmail != null) 'email': order.customerEmail,
          if (order.customerContact != null) 'contact': order.customerContact,
        },
      };

      _razorpay.open(options);
    } catch (e) {
      if (mounted) {
        setState(() => _isSubmitting = false);
        Fluttertoast.showToast(msg: e.toString());
      }
    }
  }

  Future<void> _onRazorpaySuccess(PaymentSuccessResponse response) async {
    try {
      await BannerRepo.verifyPayment(
        razorpayOrderId: response.orderId ?? '',
        razorpayPaymentId: response.paymentId ?? '',
        razorpaySignature: response.signature ?? '',
      );
      if (mounted) {
        setState(() => _isSubmitting = false);
        Get.offAll(() => const BannerPaymentSuccessScreen());
      }
    } catch (e) {
      if (mounted) {
        setState(() => _isSubmitting = false);
        Fluttertoast.showToast(msg: 'Verification failed: $e');
      }
    }
  }

  void _onRazorpayError(PaymentFailureResponse response) {
    if (mounted) {
      setState(() => _isSubmitting = false);
      Fluttertoast.showToast(
        msg: response.message ?? 'Payment cancelled or failed',
      );
    }
  }

  // ─── Slot step: continue button ───────────────────────────────────────────
  void _continueFromSlot() {
    if (_selectedSlot == null) {
      Fluttertoast.showToast(msg: 'Please select an available slide slot');
      return;
    }
    if (_isRenew) {
      _showPaySheet();
    } else {
      setState(() => _currentStep = _BookStep.banner);
    }
  }

  // ─── Banner step: continue ────────────────────────────────────────────────
  void _continueFromBanner() {
    if (_pickedImage == null) {
      Fluttertoast.showToast(msg: 'Please upload a banner image');
      return;
    }
    if (!_formKey.currentState!.validate()) return;
    _showPaySheet();
  }

  // ─── Pay sheet ────────────────────────────────────────────────────────────
  void _showPaySheet() {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => _PayConfirmSheet(
        plan: widget.plan,
        selectedSlot: _selectedSlot!,
        startDate: _formattedDateDisplay,
        endDate: _endDateDisplay,
        pickedImage: _pickedImage,
        renewBanner: widget.renewBanner,
        isSubmitting: _isSubmitting,
        onPay: () {
          Navigator.pop(context);
          _startCheckout();
        },
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.primarySecondaryBackground,
      appBar: _buildAppBar(),
      body: SafeArea(
        top: false,
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 520),
            child: Form(
              key: _formKey,
              child: _currentStep == _BookStep.slot
                  ? _buildSlotStep()
                  : _buildBannerStep(),
            ),
          ),
        ),
      ),
    );
  }

  PreferredSizeWidget _buildAppBar() {
    final pricing = widget.plan.pricing;
    return AppBar(
      backgroundColor: ToggleThemeData.darkPurple,
      elevation: 4,
      centerTitle: false,
      scrolledUnderElevation: 4,
      surfaceTintColor: AppBarStyle.surfaceTintColor,
      toolbarHeight: 64.h.clamp(58.0, 72.0),
      automaticallyImplyLeading: false,
      leadingWidth: AppBarStyle.leadingWidth,
      leading: AppBarStyle.leading(
        onTap: () {
          if (_currentStep == _BookStep.banner) {
            setState(() => _currentStep = _BookStep.slot);
          } else {
            Get.back();
          }
        },
      ),
      title: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Text(
            _isRenew ? 'Renew & Select Slot' : 'Book Banner Slot',
            style: TextStyle(
              fontSize: 18.sp,
              fontFamily: FontFamily.interBold,
              fontWeight: FontWeight.w700,
              color: AppColors.white,
            ),
          ),
          SizedBox(height: 1.h),
          Text(
            '${widget.plan.name} · ${pricing.formatAmount(pricing.totalAmount)}',
            style: TextStyle(
              fontSize: 11.sp,
              fontFamily: FontFamily.interRegular,
              color: AppColors.white.withValues(alpha: 0.80),
            ),
          ),
        ],
      ),
    );
  }

  // ─── SLOT STEP ────────────────────────────────────────────────────────────
  Widget _buildSlotStep() {
    return Column(
      children: [
        Container(
          color: AppColors.primarySecondaryBackground,
          padding: EdgeInsets.only(top: 8.h, bottom: 4.h),
          child: BannerStepIndicator(currentStep: 2, isRenew: _isRenew),
        ),
        Expanded(
          child: SingleChildScrollView(
            physics: const BouncingScrollPhysics(),
            padding: EdgeInsets.fromLTRB(16.w, 0, 16.w, 16.h),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Home screen preview mockup
                _buildPreviewMockup(),
                SizedBox(height: 14.h),
                // Start date row
                _buildDateRow(),
                SizedBox(height: 14.h),
                // Choose a slide
                Text(
                  'Choose a slide',
                  style: TextStyle(
                    fontSize: 14.sp,
                    fontFamily: FontFamily.interBold,
                    fontWeight: FontWeight.w700,
                    color: AppColors.authTextNavy,
                  ),
                ),
                SizedBox(height: 8.h),
                if (_loadingSlots)
                  Padding(
                    padding: EdgeInsets.symmetric(vertical: 20.h),
                    child: const Center(
                      child: CircularProgressIndicator(
                        color: AppColors.primaryDarkblue,
                      ),
                    ),
                  )
                else if (_availability != null)
                  _buildSlotGrid(),
              ],
            ),
          ),
        ),
        // Continue button
        _buildBottomButton(
          label: _isRenew ? 'Confirm & Pay →' : 'Continue to banner →',
          onTap: _continueFromSlot,
          isLoading: false,
        ),
      ],
    );
  }

  Widget _buildPreviewMockup() {
    return Container(
      width: double.infinity,
      padding: EdgeInsets.all(12.w),
      decoration: BoxDecoration(
        color: AppColors.primaryBackground,
        borderRadius: BorderRadius.circular(16.r),
        border: Border.all(color: AppColors.textbordercolor),
        boxShadow: [
          BoxShadow(
            color: AppColors.authTextNavy.withValues(alpha: 0.05),
            blurRadius: 8,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Preview on home screen',
            style: TextStyle(
              fontSize: 11.sp,
              fontFamily: FontFamily.interRegular,
              color: AppColors.primarySecondaryElementText,
            ),
          ),
          SizedBox(height: 8.h),
          Container(
            width: double.infinity,
            height: 80.h,
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(10.r),
              border: Border.all(
                color: AppColors.primaryDarkblue.withValues(alpha: 0.5),
                width: 1.5,
                strokeAlign: BorderSide.strokeAlignInside,
              ),
            ),
            child: ClipRRect(
              borderRadius: BorderRadius.circular(9.r),
              child: Container(
                color: ToggleThemeData.chatBackground,
                alignment: Alignment.center,
                child: Text(
                  _selectedSlot != null
                      ? 'Your banner · Slide $_selectedSlot'
                      : 'Select a slide below',
                  style: TextStyle(
                    fontSize: 13.sp,
                    fontFamily: FontFamily.interSemiBold,
                    color: AppColors.primaryDarkblue,
                  ),
                ),
              ),
            ),
          ),
          SizedBox(height: 8.h),
          // Dots
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: List.generate(7, (i) {
              final isActive = _selectedSlot == i + 1;
              return AnimatedContainer(
                duration: const Duration(milliseconds: 200),
                margin: EdgeInsets.symmetric(horizontal: 3.w),
                width: isActive ? 16.w : 6.w,
                height: 6.h,
                decoration: BoxDecoration(
                  color: isActive
                      ? AppColors.primaryDarkblue
                      : AppColors.textbordercolor,
                  borderRadius: BorderRadius.circular(3.r),
                ),
              );
            }),
          ),
        ],
      ),
    );
  }

  Widget _buildDateRow() {
    return GestureDetector(
      onTap: _pickDate,
      child: Container(
        padding: EdgeInsets.symmetric(horizontal: 14.w, vertical: 12.h),
        decoration: BoxDecoration(
          color: AppColors.primaryBackground,
          borderRadius: BorderRadius.circular(14.r),
          border: Border.all(color: AppColors.textbordercolor),
          boxShadow: [
            BoxShadow(
              color: AppColors.authTextNavy.withValues(alpha: 0.04),
              blurRadius: 6,
            ),
          ],
        ),
        child: Row(
          children: [
            Text(
              'Start date',
              style: TextStyle(
                fontSize: 14.sp,
                fontFamily: FontFamily.interSemiBold,
                fontWeight: FontWeight.w600,
                color: AppColors.authTextNavy,
              ),
            ),
            const Spacer(),
            Icon(
              Icons.calendar_today_rounded,
              size: 15.sp,
              color: AppColors.primaryDarkblue,
            ),
            SizedBox(width: 6.w),
            Text(
              '$_formattedDateDisplay → $_endDateDisplay',
              style: TextStyle(
                fontSize: 13.sp,
                fontFamily: FontFamily.interSemiBold,
                fontWeight: FontWeight.w600,
                color: AppColors.primaryDarkblue,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildSlotGrid() {
    final slots = _availability!.slots;
    return GridView.builder(
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: 2,
        crossAxisSpacing: 10.w,
        mainAxisSpacing: 10.h,
        childAspectRatio: 2.5,
      ),
      itemCount: slots.length,
      itemBuilder: (_, i) => _buildSlotTile(slots[i]),
    );
  }

  Widget _buildSlotTile(SlotAvailabilityItem slot) {
    final selected = _selectedSlot == slot.slotNumber;
    final available = slot.available;

    Color bg;
    Color border;
    Color titleColor;
    Color subColor;

    if (selected) {
      bg = AppColors.primaryDarkblue;
      border = AppColors.primaryDarkblue;
      titleColor = AppColors.white;
      subColor = AppColors.white.withValues(alpha: 0.85);
    } else if (available) {
      bg = AppColors.primaryBackground;
      border = AppColors.textbordercolor;
      titleColor = AppColors.authTextNavy;
      subColor = AppColors.primaryElementStatus;
    } else {
      bg = ToggleThemeData.GreyShade;
      border = AppColors.textbordercolor;
      titleColor = AppColors.primaryThreeElementText;
      subColor = AppColors.primaryElementBg;
    }

    return GestureDetector(
      onTap: available
          ? () => setState(() => _selectedSlot = slot.slotNumber)
          : null,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 160),
        padding: EdgeInsets.symmetric(horizontal: 12.w, vertical: 8.h),
        decoration: BoxDecoration(
          color: bg,
          borderRadius: BorderRadius.circular(12.r),
          border: Border.all(color: border, width: selected ? 1.5 : 1),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Row(
              children: [
                Text(
                  'Slide ${slot.slotNumber}',
                  style: TextStyle(
                    fontSize: 13.sp,
                    fontFamily: FontFamily.interBold,
                    fontWeight: FontWeight.w700,
                    color: titleColor,
                  ),
                ),
                if (selected) ...[
                  SizedBox(width: 4.w),
                  Icon(Icons.check_circle_rounded,
                      size: 13.sp, color: AppColors.white),
                ],
              ],
            ),
            SizedBox(height: 2.h),
            Text(
              available
                  ? 'available'
                  : (!slot.planAllowed
                      ? 'not in plan'
                      : 'free ${slot.nextAvailableDate}'),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontSize: 10.5.sp,
                fontFamily: FontFamily.interMedium,
                color: subColor,
              ),
            ),
          ],
        ),
      ),
    );
  }

  // ─── BANNER STEP ──────────────────────────────────────────────────────────
  Widget _buildBannerStep() {
    return Column(
      children: [
        Container(
          color: AppColors.primarySecondaryBackground,
          padding: EdgeInsets.only(top: 8.h, bottom: 4.h),
          child: BannerStepIndicator(currentStep: 3, isRenew: _isRenew),
        ),
        Expanded(
          child: SingleChildScrollView(
            physics: const BouncingScrollPhysics(),
            padding: EdgeInsets.fromLTRB(16.w, 0, 16.w, 16.h),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Upload banner
                _buildUploadBox(),
                SizedBox(height: 12.h),
                TextFormField(
                  controller: _titleCtrl,
                  decoration: _inputDecoration(
                    label: 'Banner Title *',
                    icon: Icons.title_rounded,
                  ),
                  validator: (v) => (v == null || v.trim().isEmpty)
                      ? 'Title is required'
                      : null,
                ),
                SizedBox(height: 10.h),
                TextFormField(
                  controller: _descCtrl,
                  decoration: _inputDecoration(
                    label: 'Description (Optional)',
                    icon: Icons.notes_rounded,
                  ),
                ),
                SizedBox(height: 10.h),
                DropdownButtonFormField<String>(
                  value: _ctaType,
                  decoration: _inputDecoration(
                    label: 'CTA Action Type',
                    icon: Icons.touch_app_rounded,
                  ),
                  items: const [
                    DropdownMenuItem(value: 'website', child: Text('Open Website Link')),
                    DropdownMenuItem(value: 'whatsapp', child: Text('Open WhatsApp via Link')),
                    DropdownMenuItem(value: 'phone', child: Text('Call Phone Number')),
                    DropdownMenuItem(value: 'none', child: Text('No CTA (Display Only)')),
                  ],
                  onChanged: (val) {
                    if (val == null) return;
                    setState(() {
                      _ctaType = val;
                      if (_ctaCtrl.text.trim().isEmpty) {
                        if (val == 'website') _ctaCtrl.text = 'Open Website';
                        if (val == 'whatsapp') _ctaCtrl.text = 'Chat on WhatsApp';
                        if (val == 'phone') _ctaCtrl.text = 'Call Now';
                      }
                    });
                  },
                ),
                if (_ctaType != 'none') ...[
                  SizedBox(height: 10.h),
                  TextFormField(
                    controller: _urlCtrl,
                    decoration: _inputDecoration(
                      label: _ctaType == 'whatsapp'
                          ? 'WhatsApp Number or https://wa.me/... Link *'
                          : (_ctaType == 'phone'
                              ? 'Phone Number *'
                              : 'Website URL (https://...) *'),
                      icon: _ctaType == 'whatsapp'
                          ? Icons.chat_rounded
                          : (_ctaType == 'phone'
                              ? Icons.phone_rounded
                              : Icons.link_rounded),
                    ),
                    validator: (v) {
                      if (_ctaType != 'none' && (v == null || v.trim().isEmpty)) {
                        return 'Please enter the CTA destination';
                      }
                      return null;
                    },
                  ),
                  SizedBox(height: 10.h),
                  TextFormField(
                    controller: _ctaCtrl,
                    decoration: _inputDecoration(
                      label: 'CTA Button Label (e.g. Open Website, Chat on WhatsApp)',
                      icon: Icons.smart_button_rounded,
                    ),
                  ),
                ],
              ],
            ),
          ),
        ),
        _buildBottomButton(
          label: 'Continue to pay →',
          onTap: _continueFromBanner,
          isLoading: false,
        ),
      ],
    );
  }

  Widget _buildUploadBox() {
    return GestureDetector(
      onTap: _pickAndCropImage,
      child: Container(
        width: double.infinity,
        height: 110.h,
        decoration: BoxDecoration(
          color: ToggleThemeData.chatBackground,
          borderRadius: BorderRadius.circular(14.r),
          border: Border.all(
            color: AppColors.primaryDarkblue.withValues(alpha: 0.35),
            width: 1.2,
          ),
        ),
        clipBehavior: Clip.antiAlias,
        child: _pickedImage != null
            ? Stack(
                fit: StackFit.expand,
                children: [
                  Image.file(_pickedImage!, fit: BoxFit.cover),
                  Positioned(
                    right: 10.w,
                    bottom: 10.h,
                    child: Container(
                      padding:
                          EdgeInsets.symmetric(horizontal: 10.w, vertical: 6.h),
                      decoration: BoxDecoration(
                        color: AppColors.authTextNavy.withValues(alpha: 0.78),
                        borderRadius: BorderRadius.circular(20.r),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(Icons.edit_rounded,
                              size: 13.sp, color: AppColors.white),
                          SizedBox(width: 4.w),
                          Text(
                            'Change',
                            style: TextStyle(
                              fontSize: 11.5.sp,
                              fontFamily: FontFamily.interSemiBold,
                              color: AppColors.white,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              )
            : Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Container(
                    padding: EdgeInsets.all(10.w),
                    decoration: const BoxDecoration(
                      color: AppColors.authIconBgCircle,
                      shape: BoxShape.circle,
                    ),
                    child: Icon(
                      Icons.add_photo_alternate_outlined,
                      size: 28.sp,
                      color: AppColors.primaryDarkblue,
                    ),
                  ),
                  SizedBox(height: 8.h),
                  Text(
                    'Tap to Upload & Crop Banner (2:1)',
                    style: TextStyle(
                      fontSize: 13.sp,
                      fontFamily: FontFamily.interSemiBold,
                      fontWeight: FontWeight.w600,
                      color: AppColors.authTextNavy,
                    ),
                  ),
                  SizedBox(height: 2.h),
                  Text(
                    'Recommended 2:1 landscape image',
                    style: TextStyle(
                      fontSize: 11.sp,
                      fontFamily: FontFamily.interRegular,
                      color: AppColors.primarySecondaryElementText,
                    ),
                  ),
                ],
              ),
      ),
    );
  }

  // ─── Shared bottom button ─────────────────────────────────────────────────
  Widget _buildBottomButton({
    required String label,
    required VoidCallback onTap,
    required bool isLoading,
  }) {
    return Container(
      decoration: BoxDecoration(
        color: AppColors.primaryBackground,
        boxShadow: [
          BoxShadow(
            color: AppColors.authTextNavy.withValues(alpha: 0.08),
            blurRadius: 12,
            offset: const Offset(0, -3),
          ),
        ],
      ),
      child: SafeArea(
        top: false,
        child: Padding(
          padding: EdgeInsets.symmetric(horizontal: 16.w, vertical: 12.h),
          child: SizedBox(
            width: double.infinity,
            height: 48.h,
            child: ElevatedButton(
              style: ElevatedButton.styleFrom(
                backgroundColor: AppColors.primaryDarkblue,
                foregroundColor: AppColors.white,
                disabledBackgroundColor:
                    AppColors.primaryDarkblue.withValues(alpha: 0.6),
                elevation: 0,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(14.r),
                ),
              ),
              onPressed: isLoading ? null : onTap,
              child: isLoading
                  ? SizedBox(
                      width: 22.w,
                      height: 22.w,
                      child: const CircularProgressIndicator(
                        strokeWidth: 2.4,
                        color: AppColors.white,
                      ),
                    )
                  : Text(
                      label,
                      style: TextStyle(
                        fontSize: 15.sp,
                        fontFamily: FontFamily.interBold,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
            ),
          ),
        ),
      ),
    );
  }

  InputDecoration _inputDecoration({
    required String label,
    required IconData icon,
  }) {
    return InputDecoration(
      labelText: label,
      labelStyle: TextStyle(
        fontSize: 13.sp,
        fontFamily: FontFamily.interRegular,
        color: AppColors.primarySecondaryElementText,
      ),
      prefixIcon: Icon(icon, size: 19.sp, color: AppColors.primaryDarkblue),
      filled: true,
      fillColor: AppColors.primarySecondaryBackground,
      contentPadding: EdgeInsets.symmetric(horizontal: 14.w, vertical: 11.h),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12.r),
        borderSide: const BorderSide(color: AppColors.textbordercolor),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12.r),
        borderSide: const BorderSide(color: AppColors.textbordercolor),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12.r),
        borderSide:
            const BorderSide(color: AppColors.primaryDarkblue, width: 1.5),
      ),
      errorBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12.r),
        borderSide: const BorderSide(color: AppColors.darkRed),
      ),
      focusedErrorBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12.r),
        borderSide: const BorderSide(color: AppColors.darkRed, width: 1.5),
      ),
    );
  }
}

// ─── Pay Confirm Bottom Sheet ─────────────────────────────────────────────
class _PayConfirmSheet extends StatelessWidget {
  final BannerPlanModel plan;
  final int selectedSlot;
  final String startDate;
  final String endDate;
  final File? pickedImage;
  final UserBannerAdModel? renewBanner;
  final bool isSubmitting;
  final VoidCallback onPay;

  const _PayConfirmSheet({
    required this.plan,
    required this.selectedSlot,
    required this.startDate,
    required this.endDate,
    this.pickedImage,
    this.renewBanner,
    required this.isSubmitting,
    required this.onPay,
  });

  @override
  Widget build(BuildContext context) {
    final p = plan.pricing;

    return Container(
      decoration: BoxDecoration(
        color: AppColors.primaryBackground,
        borderRadius: BorderRadius.vertical(top: Radius.circular(24.r)),
      ),
      child: SafeArea(
        top: false,
        child: Padding(
          padding: EdgeInsets.fromLTRB(20.w, 0, 20.w, 20.h),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Handle
              Center(
                child: Container(
                  margin: EdgeInsets.only(top: 12.h, bottom: 16.h),
                  width: 36.w,
                  height: 4.h,
                  decoration: BoxDecoration(
                    color: AppColors.textbordercolor,
                    borderRadius: BorderRadius.circular(2.r),
                  ),
                ),
              ),
              // Header
              Row(
                children: [
                  Text(
                    'Confirm and pay',
                    style: TextStyle(
                      fontSize: 17.sp,
                      fontFamily: FontFamily.interBold,
                      fontWeight: FontWeight.w700,
                      color: AppColors.authTextNavy,
                    ),
                  ),
                  const Spacer(),
                  GestureDetector(
                    onTap: () => Navigator.pop(context),
                    child: Icon(
                      Icons.close_rounded,
                      size: 22.sp,
                      color: AppColors.primarySecondaryElementText,
                    ),
                  ),
                ],
              ),
              SizedBox(height: 14.h),

              // Banner preview
              if (pickedImage != null)
                ClipRRect(
                  borderRadius: BorderRadius.circular(12.r),
                  child: Image.file(
                    pickedImage!,
                    width: double.infinity,
                    height: 90.h,
                    fit: BoxFit.cover,
                  ),
                )
              else if (renewBanner != null &&
                  renewBanner!.resolvedImageUrl.isNotEmpty)
                ClipRRect(
                  borderRadius: BorderRadius.circular(12.r),
                  child: CachedNetworkImage(
                    imageUrl: renewBanner!.resolvedImageUrl,
                    width: double.infinity,
                    height: 90.h,
                    fit: BoxFit.cover,
                  ),
                )
              else
                Container(
                  width: double.infinity,
                  height: 90.h,
                  decoration: BoxDecoration(
                    color: AppColors.authIconBgCircle,
                    borderRadius: BorderRadius.circular(12.r),
                  ),
                  child: Icon(
                    Icons.campaign_rounded,
                    size: 36.sp,
                    color: AppColors.primaryDarkblue,
                  ),
                ),

              SizedBox(height: 14.h),
              Divider(height: 1, color: ToggleThemeData.GreyShade),
              SizedBox(height: 10.h),

              // Plan summary rows
              _summaryRow('Plan', plan.name),
              SizedBox(height: 6.h),
              _summaryRow('Home slide', 'Slide $selectedSlot'),
              SizedBox(height: 6.h),
              _summaryRow('Runs', '$startDate – $endDate 2026'),

              SizedBox(height: 10.h),
              Divider(height: 1, color: ToggleThemeData.GreyShade),
              SizedBox(height: 10.h),

              // Payment rows
              _summaryRow('Plan subtotal', p.formatAmount(p.baseAmount)),
              SizedBox(height: 6.h),
              _summaryRow(
                'GST (${p.gstPercent.toStringAsFixed(0)}%)',
                p.formatAmount(p.gstAmount),
              ),
              SizedBox(height: 10.h),

              // Total highlighted row
              Container(
                padding: EdgeInsets.symmetric(horizontal: 12.w, vertical: 10.h),
                decoration: BoxDecoration(
                  color: AppColors.authIconBgCircle,
                  borderRadius: BorderRadius.circular(10.r),
                ),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      'Total payable',
                      style: TextStyle(
                        fontSize: 14.sp,
                        fontFamily: FontFamily.interBold,
                        fontWeight: FontWeight.w700,
                        color: AppColors.authTextNavy,
                      ),
                    ),
                    Text(
                      p.formatAmount(p.totalAmount),
                      style: TextStyle(
                        fontSize: 17.sp,
                        fontFamily: FontFamily.interBold,
                        fontWeight: FontWeight.w800,
                        color: AppColors.primaryDarkblue,
                      ),
                    ),
                  ],
                ),
              ),
              SizedBox(height: 14.h),

              // Pay button
              SizedBox(
                width: double.infinity,
                height: 48.h,
                child: ElevatedButton(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppColors.primaryDarkblue,
                    foregroundColor: AppColors.white,
                    elevation: 0,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(14.r),
                    ),
                  ),
                  onPressed: isSubmitting ? null : onPay,
                  child: isSubmitting
                      ? SizedBox(
                          width: 22.w,
                          height: 22.w,
                          child: const CircularProgressIndicator(
                            strokeWidth: 2.4,
                            color: AppColors.white,
                          ),
                        )
                      : Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Icon(Icons.lock_outline_rounded, size: 17.sp),
                            SizedBox(width: 8.w),
                            Text(
                              'Pay ${p.formatAmount(p.totalAmount)} and submit',
                              style: TextStyle(
                                fontSize: 15.sp,
                                fontFamily: FontFamily.interBold,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ],
                        ),
                ),
              ),
              SizedBox(height: 6.h),
              Center(
                child: Text(
                  'Secure payment · Track it in My Ads',
                  style: TextStyle(
                    fontSize: 11.sp,
                    fontFamily: FontFamily.interRegular,
                    color: AppColors.primarySecondaryElementText,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _summaryRow(String label, String value) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(
          label,
          style: TextStyle(
            fontSize: 13.sp,
            fontFamily: FontFamily.interRegular,
            color: AppColors.primarySecondaryElementText,
          ),
        ),
        Text(
          value,
          style: TextStyle(
            fontSize: 13.sp,
            fontFamily: FontFamily.interSemiBold,
            fontWeight: FontWeight.w600,
            color: AppColors.authTextNavy,
          ),
        ),
      ],
    );
  }
}
