import 'dart:async';

import 'package:fgtracker/app/Core/values/colors.dart';
import 'package:fgtracker/app/Data/Repositories/banner_Repo.dart';
import 'package:fgtracker/app/config/themes_data.dart';
import 'package:fgtracker/gen/fonts.gen.dart';
import 'package:fgtracker/l10n/l10n.dart';
import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:webview_flutter/webview_flutter.dart';

class BannerDigilockerWebViewScreen extends StatefulWidget {
  final String initialUrl;
  final String verificationId;
  final String? referenceId;
  final bool isPersonal;
  final String callbackUrlPrefix;

  const BannerDigilockerWebViewScreen({
    super.key,
    required this.initialUrl,
    required this.verificationId,
    this.referenceId,
    this.isPersonal = false,
    this.callbackUrlPrefix =
        'https://fgtracker.fgmanpower.co.in/digilocker-callback',
  });

  @override
  State<BannerDigilockerWebViewScreen> createState() =>
      _BannerDigilockerWebViewScreenState();
}

class _BannerDigilockerWebViewScreenState
    extends State<BannerDigilockerWebViewScreen> {
  late final WebViewController _controller;
  Timer? _pollTimer;
  int _progress = 0;
  bool _checking = false;
  bool _completed = false;

  @override
  void initState() {
    super.initState();
    _controller = WebViewController()
      ..setJavaScriptMode(JavaScriptMode.unrestricted)
      ..setNavigationDelegate(
        NavigationDelegate(
          onProgress: (p) {
            if (mounted) setState(() => _progress = p);
          },
          onNavigationRequest: (request) {
            if (_isCallbackUrl(request.url)) {
              _verifyAndClose();
              return NavigationDecision.prevent;
            }
            return NavigationDecision.navigate;
          },
          onPageFinished: (url) {
            if (_isCallbackUrl(url)) {
              _verifyAndClose();
            }
          },
        ),
      )
      ..loadRequest(Uri.parse(widget.initialUrl));

    // Poll backend every 3s so even if Cashfree shows an in-page success screen
    // without redirecting, the app detects completion automatically.
    _pollTimer = Timer.periodic(
      const Duration(seconds: 3),
      (_) => _pollStatus(),
    );
  }

  bool _isCallbackUrl(String url) {
    final lower = url.toLowerCase();
    return lower.startsWith(widget.callbackUrlPrefix.toLowerCase()) ||
        lower.contains('digilocker-callback');
  }

  Future<void> _pollStatus() async {
    if (_checking || _completed || !mounted) return;
    _checking = true;
    try {
      final res = widget.isPersonal
          ? await BannerRepo.checkPersonalDigilockerStatus(
              verificationId: widget.verificationId,
              referenceId: widget.referenceId,
            )
          : await BannerRepo.checkPoliticianDigilockerStatus(
              verificationId: widget.verificationId,
              referenceId: widget.referenceId,
            );
      if (res['verified'] == true && mounted && !_completed) {
        _completed = true;
        _pollTimer?.cancel();
        Navigator.pop(context, res);
      }
    } catch (_) {
      // Ignore transient poll errors while user is still inside DigiLocker
    } finally {
      _checking = false;
    }
  }

  Future<void> _verifyAndClose() async {
    if (_completed || !mounted) return;
    await _pollStatus();
    if (!_completed && mounted) {
      await Future.delayed(const Duration(milliseconds: 1500));
      await _pollStatus();
    }
  }

  @override
  void dispose() {
    _pollTimer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.white,
      appBar: AppBar(
        backgroundColor: ToggleThemeData.darkPurple,
        flexibleSpace: Container(
          decoration: const BoxDecoration(
            gradient: ToggleThemeData.joinGroupGradient,
          ),
        ),
        foregroundColor: AppColors.white,
        elevation: 0,
        title: Text(
          widget.isPersonal
              ? context.l10n.banner_digilockerKycTitle
              : context.l10n.banner_digilockerAadhaarTitle,
          style: TextStyle(
            fontSize: 15.sp,
            fontFamily: FontFamily.interBold,
            fontWeight: FontWeight.w700,
          ),
        ),
        bottom: _progress < 100
            ? PreferredSize(
                preferredSize: const Size.fromHeight(3),
                child: LinearProgressIndicator(
                  value: _progress / 100.0,
                  backgroundColor: Colors.white24,
                  valueColor: const AlwaysStoppedAnimation<Color>(Colors.white),
                ),
              )
            : null,
      ),
      body: WebViewWidget(controller: _controller),
    );
  }
}
