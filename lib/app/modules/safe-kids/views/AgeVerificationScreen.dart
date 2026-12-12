
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:get/get.dart';

class AgeVerificationScreen extends StatefulWidget {
  const AgeVerificationScreen({
    super.key,
    required this.onVerify,
  });

  final Function(String reference) onVerify;

  @override
  State<AgeVerificationScreen> createState() =>
      _AgeVerificationScreenState();
}

class _AgeVerificationScreenState
    extends State<AgeVerificationScreen> {
  final TextEditingController aadhaarController =
  TextEditingController();

  final GlobalKey<FormState> formKey = GlobalKey<FormState>();

  static const Color primary = Color(0xFF5141C9);
  static const Color background = Color(0xFFF7F6FC);
  static const Color darkText = Color(0xFF25243A);
  static const Color secondaryText = Color(0xFF77758A);

  @override
  void dispose() {
    aadhaarController.dispose();
    super.dispose();
  }

  String? _validateAadhaar(String? value) {
    final input = value?.trim() ?? '';

    if (input.isEmpty) {
      return 'Please enter your Aadhaar number';
    }

    if (!RegExp(r'^\d{12}$').hasMatch(input)) {
      return 'Aadhaar number must contain exactly 12 digits';
    }

    if (!_isValidAadhaarChecksum(input)) {
      return 'Please enter a valid Aadhaar number';
    }

    return null;
  }

  bool _isValidAadhaarChecksum(String number) {
    const d = [
      [0, 1, 2, 3, 4, 5, 6, 7, 8, 9],
      [1, 2, 3, 4, 0, 6, 7, 8, 9, 5],
      [2, 3, 4, 0, 1, 7, 8, 9, 5, 6],
      [3, 4, 0, 1, 2, 8, 9, 5, 6, 7],
      [4, 0, 1, 2, 3, 9, 5, 6, 7, 8],
      [5, 9, 8, 7, 6, 0, 4, 3, 2, 1],
      [6, 5, 9, 8, 7, 1, 0, 4, 3, 2],
      [7, 6, 5, 9, 8, 2, 1, 0, 4, 3],
      [8, 7, 6, 5, 9, 3, 2, 1, 0, 4],
      [9, 8, 7, 6, 5, 4, 3, 2, 1, 0],
    ];

    const p = [
      [0, 1, 2, 3, 4, 5, 6, 7, 8, 9],
      [1, 5, 7, 6, 2, 8, 3, 0, 9, 4],
      [5, 8, 0, 3, 7, 9, 6, 1, 4, 2],
      [8, 9, 1, 6, 0, 4, 3, 5, 2, 7],
      [9, 4, 5, 3, 1, 2, 6, 8, 7, 0],
      [4, 2, 8, 6, 5, 7, 3, 9, 0, 1],
      [2, 7, 9, 3, 8, 0, 6, 4, 1, 5],
      [7, 0, 4, 6, 9, 1, 3, 2, 5, 8],
    ];

    int checksum = 0;
    final reversed = number.split('').reversed.toList();

    for (int i = 0; i < reversed.length; i++) {
      final digit = int.parse(reversed[i]);
      checksum = d[checksum][p[i % 8][digit]];
    }

    return checksum == 0;
  }

  void _verify() {
    debugPrint('VERIFY BUTTON CLICKED');

    final isValid = formKey.currentState?.validate() ?? false;

    debugPrint('VALIDATION RESULT: $isValid');

    if (!isValid) return;

    FocusManager.instance.primaryFocus?.unfocus();

    debugPrint('CALLING PARENT CALLBACK');

    widget.onVerify(aadhaarController.text.trim());
  }
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: background,
      body: SafeArea(
        child: Column(
          children: [
            _buildHeader(),
            Expanded(
              child: SingleChildScrollView(
                padding: EdgeInsets.symmetric(
                  horizontal: 20.w,
                  vertical: 12.h,
                ),
                child: Form(
                  key: formKey,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      SizedBox(height: 25.h),
                      _buildHeading(),
                      SizedBox(height: 22.h),
                      _buildVerificationIllustration(),
                      SizedBox(height: 24.h),
                      _buildInputSection(),
                      SizedBox(height: 15.h),
                      const _SecurityInformationCard(),
                      SizedBox(height: 22.h),
                      _buildDigiLockerButton(),
                      SizedBox(height: 15.h),
                      _buildFooter(),
                      SizedBox(height: 20.h),
                    ],
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildHeader() {
    return Padding(
      padding: EdgeInsets.fromLTRB(18.w, 12.h, 18.w, 5.h),
      child: Align(
        alignment: Alignment.centerLeft,
        child: Material(
          color: Colors.white,
          elevation: 2,
          shadowColor: Colors.black.withOpacity(0.06),
          shape: const CircleBorder(),
          child: InkWell(
            customBorder: const CircleBorder(),
            onTap: () => Get.back(),
            child: SizedBox(
              height: 46.h,
              width: 46.h,
              child: const Icon(
                Icons.arrow_back_rounded,
                color: darkText,
                size: 23,
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildHeading() {
    return Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            'Age Verification',
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: 23.sp,
              fontWeight: FontWeight.w700,
              color: darkText,
              letterSpacing: -0.4,
              height: 1.3,
            ),
          ),
          SizedBox(height: 9.h),
          Text(
            'Required for child safety and age verification\nunder applicable Indian data protection rules.',
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: 12.5.sp,
              color: const Color(0xFF5F5D70),
              fontWeight: FontWeight.w500,
              height: 1.6,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildVerificationIllustration() {
    return Container(
      width: double.infinity,
      padding: EdgeInsets.symmetric(
        vertical: 16.h,
        horizontal: 12.w,
      ),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [
            Color(0xFFF0EDFF),
            Color(0xFFFFF8F0),
          ],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(20.r),
        border: Border.all(
          color: const Color(0xFFE8E2F8),
        ),
      ),
      child: Column(
        children: [
          SizedBox(
            height: 165.h,
            child: Center(
              child: SizedBox(
                height: 150.h,
                width: 210.w,
                child: Stack(
                  alignment: Alignment.center,
                  clipBehavior: Clip.none,
                  children: [
                    Container(
                      height: 125.h,
                      width: 125.h,
                      decoration: const BoxDecoration(
                        color: Color(0xFFE2DCFF),
                        shape: BoxShape.circle,
                      ),
                    ),
                    Positioned(
                      right: 15.w,
                      top: 5.h,
                      child: Container(
                        height: 43.h,
                        width: 43.h,
                        decoration: const BoxDecoration(
                          color: Color(0xFFFFF0E5),
                          shape: BoxShape.circle,
                        ),
                        child: Icon(
                          Icons.fingerprint_rounded,
                          color: const Color(0xFFBD7951),
                          size: 28.sp,
                        ),
                      ),
                    ),
                    Positioned(
                      right: 5.w,
                      bottom: 13.h,
                      child: Transform.rotate(
                        angle: 0.08,
                        child: Container(
                          height: 72.h,
                          width: 94.w,
                          padding: EdgeInsets.all(8.r),
                          decoration: BoxDecoration(
                            color: Colors.white,
                            borderRadius: BorderRadius.circular(10.r),
                            border: Border.all(
                              color: const Color(0xFFD9D4EA),
                            ),
                            boxShadow: [
                              BoxShadow(
                                color: Colors.black.withOpacity(0.08),
                                blurRadius: 10,
                                offset: const Offset(2, 4),
                              ),
                            ],
                          ),
                          child: Row(
                            children: [
                              Icon(
                                Icons.badge_rounded,
                                color: primary,
                                size: 32.sp,
                              ),
                              SizedBox(width: 5.w),
                              Expanded(
                                child: Column(
                                  mainAxisAlignment:
                                  MainAxisAlignment.center,
                                  children: List.generate(
                                    4,
                                        (index) => Container(
                                      height: 3.h,
                                      margin: EdgeInsets.symmetric(
                                        vertical: 3.h,
                                      ),
                                      decoration: BoxDecoration(
                                        color: const Color(0xFFDCD9E8),
                                        borderRadius:
                                        BorderRadius.circular(5.r),
                                      ),
                                    ),
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                    Positioned(
                      top: 15.h,
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Container(
                            height: 46.h,
                            width: 46.h,
                            decoration: BoxDecoration(
                              color: const Color(0xFFFFD5BE),
                              shape: BoxShape.circle,
                              border: Border.all(
                                color: Colors.white,
                                width: 3,
                              ),
                              boxShadow: [
                                BoxShadow(
                                  color: Colors.black.withOpacity(0.08),
                                  blurRadius: 6,
                                  offset: const Offset(0, 2),
                                ),
                              ],
                            ),
                            child: Icon(
                              Icons.face_rounded,
                              color: const Color(0xFF89513F),
                              size: 34.sp,
                            ),
                          ),
                          Container(
                            height: 59.h,
                            width: 70.w,
                            decoration: BoxDecoration(
                              gradient: const LinearGradient(
                                colors: [
                                  Color(0xFF9B8AE5),
                                  Color(0xFF6752C5),
                                ],
                                begin: Alignment.topCenter,
                                end: Alignment.bottomCenter,
                              ),
                              borderRadius: BorderRadius.vertical(
                                top: Radius.circular(24.r),
                                bottom: Radius.circular(11.r),
                              ),
                              border: Border.all(
                                color: Colors.white,
                                width: 2,
                              ),
                              boxShadow: [
                                BoxShadow(
                                  color: primary.withOpacity(0.15),
                                  blurRadius: 8,
                                  offset: const Offset(0, 3),
                                ),
                              ],
                            ),
                            child: Icon(
                              Icons.person_rounded,
                              color: Colors.white,
                              size: 45.sp,
                            ),
                          ),
                        ],
                      ),
                    ),
                    Positioned(
                      left: 12.w,
                      bottom: 2.h,
                      child: Container(
                        height: 54.h,
                        width: 54.h,
                        decoration: BoxDecoration(
                          color: Colors.white,
                          shape: BoxShape.circle,
                          border: Border.all(
                            color: const Color(0xFFDCD5F9),
                            width: 2,
                          ),
                          boxShadow: [
                            BoxShadow(
                              color: primary.withOpacity(0.12),
                              blurRadius: 10,
                            ),
                          ],
                        ),
                        child: Icon(
                          Icons.shield_rounded,
                          color: primary,
                          size: 34.sp,
                        ),
                      ),
                    ),
                    Positioned(
                      right: 10.w,
                      bottom: 0,
                      child: Container(
                        height: 26.h,
                        width: 26.h,
                        decoration: BoxDecoration(
                          color: const Color(0xFFE3F8EC),
                          shape: BoxShape.circle,
                          border: Border.all(
                            color: Colors.white,
                            width: 2,
                          ),
                        ),
                        child: Icon(
                          Icons.check_rounded,
                          color: const Color(0xFF269B63),
                          size: 16.sp,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
          SizedBox(height: 5.h),
          Text(
            'Secure Identity Verification',
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: 14.sp,
              color: darkText,
              fontWeight: FontWeight.w700,
            ),
          ),
          SizedBox(height: 5.h),
          Text(
            'Verify securely through DigiLocker',
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: 11.5.sp,
              color: const Color(0xFF686679),
              fontWeight: FontWeight.w500,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildInputSection() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Aadhaar Number',
          style: TextStyle(
            fontSize: 14.sp,
            fontWeight: FontWeight.w700,
            color: darkText,
          ),
        ),
        SizedBox(height: 10.h),
        TextFormField(
          controller: aadhaarController,
          keyboardType: TextInputType.number,
          maxLength: 12,
          inputFormatters: [
            FilteringTextInputFormatter.digitsOnly,
            LengthLimitingTextInputFormatter(12),
          ],
          validator: _validateAadhaar,
          style: TextStyle(
            fontSize: 17.sp,
            letterSpacing: 2,
            fontWeight: FontWeight.w600,
            color: darkText,
          ),
          decoration: InputDecoration(
            hintText: 'Enter 12-digit Aadhaar number',
            hintStyle: TextStyle(
              fontSize: 12.sp,
              letterSpacing: 0,
              color: Colors.grey.shade500,
            ),
            counterText: '',
            filled: true,
            fillColor: Colors.white,
            prefixIcon: Icon(
              Icons.credit_card_rounded,
              color: primary,
              size: 22.sp,
            ),
            contentPadding: EdgeInsets.symmetric(
              horizontal: 14.w,
              vertical: 18.h,
            ),
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(13.r),
            ),
            enabledBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(13.r),
              borderSide: BorderSide(
                color: Colors.grey.shade300,
              ),
            ),
            focusedBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(13.r),
              borderSide: const BorderSide(
                color: primary,
                width: 1.4,
              ),
            ),
            errorBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(13.r),
              borderSide: const BorderSide(
                color: Colors.redAccent,
              ),
            ),
            focusedErrorBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(13.r),
              borderSide: const BorderSide(
                color: Colors.redAccent,
                width: 1.2,
              ),
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildDigiLockerButton() {
    return SizedBox(
      width: double.infinity,
      height: 53.h,
      child: OutlinedButton.icon(
        onPressed: _verify,
        icon: const Icon(
          Icons.verified_user_outlined,
          color: primary,
        ),
        label: Text(
          'Verify with DigiLocker',
          style: TextStyle(
            fontSize: 14.sp,
            color: primary,
            fontWeight: FontWeight.w700,
          ),
        ),
        style: OutlinedButton.styleFrom(
          backgroundColor: Colors.white,
          side: const BorderSide(
            color: Color(0xFFDAD4F5),
            width: 1.2,
          ),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(13.r),
          ),
        ),
      ),
    );
  }

  Widget _buildFooter() {
    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        Icon(
          Icons.lock_outline_rounded,
          color: secondaryText,
          size: 14.sp,
        ),
        SizedBox(width: 6.w),
        Flexible(
          child: Text(
            'Your identity information is protected.',
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: 10.5.sp,
              color: const Color(0xFF686679),
              fontWeight: FontWeight.w500,
            ),
          ),
        ),
      ],
    );
  }
}

class _SecurityInformationCard extends StatelessWidget {
  const _SecurityInformationCard();

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: EdgeInsets.all(13.r),
      decoration: BoxDecoration(
        color: const Color(0xFFF0EFF8),
        borderRadius: BorderRadius.circular(13.r),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          Icon(
            Icons.lock_rounded,
            color: const Color(0xFF5141C9),
            size: 20.sp,
          ),
          SizedBox(width: 10.w),
          Expanded(
            child: Text(
              'Your full Aadhaar number should not be stored in this app. Identity verification will be completed through the official DigiLocker authorization flow.',
              style: TextStyle(
                fontSize: 11.5.sp,
                color: const Color(0xFF555366),
                fontWeight: FontWeight.w500,
                height: 1.6,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
