import 'dart:async';

import 'package:fgtracker/app/Data/Repositories/child_repo.dart';
import 'package:flutter/material.dart';
import 'package:webview_flutter/webview_flutter.dart';

enum ChildVerificationOutcome {
  eligible,
  ineligible,
  failed,
  incomplete,
}

class ChildDigilockerWebViewScreen extends StatefulWidget {
  final String authorizationUrl;
  final String sessionId;
  final String callbackUrlPrefix;

  const ChildDigilockerWebViewScreen({
    super.key,
    required this.authorizationUrl,
    required this.sessionId,
    this.callbackUrlPrefix =
        'https://fgtracker.fgmanpower.co.in/digilocker-callback',
  });

  @override
  State<ChildDigilockerWebViewScreen> createState() =>
      _ChildDigilockerWebViewScreenState();
}

class _ChildDigilockerWebViewScreenState
    extends State<ChildDigilockerWebViewScreen> with WidgetsBindingObserver {
  late final WebViewController _webController;

  Timer? _timer;

  bool _checking = false;
  bool _finished = false;

  int _progress = 0;

  DateTime? _deadline;
  String? _statusMessage;

  @override
  void initState() {
    super.initState();

    WidgetsBinding.instance.addObserver(this);

    _webController = WebViewController()
      ..setJavaScriptMode(JavaScriptMode.unrestricted)
      ..setNavigationDelegate(
        NavigationDelegate(
          onProgress: (progress) {
            if (!mounted) return;

            setState(() {
              _progress = progress;
            });
          },
          onNavigationRequest: (request) {
            final uri = Uri.tryParse(request.url);
            if (uri == null ||
                uri.scheme != 'https' ||
                uri.host.isEmpty ||
                uri.userInfo.isNotEmpty) {
              return NavigationDecision.prevent;
            }

            if (_isCallbackUrl(request.url)) {
              unawaited(_verifyAndClose());
              return NavigationDecision.prevent;
            }
            return NavigationDecision.navigate;
          },
          onWebResourceError: (error) {
            if (!mounted || error.isForMainFrame != true) {
              return;
            }

            setState(() {
              _statusMessage =
                  'Could not load the page. Check your connection.';
            });
          },
        ),
      )
      ..loadRequest(
        Uri.parse(widget.authorizationUrl),
      );

    _startPolling();
  }

  bool _isCallbackUrl(String url) {
    final uri = Uri.tryParse(url);
    final callback = Uri.tryParse(widget.callbackUrlPrefix);

    if (uri == null || callback == null) return false;

    return uri.scheme == 'https' &&
        callback.scheme == 'https' &&
        uri.host.toLowerCase() == callback.host.toLowerCase() &&
        uri.port == callback.port &&
        uri.path == callback.path;
  }

  void _startPolling() {
    _timer?.cancel();

    _deadline = DateTime.now().add(
      const Duration(minutes: 2),
    );

    if (mounted) {
      setState(() {
        _statusMessage = null;
      });
    }

    _timer = Timer.periodic(
      const Duration(seconds: 3),
      (_) => _checkStatus(),
    );
  }

  Future<void> _verifyAndClose() async {
    if (_finished || !mounted) return;

    // Restart polling if it timed out earlier.
    if (_timer == null) _startPolling();

    await _checkStatus();
    if (_finished || !mounted) return;

    // The provider may need a moment to finalize the document.
    await Future.delayed(const Duration(milliseconds: 1500));
    await _checkStatus();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed && _timer != null) {
      _checkStatus();
    }
  }

  Future<void> _checkStatus() async {
    if (!mounted || _finished || _checking || _timer == null) {
      return;
    }

    if (_deadline != null && DateTime.now().isAfter(_deadline!)) {
      _timer?.cancel();
      _timer = null;

      setState(() {
        _statusMessage = 'Status check timed out. You can check again.';
      });

      return;
    }

    _checking = true;

    try {
      final response = await ChildRepo.getAgeVerificationStatus(
        widget.sessionId,
      );

      if (!mounted || _finished) return;

      final data = response.data;

      if (!response.success || data == null) {
        setState(() {
          _statusMessage = response.message ?? 'Unable to check status.';
        });
        return;
      }

      final status = data.status.toUpperCase();
      final category = data.ageCategory?.toUpperCase();

      if (status == 'VERIFIED') {
        if (data.isEligible == true && category == 'ELIGIBLE') {
          _finish(ChildVerificationOutcome.eligible);
        } else if (data.isEligible == false && category == 'NOT_ELIGIBLE') {
          _finish(ChildVerificationOutcome.ineligible);
        } else {
          _timer?.cancel();
          _timer = null;

          setState(() {
            _statusMessage = 'Age eligibility was not confirmed by the server.';
          });
        }
      } else if (status == 'FAILED' || status == 'EXPIRED') {
        _finish(ChildVerificationOutcome.failed);
      } else if (status != 'PENDING') {
        _timer?.cancel();
        _timer = null;

        setState(() {
          _statusMessage = 'Unknown verification status.';
        });
      } else if (_statusMessage != null) {
        setState(() {
          _statusMessage = null;
        });
      }
    } catch (_) {
      if (mounted && !_finished) {
        setState(() {
          _statusMessage = 'Unable to check status. Retrying…';
        });
      }
    } finally {
      _checking = false;
    }
  }

  void _finish(ChildVerificationOutcome outcome) {
    if (!mounted || _finished) return;

    _finished = true;

    _timer?.cancel();
    _timer = null;

    Navigator.of(context).pop(outcome);
  }

  @override
  void dispose() {
    _finished = true;
    _timer?.cancel();

    WidgetsBinding.instance.removeObserver(this);

    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('DigiLocker Verification'),
        bottom: _progress < 100
            ? PreferredSize(
                preferredSize: const Size.fromHeight(3),
                child: LinearProgressIndicator(
                  value: _progress / 100,
                ),
              )
            : null,
      ),
      body: Column(
        children: [
          if (_statusMessage != null)
            Padding(
              padding: const EdgeInsets.all(8),
              child: Row(
                children: [
                  Expanded(
                    child: Text(_statusMessage!),
                  ),
                  if (_timer == null)
                    TextButton(
                      onPressed: () {
                        _startPolling();
                        _checkStatus();
                      },
                      child: const Text('Check again'),
                    ),
                ],
              ),
            ),
          Expanded(
            child: WebViewWidget(
              controller: _webController,
            ),
          ),
        ],
      ),
    );
  }
}
