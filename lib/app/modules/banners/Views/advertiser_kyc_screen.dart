import 'dart:io';

import 'package:file_picker/file_picker.dart';
import 'package:fgtracker/app/Core/values/colors.dart';
import 'package:fgtracker/app/Data/Repositories/banner_Repo.dart';
import 'package:fgtracker/app/Model/paid_banner_models.dart';
import 'package:fgtracker/app/config/themes_data.dart';
import 'package:fgtracker/gen/fonts.gen.dart';
import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:fluttertoast/fluttertoast.dart';

class AdvertiserKycScreen extends StatefulWidget {
  final BannerKycStatusResponse initialStatus;

  const AdvertiserKycScreen({super.key, required this.initialStatus});

  @override
  State<AdvertiserKycScreen> createState() => _AdvertiserKycScreenState();
}

class _AdvertiserKycScreenState extends State<AdvertiserKycScreen> {
  late BannerKycStatusResponse _status = widget.initialStatus;
  String _selectedTab = 'business'; // 'business' | 'politician'
  bool _submitting = false;
  String? _errorMessage;

  // Business GSTIN
  final _gstCtrl = TextEditingController();

  // Politician Aadhaar + MCMC
  final _aadhaarCtrl = TextEditingController();
  final _otpCtrl = TextEditingController();
  final _constituencyCtrl = TextEditingController();
  final _partyCtrl = TextEditingController();
  String? _aadhaarRefId;
  String? _aadhaarLast4;
  File? _mcmcFile;

  @override
  void dispose() {
    _gstCtrl.dispose();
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

    return Scaffold(
      backgroundColor: AppColors.primarySecondaryBackground,
      appBar: AppBar(
        title: const Text('Advertiser Verification (KYC)'),
        backgroundColor: ToggleThemeData.darkPurple,
        foregroundColor: AppColors.white,
      ),
      body: SingleChildScrollView(
        padding: EdgeInsets.all(16.w),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            if (isPending) ...[
              Container(
                padding: EdgeInsets.all(16.w),
                decoration: BoxDecoration(
                  color: Colors.amber.shade50,
                  borderRadius: BorderRadius.circular(14.r),
                  border: Border.all(color: Colors.amber.shade300),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'KYC Pending Admin Approval',
                      style: TextStyle(
                        fontSize: 15.sp,
                        fontFamily: FontFamily.interBold,
                        fontWeight: FontWeight.w700,
                        color: Colors.amber.shade900,
                      ),
                    ),
                    SizedBox(height: 6.h),
                    const Text(
                      'Your Aadhaar & MCMC certificate have been submitted. Once Admin approves, you can book political banner ads.',
                    ),
                    SizedBox(height: 10.h),
                    ElevatedButton(
                      onPressed: _refreshStatus,
                      child: const Text('Refresh Status'),
                    ),
                  ],
                ),
              ),
              SizedBox(height: 16.h),
            ],
            if (profile != null && profile.verificationStatus == 'rejected') ...[
              Container(
                padding: EdgeInsets.all(14.w),
                margin: EdgeInsets.only(bottom: 14.h),
                decoration: BoxDecoration(
                  color: Colors.red.shade50,
                  borderRadius: BorderRadius.circular(12.r),
                  border: Border.all(color: Colors.red.shade200),
                ),
                child: Text(
                  'Previous KYC Rejected: ${profile.rejectionReason ?? 'Please resubmit valid details'}',
                  style: TextStyle(color: Colors.red.shade800),
                ),
              ),
            ],
            Text(
              'Select Advertiser Source',
              style: TextStyle(
                fontSize: 15.sp,
                fontFamily: FontFamily.interBold,
                fontWeight: FontWeight.w700,
                color: AppColors.authTextNavy,
              ),
            ),
            SizedBox(height: 10.h),
            Row(
              children: [
                Expanded(
                  child: ChoiceChip(
                    label: const Center(child: Text('Business (GSTIN)')),
                    selected: _selectedTab == 'business',
                    onSelected: (_) => setState(() => _selectedTab = 'business'),
                  ),
                ),
                SizedBox(width: 10.w),
                Expanded(
                  child: ChoiceChip(
                    label: const Center(child: Text('Politician (Election)')),
                    selected: _selectedTab == 'politician',
                    onSelected: (_) =>
                        setState(() => _selectedTab = 'politician'),
                  ),
                ),
              ],
            ),
            SizedBox(height: 16.h),
            if (_errorMessage != null && _errorMessage!.isNotEmpty) ...[
              Container(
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
              ),
            ],
            if (_selectedTab == 'business')
              _buildBusinessForm()
            else
              _buildPoliticianForm(),
          ],
        ),
      ),
    );
  }

  Widget _buildBusinessForm() {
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
            'Verify your Business GSTIN via Cashfree Secure ID. Instant verification!',
          ),
          SizedBox(height: 12.h),
          TextField(
            controller: _gstCtrl,
            textCapitalization: TextCapitalization.characters,
            maxLength: 15,
            decoration: const InputDecoration(
              labelText: '15-Character GSTIN *',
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
              onPressed: _submitting ? null : _verifyGstin,
              child: _submitting
                  ? const CircularProgressIndicator(color: Colors.white)
                  : const Text('Verify GSTIN & Continue'),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildPoliticianForm() {
    if (!_status.politicalAdsEnabled) {
      return Container(
        padding: EdgeInsets.all(16.w),
        decoration: BoxDecoration(
          color: AppColors.white,
          borderRadius: BorderRadius.circular(14.r),
        ),
        child: const Text(
          'Political / Election advertisements are currently closed. They are enabled only during active election windows.',
        ),
      );
    }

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
            'Verify Aadhaar (OTP via Cashfree Secure ID) & upload Election Commission MCMC Pre-Certification.',
          ),
          SizedBox(height: 12.h),
          Row(
            children: [
              Expanded(
                child: TextField(
                  controller: _aadhaarCtrl,
                  keyboardType: TextInputType.number,
                  maxLength: 12,
                  decoration: const InputDecoration(
                    labelText: '12-Digit Aadhaar Number *',
                    border: OutlineInputBorder(),
                    counterText: '',
                  ),
                ),
              ),
              SizedBox(width: 8.w),
              ElevatedButton(
                onPressed: _submitting ? null : _sendAadhaarOtp,
                child: const Text('Send OTP'),
              ),
            ],
          ),
          if (_aadhaarRefId != null) ...[
            SizedBox(height: 12.h),
            TextField(
              controller: _otpCtrl,
              keyboardType: TextInputType.number,
              decoration: const InputDecoration(
                labelText: 'Aadhaar OTP *',
                border: OutlineInputBorder(),
              ),
            ),
            SizedBox(height: 10.h),
            TextField(
              controller: _constituencyCtrl,
              decoration: const InputDecoration(
                labelText: 'Election / Constituency *',
                border: OutlineInputBorder(),
              ),
            ),
            SizedBox(height: 10.h),
            TextField(
              controller: _partyCtrl,
              decoration: const InputDecoration(
                labelText: 'Party Name (or Independent)',
                border: OutlineInputBorder(),
              ),
            ),
            SizedBox(height: 10.h),
            OutlinedButton.icon(
              onPressed: _pickMcmcFile,
              icon: const Icon(Icons.upload_file),
              label: Text(
                _mcmcFile != null
                    ? 'MCMC Selected: ${_mcmcFile!.path.split(Platform.pathSeparator).last}'
                    : 'Upload MCMC Certificate (PDF / Image) *',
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
                onPressed: _submitting ? null : _verifyPolitician,
                child: _submitting
                    ? const CircularProgressIndicator(color: Colors.white)
                    : const Text('Verify & Submit for Admin Review'),
              ),
            ),
          ],
        ],
      ),
    );
  }
}
