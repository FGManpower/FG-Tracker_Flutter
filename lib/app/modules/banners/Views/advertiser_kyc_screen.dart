import 'dart:io';

import 'package:file_picker/file_picker.dart';
import 'package:fgtracker/app/Core/values/colors.dart';
import 'package:fgtracker/app/Data/Repositories/banner_Repo.dart';
import 'package:fgtracker/app/Model/paid_banner_models.dart';
import 'package:fgtracker/app/config/themes_data.dart';
import 'package:fgtracker/app/global_widget/app_back_button.dart';
import 'package:fgtracker/app/modules/banners/Widgets/advertiser_kyc_widgets.dart';
import 'package:fgtracker/gen/fonts.gen.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:fluttertoast/fluttertoast.dart';
import 'package:pin_code_fields/pin_code_fields.dart';

class AdvertiserKycScreen extends StatefulWidget {
  final BannerKycStatusResponse initialStatus;

  const AdvertiserKycScreen({super.key, required this.initialStatus});

  @override
  State<AdvertiserKycScreen> createState() => _AdvertiserKycScreenState();
}

class _AdvertiserKycScreenState extends State<AdvertiserKycScreen> {
  late BannerKycStatusResponse _status = widget.initialStatus;
  String _selectedTab = 'personal'; // 'personal' | 'business' | 'politician'
  bool _submitting = false;
  String? _errorMessage;

  // Personal PAN
  final _panCtrl = TextEditingController();

  // Business GSTIN
  final _gstCtrl = TextEditingController();

  // International ID / Business Doc
  final _intlNameCtrl = TextEditingController();
  final _intlBizCtrl = TextEditingController();
  String _intlType = 'personal';
  File? _intlDocFile;

  // Politician Aadhaar + MCMC
  final _aadhaarCtrl = TextEditingController();
  final _otpCtrl = TextEditingController();
  final _constituencyCtrl = TextEditingController();
  final _partyCtrl = TextEditingController();
  String? _aadhaarRefId;
  String? _aadhaarLast4;
  File? _mcmcFile;

  @override
  void initState() {
    super.initState();
    _gstCtrl.addListener(_onFieldChanged);
    _aadhaarCtrl.addListener(_onFieldChanged);
    _otpCtrl.addListener(_onFieldChanged);
    _constituencyCtrl.addListener(_onFieldChanged);
  }

  void _onFieldChanged() {
    if (mounted) setState(() {});
  }

  @override
  void dispose() {
    _gstCtrl.removeListener(_onFieldChanged);
    _aadhaarCtrl.removeListener(_onFieldChanged);
    _otpCtrl.removeListener(_onFieldChanged);
    _constituencyCtrl.removeListener(_onFieldChanged);
    _gstCtrl.dispose();
    _panCtrl.dispose();
    _intlNameCtrl.dispose();
    _intlBizCtrl.dispose();
    _aadhaarCtrl.dispose();
    _otpCtrl.dispose();
    _constituencyCtrl.dispose();
    _partyCtrl.dispose();
    super.dispose();
  }

  Future<void> _refreshStatus() async {
    try {
      final latest = await BannerRepo.getKycStatus();
      if (mounted) {
        setState(() => _status = latest);
        if (latest.isVerified) {
          Navigator.pop(context, true);
        }
      }
    } catch (e) {
      Fluttertoast.showToast(msg: e.toString());
    }
  }

  Future<void> _verifyPan() async {
    FocusScope.of(context).unfocus();
    final pan = _panCtrl.text.trim().toUpperCase();
    if (!RegExp(r'^[A-Z]{5}[0-9]{4}[A-Z]{1}$').hasMatch(pan)) {
      setState(() => _errorMessage = 'Enter a valid 10-character PAN (e.g. ABCDE1234F)');
      Fluttertoast.showToast(msg: 'Enter a valid 10-character PAN');
      return;
    }
    setState(() {
      _submitting = true;
      _errorMessage = null;
    });
    try {
      await BannerRepo.verifyPersonalPan(pan);
      Fluttertoast.showToast(msg: 'Personal PAN verified!');
      if (mounted) Navigator.pop(context, true);
    } catch (e) {
      if (mounted) setState(() => _errorMessage = e.toString());
      Fluttertoast.showToast(msg: e.toString());
    } finally {
      if (mounted) setState(() => _submitting = false);
    }
  }

  Future<void> _pickIntlDoc() async {
    final result = await FilePicker.pickFiles(
      type: FileType.custom,
      allowedExtensions: ['jpg', 'jpeg', 'png', 'webp', 'pdf'],
    );
    if (result != null && result.files.single.path != null && mounted) {
      setState(() => _intlDocFile = File(result.files.single.path!));
    }
  }

  Future<void> _submitIntlKyc() async {
    FocusScope.of(context).unfocus();
    if (_intlNameCtrl.text.trim().isEmpty) {
      setState(() => _errorMessage = 'Full name is required');
      return;
    }
    if (_intlDocFile == null) {
      setState(() => _errorMessage = 'Please upload your ID or Business document');
      return;
    }
    setState(() {
      _submitting = true;
      _errorMessage = null;
    });
    try {
      await BannerRepo.submitInternationalKyc(
        advertiserType: _intlType,
        fullName: _intlNameCtrl.text.trim(),
        businessName: _intlBizCtrl.text.trim(),
        docFile: _intlDocFile!,
      );
      Fluttertoast.showToast(msg: 'Submitted for Admin approval!');
      await _refreshStatus();
    } catch (e) {
      if (mounted) setState(() => _errorMessage = e.toString());
      Fluttertoast.showToast(msg: e.toString());
    } finally {
      if (mounted) setState(() => _submitting = false);
    }
  }

  Future<void> _verifyGstin() async {
    FocusScope.of(context).unfocus();
    final gst = _gstCtrl.text.trim().toUpperCase();
    if (gst.length != 15) {
      setState(() => _errorMessage = 'Enter a valid 15-character GSTIN');
      Fluttertoast.showToast(msg: 'Enter a valid 15-character GSTIN');
      return;
    }
    setState(() {
      _submitting = true;
      _errorMessage = null;
    });
    try {
      await BannerRepo.verifyBusinessGstin(gst);
      Fluttertoast.showToast(msg: 'Business GSTIN verified!');
      if (mounted) Navigator.pop(context, true);
    } catch (e) {
      if (mounted) setState(() => _errorMessage = e.toString());
      Fluttertoast.showToast(msg: e.toString());
    } finally {
      if (mounted) setState(() => _submitting = false);
    }
  }

  Future<void> _sendAadhaarOtp() async {
    FocusScope.of(context).unfocus();
    final digits = _aadhaarCtrl.text.replaceAll(RegExp(r'\D'), '');
    if (digits.length != 12) {
      setState(() => _errorMessage = 'Enter a valid 12-digit Aadhaar number');
      Fluttertoast.showToast(msg: 'Enter a valid 12-digit Aadhaar number');
      return;
    }
    setState(() {
      _submitting = true;
      _errorMessage = null;
    });
    try {
      final res = await BannerRepo.sendPoliticianAadhaarOtp(digits);
      final ref = res['refId']?.toString();
      if (ref == null || ref.isEmpty) {
        throw Exception(
          res['message']?.toString() ?? 'Failed to receive OTP reference ID',
        );
      }
      if (mounted) {
        setState(() {
          _aadhaarRefId = ref;
          _aadhaarLast4 = digits.substring(8);
        });
        Fluttertoast.showToast(
          msg: res['message']?.toString() ?? 'OTP sent to Aadhaar mobile',
        );
      }
    } catch (e) {
      if (mounted) setState(() => _errorMessage = e.toString());
      Fluttertoast.showToast(msg: e.toString());
    } finally {
      if (mounted) setState(() => _submitting = false);
    }
  }

  Future<void> _pickMcmcFile() async {
    final result = await FilePicker.pickFiles(
      type: FileType.custom,
      allowedExtensions: ['jpg', 'jpeg', 'png', 'webp', 'pdf'],
    );
    if (result != null && result.files.single.path != null && mounted) {
      setState(() => _mcmcFile = File(result.files.single.path!));
    }
  }

  Future<void> _verifyPolitician() async {
    if (_aadhaarRefId == null || _otpCtrl.text.trim().isEmpty) {
      Fluttertoast.showToast(msg: 'Please send and enter Aadhaar OTP');
      return;
    }
    if (_constituencyCtrl.text.trim().isEmpty) {
      Fluttertoast.showToast(msg: 'Election / Constituency name is required');
      return;
    }
    if (_mcmcFile == null) {
      Fluttertoast.showToast(
        msg: 'Please upload MCMC Pre-Certification document',
      );
      return;
    }

    setState(() => _submitting = true);
    try {
      await BannerRepo.verifyPoliticianAadhaarAndMcmc(
        refId: _aadhaarRefId!,
        otp: _otpCtrl.text.trim(),
        aadhaarLast4: _aadhaarLast4 ?? 'XXXX',
        constituency: _constituencyCtrl.text.trim(),
        partyName: _partyCtrl.text.trim(),
        mcmcFile: _mcmcFile!,
      );
      Fluttertoast.showToast(
        msg: 'Submitted! Pending Admin MCMC verification.',
      );
      await _refreshStatus();
    } catch (e) {
      Fluttertoast.showToast(msg: e.toString());
    } finally {
      if (mounted) setState(() => _submitting = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final profile = _status.profile;
    final isPending = profile != null && profile.verificationStatus == 'pending';
    final isBusiness = _selectedTab == 'business';

    return Scaffold(
      backgroundColor: Colors.white,
      appBar: _buildAppBar(),
      body: SafeArea(
        top: false,
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 520),
            child: Column(
              children: [
                Expanded(
                  child: SingleChildScrollView(
                    keyboardDismissBehavior:
                        ScrollViewKeyboardDismissBehavior.onDrag,
                    padding: EdgeInsets.fromLTRB(
                      18.w.clamp(14.0, 24.0),
                      14.h.clamp(10.0, 18.0),
                      18.w.clamp(14.0, 24.0),
                      14.h.clamp(10.0, 18.0),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        if (isPending) ...[
                          _buildPendingCard(),
                          SizedBox(height: 14.h),
                        ],
                        if (profile != null &&
                            profile.verificationStatus == 'rejected') ...[
                          _buildRejectedCard(profile.rejectionReason),
                          SizedBox(height: 14.h),
                        ],
                        _buildHeaderCopy(isBusiness),
                        SizedBox(height: 16.h),
                        if (_status.isIndian) ...[
                          Row(
                            children: [
                              Expanded(
                                child: ChoiceChip(
                                  label: const Center(child: Text('Personal (PAN)')),
                                  selected: _selectedTab == 'personal',
                                  onSelected: (_) => setState(() {
                                    _selectedTab = 'personal';
                                    _errorMessage = null;
                                  }),
                                ),
                              ),
                              SizedBox(width: 6.w),
                              Expanded(
                                child: ChoiceChip(
                                  label: const Center(child: Text('Business (GST)')),
                                  selected: _selectedTab == 'business',
                                  onSelected: (_) => setState(() {
                                    _selectedTab = 'business';
                                    _errorMessage = null;
                                  }),
                                ),
                              ),
                              SizedBox(width: 6.w),
                              Expanded(
                                child: ChoiceChip(
                                  label: const Center(child: Text('Politics')),
                                  selected: _selectedTab == 'politician',
                                  onSelected: (_) => setState(() {
                                    _selectedTab = 'politician';
                                    _errorMessage = null;
                                  }),
                                ),
                              ),
                            ],
                          ),
                          SizedBox(height: 18.h),
                          if (_errorMessage != null && _errorMessage!.isNotEmpty) ...[
                            _buildErrorBanner(),
                          ],
                          if (_selectedTab == 'personal')
                            _buildPersonalPanForm()
                          else if (isBusiness)
                            _buildBusinessForm()
                          else
                            _buildPoliticianForm(),
                        ] else ...[
                          if (_errorMessage != null && _errorMessage!.isNotEmpty)
                            _buildErrorBanner(),
                          _buildInternationalForm(),
                        ],
                      ],
                    ),
                  ),
                ),
                if (_status.isIndian &&
                    (_selectedTab == 'business' || _selectedTab == 'politician'))
                  _buildPinnedBottomBar(isBusiness),
              ],
            ),
          ),
        ),
      ),
    );
  }

  PreferredSizeWidget _buildAppBar() {
    return AppBar(
      backgroundColor: ToggleThemeData.darkPurple,
      elevation: 4,
      centerTitle: false,
      scrolledUnderElevation: 4,
      surfaceTintColor: AppBarStyle.surfaceTintColor,
      toolbarHeight: 64.h.clamp(58.0, 72.0),
      automaticallyImplyLeading: false,
      leadingWidth: AppBarStyle.leadingWidth,
      leading: AppBarStyle.leading(onTap: () => Navigator.pop(context)),
      title: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Text(
            'Advertiser Verification',
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              fontSize: 18.sp,
              fontFamily: FontFamily.interBold,
              fontWeight: FontWeight.w700,
              color: AppColors.white,
            ),
          ),
          SizedBox(height: 1.h),
          Text(
            'Business GSTIN or Political KYC',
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

  Widget _buildHeaderCopy(bool isBusiness) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          isBusiness ? 'ADVERTISER VERIFICATION' : 'POLITICIAN OR PARTY',
          style: TextStyle(
            fontSize: 11.sp.clamp(10.0, 12.0),
            letterSpacing: 1.0,
            fontFamily: FontFamily.interBold,
            fontWeight: FontWeight.w700,
            color: KycColors.primary,
          ),
        ),
        SizedBox(height: 6.h),
        Text(
          isBusiness ? "Who's running\nthis ad?" : 'Two quick checks',
          style: TextStyle(
            fontSize: 21.sp.clamp(19.0, 24.0),
            height: 1.2,
            fontFamily: FontFamily.interBold,
            fontWeight: FontWeight.w800,
            color: KycColors.darkInk,
          ),
        ),
        if (!isBusiness) ...[
          SizedBox(height: 6.h),
          Text(
            'Required for election-related ads.',
            style: TextStyle(
              fontSize: 12.5.sp.clamp(11.5, 14.0),
              fontFamily: FontFamily.interRegular,
              color: KycColors.muted,
            ),
          ),
        ],
      ],
    );
  }

  Widget _buildPendingCard() {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: KycColors.warningBg,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: KycColors.warningText.withValues(alpha: 0.25)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'KYC Pending Admin Approval',
            style: TextStyle(
              fontSize: 15,
              fontFamily: FontFamily.interBold,
              fontWeight: FontWeight.w700,
              color: KycColors.warningText,
            ),
          ),
          const SizedBox(height: 6),
          const Text(
            'Your Aadhaar & MCMC certificate have been submitted. Once Admin approves, you can book political banner ads.',
            style: TextStyle(
              fontSize: 13,
              fontFamily: FontFamily.interRegular,
              color: KycColors.darkInk,
            ),
          ),
          const SizedBox(height: 10),
          OutlinedButton(
            onPressed: _refreshStatus,
            style: OutlinedButton.styleFrom(
              foregroundColor: KycColors.primary,
              side: const BorderSide(color: KycColors.primary, width: 1.5),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(24),
              ),
              minimumSize: const Size(0, 44),
            ),
            child: const Text(
              'Refresh Status',
              style: TextStyle(
                fontFamily: FontFamily.interSemiBold,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildRejectedCard(String? reason) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: KycColors.pdfBadgeBg,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: KycColors.error.withValues(alpha: 0.25)),
      ),
      child: Text(
        'Previous KYC Rejected: ${reason ?? 'Please resubmit valid details'}',
        style: const TextStyle(
          fontSize: 13,
          fontFamily: FontFamily.interMedium,
          color: KycColors.error,
        ),
      ),
    );
  }

  Widget _buildInlineError(String message) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: KycColors.pdfBadgeBg,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: KycColors.error.withValues(alpha: 0.25)),
      ),
      child: Row(
        children: [
          const Icon(Icons.error_outline, color: KycColors.error, size: 18),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              message,
              style: const TextStyle(
                color: KycColors.error,
                fontSize: 12.5,
                fontFamily: FontFamily.interMedium,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildErrorBanner() {
    return Container(
      width: double.infinity,
      padding: EdgeInsets.all(12.w),
      margin: EdgeInsets.only(bottom: 12.h),
      decoration: BoxDecoration(
        color: Colors.red.shade50,
        borderRadius: BorderRadius.circular(10.r),
        border: Border.all(color: Colors.red.shade200),
      ),
      child: Row(
        children: [
          Icon(Icons.error_outline, color: Colors.red.shade700, size: 18.sp),
          SizedBox(width: 8.w),
          Expanded(
            child: Text(
              _errorMessage!,
              style: TextStyle(color: Colors.red.shade800, fontSize: 12.sp),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildPersonalPanForm() {
    return Container(
      padding: EdgeInsets.all(16.w),
      decoration: BoxDecoration(
        color: AppColors.white,
        borderRadius: BorderRadius.circular(14.r),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Advertise without GST! Verify your Personal PAN Card via Cashfree Secure ID (Instant).',
          ),
          SizedBox(height: 12.h),
          TextField(
            controller: _panCtrl,
            textCapitalization: TextCapitalization.characters,
            maxLength: 10,
            decoration: const InputDecoration(
              labelText: '10-Character PAN Number *',
              border: OutlineInputBorder(),
            ),
          ),
          SizedBox(height: 12.h),
          SizedBox(
            width: double.infinity,
            height: 46.h,
            child: ElevatedButton(
              style: ElevatedButton.styleFrom(
                backgroundColor: AppColors.primaryDarkblue,
                foregroundColor: AppColors.white,
              ),
              onPressed: _submitting ? null : _verifyPan,
              child: _submitting
                  ? const CircularProgressIndicator(color: Colors.white)
                  : const Text('Verify PAN & Continue'),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildInternationalForm() {
    return Container(
      padding: EdgeInsets.all(16.w),
      decoration: BoxDecoration(
        color: AppColors.white,
        borderRadius: BorderRadius.circular(14.r),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'International Advertiser Verification: Upload your Government ID or Business Registration for Admin review.',
          ),
          SizedBox(height: 12.h),
          Row(
            children: [
              Expanded(
                child: ChoiceChip(
                  label: const Center(child: Text('Personal')),
                  selected: _intlType == 'personal',
                  onSelected: (_) => setState(() => _intlType = 'personal'),
                ),
              ),
              SizedBox(width: 8.w),
              Expanded(
                child: ChoiceChip(
                  label: const Center(child: Text('Business')),
                  selected: _intlType == 'business',
                  onSelected: (_) => setState(() => _intlType = 'business'),
                ),
              ),
            ],
          ),
          SizedBox(height: 12.h),
          TextField(
            controller: _intlNameCtrl,
            decoration: const InputDecoration(
              labelText: 'Full Name *',
              border: OutlineInputBorder(),
            ),
          ),
          if (_intlType == 'business') ...[
            SizedBox(height: 10.h),
            TextField(
              controller: _intlBizCtrl,
              decoration: const InputDecoration(
                labelText: 'Business / Company Name',
                border: OutlineInputBorder(),
              ),
            ),
          ],
          SizedBox(height: 10.h),
          OutlinedButton.icon(
            onPressed: _pickIntlDoc,
            icon: const Icon(Icons.upload_file),
            label: Text(
              _intlDocFile != null
                  ? 'Selected: ${_intlDocFile!.path.split(Platform.pathSeparator).last}'
                  : 'Upload Passport / ID / Business Doc *',
            ),
          ),
          SizedBox(height: 14.h),
          SizedBox(
            width: double.infinity,
            height: 46.h,
            child: ElevatedButton(
              style: ElevatedButton.styleFrom(
                backgroundColor: AppColors.primaryDarkblue,
                foregroundColor: AppColors.white,
              ),
              onPressed: _submitting ? null : _submitIntlKyc,
              child: _submitting
                  ? const CircularProgressIndicator(color: Colors.white)
                  : const Text('Submit for Admin Approval'),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildBusinessForm() {
    final hasError = _errorMessage != null && _errorMessage!.isNotEmpty;
    final preview = GstinPreviewData.fromText(_gstCtrl.text);
    final isComplete = preview.length == 15;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Enter your GSTIN',
          style: TextStyle(
            fontSize: 13.sp.clamp(12.0, 14.0),
            fontFamily: FontFamily.interBold,
            fontWeight: FontWeight.w700,
            color: KycColors.darkInk,
          ),
        ),
        SizedBox(height: 6.h),
        TextField(
          controller: _gstCtrl,
          textCapitalization: TextCapitalization.characters,
          maxLength: 15,
          inputFormatters: [
            _UpperCaseFormatter(),
            LengthLimitingTextInputFormatter(15),
          ],
          style: TextStyle(
            fontSize: 18.sp.clamp(16.0, 21.0),
            letterSpacing: 1.6,
            fontFamily: FontFamily.interBold,
            fontWeight: FontWeight.w700,
            color: KycColors.darkInk,
          ),
          decoration: InputDecoration(
            hintText: '24AAAGM0289C1ZP',
            hintStyle: TextStyle(
              fontSize: 18.sp.clamp(16.0, 21.0),
              letterSpacing: 1.6,
              fontFamily: FontFamily.interBold,
              fontWeight: FontWeight.w700,
              color: KycColors.upcomingText.withValues(alpha: 0.45),
            ),
            counterText: '',
            isDense: true,
            contentPadding: EdgeInsets.symmetric(vertical: 8.h),
            enabledBorder: UnderlineInputBorder(
              borderSide: BorderSide(
                color: hasError ? KycColors.error : KycColors.primary,
                width: 2,
              ),
            ),
            focusedBorder: UnderlineInputBorder(
              borderSide: BorderSide(
                color: hasError ? KycColors.error : KycColors.primary,
                width: 2,
              ),
            ),
          ),
        ),
        if (hasError) ...[
          SizedBox(height: 6.h),
          Text(
            _errorMessage!,
            style: TextStyle(
              fontSize: 12.sp.clamp(11.0, 13.0),
              fontFamily: FontFamily.interMedium,
              color: KycColors.error,
            ),
          ),
        ],
        SizedBox(height: 12.h),
        Wrap(
          spacing: 8.w,
          runSpacing: 8.h,
          children: [
            if (preview.stateChip != null)
              _buildInfoChip(preview.stateChip!, success: false),
            if (preview.panChip != null)
              _buildInfoChip(preview.panChip!, success: false),
            _buildInfoChip(
              isComplete ? '15/15 ✓' : '${preview.length}/15',
              success: isComplete,
            ),
          ],
        ),
      ],
    );
  }

  Widget _buildInfoChip(String label, {required bool success}) {
    return Container(
      padding: EdgeInsets.symmetric(horizontal: 9.w, vertical: 5.h),
      decoration: BoxDecoration(
        color: success ? KycColors.successBg : KycColors.chipBg,
        borderRadius: BorderRadius.circular(8.r),
      ),
      child: Text(
        label,
        style: TextStyle(
          fontSize: 11.5.sp.clamp(10.5, 12.5),
          fontFamily: FontFamily.interSemiBold,
          fontWeight: FontWeight.w600,
          color: success ? KycColors.successText : KycColors.chipText,
        ),
      ),
    );
  }

  Widget _buildPoliticianForm() {
    if (!_status.politicalAdsEnabled) {
      return Container(
        width: double.infinity,
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: KycColors.fileCardBg,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: KycColors.border),
        ),
        child: const Text(
          'Political / Election advertisements are currently closed. They are enabled only during active election windows.',
          style: TextStyle(
            fontSize: 14,
            height: 1.4,
            fontFamily: FontFamily.interRegular,
            color: KycColors.muted,
          ),
        ),
      );
    }

    final otpSent = _aadhaarRefId != null;
    final step1Done =
        otpSent &&
        _otpCtrl.text.trim().isNotEmpty &&
        _constituencyCtrl.text.trim().isNotEmpty;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        KycTimelineStep(
          stepNumber: 1,
          status: step1Done ? KycTimelineStatus.done : KycTimelineStatus.current,
          title: 'Aadhaar number',
          description: otpSent
              ? 'Enter the 6-digit OTP & constituency details below.'
              : 'Verify Aadhaar via Cashfree Secure ID.',
          child: _buildAadhaarStepContent(otpSent),
        ),
        KycTimelineStep(
          stepNumber: 2,
          status: !otpSent
              ? KycTimelineStatus.upcoming
              : (_mcmcFile != null
                  ? KycTimelineStatus.done
                  : KycTimelineStatus.current),
          title: !otpSent
              ? 'MCMC certificate'
              : 'Upload MCMC certificate',
          description: !otpSent
              ? 'Unlocks after Aadhaar OTP is sent'
              : "Pre-certification from the Election Commission's media committee.",
          child: !otpSent
              ? null
              : (_mcmcFile == null
                  ? KycDashedUploadBox(onTap: _submitting ? null : _pickMcmcFile)
                  : KycSelectedFileCard(
                      fileName: _mcmcFile!.path.split(Platform.pathSeparator).last,
                      uploading: _submitting,
                      onReplaceTap: _pickMcmcFile,
                    )),
        ),
        const KycTimelineStep(
          stepNumber: 3,
          status: KycTimelineStatus.upcoming,
          title: 'Manual review',
          description: 'Pending Admin MCMC verification',
          isLast: true,
        ),
      ],
    );
  }

  Widget _buildAadhaarStepContent(bool otpSent) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        TextField(
          controller: _aadhaarCtrl,
          keyboardType: TextInputType.number,
          inputFormatters: [AadhaarNumberFormatter()],
          style: TextStyle(
            fontSize: 17.sp.clamp(15.0, 20.0),
            letterSpacing: 1.4,
            fontFamily: FontFamily.interBold,
            fontWeight: FontWeight.w700,
            color: KycColors.darkInk,
          ),
          decoration: InputDecoration(
            hintText: '1212 1212 1212',
            hintStyle: TextStyle(
              fontSize: 17.sp.clamp(15.0, 20.0),
              letterSpacing: 1.4,
              fontFamily: FontFamily.interBold,
              fontWeight: FontWeight.w700,
              color: KycColors.upcomingText.withValues(alpha: 0.45),
            ),
            isDense: true,
            contentPadding: EdgeInsets.symmetric(vertical: 8.h),
            enabledBorder: const UnderlineInputBorder(
              borderSide: BorderSide(color: KycColors.primary, width: 2),
            ),
            focusedBorder: const UnderlineInputBorder(
              borderSide: BorderSide(color: KycColors.primary, width: 2),
            ),
          ),
        ),
        SizedBox(height: 10.h),
        SizedBox(
          height: 44.h.clamp(42.0, 48.0),
          child: OutlinedButton(
            onPressed: _submitting ? null : _sendAadhaarOtp,
            style: OutlinedButton.styleFrom(
              foregroundColor: KycColors.primary,
              side: const BorderSide(color: KycColors.primary, width: 1.5),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(24.r),
              ),
              padding: EdgeInsets.symmetric(horizontal: 18.w),
            ),
            child: Text(
              otpSent ? 'Resend OTP' : 'Send OTP',
              style: TextStyle(
                fontSize: 13.sp.clamp(12.0, 14.0),
                fontFamily: FontFamily.interBold,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
        ),
        if (otpSent) ...[
          SizedBox(height: 16.h),
          Text(
            'Aadhaar OTP *',
            style: TextStyle(
              fontSize: 12.5.sp.clamp(11.5, 13.5),
              fontFamily: FontFamily.interBold,
              fontWeight: FontWeight.w700,
              color: KycColors.darkInk,
            ),
          ),
          SizedBox(height: 8.h),
          LayoutBuilder(
            builder: (context, constraints) {
              final boxW = ((constraints.maxWidth - 40) / 6).clamp(32.0, 44.0);
              return PinCodeTextField(
                appContext: context,
                length: 6,
                controller: _otpCtrl,
                autoDisposeControllers: false,
                keyboardType: TextInputType.number,
                inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                animationType: AnimationType.fade,
                enableActiveFill: true,
                textStyle: TextStyle(
                  fontSize: 16.sp.clamp(14.0, 18.0),
                  fontFamily: FontFamily.interBold,
                  fontWeight: FontWeight.w700,
                  color: KycColors.darkInk,
                ),
                pinTheme: PinTheme(
                  shape: PinCodeFieldShape.box,
                  borderRadius: BorderRadius.circular(10.r),
                  fieldHeight: 44.h.clamp(42.0, 50.0),
                  fieldWidth: boxW,
                  borderWidth: 1.5,
                  inactiveColor: KycColors.otpBorder,
                  activeColor: KycColors.primary,
                  selectedColor: KycColors.primary,
                  inactiveFillColor: Colors.white,
                  activeFillColor: KycColors.selectedBg,
                  selectedFillColor: Colors.white,
                ),
                onChanged: (_) {},
              );
            },
          ),
          SizedBox(height: 6.h),
          TextField(
            controller: _constituencyCtrl,
            style: TextStyle(
              fontSize: 14.sp.clamp(13.0, 15.0),
              fontFamily: FontFamily.interMedium,
              color: KycColors.darkInk,
            ),
            decoration: InputDecoration(
              labelText: 'Election / Constituency *',
              labelStyle: TextStyle(
                fontSize: 12.5.sp.clamp(11.5, 13.5),
                fontFamily: FontFamily.interMedium,
                color: KycColors.muted,
              ),
              isDense: true,
              contentPadding: EdgeInsets.symmetric(vertical: 8.h),
              enabledBorder: const UnderlineInputBorder(
                borderSide: BorderSide(color: KycColors.border, width: 1.5),
              ),
              focusedBorder: const UnderlineInputBorder(
                borderSide: BorderSide(color: KycColors.primary, width: 2),
              ),
            ),
          ),
          SizedBox(height: 12.h),
          TextField(
            controller: _partyCtrl,
            style: TextStyle(
              fontSize: 14.sp.clamp(13.0, 15.0),
              fontFamily: FontFamily.interMedium,
              color: KycColors.darkInk,
            ),
            decoration: InputDecoration(
              labelText: 'Party Name (or Independent)',
              labelStyle: TextStyle(
                fontSize: 12.5.sp.clamp(11.5, 13.5),
                fontFamily: FontFamily.interMedium,
                color: KycColors.muted,
              ),
              isDense: true,
              contentPadding: EdgeInsets.symmetric(vertical: 8.h),
              enabledBorder: const UnderlineInputBorder(
                borderSide: BorderSide(color: KycColors.border, width: 1.5),
              ),
              focusedBorder: const UnderlineInputBorder(
                borderSide: BorderSide(color: KycColors.primary, width: 2),
              ),
            ),
          ),
        ],
      ],
    );
  }

  Widget _buildPinnedBottomBar(bool isBusiness) {
    if (!isBusiness && !_status.politicalAdsEnabled) {
      return const SizedBox.shrink();
    }

    final horizontalPad = 18.w.clamp(14.0, 24.0);
    final bottomPad = 16.h.clamp(12.0, 24.0);

    if (isBusiness) {
      final canVerify = _gstCtrl.text.trim().length == 15;
      return Padding(
        padding: EdgeInsets.fromLTRB(horizontalPad, 6.h, horizontalPad, bottomPad),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              'Verified securely by Cashfree. Never shown on your banner.',
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 11.5.sp.clamp(10.5, 12.5),
                fontFamily: FontFamily.interRegular,
                color: KycColors.muted,
              ),
            ),
            SizedBox(height: 10.h),
            KycBottomPillButton(
              label: 'Verify & continue',
              enabled: canVerify,
              loading: _submitting,
              onPressed: _verifyGstin,
            ),
          ],
        ),
      );
    }

    final otpReady =
        _aadhaarRefId != null && _otpCtrl.text.trim().isNotEmpty;
    final constituencyReady = _constituencyCtrl.text.trim().isNotEmpty;
    final fileReady = _mcmcFile != null;
    final allReady = otpReady && constituencyReady && fileReady;

    String label;
    if (_submitting) {
      label = 'Uploading…';
    } else if (!otpReady) {
      label = 'Verify Aadhaar to continue';
    } else if (!constituencyReady) {
      label = 'Enter constituency to continue';
    } else if (!fileReady) {
      label = 'Upload certificate to continue';
    } else {
      label = 'Submit for review';
    }

    return Padding(
      padding: EdgeInsets.fromLTRB(horizontalPad, 6.h, horizontalPad, bottomPad),
      child: KycBottomPillButton(
        label: label,
        enabled: allReady,
        loading: _submitting,
        onPressed: _verifyPolitician,
      ),
    );
  }
}

class _UpperCaseFormatter extends TextInputFormatter {
  @override
  TextEditingValue formatEditUpdate(
    TextEditingValue oldValue,
    TextEditingValue newValue,
  ) {
    return newValue.copyWith(text: newValue.text.toUpperCase());
  }
}
