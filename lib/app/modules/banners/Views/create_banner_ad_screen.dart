import 'dart:io';
import 'dart:ui' as ui;

import 'package:cached_network_image/cached_network_image.dart';
import 'package:country_code_picker/country_code_picker.dart';
import 'package:fgtracker/app/Core/values/colors.dart';
import 'package:fgtracker/app/Data/Repositories/banner_Repo.dart';
import 'package:fgtracker/app/Data/Services/Payment/apple_iap_service.dart';
import 'package:fgtracker/app/Data/Services/Payment/platform_razorpay_gateway.dart';
import 'package:fgtracker/app/Data/Services/Payment/razorpay_gateway_mobile.dart'
    if (dart.library.html) 'package:fgtracker/app/Data/Services/Payment/razorpay_gateway_stub.dart';
import 'package:fgtracker/app/Model/paid_banner_models.dart';
import 'package:fgtracker/app/config/themes_data.dart';
import 'package:fgtracker/app/global_widget/app_back_button.dart';
import 'package:fgtracker/app/global_widget/payment_processing_overlay.dart';
import 'package:fgtracker/app/modules/Walkie-talkie/Views/walkie_talkie_payment_failed_screen.dart';
import 'package:fgtracker/app/modules/Walkie-talkie/Views/walkie_talkie_payment_pending_screen.dart';
import 'package:fgtracker/app/modules/Walkie-talkie/Views/walkie_talkie_purchase_success_screen.dart';
import 'package:fgtracker/app/modules/banners/Views/banner_map_location_picker_screen.dart';
import 'package:fgtracker/app/modules/banners/Widgets/banner_status_dialog.dart';
import 'package:fgtracker/app/modules/banners/Widgets/banner_step_indicator.dart';
import 'package:fgtracker/l10n/l10n.dart';
import 'package:fgtracker/gen/assets.gen.dart';
import 'package:fgtracker/gen/fonts.gen.dart';
import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:get/get.dart';
import 'package:image_cropper/image_cropper.dart';
import 'package:image_picker/image_picker.dart';
import 'package:intl/intl.dart';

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
  final _phoneCtrl = TextEditingController();
  final _waMessageCtrl = TextEditingController();
  final _ctaCtrl = TextEditingController();
  final _stateCtrl = TextEditingController();
  final _cityCtrl = TextEditingController();
  final _localityCtrl = TextEditingController();
  final _pincodeCtrl = TextEditingController();
  final _couponCtrl = TextEditingController();
  final _picker = ImagePicker();
  late String _targetScope = widget.plan.targetScope;
  final List<BannerTargetLocation> _selectedLocations = [];
  List<BannerCouponItem> _eligibleCoupons = [];
  bool _loadingCoupons = false;
  bool _applyingCoupon = false;
  BannerCouponApplyResult? _appliedCoupon;

  late final PlatformRazorpayGateway _razorpay;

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
  bool _showBannerValidation = false;
  int? _pendingBannerId;
  BannerOrderResponse? _pendingOrder;
  String _ctaType = 'website'; // 'none', 'website', 'whatsapp', 'phone'
  String _selectedDialCode = '+91';
  String _selectedCountryIso = 'IN';

  static const Set<String> _defaultCtaLabels = {
    'Visit website',
    'Open Website',
    'Chat on WhatsApp',
    'Call now',
    'Call Now',
  };

  bool get _isRenew => widget.renewBanner != null;

  String? _buildNormalizedTargetUrl() {
    if (_ctaType == 'none') return null;

    if (_ctaType == 'whatsapp') {
      final phoneDigits =
          _phoneCtrl.text.trim().replaceAll(RegExp(r'[^0-9]'), '');
      if (phoneDigits.isEmpty) return null;
      final dialDigits = _selectedDialCode.replaceAll(RegExp(r'[^0-9]'), '');
      final base = 'https://wa.me/$dialDigits$phoneDigits';
      final msg = _waMessageCtrl.text.trim();
      if (msg.isNotEmpty) {
        return '$base?text=${Uri.encodeComponent(msg)}';
      }
      return base;
    }

    if (_ctaType == 'phone') {
      final phoneDigits =
          _phoneCtrl.text.trim().replaceAll(RegExp(r'[^0-9]'), '');
      if (phoneDigits.isEmpty) return null;
      final dial = _selectedDialCode.startsWith('+')
          ? _selectedDialCode
          : '+$_selectedDialCode';
      return 'tel:$dial$phoneDigits';
    }

    final raw = _urlCtrl.text.trim();
    if (raw.isEmpty) return null;
    if (!raw.startsWith('http://') && !raw.startsWith('https://')) {
      return 'https://$raw';
    }
    return raw;
  }

  @override
  void initState() {
    super.initState();
    _razorpay = createPlatformRazorpayGateway();
    _razorpay.init(
      onSuccess: _onRazorpaySuccess,
      onError: _onRazorpayError,
      onExternalWallet: () {
        if (mounted) setState(() => _isSubmitting = false);
      },
    );

    if (_isRenew) {
      final renew = widget.renewBanner!;
      _titleCtrl.text = renew.title;
      _descCtrl.text = renew.description ?? '';
      final url = (renew.targetUrl ?? '').trim();
      _urlCtrl.text = url;
      if (url.isEmpty) {
        _ctaType = 'none';
      } else if (url.toLowerCase().contains('wa.me/')) {
        _ctaType = 'whatsapp';
      } else if (url.toLowerCase().startsWith('tel:')) {
        _ctaType = 'phone';
      } else {
        _ctaType = 'website';
      }
      _ctaCtrl.text = renew.ctaText ?? '';
      if (_targetScope != 'all' && renew.targetLocations.isNotEmpty) {
        _selectedLocations.addAll(
          renew.targetLocations.take(widget.plan.maxLocations),
        );
        final first = _selectedLocations.first;
        _stateCtrl.text = first.state;
        _cityCtrl.text = first.city;
        _localityCtrl.text = first.locality;
        _pincodeCtrl.text = first.pincode;
      }
    } else {
      _ctaCtrl.text = 'Visit website';
    }
    _fetchSlots();
    _fetchEligibleCoupons();
  }

  int get _locationCount => _targetScope == 'all'
      ? 1
      : (_selectedLocations.isEmpty ? 1 : _selectedLocations.length);

  Future<void> _fetchEligibleCoupons() async {
    setState(() => _loadingCoupons = true);
    try {
      final list = await BannerRepo.getEligibleCoupons(
        widget.plan.id,
        locationCount: _locationCount,
      );
      if (mounted) {
        setState(() {
          _eligibleCoupons = list;
          _loadingCoupons = false;
        });
      }
    } catch (_) {
      if (mounted) setState(() => _loadingCoupons = false);
    }
  }

  Future<void> _applyCouponCode(String rawCode) async {
    final code = rawCode.trim().toUpperCase();
    if (code.isEmpty) {
      await BannerStatusDialog.showInfo(
        context,
        title: context.l10n.banner_couponRequiredTitle,
        message: context.l10n.banner_couponRequiredMessage,
      );
      return;
    }
    FocusScope.of(context).unfocus();
    setState(() => _applyingCoupon = true);
    try {
      final res = await BannerRepo.applyCoupon(
        planId: widget.plan.id,
        code: code,
        locationCount: _locationCount,
      );
      if (!mounted) return;
      setState(() {
        _appliedCoupon = res;
        _couponCtrl.text = res.code;
        _pendingBannerId = null; // Force fresh order with coupon
      });
      await BannerStatusDialog.showSuccess(
        context,
        title: context.l10n.banner_couponAppliedTitle,
        message: context.l10n.banner_couponAppliedMessage(
          res.code,
          widget.plan.pricing.formatAmount(res.discountAmount),
        ),
      );
    } catch (e) {
      if (mounted) {
        await BannerStatusDialog.showError(
          context,
          title: context.l10n.banner_couponNotApplicableTitle,
          message: e,
        );
      }
    } finally {
      if (mounted) setState(() => _applyingCoupon = false);
    }
  }

  void _removeCoupon() {
    setState(() {
      _appliedCoupon = null;
      _couponCtrl.clear();
      _pendingBannerId = null;
    });
  }

  @override
  void dispose() {
    _razorpay.clear();
    _titleCtrl.dispose();
    _descCtrl.dispose();
    _urlCtrl.dispose();
    _phoneCtrl.dispose();
    _waMessageCtrl.dispose();
    _ctaCtrl.dispose();
    _stateCtrl.dispose();
    _cityCtrl.dispose();
    _localityCtrl.dispose();
    _pincodeCtrl.dispose();
    _couponCtrl.dispose();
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
        targetScope: _targetScope,
        targetState: _stateCtrl.text,
        targetCity: _cityCtrl.text,
        targetLocality: _localityCtrl.text,
        targetPincode: _pincodeCtrl.text,
        targetLocations: _selectedLocations,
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
        BannerStatusDialog.showError(
          context,
          title: context.l10n.banner_slotAvailabilityErrorTitle,
          message: e,
        );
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
          toolbarTitle: context.l10n.banner_cropBannerTitle,
          toolbarColor: ToggleThemeData.darkPurple,
          toolbarWidgetColor: AppColors.white,
          lockAspectRatio: true,
        ),
        IOSUiSettings(
          title: context.l10n.banner_cropBannerTitle,
          aspectRatioLockEnabled: true,
        ),
      ],
    );

    if (cropped != null && mounted) {
      final croppedFile = File(cropped.path);
      final bytes = await croppedFile.length();
      if (bytes > 10 * 1024 * 1024) {
        if (mounted) {
          await BannerStatusDialog.showError(
            context,
            title: context.l10n.banner_checkoutFailedTitle,
            message: 'Banner image must be 10 MB or smaller. Please choose a smaller image.',
          );
        }
        return;
      }
      setState(() => _pickedImage = croppedFile);
    }
  }

  Future<void> _openMapLocationPicker() async {
    final result = await Navigator.push<List<BannerTargetLocation>>(
      context,
      MaterialPageRoute(
        builder: (_) => BannerMapLocationPickerScreen(
          targetScope: _targetScope,
          initialLocations: _selectedLocations,
          maxLocations: widget.plan.maxLocations,
        ),
      ),
    );
    if (result != null && mounted) {
      setState(() {
        _appliedCoupon = null;
        _couponCtrl.clear();
        _selectedLocations
          ..clear()
          ..addAll(result);
        if (_selectedLocations.isNotEmpty) {
          final first = _selectedLocations.first;
          _stateCtrl.text = first.state;
          _cityCtrl.text = first.city;
          _localityCtrl.text = first.locality;
          _pincodeCtrl.text = first.pincode;
        } else {
          _stateCtrl.clear();
          _cityCtrl.clear();
          _localityCtrl.clear();
          _pincodeCtrl.clear();
        }
      });
      await _fetchSlots();
      await _fetchEligibleCoupons();
    }
  }

  Future<void> _startCheckout() async {
    if (_targetScope != 'all' && _selectedLocations.isEmpty) {
      await BannerStatusDialog.showInfo(
        context,
        title: context.l10n.banner_locationRequiredTitle,
        message: context.l10n.banner_locationRequiredMessage,
      );
      return;
    }
    if (_selectedSlot == null) {
      await BannerStatusDialog.showInfo(
        context,
        title: context.l10n.banner_slideRequiredTitle,
        message: context.l10n.banner_slideRequiredMessage,
      );
      return;
    }
    if (!_isRenew && _pickedImage == null) {
      await BannerStatusDialog.showInfo(
        context,
        title: context.l10n.banner_bannerImageRequiredTitle,
        message: context.l10n.banner_bannerImageRequiredMessage,
      );
      return;
    }
    if (!_isRenew && !_formKey.currentState!.validate()) return;

    setState(() => _isSubmitting = true);
    try {
      final int bannerId = _pendingBannerId ??
          (_isRenew
              ? await BannerRepo.renewBanner(
                  bannerId: widget.renewBanner!.id,
                  planId: widget.plan.id,
                  slotNumber: _selectedSlot!,
                  startDate: _formattedDate,
                  targetScope: _targetScope,
                  targetState: _stateCtrl.text,
                  targetCity: _cityCtrl.text,
                  targetPincode: _pincodeCtrl.text,
                  targetLocations: _selectedLocations,
                )
              : await BannerRepo.createDraft(
                  planId: widget.plan.id,
                  slotNumber: _selectedSlot!,
                  startDate: _formattedDate,
                  targetScope: _targetScope,
                  targetState: _stateCtrl.text,
                  targetCity: _cityCtrl.text,
                  targetLocality: _localityCtrl.text,
                  targetPincode: _pincodeCtrl.text,
                  targetLocations: _selectedLocations,
                  title: _titleCtrl.text,
                  description: _descCtrl.text,
                  targetUrl: _buildNormalizedTargetUrl(),
                  ctaText: _ctaType == 'none' ? null : _ctaCtrl.text,
                  imageFile: _pickedImage!,
                ));
      _pendingBannerId = bannerId;

      if (Platform.isIOS) {
        final appleProductId = AppleIapService.instance.resolveBannerProductId(
          targetScope: _targetScope,
          durationDays: widget.plan.durationDays,
        );
        final appleProd =
            await AppleIapService.instance.fetchProduct(appleProductId);
        final locCount = _locationCount;
        final double? appleTotal = appleProd != null
            ? (appleProd.rawPrice * locCount)
            : null;
        final String? appleCurrency =
            (appleProd != null && appleProd.currencyCode.isNotEmpty)
                ? appleProd.currencyCode
                : null;
        try {
          final iapRes = await AppleIapService.instance.purchaseAndVerify(
            productId: appleProductId,
            module: 'banner',
            consumable: true,
            quantity: _locationCount,
            verifyPayload: {
              'bannerId': bannerId,
            },
          );
          if (mounted) {
            setState(() => _isSubmitting = false);
            final data = iapRes['data'] is Map ? iapRes['data'] as Map : null;
            final txId = data?['transactionId']?.toString() ?? '';
            final pricing = widget.plan.pricing;
            final baseForLocs = pricing.baseAmount * locCount;
            final gstForLocs = baseForLocs * (pricing.gstPercent / 100.0);
            final computedTotal = _appliedCoupon != null
                ? _appliedCoupon!.totalAmount
                : (baseForLocs + gstForLocs);
            final num receiptAmount =
                (data?['amountPaid'] as num?) ?? appleTotal ?? computedTotal;
            final String receiptCurrency =
                data?['currency']?.toString() ??
                    appleCurrency ??
                    widget.plan.pricing.currency;
            Get.offAll(
              () => WalkieTalkiePurchaseSuccessScreen(
                source: 'banner',
                isTeam: true,
                planTitle: widget.plan.name,
                memberCount: locCount,
                validTill: '$_formattedDateDisplay – $_endDateDisplay',
                paymentId: txId,
                orderId: txId,
                amountPaid: receiptAmount,
                paymentMethod: 'Apple In-App Purchase',
                transactionTime: _nowFormatted(),
                currency: receiptCurrency,
                bannerSlot: _selectedSlot,
                bannerTitle: _bannerTitleForReceipt,
              ),
            );
          }
        } catch (e) {
          if (mounted) {
            setState(() => _isSubmitting = false);
            await _openBannerFailedScreen(
              e.toString().replaceFirst(RegExp(r'^Exception:\s*'), '').trim(),
              appleAmount: appleTotal,
              appleCurrency: appleCurrency,
              locationCount: locCount,
            );
          }
        }
        return;
      }

      final order = await BannerRepo.createOrder(
        bannerId,
        couponCode: _appliedCoupon?.code,
      );
      _pendingOrder = order;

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
      _pendingBannerId = null;
      if (mounted) {
        setState(() => _isSubmitting = false);
        final errStr = e.toString();
        if (errStr.toLowerCase().contains('unpaid banner draft')) {
          final clearAndRetry = await _showUnpaidDraftLimitSheet();
          if (clearAndRetry == true && mounted) {
            try {
              await BannerRepo.clearUnpaidDrafts();
              if (mounted) await _startCheckout();
            } catch (clearErr) {
              if (mounted) {
                await BannerStatusDialog.showError(
                  context,
                  title: context.l10n.banner_couldNotClearDraftsTitle,
                  message: clearErr,
                );
              }
            }
          }
        } else {
          await BannerStatusDialog.showError(
            context,
            title: context.l10n.banner_checkoutFailedTitle,
            message: errStr,
          );
        }
      }
    }
  }

  String _nowFormatted() =>
      appDateFormat('dd MMM yyyy, hh:mm a').format(DateTime.now());

  bool _isPendingMessage(String? msg) {
    final lower = (msg ?? '').toLowerCase();
    return (lower.contains('pending') ||
            lower.contains('awaiting') ||
            lower.contains('processing')) &&
        !lower.contains('fail') &&
        !lower.contains('decline') &&
        !lower.contains('error') &&
        !lower.contains('rejected');
  }

  String get _bannerTitleForReceipt =>
      _isRenew ? widget.renewBanner!.title : _titleCtrl.text.trim();

  Future<void> _openBannerPendingScreen({
    String? razorpayOrderId,
    String? razorpayPaymentId,
    String? razorpaySignature,
  }) async {
    final order = _pendingOrder;
    final result = await Navigator.of(context).push<dynamic>(
      MaterialPageRoute<dynamic>(
        builder: (_) => WalkieTalkiePaymentPendingScreen(
          source: 'banner',
          isTeam: false,
          planTitle: widget.plan.name,
          durationName: '${widget.plan.durationDays} days',
          memberCount: 1,
          amountPaid:
              order?.pricing.totalAmount ?? widget.plan.pricing.totalAmount,
          transactionTime: _nowFormatted(),
          orderId: order?.orderId ?? razorpayOrderId,
          currency: order?.currency ?? widget.plan.pricing.currency,
          razorpayOrderId: razorpayOrderId ?? order?.razorpayOrderId,
          razorpayPaymentId: razorpayPaymentId,
          razorpaySignature: razorpaySignature,
          validTill: '$_formattedDateDisplay – $_endDateDisplay',
          bannerSlot: order?.slotNumber ?? _selectedSlot,
          bannerTitle: _bannerTitleForReceipt,
        ),
      ),
    );
    if (result == 'retry' && mounted) {
      _startCheckout();
    }
  }

  Future<bool?> _showUnpaidDraftLimitSheet() {
    return showModalBottomSheet<bool>(
      context: context,
      backgroundColor: Colors.transparent,
      isScrollControlled: true,
      builder: (ctx) => Container(
        decoration: BoxDecoration(
          color: AppColors.primaryBackground,
          borderRadius: BorderRadius.vertical(top: Radius.circular(24.r)),
        ),
        padding: EdgeInsets.fromLTRB(20.w, 12.h, 20.w, 24.h),
        child: SafeArea(
          top: false,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 40.w,
                height: 4.h,
                decoration: BoxDecoration(
                  color: AppColors.textbordercolor,
                  borderRadius: BorderRadius.circular(2.r),
                ),
              ),
              SizedBox(height: 18.h),
              Container(
                width: 56.w,
                height: 56.w,
                decoration: const BoxDecoration(
                  color: Color(0xFFFEF3C7),
                  shape: BoxShape.circle,
                ),
                child: Icon(
                  Icons.hourglass_top_rounded,
                  color: const Color(0xFFD97706),
                  size: 28.sp,
                ),
              ),
              SizedBox(height: 14.h),
              Text(
                ctx.l10n.banner_unpaidDraftsLimitTitle,
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: 17.sp,
                  fontWeight: FontWeight.w700,
                  color: AppColors.authTextNavy,
                ),
              ),
              SizedBox(height: 8.h),
              Text(
                ctx.l10n.banner_unpaidDraftsLimitMessage,
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: 13.sp,
                  height: 1.45,
                  color: AppColors.primarySecondaryElementText,
                ),
              ),
              SizedBox(height: 20.h),
              SizedBox(
                width: double.infinity,
                height: 48.h,
                child: ElevatedButton(
                  onPressed: () => Navigator.pop(ctx, true),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppColors.primaryDarkblue,
                    foregroundColor: Colors.white,
                    elevation: 0,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(14.r),
                    ),
                  ),
                  child: Text(
                    ctx.l10n.banner_cancelOldDraftsRetry,
                    style: TextStyle(
                      fontSize: 14.sp,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              ),
              SizedBox(height: 10.h),
              SizedBox(
                width: double.infinity,
                height: 44.h,
                child: TextButton(
                  onPressed: () => Navigator.pop(ctx, false),
                  style: TextButton.styleFrom(
                    foregroundColor: AppColors.primarySecondaryElementText,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(14.r),
                    ),
                  ),
                  child: Text(
                    ctx.l10n.common_notNow,
                    style: TextStyle(
                      fontSize: 13.5.sp,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Future<void> _openBannerFailedScreen(
    String reason, {
    double? appleAmount,
    String? appleCurrency,
    int? locationCount,
  }) async {
    final order = _pendingOrder;
    final int count = locationCount ?? _locationCount;
    final retry = await Navigator.of(context).push<bool>(
      MaterialPageRoute(
        builder: (_) => WalkieTalkiePaymentFailedScreen(
          source: 'banner',
          isTeam: count > 1,
          planTitle: widget.plan.name,
          durationName: '${widget.plan.durationDays} days',
          memberCount: count,
          amountPaid: Platform.isIOS
              ? (appleAmount ??
                  order?.pricing.totalAmount ??
                  widget.plan.pricing.totalAmount)
              : (order?.pricing.totalAmount ?? widget.plan.pricing.totalAmount),
          transactionTime: _nowFormatted(),
          errorMessage: reason,
          orderId: order?.orderId ?? order?.razorpayOrderId,
          currency: Platform.isIOS
              ? (appleCurrency ??
                  order?.currency ??
                  widget.plan.pricing.currency)
              : (order?.currency ?? widget.plan.pricing.currency),
          bannerSlot: order?.slotNumber ?? _selectedSlot,
          bannerTitle: _bannerTitleForReceipt,
        ),
      ),
    );
    if (retry == true && mounted) {
      _startCheckout();
    }
  }

  Future<void> _onRazorpaySuccess(PlatformPaymentSuccess response) async {
    final order = _pendingOrder;
    try {
      await BannerRepo.verifyPayment(
        razorpayOrderId: response.orderId ?? order?.razorpayOrderId ?? '',
        razorpayPaymentId: response.paymentId ?? '',
        razorpaySignature: response.signature ?? '',
      );
      if (mounted) {
        setState(() => _isSubmitting = false);
        Get.offAll(
          () => WalkieTalkiePurchaseSuccessScreen(
            source: 'banner',
            isTeam: true,
            planTitle: widget.plan.name,
            memberCount: 1,
            validTill: '$_formattedDateDisplay – $_endDateDisplay',
            paymentId: response.paymentId,
            orderId: order?.orderId ?? response.orderId,
            amountPaid:
                order?.pricing.totalAmount ?? widget.plan.pricing.totalAmount,
            paymentMethod: appL10n.walkiePlan_payMethodRazorpay,
            transactionTime: _nowFormatted(),
            currency: order?.currency ?? widget.plan.pricing.currency,
            bannerSlot: order?.slotNumber ?? _selectedSlot,
            bannerTitle: _bannerTitleForReceipt,
          ),
        );
      }
    } catch (e) {
      if (!mounted) return;
      setState(() => _isSubmitting = false);
      final lower = e.toString().toLowerCase();
      if (lower.contains('invalid') ||
          lower.contains('rejected') ||
          lower.contains('signature')) {
        await _openBannerFailedScreen(e.toString());
      } else {
        await _openBannerPendingScreen(
          razorpayOrderId: response.orderId ?? order?.razorpayOrderId,
          razorpayPaymentId: response.paymentId,
          razorpaySignature: response.signature,
        );
      }
    }
  }

  Future<void> _onRazorpayError(PlatformPaymentFailure response) async {
    if (!mounted) return;
    setState(() => _isSubmitting = false);
    if (_isPendingMessage(response.message)) {
      await _openBannerPendingScreen();
    } else {
      await _openBannerFailedScreen(
        response.message ?? context.l10n.banner_paymentCancelledOrFailed,
      );
    }
  }

  // ─── Slot step: continue button ───────────────────────────────────────────
  bool get _hasValidTargeting =>
      _targetScope == 'all' || _selectedLocations.isNotEmpty;

  void _continueFromSlot() {
    if (!_hasValidTargeting) return;
    if (_selectedSlot == null) {
      BannerStatusDialog.showInfo(
        context,
        title: context.l10n.banner_slideRequiredTitle,
        message: context.l10n.banner_slideRequiredMessage,
      );
      return;
    }
    if (_isRenew) {
      _showPaySheet();
    } else {
      setState(() => _currentStep = _BookStep.banner);
    }
  }

  // ─── Banner step: validation & continue ───────────────────────────────────
  bool get _hasValidBannerDestination {
    if (_ctaType == 'none') return true;
    if (_ctaType == 'website') return _urlCtrl.text.trim().isNotEmpty;
    final digits = _phoneCtrl.text.trim().replaceAll(RegExp(r'[^0-9]'), '');
    if (_selectedDialCode == '+91') return digits.length == 10;
    return digits.length >= 6;
  }

  bool get _isBannerStepReady =>
      _pickedImage != null &&
      _titleCtrl.text.trim().isNotEmpty &&
      _hasValidBannerDestination;

  String? _destinationErrorText() {
    if (!_showBannerValidation || _ctaType == 'none') return null;
    if (_ctaType == 'website') {
      return _urlCtrl.text.trim().isEmpty
          ? context.l10n.banner_enterWebsiteLink
          : null;
    }
    final digits = _phoneCtrl.text.trim().replaceAll(RegExp(r'[^0-9]'), '');
    if (digits.isEmpty) {
      return _ctaType == 'whatsapp'
          ? context.l10n.banner_enterWhatsappNumber
          : context.l10n.banner_enterPhoneNumber;
    }
    if (_selectedDialCode == '+91' && digits.length != 10) {
      return context.l10n.banner_enterValid10DigitNumber;
    }
    if (digits.length < 6) {
      return context.l10n.banner_enterValidPhoneNumber;
    }
    return null;
  }

  void _showDarkValidationToast(String message) {
    final messenger = ScaffoldMessenger.maybeOf(context);
    if (messenger == null) {
      BannerStatusDialog.showInfo(
        context,
        title: context.l10n.banner_checkYourDetailsTitle,
        message: message,
      );
      return;
    }
    messenger.clearSnackBars();
    messenger.showSnackBar(
      SnackBar(
        behavior: SnackBarBehavior.floating,
        margin: EdgeInsets.fromLTRB(16.w, 0, 16.w, 12.h),
        backgroundColor: AppColors.authTextNavy,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(12.r),
        ),
        duration: const Duration(seconds: 3),
        content: Row(
          children: [
            Icon(
              Icons.error_outline_rounded,
              size: 18.sp,
              color: AppColors.white,
            ),
            SizedBox(width: 10.w),
            Expanded(
              child: Text(
                message,
                style: TextStyle(
                  fontSize: 12.5.sp,
                  fontFamily: FontFamily.interMedium,
                  color: AppColors.white,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  void _continueFromBanner() {
    setState(() => _showBannerValidation = true);
    _formKey.currentState?.validate();

    final missingImage = _pickedImage == null;
    final missingTitle = _titleCtrl.text.trim().isEmpty;

    if (missingImage && missingTitle) {
      _showDarkValidationToast(context.l10n.banner_addImageAndTitleToContinue);
      return;
    }
    if (missingImage) {
      _showDarkValidationToast(context.l10n.banner_addImageToContinue);
      return;
    }
    if (missingTitle) {
      _showDarkValidationToast(context.l10n.banner_enterTitleToContinue);
      return;
    }
    final destErr = _destinationErrorText();
    if (destErr != null) {
      _showDarkValidationToast(destErr);
      return;
    }

    setState(() => _showBannerValidation = false);
    _showPaySheet();
  }

  // ─── Pay sheet ────────────────────────────────────────────────────────────
  void _showPaySheet() {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) {
        final pricing = widget.plan.pricing;
        final int locCount = _locationCount;
        final double baseForLocations = pricing.baseAmount * locCount;
        final double gstForLocations =
            baseForLocations * (pricing.gstPercent / 100.0);
        final double computedTotal = _appliedCoupon != null
            ? _appliedCoupon!.totalAmount
            : (baseForLocations + gstForLocations);
        final appleProductId = Platform.isIOS
            ? AppleIapService.instance.resolveBannerProductId(
                targetScope: _targetScope,
                durationDays: widget.plan.durationDays,
              )
            : null;
        return _PayConfirmSheet(
          plan: widget.plan,
          selectedSlot: _selectedSlot!,
          locationCount: locCount,
          baseAmount: _appliedCoupon != null
              ? _appliedCoupon!.finalBaseAmount
              : baseForLocations,
          gstAmount: _appliedCoupon != null
              ? _appliedCoupon!.gstAmount
              : gstForLocations,
          totalPayable: computedTotal,
          appleProductId: appleProductId,
          startDate: _formattedDateDisplay,
          endDate: _endDateDisplay,
          pickedImage: _pickedImage,
          renewBanner: widget.renewBanner,
          isSubmitting: _isSubmitting,
          onPay: () {
            Navigator.pop(context);
            _startCheckout();
          },
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    return PopScope(
      canPop: _currentStep == _BookStep.slot,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop && _currentStep == _BookStep.banner) {
          setState(() => _currentStep = _BookStep.slot);
        }
      },
      child: Scaffold(
        backgroundColor: AppColors.primarySecondaryBackground,
        appBar: _buildAppBar(),
        body: Stack(
          children: [
            SafeArea(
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
            if (_isSubmitting) const PaymentProcessingOverlay(),
          ],
        ),
      ),
    );
  }

  PreferredSizeWidget _buildAppBar() {
    final pricing = widget.plan.pricing;
    return AppBar(
      backgroundColor: ToggleThemeData.darkPurple,
      flexibleSpace: Container(
        decoration: const BoxDecoration(
          gradient: ToggleThemeData.joinGroupGradient,
        ),
      ),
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
            _isRenew
                ? context.l10n.banner_renewAndSelectSlot
                : context.l10n.banner_bookBannerSlot,
            style: TextStyle(
              fontSize: 18.sp,
              fontFamily: FontFamily.interBold,
              fontWeight: FontWeight.w700,
              color: AppColors.white,
            ),
          ),
          SizedBox(height: 1.h),
          Text(
            _currentStep == _BookStep.banner
                ? context.l10n.banner_designBannerForPlan(
                    widget.plan.durationDays,
                  )
                : '${widget.plan.name} · ${pricing.formatAmount(pricing.totalAmount)}',
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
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
          child: BannerStepIndicator(currentStep: 3, isRenew: _isRenew),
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
                SizedBox(height: 12.h),
                // Geo-Target Selector (Pincode / City / State / All)
                _buildGeoTargetCard(),
                SizedBox(height: 14.h),
                // Choose a slide
                Row(
                  children: [
                    Text(
                      context.l10n.banner_chooseASlide,
                      style: TextStyle(
                        fontSize: 14.5.sp,
                        fontFamily: FontFamily.interBold,
                        fontWeight: FontWeight.w700,
                        color: AppColors.authTextNavy,
                      ),
                    ),
                    const Spacer(),
                    if (_availability != null)
                      Container(
                        padding: EdgeInsets.symmetric(
                            horizontal: 9.w, vertical: 3.h),
                        decoration: BoxDecoration(
                          color: const Color(0xFFE3F4EB),
                          borderRadius: BorderRadius.circular(20.r),
                        ),
                        child: Text(
                          context.l10n.banner_slotsAvailableCount(
                            _availability!.slots
                                .where((s) => s.available)
                                .length,
                            _availability!.slots.length,
                          ),
                          style: TextStyle(
                            fontSize: 11.sp,
                            fontFamily: FontFamily.interSemiBold,
                            fontWeight: FontWeight.w600,
                            color: const Color(0xFF0F7B4A),
                          ),
                        ),
                      ),
                  ],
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
          label: _isRenew
              ? context.l10n.banner_confirmAndPayArrow
              : context.l10n.banner_continueToBannerArrow,
          onTap: _hasValidTargeting ? _continueFromSlot : null,
          isLoading: false,
        ),
      ],
    );
  }

  Widget _buildPreviewMockup() {
    final slotsCount = (_availability?.slots.isNotEmpty ?? false)
        ? _availability!.slots.length
        : 7;
    final hasSelection = _selectedSlot != null;

    return Container(
      width: double.infinity,
      padding: EdgeInsets.all(14.w),
      decoration: BoxDecoration(
        color: AppColors.primaryBackground,
        borderRadius: BorderRadius.circular(16.r),
        border: Border.all(color: const Color(0xFFE7E2F4)),
        boxShadow: [
          BoxShadow(
            color: AppColors.authTextNavy.withValues(alpha: 0.05),
            blurRadius: 10,
            offset: const Offset(0, 3),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(
                Icons.smartphone_rounded,
                size: 14.sp,
                color: AppColors.primaryDarkblue,
              ),
              SizedBox(width: 5.w),
              Text(
                context.l10n.banner_homeScreenPreview,
                style: TextStyle(
                  fontSize: 11.5.sp,
                  fontFamily: FontFamily.interSemiBold,
                  fontWeight: FontWeight.w600,
                  color: AppColors.authTextNavy,
                ),
              ),
              const Spacer(),
              Container(
                padding: EdgeInsets.symmetric(horizontal: 8.w, vertical: 3.h),
                decoration: BoxDecoration(
                  color: hasSelection
                      ? const Color(0xFFEFEAFD)
                      : const Color(0xFFF4F1FA),
                  borderRadius: BorderRadius.circular(20.r),
                ),
                child: Text(
                  hasSelection
                      ? context.l10n.banner_slideOnly(_selectedSlot!)
                      : context.l10n.banner_noSlide,
                  style: TextStyle(
                    fontSize: 10.5.sp,
                    fontFamily: FontFamily.interBold,
                    fontWeight: FontWeight.w700,
                    color: AppColors.primaryDarkblue,
                  ),
                ),
              ),
            ],
          ),
          SizedBox(height: 10.h),
          Container(
            width: double.infinity,
            height: 86.h,
            decoration: BoxDecoration(
              gradient: hasSelection
                  ? const LinearGradient(
                      colors: [Color(0xFF6B4DFF), Color(0xFF5338EE)],
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                    )
                  : null,
              color: hasSelection ? null : const Color(0xFFF4F1FA),
              borderRadius: BorderRadius.circular(12.r),
              border: hasSelection
                  ? null
                  : Border.all(
                      color: AppColors.primaryDarkblue.withValues(alpha: 0.35),
                      width: 1.2,
                    ),
            ),
            padding: EdgeInsets.symmetric(horizontal: 14.w, vertical: 10.h),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(
                  hasSelection
                      ? Icons.campaign_rounded
                      : Icons.touch_app_outlined,
                  size: 22.sp,
                  color:
                      hasSelection ? Colors.white : AppColors.primaryDarkblue,
                ),
                SizedBox(height: 5.h),
                Text(
                  hasSelection
                      ? context.l10n.banner_yourBannerHomeSlide(_selectedSlot!)
                      : context.l10n.banner_tapAvailableSlideBelow,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 12.5.sp,
                    fontFamily: FontFamily.interBold,
                    fontWeight: FontWeight.w700,
                    color:
                        hasSelection ? Colors.white : AppColors.primaryDarkblue,
                  ),
                ),
              ],
            ),
          ),
          SizedBox(height: 10.h),
          // Dots
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: List.generate(slotsCount.clamp(1, 14), (i) {
              final slotNum =
                  _availability != null && i < _availability!.slots.length
                      ? _availability!.slots[i].slotNumber
                      : i + 1;
              final isActive = _selectedSlot == slotNum;
              return AnimatedContainer(
                duration: const Duration(milliseconds: 200),
                margin: EdgeInsets.symmetric(horizontal: 3.w),
                width: isActive ? 18.w : 6.w,
                height: 6.h,
                decoration: BoxDecoration(
                  color: isActive
                      ? AppColors.primaryDarkblue
                      : const Color(0xFFDAD5EC),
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
          borderRadius: BorderRadius.circular(16.r),
          border: Border.all(color: const Color(0xFFE7E2F4)),
          boxShadow: [
            BoxShadow(
              color: AppColors.authTextNavy.withValues(alpha: 0.04),
              blurRadius: 8,
              offset: const Offset(0, 2),
            ),
          ],
        ),
        child: Row(
          children: [
            Container(
              width: 32.w,
              height: 32.w,
              decoration: BoxDecoration(
                color: const Color(0xFFF4F1FA),
                borderRadius: BorderRadius.circular(10.r),
              ),
              child: Icon(
                Icons.calendar_today_rounded,
                size: 15.sp,
                color: AppColors.primaryDarkblue,
              ),
            ),
            SizedBox(width: 10.w),
            Text(
              context.l10n.banner_startDateLabel,
              style: TextStyle(
                fontSize: 13.5.sp,
                fontFamily: FontFamily.interBold,
                fontWeight: FontWeight.w700,
                color: AppColors.authTextNavy,
              ),
            ),
            const Spacer(),
            Container(
              padding: EdgeInsets.symmetric(horizontal: 10.w, vertical: 5.h),
              decoration: BoxDecoration(
                color: const Color(0xFFEFEAFD),
                borderRadius: BorderRadius.circular(20.r),
              ),
              child: Text(
                '$_formattedDateDisplay → $_endDateDisplay',
                style: TextStyle(
                  fontSize: 12.sp,
                  fontFamily: FontFamily.interSemiBold,
                  fontWeight: FontWeight.w600,
                  color: AppColors.primaryDarkblue,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildGeoTargetCard() {
    final planFixedScope = widget.plan.targetScope != 'all';

    IconData scopeIcon(String scope) {
      switch (scope) {
        case 'state':
          return Icons.map_outlined;
        case 'city':
          return Icons.location_city_rounded;
        case 'pincode':
          return Icons.pin_drop_outlined;
        default:
          return Icons.public_rounded;
      }
    }

    String scopeLabel(String scope) {
      return scope == 'all'
          ? context.l10n.banner_globalAllUsers
          : context.l10n.banner_scopeWise(scope.toUpperCase());
    }

    return Container(
      padding: EdgeInsets.all(14.w),
      decoration: BoxDecoration(
        color: AppColors.primaryBackground,
        borderRadius: BorderRadius.circular(16.r),
        border: Border.all(color: const Color(0xFFE7E2F4)),
        boxShadow: [
          BoxShadow(
            color: AppColors.authTextNavy.withValues(alpha: 0.04),
            blurRadius: 8,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 28.w,
                height: 28.w,
                decoration: BoxDecoration(
                  color: const Color(0xFFF4F1FA),
                  borderRadius: BorderRadius.circular(8.r),
                ),
                child: Icon(
                  scopeIcon(_targetScope),
                  size: 15.sp,
                  color: AppColors.primaryDarkblue,
                ),
              ),
              SizedBox(width: 8.w),
              Expanded(
                child: Text(
                  'Target Area (Geo-Targeting)',
                  style: TextStyle(
                    fontSize: 13.5.sp,
                    fontFamily: FontFamily.interBold,
                    fontWeight: FontWeight.w700,
                    color: AppColors.authTextNavy,
                  ),
                ),
              ),
              if (planFixedScope)
                Container(
                  padding: EdgeInsets.symmetric(
                    horizontal: 8.w,
                    vertical: 3.h,
                  ),
                  decoration: BoxDecoration(
                    color: const Color(0xFFECEAF4),
                    borderRadius: BorderRadius.circular(20.r),
                  ),
                  child: Text(
                    'Fixed by plan',
                    style: TextStyle(
                      fontSize: 10.sp,
                      fontFamily: FontFamily.interSemiBold,
                      fontWeight: FontWeight.w600,
                      color: const Color(0xFF5B5873),
                    ),
                  ),
                ),
            ],
          ),
          SizedBox(height: 10.h),
          Container(
            width: double.infinity,
            padding: EdgeInsets.symmetric(
              horizontal: 12.w,
              vertical: 12.h,
            ),
            decoration: BoxDecoration(
              color: const Color(0xFFF4F1FA),
              borderRadius: BorderRadius.circular(12.r),
              border: Border.all(
                color: const Color(0xFFE7E2F4),
              ),
            ),
            child: Row(
              children: [
                Icon(
                  scopeIcon(_targetScope),
                  size: 16.sp,
                  color: AppColors.primaryDarkblue,
                ),
                SizedBox(width: 8.w),
                Expanded(
                  child: Text(
                    scopeLabel(_targetScope),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: 13.5.sp,
                      fontFamily: FontFamily.interSemiBold,
                      fontWeight: FontWeight.w600,
                      color: AppColors.authTextNavy,
                    ),
                  ),
                ),
              ],
            ),
          ),
          if (_targetScope != 'all') ...[
            SizedBox(height: 10.h),
            SizedBox(
              width: double.infinity,
              child: OutlinedButton.icon(
                onPressed: _openMapLocationPicker,
                style: OutlinedButton.styleFrom(
                  foregroundColor: ToggleThemeData.darkPurple,
                  side: BorderSide(
                    color: ToggleThemeData.darkPurple,
                  ),
                  padding: EdgeInsets.symmetric(
                    vertical: 11.h,
                    horizontal: 12.w,
                  ),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(10.r),
                  ),
                ),
                icon: const Icon(
                  Icons.map_outlined,
                  size: 20,
                ),
                label: Text(
                  _selectedLocations.isEmpty
                      ? context.l10n.banner_pickLocationsOnMap
                      : context.l10n.banner_addEditLocationsOnMap(
                          _selectedLocations.length,
                        ),
                  style: TextStyle(
                    fontSize: 12.5.sp,
                    fontFamily: FontFamily.interSemiBold,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ),
            if (_selectedLocations.isEmpty) ...[
              SizedBox(height: 8.h),
              Row(
                children: [
                  Icon(
                    Icons.error_outline_rounded,
                    size: 15.sp,
                    color: Colors.red.shade600,
                  ),
                  SizedBox(width: 6.w),
                  Expanded(
                    child: Text(
                      context.l10n.banner_selectAtLeastOneScope(
                        _targetScope,
                      ),
                      style: TextStyle(
                        fontSize: 11.5.sp,
                        fontFamily: FontFamily.interMedium,
                        fontWeight: FontWeight.w500,
                        color: Colors.red.shade700,
                      ),
                    ),
                  ),
                ],
              ),
            ],
            if (_selectedLocations.isNotEmpty) ...[
              SizedBox(height: 10.h),
              Wrap(
                spacing: 6.w,
                runSpacing: 6.h,
                children: _selectedLocations.asMap().entries.map((entry) {
                  final location = entry.value;

                  return Chip(
                    materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
                    backgroundColor:
                        ToggleThemeData.darkPurple.withValues(alpha: 0.08),
                    label: Text(
                      location.shortLabel(_targetScope),
                      style: TextStyle(
                        fontSize: 11.sp,
                        color: ToggleThemeData.darkPurple,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    deleteIcon: Icon(
                      Icons.close_rounded,
                      size: 16.sp,
                      color: ToggleThemeData.darkPurple,
                    ),
                    onDeleted: () {
                      setState(() {
                        _selectedLocations.removeAt(entry.key);

                        if (_selectedLocations.isNotEmpty) {
                          final first = _selectedLocations.first;

                          _stateCtrl.text = first.state;
                          _cityCtrl.text = first.city;
                          _localityCtrl.text = first.locality;
                          _pincodeCtrl.text = first.pincode;
                        } else {
                          _stateCtrl.clear();
                          _cityCtrl.clear();
                          _localityCtrl.clear();
                          _pincodeCtrl.clear();
                        }
                      });

                      _fetchSlots();
                    },
                  );
                }).toList(),
              ),
            ] else ...[
              SizedBox(height: 6.h),
              Text(
                context.l10n.banner_tapAboveSelectLocations(
                  _targetScope.toUpperCase(),
                ),
                style: TextStyle(
                  fontSize: 11.sp,
                  fontFamily: FontFamily.interRegular,
                  color: Colors.grey.shade600,
                ),
              ),
            ],
            SizedBox(height: 6.h),
            Align(
              alignment: Alignment.centerRight,
              child: TextButton.icon(
                onPressed: _fetchSlots,
                icon: const Icon(
                  Icons.refresh_rounded,
                  size: 18,
                ),
                label: Text(
                  context.l10n.banner_checkAreaSlotAvailability,
                ),
              ),
            ),
          ],
        ],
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
        childAspectRatio: 2.15,
      ),
      itemCount: slots.length,
      itemBuilder: (_, i) => _buildSlotTile(slots[i]),
    );
  }

  Widget _buildSlotTile(SlotAvailabilityItem slot) {
    final selected = _selectedSlot == slot.slotNumber;
    final available = slot.available;

    Color titleColor;
    Color subColor;
    Color badgeBg;

    if (selected) {
      titleColor = AppColors.white;
      subColor = Colors.white;
      badgeBg = Colors.white.withValues(alpha: 0.22);
    } else if (available) {
      titleColor = AppColors.authTextNavy;
      subColor = const Color(0xFF0F7B4A);
      badgeBg = const Color(0xFFE3F4EB);
    } else {
      titleColor = AppColors.primaryThreeElementText;
      subColor =
          !slot.planAllowed ? const Color(0xFF5B5873) : const Color(0xFF8A5A00);
      badgeBg =
          !slot.planAllowed ? const Color(0xFFECEAF4) : const Color(0xFFFFF3D6);
    }

    return GestureDetector(
      onTap: available
          ? () => setState(() => _selectedSlot = slot.slotNumber)
          : null,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 160),
        padding: EdgeInsets.symmetric(horizontal: 12.w, vertical: 10.h),
        decoration: BoxDecoration(
          gradient: selected
              ? const LinearGradient(
                  colors: [Color(0xFF6B4DFF), Color(0xFF5338EE)],
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                )
              : null,
          color: selected
              ? null
              : (available
                  ? AppColors.primaryBackground
                  : const Color(0xFFF6F4FA)),
          borderRadius: BorderRadius.circular(14.r),
          border: Border.all(
            color: selected
                ? AppColors.primaryDarkblue
                : (available
                    ? const Color(0xFFE7E2F4)
                    : AppColors.textbordercolor),
            width: selected ? 1.5 : 1,
          ),
          boxShadow: selected
              ? [
                  BoxShadow(
                    color: AppColors.primaryDarkblue.withValues(alpha: 0.22),
                    blurRadius: 10,
                    offset: const Offset(0, 3),
                  ),
                ]
              : null,
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Row(
              children: [
                Container(
                  width: 22.w,
                  height: 22.w,
                  decoration: BoxDecoration(
                    color: selected
                        ? Colors.white.withValues(alpha: 0.22)
                        : const Color(0xFFF4F1FA),
                    borderRadius: BorderRadius.circular(7.r),
                  ),
                  alignment: Alignment.center,
                  child: Text(
                    '${slot.slotNumber}',
                    style: TextStyle(
                      fontSize: 11.sp,
                      fontFamily: FontFamily.interBold,
                      fontWeight: FontWeight.w800,
                      color:
                          selected ? Colors.white : AppColors.primaryDarkblue,
                    ),
                  ),
                ),
                SizedBox(width: 7.w),
                Expanded(
                  child: Text(
                    context.l10n.banner_slideOnly(slot.slotNumber),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: 13.sp,
                      fontFamily: FontFamily.interBold,
                      fontWeight: FontWeight.w700,
                      color: titleColor,
                    ),
                  ),
                ),
                if (selected)
                  Icon(Icons.check_circle_rounded,
                      size: 16.sp, color: AppColors.white)
                else if (!available)
                  Icon(Icons.lock_outline_rounded,
                      size: 13.sp, color: subColor),
              ],
            ),
            Container(
              padding: EdgeInsets.symmetric(horizontal: 7.w, vertical: 2.5.h),
              decoration: BoxDecoration(
                color: badgeBg,
                borderRadius: BorderRadius.circular(6.r),
              ),
              child: Text(
                available
                    ? context.l10n.banner_available
                    : (!slot.planAllowed
                        ? context.l10n.banner_notInPlan
                        : context.l10n.banner_freeOnDate(
                            slot.nextAvailableDate ?? '',
                          )),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontSize: 10.sp,
                  fontFamily: FontFamily.interSemiBold,
                  fontWeight: FontWeight.w600,
                  color: subColor,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  // ─── BANNER STEP ──────────────────────────────────────────────────────────
  Widget _buildBannerStep() {
    final bool hasTitleError =
        _showBannerValidation && _titleCtrl.text.trim().isEmpty;

    return Column(
      children: [
        Container(
          color: AppColors.primarySecondaryBackground,
          padding: EdgeInsets.only(top: 8.h, bottom: 4.h),
          child: BannerStepIndicator(currentStep: 4, isRenew: _isRenew),
        ),
        Expanded(
          child: SingleChildScrollView(
            physics: const BouncingScrollPhysics(),
            padding: EdgeInsets.fromLTRB(16.w, 6.h, 16.w, 16.h),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _buildUploadBox(),
                SizedBox(height: 16.h),
                Text(
                  context.l10n.banner_bannerTextHeading,
                  style: TextStyle(
                    fontSize: 14.sp,
                    fontFamily: FontFamily.interBold,
                    fontWeight: FontWeight.w700,
                    color: AppColors.authTextNavy,
                  ),
                ),
                SizedBox(height: 8.h),
                _bannerFieldLabel(context.l10n.banner_bannerTitleLabel),
                SizedBox(height: 6.h),
                TextFormField(
                  controller: _titleCtrl,
                  maxLength: 40,
                  onChanged: (_) => setState(() {}),
                  style: TextStyle(
                    fontSize: 13.5.sp,
                    fontFamily: FontFamily.interMedium,
                    color: AppColors.authTextNavy,
                  ),
                  decoration: _bannerInputDecoration(
                    hint: context.l10n.banner_bannerTitleHint,
                    prefixText: 'T',
                    counter: '${_titleCtrl.text.length}/40',
                    hasError: hasTitleError,
                  ),
                ),
                if (hasTitleError) ...[
                  SizedBox(height: 4.h),
                  Text(
                    context.l10n.banner_enterBannerTitleError,
                    style: TextStyle(
                      fontSize: 11.5.sp,
                      fontFamily: FontFamily.interMedium,
                      color: AppColors.darkRed,
                    ),
                  ),
                ],
                SizedBox(height: 10.h),
                _bannerFieldLabel(
                  context.l10n.banner_shortDescriptionLabel,
                  optional: true,
                ),
                SizedBox(height: 6.h),
                TextFormField(
                  controller: _descCtrl,
                  maxLength: 80,
                  onChanged: (_) => setState(() {}),
                  style: TextStyle(
                    fontSize: 13.5.sp,
                    fontFamily: FontFamily.interMedium,
                    color: AppColors.authTextNavy,
                  ),
                  decoration: _bannerInputDecoration(
                    hint: context.l10n.banner_shortDescriptionHint,
                    icon: Icons.notes_rounded,
                    counter: '${_descCtrl.text.length}/80',
                  ),
                ),
                SizedBox(height: 16.h),
                Text(
                  context.l10n.banner_whenSomeoneTaps,
                  style: TextStyle(
                    fontSize: 14.sp,
                    fontFamily: FontFamily.interBold,
                    fontWeight: FontWeight.w700,
                    color: AppColors.authTextNavy,
                  ),
                ),
                SizedBox(height: 10.h),
                _buildActionGrid(),
                SizedBox(height: 12.h),
                _buildActionFields(),
                SizedBox(height: 16.h),
                _buildCouponCard(),
              ],
            ),
          ),
        ),
        _buildBannerFooter(),
      ],
    );
  }

  Widget _bannerFieldLabel(String title, {bool optional = false}) {
    return RichText(
      text: TextSpan(
        text: title,
        style: TextStyle(
          fontSize: 12.5.sp,
          fontFamily: FontFamily.interSemiBold,
          fontWeight: FontWeight.w600,
          color: AppColors.authTextNavy,
        ),
        children: [
          if (optional)
            TextSpan(
              text: ' (optional)',
              style: TextStyle(
                fontSize: 12.sp,
                fontFamily: FontFamily.interRegular,
                fontWeight: FontWeight.w400,
                color: AppColors.primarySecondaryElementText,
              ),
            ),
        ],
      ),
    );
  }

  Widget _buildUploadBox() {
    final bool hasImage = _pickedImage != null;
    final bool hasImageError = _showBannerValidation && !hasImage;
    final String liveTitle = _titleCtrl.text.trim();
    final String liveDesc = _descCtrl.text.trim();
    final String liveCta = _ctaCtrl.text.trim();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        GestureDetector(
          onTap: _pickAndCropImage,
          child: hasImage
              ? ClipRRect(
                  borderRadius: BorderRadius.circular(14.r),
                  child: AspectRatio(
                    aspectRatio: 2 / 1,
                    child: Stack(
                      fit: StackFit.expand,
                      children: [
                        Image.file(_pickedImage!, fit: BoxFit.cover),
                        // Dark gradient overlay so preview text/CTA stay crisp
                        DecoratedBox(
                          decoration: BoxDecoration(
                            gradient: LinearGradient(
                              begin: Alignment.topCenter,
                              end: Alignment.bottomCenter,
                              colors: [
                                Colors.transparent,
                                AppColors.authTextNavy.withValues(alpha: 0.78),
                              ],
                              stops: const [0.35, 1.0],
                            ),
                          ),
                        ),
                        // Top-left Sponsored pill
                        Positioned(
                          left: 10.w,
                          top: 10.h,
                          child: Container(
                            padding: EdgeInsets.symmetric(
                              horizontal: 8.w,
                              vertical: 3.h,
                            ),
                            decoration: BoxDecoration(
                              color: AppColors.white.withValues(alpha: 0.92),
                              borderRadius: BorderRadius.circular(6.r),
                            ),
                            child: Text(
                              context.l10n.banner_sponsoredBadge,
                              style: TextStyle(
                                fontSize: 10.sp,
                                fontFamily: FontFamily.interSemiBold,
                                fontWeight: FontWeight.w600,
                                color: AppColors.authTextNavy,
                              ),
                            ),
                          ),
                        ),
                        // Top-right Change button pill
                        Positioned(
                          right: 10.w,
                          top: 10.h,
                          child: Container(
                            padding: EdgeInsets.symmetric(
                              horizontal: 10.w,
                              vertical: 5.h,
                            ),
                            decoration: BoxDecoration(
                              color: AppColors.authTextNavy
                                  .withValues(alpha: 0.75),
                              borderRadius: BorderRadius.circular(20.r),
                            ),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Icon(Icons.edit_rounded,
                                    size: 12.sp, color: AppColors.white),
                                SizedBox(width: 4.w),
                                Text(
                                  context.l10n.banner_changeButton,
                                  style: TextStyle(
                                    fontSize: 11.sp,
                                    fontFamily: FontFamily.interSemiBold,
                                    color: AppColors.white,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                        // Bottom text + CTA preview
                        Positioned(
                          left: 12.w,
                          right: 12.w,
                          bottom: 10.h,
                          child: Row(
                            crossAxisAlignment: CrossAxisAlignment.end,
                            children: [
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    if (liveTitle.isNotEmpty)
                                      Text(
                                        liveTitle,
                                        maxLines: 2,
                                        overflow: TextOverflow.ellipsis,
                                        style: TextStyle(
                                          fontSize: 13.5.sp,
                                          fontFamily: FontFamily.interBold,
                                          fontWeight: FontWeight.w700,
                                          color: AppColors.white,
                                          height: 1.2,
                                        ),
                                      ),
                                    if (liveDesc.isNotEmpty) ...[
                                      SizedBox(height: 2.h),
                                      Text(
                                        liveDesc,
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                        style: TextStyle(
                                          fontSize: 11.sp,
                                          fontFamily: FontFamily.interRegular,
                                          color: AppColors.white
                                              .withValues(alpha: 0.88),
                                        ),
                                      ),
                                    ],
                                  ],
                                ),
                              ),
                              if (_ctaType != 'none' && liveCta.isNotEmpty) ...[
                                SizedBox(width: 8.w),
                                Container(
                                  padding: EdgeInsets.symmetric(
                                    horizontal: 10.w,
                                    vertical: 5.h,
                                  ),
                                  decoration: BoxDecoration(
                                    color: _ctaType == 'whatsapp'
                                        ? const Color(0xFF16A34A)
                                        : AppColors.primaryDarkblue,
                                    borderRadius: BorderRadius.circular(20.r),
                                  ),
                                  child: Row(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      if (_ctaType == 'whatsapp') ...[
                                        SvgPicture.asset(
                                          Assets.svg.whatsapp,
                                          width: 12.sp,
                                          height: 12.sp,
                                          colorFilter: const ColorFilter.mode(
                                            AppColors.white,
                                            BlendMode.srcIn,
                                          ),
                                        ),
                                        SizedBox(width: 4.w),
                                      ],
                                      Text(
                                        liveCta,
                                        style: TextStyle(
                                          fontSize: 10.5.sp,
                                          fontFamily: FontFamily.interSemiBold,
                                          fontWeight: FontWeight.w600,
                                          color: AppColors.white,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ],
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                )
              : CustomPaint(
                  painter: _DashedBorderPainter(
                    color: hasImageError
                        ? AppColors.darkRed
                        : AppColors.primaryDarkblue.withValues(alpha: 0.40),
                    radius: 14.r,
                  ),
                  child: Container(
                    width: double.infinity,
                    constraints: BoxConstraints(minHeight: 148.h),
                    padding: EdgeInsets.symmetric(
                      horizontal: 14.w,
                      vertical: 14.h,
                    ),
                    decoration: BoxDecoration(
                      color: hasImageError
                          ? AppColors.darkRed.withValues(alpha: 0.05)
                          : ToggleThemeData.chatBackground,
                      borderRadius: BorderRadius.circular(14.r),
                    ),
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Container(
                          padding: EdgeInsets.all(11.w),
                          decoration: BoxDecoration(
                            color: hasImageError
                                ? AppColors.darkRed.withValues(alpha: 0.10)
                                : AppColors.primaryBackground,
                            shape: BoxShape.circle,
                          ),
                          child: Icon(
                            Icons.add_photo_alternate_outlined,
                            size: 24.sp,
                            color: hasImageError
                                ? AppColors.darkRed
                                : AppColors.primaryDarkblue,
                          ),
                        ),
                        SizedBox(height: 8.h),
                        Text(
                          context.l10n.banner_addBannerImage,
                          style: TextStyle(
                            fontSize: 13.5.sp,
                            fontFamily: FontFamily.interBold,
                            fontWeight: FontWeight.w700,
                            color: AppColors.authTextNavy,
                          ),
                        ),
                        SizedBox(height: 4.h),
                        Text(
                          '1005×480 px (or 670×320 px) • Ratio 2.09:1\nPNG/JPG • Keep text away from 16px corners',
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            fontSize: 11.sp,
                            height: 1.35,
                            fontFamily: FontFamily.interRegular,
                            color: AppColors.primarySecondaryElementText,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
        ),
        SizedBox(height: 6.h),
        Text(
          hasImageError
              ? context.l10n.banner_addImageToContinue
              : (hasImage
                  ? context.l10n.banner_livePreviewTapToChange
                  : context.l10n.banner_howBannerLooks),
          style: TextStyle(
            fontSize: hasImageError ? 12.sp : 11.5.sp,
            fontFamily: hasImageError
                ? FontFamily.interMedium
                : FontFamily.interRegular,
            color: hasImageError
                ? AppColors.darkRed
                : AppColors.primarySecondaryElementText,
          ),
        ),
      ],
    );
  }

  Widget _buildActionGrid() {
    return Column(
      children: [
        Row(
          children: [
            Expanded(
              child: _buildActionTile(
                type: 'website',
                title: context.l10n.banner_actionWebsiteTitle,
                subtitle: context.l10n.banner_actionWebsiteSubtitle,
                icon: Icons.language_rounded,
                iconColor: AppColors.primaryDarkblue,
                iconBg: AppColors.authIconBgCircle,
              ),
            ),
            SizedBox(width: 10.w),
            Expanded(
              child: _buildActionTile(
                type: 'whatsapp',
                title: context.l10n.banner_actionWhatsappTitle,
                subtitle: context.l10n.banner_actionWhatsappSubtitle,
                icon: Icons.chat_bubble_outline_rounded,
                svgAsset: Assets.svg.whatsapp,
                iconColor: const Color(0xFF16A34A),
                iconBg: AppColors.greenLight,
              ),
            ),
          ],
        ),
        SizedBox(height: 10.h),
        Row(
          children: [
            Expanded(
              child: _buildActionTile(
                type: 'phone',
                title: context.l10n.banner_actionPhoneTitle,
                subtitle: context.l10n.banner_actionPhoneSubtitle,
                icon: Icons.phone_in_talk_outlined,
                iconColor: AppColors.primaryDarkblue,
                iconBg: AppColors.authIconBgCircle,
              ),
            ),
            SizedBox(width: 10.w),
            Expanded(
              child: _buildActionTile(
                type: 'none',
                title: context.l10n.banner_actionDisplayOnlyTitle,
                subtitle: context.l10n.banner_actionDisplayOnlySubtitle,
                icon: Icons.visibility_outlined,
                iconColor: AppColors.primaryDarkblue,
                iconBg: AppColors.authIconBgCircle,
              ),
            ),
          ],
        ),
      ],
    );
  }

  Widget _buildActionTile({
    required String type,
    required String title,
    required String subtitle,
    required IconData icon,
    String? svgAsset,
    required Color iconColor,
    required Color iconBg,
  }) {
    final bool selected = _ctaType == type;
    return GestureDetector(
      onTap: () {
        setState(() {
          _ctaType = type;
          final currentCta = _ctaCtrl.text.trim();
          if (currentCta.isEmpty || _defaultCtaLabels.contains(currentCta)) {
            if (type == 'website') _ctaCtrl.text = 'Visit website';
            if (type == 'whatsapp') _ctaCtrl.text = 'Chat on WhatsApp';
            if (type == 'phone') _ctaCtrl.text = 'Call now';
          }
        });
      },
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 160),
        padding: EdgeInsets.symmetric(horizontal: 10.w, vertical: 10.h),
        decoration: BoxDecoration(
          color: selected
              ? AppColors.authIconBgCircle.withValues(alpha: 0.55)
              : AppColors.primaryBackground,
          borderRadius: BorderRadius.circular(14.r),
          border: Border.all(
            color: selected
                ? AppColors.primaryDarkblue
                : AppColors.textbordercolor,
            width: selected ? 1.5 : 1,
          ),
        ),
        child: Row(
          children: [
            Container(
              width: 30.w,
              height: 30.w,
              decoration: BoxDecoration(
                color: iconBg,
                shape: BoxShape.circle,
              ),
              child: svgAsset != null
                  ? Center(
                      child: SvgPicture.asset(
                        svgAsset,
                        width: 15.sp,
                        height: 15.sp,
                        colorFilter: ColorFilter.mode(
                          iconColor,
                          BlendMode.srcIn,
                        ),
                      ),
                    )
                  : Icon(icon, size: 16.sp, color: iconColor),
            ),
            SizedBox(width: 8.w),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    title,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: 12.5.sp,
                      fontFamily: FontFamily.interBold,
                      fontWeight: FontWeight.w700,
                      color: AppColors.authTextNavy,
                    ),
                  ),
                  Text(
                    subtitle,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: 10.5.sp,
                      fontFamily: FontFamily.interRegular,
                      color: AppColors.primarySecondaryElementText,
                    ),
                  ),
                ],
              ),
            ),
            if (selected) ...[
              SizedBox(width: 4.w),
              Icon(
                Icons.check_circle_rounded,
                size: 16.sp,
                color: AppColors.primaryDarkblue,
              ),
            ],
          ],
        ),
      ),
    );
  }

  Widget _buildActionFields() {
    if (_ctaType == 'none') {
      return Container(
        padding: EdgeInsets.symmetric(horizontal: 12.w, vertical: 12.h),
        decoration: BoxDecoration(
          color: AppColors.primaryBackground,
          borderRadius: BorderRadius.circular(12.r),
          border: Border.all(color: AppColors.textbordercolor),
        ),
        child: Row(
          children: [
            Icon(
              Icons.info_outline_rounded,
              size: 18.sp,
              color: AppColors.primaryDarkblue,
            ),
            SizedBox(width: 10.w),
            Expanded(
              child: Text(
                context.l10n.banner_displayOnlyInfo,
                style: TextStyle(
                  fontSize: 12.sp,
                  fontFamily: FontFamily.interRegular,
                  color: AppColors.primarySecondaryElementText,
                  height: 1.35,
                ),
              ),
            ),
          ],
        ),
      );
    }

    final destErr = _destinationErrorText();
    final List<String> suggestions = _ctaType == 'whatsapp'
        ? const ['Chat on WhatsApp', 'Enquire now', 'Book now']
        : (_ctaType == 'phone'
            ? const ['Call now', 'Enquire now', 'Book now']
            : const ['Visit website', 'Shop now', 'Learn more']);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (_ctaType == 'website') ...[
          _bannerFieldLabel(context.l10n.banner_websiteLinkLabel),
          SizedBox(height: 6.h),
          TextFormField(
            controller: _urlCtrl,
            keyboardType: TextInputType.url,
            onChanged: (_) => setState(() {}),
            style: TextStyle(
              fontSize: 13.5.sp,
              fontFamily: FontFamily.interMedium,
              color: AppColors.authTextNavy,
            ),
            decoration: _bannerInputDecoration(
              hint: 'yourshop.com',
              icon: Icons.link_rounded,
              hasError: destErr != null,
            ),
          ),
          SizedBox(height: 4.h),
          Text(
            destErr ?? context.l10n.banner_weAddHttps,
            style: TextStyle(
              fontSize: 11.5.sp,
              fontFamily: FontFamily.interRegular,
              color: destErr != null
                  ? AppColors.darkRed
                  : AppColors.primarySecondaryElementText,
            ),
          ),
        ] else ...[
          _bannerFieldLabel(
            _ctaType == 'whatsapp'
                ? context.l10n.banner_whatsappNumberLabel
                : context.l10n.banner_phoneNumberLabel,
          ),
          SizedBox(height: 6.h),
          _buildCountryPhoneField(hasError: destErr != null),
          if (destErr != null) ...[
            SizedBox(height: 4.h),
            Text(
              destErr,
              style: TextStyle(
                fontSize: 11.5.sp,
                fontFamily: FontFamily.interMedium,
                color: AppColors.darkRed,
              ),
            ),
          ],
          if (_ctaType == 'whatsapp') ...[
            SizedBox(height: 10.h),
            _bannerFieldLabel(context.l10n.banner_readyMessageLabel, optional: true),
            SizedBox(height: 6.h),
            TextFormField(
              controller: _waMessageCtrl,
              onChanged: (_) => setState(() {}),
              style: TextStyle(
                fontSize: 13.5.sp,
                fontFamily: FontFamily.interMedium,
                color: AppColors.authTextNavy,
              ),
              decoration: _bannerInputDecoration(
                hint: context.l10n.banner_readyMessageHint,
              ),
            ),
          ],
        ],
        SizedBox(height: 10.h),
        _bannerFieldLabel(context.l10n.banner_buttonTextLabel),
        SizedBox(height: 6.h),
        TextFormField(
          controller: _ctaCtrl,
          maxLength: 24,
          onChanged: (_) => setState(() {}),
          style: TextStyle(
            fontSize: 13.5.sp,
            fontFamily: FontFamily.interMedium,
            color: AppColors.authTextNavy,
          ),
          decoration: _bannerInputDecoration(
            hint: suggestions.first,
          ),
        ),
        SizedBox(height: 8.h),
        Wrap(
          spacing: 8.w,
          runSpacing: 8.h,
          children: suggestions.map((label) {
            final bool isSelected = _ctaCtrl.text.trim() == label;
            return GestureDetector(
              onTap: () => setState(() => _ctaCtrl.text = label),
              child: Container(
                padding: EdgeInsets.symmetric(horizontal: 12.w, vertical: 6.h),
                decoration: BoxDecoration(
                  color: isSelected
                      ? AppColors.authIconBgCircle
                      : AppColors.primaryBackground,
                  borderRadius: BorderRadius.circular(20.r),
                  border: Border.all(
                    color: isSelected
                        ? AppColors.primaryDarkblue
                        : AppColors.textbordercolor,
                  ),
                ),
                child: Text(
                  label,
                  style: TextStyle(
                    fontSize: 12.sp,
                    fontFamily: isSelected
                        ? FontFamily.interSemiBold
                        : FontFamily.interMedium,
                    fontWeight: isSelected ? FontWeight.w600 : FontWeight.w500,
                    color: isSelected
                        ? AppColors.primaryDarkblue
                        : AppColors.authTextNavy,
                  ),
                ),
              ),
            );
          }).toList(),
        ),
      ],
    );
  }

  Widget _buildCountryPhoneField({required bool hasError}) {
    final int maxDigits = _selectedDialCode == '+91' ? 10 : 15;
    return Container(
      height: 50.h,
      padding: EdgeInsets.symmetric(horizontal: 4.w),
      decoration: BoxDecoration(
        color: AppColors.primaryBackground,
        borderRadius: BorderRadius.circular(12.r),
        border: Border.all(
          color: hasError ? AppColors.darkRed : AppColors.textbordercolor,
          width: hasError ? 1.3 : 1,
        ),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          CountryCodePicker(
            onChanged: (country) {
              setState(() {
                _selectedDialCode = country.dialCode ?? '+91';
                _selectedCountryIso = country.code ?? 'IN';
              });
            },
            initialSelection: _selectedCountryIso,
            favorite: const ['+91', 'IN'],
            showFlagDialog: true,
            showFlagMain: true,
            flagWidth: 20.sp,
            textStyle: TextStyle(
              fontSize: 13.5.sp,
              color: AppColors.authTextNavy,
              fontWeight: FontWeight.w600,
              fontFamily: FontFamily.interMedium,
            ),
            dialogTextStyle: TextStyle(
              fontSize: 13.5.sp,
              color: AppColors.authTextNavy,
              fontFamily: FontFamily.interMedium,
            ),
            searchStyle: TextStyle(
              fontSize: 13.5.sp,
              color: AppColors.authTextNavy,
              fontFamily: FontFamily.interRegular,
            ),
            searchDecoration: InputDecoration(
              hintText: context.l10n.banner_searchCountryOrCode,
              prefixIcon: Icon(
                Icons.search_rounded,
                size: 18.sp,
                color: AppColors.primaryDarkblue,
              ),
              filled: true,
              fillColor: AppColors.primarySecondaryBackground,
              contentPadding:
                  EdgeInsets.symmetric(horizontal: 12.w, vertical: 10.h),
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(10.r),
                borderSide: const BorderSide(color: AppColors.textbordercolor),
              ),
              enabledBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(10.r),
                borderSide: const BorderSide(color: AppColors.textbordercolor),
              ),
              focusedBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(10.r),
                borderSide: const BorderSide(color: AppColors.primaryDarkblue),
              ),
            ),
            padding: EdgeInsets.symmetric(horizontal: 6.w),
            showCountryOnly: false,
            showOnlyCountryWhenClosed: false,
            alignLeft: false,
          ),
          Container(
            height: 24.h,
            width: 1.w,
            color: AppColors.textbordercolor,
          ),
          SizedBox(width: 10.w),
          Expanded(
            child: TextFormField(
              controller: _phoneCtrl,
              keyboardType: TextInputType.phone,
              onChanged: (_) => setState(() {}),
              inputFormatters: [
                FilteringTextInputFormatter.digitsOnly,
                LengthLimitingTextInputFormatter(maxDigits),
              ],
              style: TextStyle(
                fontSize: 13.5.sp,
                fontFamily: FontFamily.interMedium,
                color: AppColors.authTextNavy,
              ),
              decoration: InputDecoration(
                counterText: '',
                isDense: true,
                border: InputBorder.none,
                enabledBorder: InputBorder.none,
                focusedBorder: InputBorder.none,
                hintText: _selectedDialCode == '+91'
                    ? '98XXX XXXXX'
                    : context.l10n.banner_enterPhoneNumber,
                hintStyle: TextStyle(
                  fontSize: 13.sp,
                  color: AppColors.primaryThreeElementText,
                  fontFamily: FontFamily.interRegular,
                ),
                contentPadding: EdgeInsets.zero,
              ),
            ),
          ),
          SizedBox(width: 10.w),
        ],
      ),
    );
  }

  Widget _buildCouponCard() {
    if (Platform.isIOS) return const SizedBox.shrink();
    final pricing = widget.plan.pricing;
    return Container(
      padding: EdgeInsets.all(12.w),
      decoration: BoxDecoration(
        color: AppColors.white,
        borderRadius: BorderRadius.circular(14.r),
        border: Border.all(color: AppColors.textbordercolor),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(
                Icons.local_offer_outlined,
                size: 18.sp,
                color: ToggleThemeData.darkPurple,
              ),
              SizedBox(width: 6.w),
              Text(
                context.l10n.banner_applyCoupon,
                style: TextStyle(
                  fontSize: 13.5.sp,
                  fontFamily: FontFamily.interBold,
                  fontWeight: FontWeight.w700,
                  color: AppColors.authTextNavy,
                ),
              ),
            ],
          ),
          SizedBox(height: 10.h),
          if (_appliedCoupon != null)
            Container(
              padding: EdgeInsets.symmetric(horizontal: 12.w, vertical: 10.h),
              decoration: BoxDecoration(
                color: Colors.green.withValues(alpha: 0.08),
                borderRadius: BorderRadius.circular(10.r),
                border: Border.all(color: Colors.green.shade400),
              ),
              child: Row(
                children: [
                  const Icon(Icons.check_circle, color: Colors.green, size: 18),
                  SizedBox(width: 8.w),
                  Expanded(
                    child: Text(
                      context.l10n.banner_couponAppliedSaved(
                        _appliedCoupon!.code,
                        pricing.formatAmount(_appliedCoupon!.discountAmount),
                      ),
                      style: TextStyle(
                        fontSize: 12.sp,
                        fontWeight: FontWeight.w600,
                        color: Colors.green.shade800,
                      ),
                    ),
                  ),
                  TextButton(
                    onPressed: _removeCoupon,
                    child: Text(
                      context.l10n.common_remove,
                      style: const TextStyle(color: Colors.red),
                    ),
                  ),
                ],
              ),
            )
          else
            Row(
              children: [
                Expanded(
                  child: TextField(
                    controller: _couponCtrl,
                    textCapitalization: TextCapitalization.characters,
                    decoration: _bannerInputDecoration(
                      hint: context.l10n.banner_enterCouponCode,
                      icon: Icons.confirmation_number_outlined,
                    ),
                  ),
                ),
                SizedBox(width: 8.w),
                SizedBox(
                  height: 46.h,
                  child: ElevatedButton(
                    onPressed: _applyingCoupon
                        ? null
                        : () => _applyCouponCode(_couponCtrl.text),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: ToggleThemeData.darkPurple,
                      foregroundColor: AppColors.white,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(10.r),
                      ),
                    ),
                    child: _applyingCoupon
                        ? SizedBox(
                            width: 16.w,
                            height: 16.w,
                            child: const CircularProgressIndicator(
                              strokeWidth: 2,
                              color: Colors.white,
                            ),
                          )
                        : Text(context.l10n.safety_apply),
                  ),
                ),
              ],
            ),
          if (_loadingCoupons) ...[
            SizedBox(height: 10.h),
            const LinearProgressIndicator(minHeight: 2),
          ] else if (_eligibleCoupons.isNotEmpty) ...[
            SizedBox(height: 12.h),
            Text(
              context.l10n.walkiePlan_detailsAvailableCoupons,
              style: TextStyle(
                fontSize: 12.sp,
                fontFamily: FontFamily.interSemiBold,
                fontWeight: FontWeight.w600,
                color: AppColors.authTextNavy,
              ),
            ),
            SizedBox(height: 8.h),
            ..._eligibleCoupons.map((c) {
              final isApplied = _appliedCoupon?.code == c.code;
              final offerText = c.discountType == 'percentage'
                  ? '${c.discountValue.toStringAsFixed(0)}% OFF'
                  : '${pricing.formatAmount(c.discountValue)} OFF';
              return Container(
                margin: EdgeInsets.only(bottom: 8.h),
                padding: EdgeInsets.symmetric(horizontal: 10.w, vertical: 8.h),
                decoration: BoxDecoration(
                  color: isApplied
                      ? Colors.green.withValues(alpha: 0.06)
                      : AppColors.primaryBackground,
                  borderRadius: BorderRadius.circular(10.r),
                  border: Border.all(
                    color: isApplied
                        ? Colors.green.shade400
                        : AppColors.textbordercolor,
                  ),
                ),
                child: Row(
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            '${c.code}  •  $offerText',
                            style: TextStyle(
                              fontSize: 12.sp,
                              fontFamily: FontFamily.interBold,
                              fontWeight: FontWeight.w700,
                              color: AppColors.authTextNavy,
                            ),
                          ),
                          SizedBox(height: 2.h),
                          Text(
                            c.eligible
                                ? context.l10n.banner_saveOnPlan(
                                    pricing.formatAmount(c.discountAmount),
                                  )
                                : (c.reason ??
                                    context.l10n.banner_notEligibleForPlan),
                            style: TextStyle(
                              fontSize: 11.sp,
                              color: c.eligible
                                  ? Colors.green.shade700
                                  : Colors.grey.shade600,
                            ),
                          ),
                        ],
                      ),
                    ),
                    TextButton(
                      onPressed: (!c.eligible || isApplied || _applyingCoupon)
                          ? null
                          : () => _applyCouponCode(c.code),
                      child: Text(
                        isApplied
                            ? context.l10n.banner_appliedCheck
                            : context.l10n.safety_apply,
                        style: TextStyle(
                          fontWeight: FontWeight.w700,
                          color: isApplied
                              ? Colors.green
                              : (c.eligible
                                  ? ToggleThemeData.darkPurple
                                  : Colors.grey),
                        ),
                      ),
                    ),
                  ],
                ),
              );
            }),
          ],
        ],
      ),
    );
  }

  Widget _buildBannerFooter() {
    final pricing = widget.plan.pricing;
    final int locCount = _locationCount;
    final double baseForLocations = pricing.baseAmount * locCount;
    final double gstForLocations =
        baseForLocations * (pricing.gstPercent / 100.0);
    final double originalTotal = baseForLocations + gstForLocations;
    final double displayTotal =
        _appliedCoupon != null ? _appliedCoupon!.totalAmount : originalTotal;
    final bool ready = _isBannerStepReady;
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
          padding: EdgeInsets.symmetric(horizontal: 16.w, vertical: 10.h),
          child: Row(
            children: [
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Row(
                    children: [
                      Text(
                        pricing.formatAmount(displayTotal),
                        style: TextStyle(
                          fontSize: 18.sp,
                          fontFamily: FontFamily.interBold,
                          fontWeight: FontWeight.w800,
                          color: AppColors.authTextNavy,
                        ),
                      ),
                      if (_appliedCoupon != null) ...[
                        SizedBox(width: 6.w),
                        Text(
                          pricing.formatAmount(originalTotal),
                          style: TextStyle(
                            fontSize: 12.sp,
                            decoration: TextDecoration.lineThrough,
                            color: AppColors.primarySecondaryElementText,
                          ),
                        ),
                      ],
                    ],
                  ),
                  Text(
                    _appliedCoupon != null
                        ? '${_appliedCoupon!.code} applied • ${locCount > 1 ? '$locCount loc • ' : ''}${widget.plan.durationDays} days'
                        : '${locCount > 1 ? '$locCount locations • ' : ''}for ${widget.plan.durationDays} days',
                    style: TextStyle(
                      fontSize: 11.5.sp,
                      fontFamily: FontFamily.interRegular,
                      color: AppColors.primarySecondaryElementText,
                    ),
                  ),
                ],
              ),
              SizedBox(width: 16.w),
              Expanded(
                child: SizedBox(
                  height: 46.h,
                  child: ElevatedButton(
                    style: ElevatedButton.styleFrom(
                      backgroundColor: ready
                          ? AppColors.primaryDarkblue
                          : const Color(0xFFE2E0EC),
                      disabledBackgroundColor: _isSubmitting
                          ? AppColors.primaryDarkblue.withValues(alpha: 0.65)
                          : const Color(0xFFE2E0EC),
                      disabledForegroundColor: _isSubmitting
                          ? AppColors.white
                          : const Color(0xFF7B778F),
                      foregroundColor:
                          ready ? AppColors.white : const Color(0xFF7B778F),
                      elevation: 0,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(14.r),
                      ),
                    ),
                    onPressed: _isSubmitting ? null : _continueFromBanner,
                    child: _isSubmitting
                        ? Row(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              SizedBox(
                                width: 18.w,
                                height: 18.w,
                                child: const CircularProgressIndicator(
                                  strokeWidth: 2.2,
                                  color: AppColors.white,
                                ),
                              ),
                              SizedBox(width: 8.w),
                              Text(
                                context.l10n.att_processing,
                                style: TextStyle(
                                  fontSize: 14.sp,
                                  fontFamily: FontFamily.interBold,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                            ],
                          )
                        : Text(
                            context.l10n.banner_continueToPay,
                            style: TextStyle(
                              fontSize: 14.5.sp,
                              fontFamily: FontFamily.interBold,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  // ─── Shared bottom button ─────────────────────────────────────────────────
  Widget _buildBottomButton({
    required String label,
    required VoidCallback? onTap,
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
                disabledBackgroundColor: isLoading
                    ? AppColors.primaryDarkblue.withValues(alpha: 0.6)
                    : const Color(0xFFE2E0EC),
                disabledForegroundColor:
                    isLoading ? AppColors.white : const Color(0xFF7B778F),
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

  InputDecoration _bannerInputDecoration({
    required String hint,
    IconData? icon,
    String? prefixText,
    String? counter,
    bool hasError = false,
  }) {
    final BorderSide side = BorderSide(
      color: hasError ? AppColors.darkRed : AppColors.textbordercolor,
      width: hasError ? 1.3 : 1,
    );
    return InputDecoration(
      hintText: hint,
      hintStyle: TextStyle(
        fontSize: 13.sp,
        fontFamily: FontFamily.interRegular,
        color: AppColors.primaryThreeElementText,
      ),
      counterText: '',
      prefixIcon: prefixText != null
          ? SizedBox(
              width: 40.w,
              child: Center(
                child: Text(
                  prefixText,
                  style: TextStyle(
                    fontSize: 15.sp,
                    fontFamily: FontFamily.interSemiBold,
                    fontWeight: FontWeight.w600,
                    color: AppColors.primaryDarkblue,
                  ),
                ),
              ),
            )
          : (icon != null
              ? Icon(icon, size: 18.sp, color: AppColors.primaryDarkblue)
              : null),
      suffixIcon: counter != null
          ? Padding(
              padding: EdgeInsets.only(right: 12.w),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Text(
                    counter,
                    style: TextStyle(
                      fontSize: 11.5.sp,
                      fontFamily: FontFamily.interRegular,
                      color: AppColors.primarySecondaryElementText,
                    ),
                  ),
                ],
              ),
            )
          : null,
      filled: true,
      fillColor: AppColors.primaryBackground,
      contentPadding: EdgeInsets.symmetric(horizontal: 14.w, vertical: 13.h),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12.r),
        borderSide: side,
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12.r),
        borderSide: side,
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12.r),
        borderSide: BorderSide(
          color: hasError ? AppColors.darkRed : AppColors.primaryDarkblue,
          width: 1.5,
        ),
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
class _PayConfirmSheet extends StatefulWidget {
  final BannerPlanModel plan;
  final int selectedSlot;
  final int locationCount;
  final double baseAmount;
  final double gstAmount;
  final double totalPayable;
  final String? appleProductId;
  final String startDate;
  final String endDate;
  final File? pickedImage;
  final UserBannerAdModel? renewBanner;
  final bool isSubmitting;
  final VoidCallback onPay;

  const _PayConfirmSheet({
    required this.plan,
    required this.selectedSlot,
    required this.locationCount,
    required this.baseAmount,
    required this.gstAmount,
    required this.totalPayable,
    this.appleProductId,
    required this.startDate,
    required this.endDate,
    this.pickedImage,
    this.renewBanner,
    required this.isSubmitting,
    required this.onPay,
  });

  @override
  State<_PayConfirmSheet> createState() => _PayConfirmSheetState();
}

class _PayConfirmSheetState extends State<_PayConfirmSheet> {
  String? _appleStorePrice;
  double? _appleStoreRawPrice;
  String? _appleStoreCurrency;
  bool _restoringApple = false;

  @override
  void initState() {
    super.initState();
    if (Platform.isIOS) {
      _loadAppleStorePrice();
    }
  }

  Future<void> _loadAppleStorePrice() async {
    try {
      final prod = await AppleIapService.instance.fetchProduct(
        widget.appleProductId ?? 'com.fg.fgtracker.banner.ad',
      );
      if (mounted && prod != null && prod.price.trim().isNotEmpty) {
        setState(() {
          _appleStorePrice = prod.price;
          _appleStoreRawPrice = prod.rawPrice;
          _appleStoreCurrency = prod.currencyCode;
        });
      }
    } catch (_) {
      // Keep plan pricing fallback if StoreKit product metadata is unavailable
    }
  }

  Future<void> _restoreApplePurchases() async {
    if (_restoringApple) return;
    setState(() => _restoringApple = true);
    try {
      final restored = await AppleIapService.instance.restorePurchases();
      if (!mounted) return;
      if (restored.isEmpty) {
        await BannerStatusDialog.showInfo(
          context,
          title: context.l10n.walkiePlan_restorePurchases,
          message: 'No previous App Store purchases found to restore.',
        );
      } else {
        await BannerStatusDialog.showSuccess(
          context,
          title: context.l10n.walkiePlan_restorePurchases,
          message: 'Restored ${restored.length} purchase(s) successfully.',
        );
      }
    } catch (e) {
      if (mounted) {
        await BannerStatusDialog.showError(
          context,
          title: 'Restore Failed',
          message: e,
        );
      }
    } finally {
      if (mounted) setState(() => _restoringApple = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final p = widget.plan.pricing;
    final String displayTotal = Platform.isIOS
        ? (_appleStorePrice != null
            ? (widget.locationCount > 1 && _appleStoreRawPrice != null
                ? '${(_appleStoreRawPrice! * widget.locationCount).toStringAsFixed(2)} ${_appleStoreCurrency ?? ''} ($_appleStorePrice × ${widget.locationCount})'
                    .trim()
                : _appleStorePrice!)
            : p.formatAmount(widget.totalPayable))
        : p.formatAmount(widget.totalPayable);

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
                    context.l10n.banner_confirmAndPayTitle,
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
              if (widget.pickedImage != null)
                ClipRRect(
                  borderRadius: BorderRadius.circular(12.r),
                  child: Image.file(
                    widget.pickedImage!,
                    width: double.infinity,
                    height: 90.h,
                    fit: BoxFit.cover,
                  ),
                )
              else if (widget.renewBanner != null &&
                  widget.renewBanner!.resolvedImageUrl.isNotEmpty)
                ClipRRect(
                  borderRadius: BorderRadius.circular(12.r),
                  child: CachedNetworkImage(
                    imageUrl: widget.renewBanner!.resolvedImageUrl,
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
              _summaryRow(context.l10n.banner_stepPlan, widget.plan.name),
              SizedBox(height: 6.h),
              _summaryRow(
                context.l10n.banner_homeSlideLabel,
                context.l10n.banner_slideOnly(widget.selectedSlot),
              ),
              SizedBox(height: 6.h),
              _summaryRow(
                context.l10n.banner_runsLabel,
                '${widget.startDate} – ${widget.endDate}',
              ),

              SizedBox(height: 10.h),
              Divider(height: 1, color: ToggleThemeData.GreyShade),
              SizedBox(height: 10.h),

              if (Platform.isIOS) ...[
                // Apple In-App Purchase details card (matching Walkie-Talkie / Attendance)
                Container(
                  width: double.infinity,
                  padding: EdgeInsets.all(12.w),
                  decoration: BoxDecoration(
                    color: AppColors.white,
                    borderRadius: BorderRadius.circular(12.r),
                    border: Border.all(color: AppColors.textbordercolor),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Icon(
                            Icons.apple_rounded,
                            size: 22.sp,
                            color: Colors.black87,
                          ),
                          SizedBox(width: 8.w),
                          Expanded(
                            child: Text(
                              context.l10n.walkiePlan_appleIap,
                              style: TextStyle(
                                fontSize: 13.5.sp,
                                fontFamily: FontFamily.interSemiBold,
                                fontWeight: FontWeight.w600,
                                color: AppColors.authTextNavy,
                              ),
                            ),
                          ),
                          TextButton(
                            onPressed:
                                _restoringApple ? null : _restoreApplePurchases,
                            style: TextButton.styleFrom(
                              padding: EdgeInsets.symmetric(horizontal: 8.w),
                              minimumSize: Size.zero,
                              tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                            ),
                            child: Text(
                              _restoringApple
                                  ? 'Restoring...'
                                  : context.l10n.walkiePlan_restorePurchases,
                              style: TextStyle(fontSize: 12.sp),
                            ),
                          ),
                        ],
                      ),
                      SizedBox(height: 6.h),
                      Text(
                        context.l10n.walkiePlan_appleIapDisclaimer,
                        style: TextStyle(
                          fontSize: 11.5.sp,
                          fontFamily: FontFamily.interRegular,
                          color: AppColors.primarySecondaryElementText,
                          height: 1.35,
                        ),
                      ),
                    ],
                  ),
                ),
                SizedBox(height: 10.h),
              ] else ...[
                // Payment rows (Android / Razorpay)
                _summaryRow(
                  widget.locationCount > 1
                      ? '${context.l10n.banner_planSubtotal} (×${widget.locationCount})'
                      : context.l10n.banner_planSubtotal,
                  p.formatAmount(widget.baseAmount),
                ),
                SizedBox(height: 6.h),
                _summaryRow(
                  context.l10n.banner_gstPercentLabel(
                    p.gstPercent.toStringAsFixed(0),
                  ),
                  p.formatAmount(widget.gstAmount),
                ),
                SizedBox(height: 10.h),
              ],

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
                      context.l10n.banner_totalPayable,
                      style: TextStyle(
                        fontSize: 14.sp,
                        fontFamily: FontFamily.interBold,
                        fontWeight: FontWeight.w700,
                        color: AppColors.authTextNavy,
                      ),
                    ),
                    Text(
                      displayTotal,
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
                  onPressed: widget.isSubmitting ? null : widget.onPay,
                  child: widget.isSubmitting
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
                            Icon(
                              Platform.isIOS
                                  ? Icons.apple_rounded
                                  : Icons.lock_outline_rounded,
                              size: 18.sp,
                            ),
                            SizedBox(width: 8.w),
                            Text(
                              context.l10n.banner_payAndSubmit(displayTotal),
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
                  Platform.isIOS
                      ? 'Apple In-App Purchase • Track in My Ads'
                      : context.l10n.banner_securePaymentTrackMyAds,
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

class _DashedBorderPainter extends CustomPainter {
  final Color color;
  final double radius;

  const _DashedBorderPainter({
    required this.color,
    required this.radius,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final Paint paint = Paint()
      ..color = color
      ..strokeWidth = 1.2
      ..style = PaintingStyle.stroke;

    final RRect rrect = RRect.fromRectAndRadius(
      Offset.zero & size,
      Radius.circular(radius),
    );
    final Path path = Path()..addRRect(rrect);

    const double dashWidth = 5.0;
    const double dashSpace = 4.0;
    for (final ui.PathMetric metric in path.computeMetrics()) {
      double distance = 0;
      while (distance < metric.length) {
        final double next = (distance + dashWidth).clamp(0, metric.length);
        canvas.drawPath(metric.extractPath(distance, next), paint);
        distance += dashWidth + dashSpace;
      }
    }
  }

  @override
  bool shouldRepaint(covariant _DashedBorderPainter oldDelegate) {
    return oldDelegate.color != color || oldDelegate.radius != radius;
  }
}
