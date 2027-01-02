import 'dart:async';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:pretty_qr_code/pretty_qr_code.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:socket_io_client/socket_io_client.dart' as io;
import 'package:fgtracker/app/Core/constant/const_res.dart';
import 'package:fgtracker/app/Core/constant/pref_res.dart';
import 'package:fgtracker/app/config/responsive_layout.dart';
import 'package:fgtracker/app/config/web_l10n.dart';
import 'package:fgtracker/app/config/web_theme.dart';

class WebQrLoginScreen extends StatefulWidget {
  const WebQrLoginScreen({super.key});

  @override
  State<WebQrLoginScreen> createState() => _WebQrLoginScreenState();
}

class _WebQrLoginScreenState extends State<WebQrLoginScreen> {
  io.Socket? _socket;
  String? _qrPayload;
  String _statusText = 'Connecting to FG-Tracker...';
  int _secondsLeft = 60;
  Timer? _countdownTimer;
  Timer? _connectErrorTimer;
  Timer? _qrTimeoutTimer;
  bool _hasError = false;

  @override
  void initState() {
    super.initState();
    _connectPairingSocket();
  }

  void _connectPairingSocket() {
    _socket?.dispose();
    _countdownTimer?.cancel();
    _connectErrorTimer?.cancel();
    _qrTimeoutTimer?.cancel();
    if (mounted) {
      setState(() {
        _hasError = false;
        _statusText = 'Connecting to FG-Tracker...';
      });
    }

    final socket = io.io(
      '${ConstRes.effectiveSocketUrl}/webPairing',
      io.OptionBuilder()
          .setTransports(['polling', 'websocket'])
          .enableReconnection()
          .setReconnectionDelay(1000)
          .setReconnectionDelayMax(5000)
          .setTimeout(10000)
          .disableAutoConnect()
          .build(),
    );

    socket.onConnect((_) {
      _connectErrorTimer?.cancel();
      if (!mounted) return;
      setState(() {
        _hasError = false;
        _statusText = 'Generating QR code...';
      });
      _requestQr();
    });

    socket.on('web:qr_generated', (data) {
      _qrTimeoutTimer?.cancel();
      if (!mounted || data is! Map) return;
      final payload = data['qrPayload']?.toString();
      final expiresIn = int.tryParse(data['expiresIn']?.toString() ?? '60') ?? 60;
      if (payload == null || payload.isEmpty) {
        setState(() {
          _hasError = true;
          _statusText = 'Invalid QR response from server. Please retry.';
        });
        return;
      }

      setState(() {
        _qrPayload = payload;
        _secondsLeft = expiresIn;
        _hasError = false;
        _statusText = 'Scan this QR code from your FG-Tracker Mobile App';
      });
      _startCountdown();
    });

    socket.on('web:paired', (data) async {
      if (!mounted || data is! Map) return;
      _countdownTimer?.cancel();

      final webToken = data['webToken']?.toString() ?? '';
      final user = data['user'] is Map ? Map<String, dynamic>.from(data['user'] as Map) : <String, dynamic>{};

      if (webToken.isNotEmpty) {
        final prefs = await SharedPreferences.getInstance();
        await prefs.setString(PrefConst.STORAGE_USER_TOKEN_KEY, webToken);
        await prefs.setBool(PrefConst.isRegistered, true);
        if (user['UserId'] != null) {
          await prefs.setString(PrefConst.userId, user['UserId'].toString());
        }
        if (user['Name'] != null) {
          await prefs.setString(PrefConst.userName, user['Name'].toString());
        }
        if (user['ProfileImage'] != null) {
          await prefs.setString(PrefConst.profileImage, user['ProfileImage'].toString());
        }

        _socket?.disconnect();
        if (mounted) {
          Get.offAllNamed('/Home_Screen');
        }
      }
    });

    socket.on('web:qr_error', (data) {
      _qrTimeoutTimer?.cancel();
      if (!mounted) return;
      final msg = data is Map ? (data['message'] ?? 'QR error').toString() : 'QR error';
      setState(() {
        _hasError = true;
        _statusText = msg;
      });
    });

    socket.onReconnect((_) {
      _connectErrorTimer?.cancel();
      if (!mounted) return;
      setState(() {
        _hasError = false;
        _statusText = 'Generating QR code...';
      });
      _requestQr();
    });

    socket.onDisconnect((_) {
      _qrTimeoutTimer?.cancel();
      if (!mounted || _qrPayload != null) return;
      setState(() {
        _statusText = 'Reconnecting to FG-Tracker...';
      });
    });

    socket.onConnectError((err) {
      _qrTimeoutTimer?.cancel();
      _connectErrorTimer?.cancel();
      _connectErrorTimer = Timer(const Duration(seconds: 3), () {
        if (!mounted || _qrPayload != null) return;
        setState(() {
          _hasError = true;
          _statusText = 'Unable to reach server (${ConstRes.socketUrl}): $err';
        });
      });
    });

    socket.connect();
    _socket = socket;
  }

  void _requestQr() {
    if (_socket == null || !_socket!.connected) {
      _connectPairingSocket();
      return;
    }
    _qrTimeoutTimer?.cancel();
    _qrTimeoutTimer = Timer(const Duration(seconds: 8), () {
      if (!mounted) return;
      setState(() {
        _hasError = true;
        _statusText = 'QR code request timed out. Please retry.';
      });
    });
    _socket!.emit('web:request_qr', {
      'browser': 'Web Browser',
      'os': 'Desktop',
    });
  }

  void _startCountdown() {
    _countdownTimer?.cancel();
    _countdownTimer = Timer.periodic(const Duration(seconds: 1), (timer) {
      if (!mounted) {
        timer.cancel();
        return;
      }
      if (_secondsLeft <= 1) {
        timer.cancel();
        _requestQr();
      } else {
        setState(() => _secondsLeft--);
      }
    });
  }

  @override
  void dispose() {
    _countdownTimer?.cancel();
    _connectErrorTimer?.cancel();
    _qrTimeoutTimer?.cancel();
    _socket?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final textPrimary = WebTheme.textPrimary(context);
    final textSecondary = WebTheme.textSecondary(context);
    final isLarge = ResponsiveLayout.isLargeScreen(context);

    return Scaffold(
      backgroundColor: WebTheme.scaffold(context),
      body: Center(
        child: SingleChildScrollView(
          padding: EdgeInsets.all(isLarge ? 24 : 12),
          child: Container(
            constraints: const BoxConstraints(maxWidth: 880),
            padding: EdgeInsets.all(isLarge ? 40 : 20),
            decoration: BoxDecoration(
              color: WebTheme.card(context),
              borderRadius: BorderRadius.circular(20),
              border: Border.all(color: WebTheme.border(context)),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withValues(alpha: 0.12),
                  blurRadius: 24,
                  offset: const Offset(0, 8),
                ),
              ],
            ),
            child: LayoutBuilder(
              builder: (context, constraints) {
                final isNarrow = !ResponsiveLayout.isLargeScreen(
                  context,
                  maxWidth: constraints.maxWidth,
                );
              final instructions = Expanded(
                flex: isNarrow ? 0 : 1,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Row(
                      children: [
                        ClipRRect(
                          borderRadius: BorderRadius.circular(12),
                          child: Image.asset('assets/images/app_icon.png', width: 44, height: 44, fit: BoxFit.cover),
                        ),
                        const SizedBox(width: 12),
                        Text(
                          'FG Tracker',
                          style: TextStyle(
                            fontSize: 26,
                            fontWeight: FontWeight.w700,
                            color: textPrimary,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 20),
                    _stepRow('1', 'Open FG Tracker on your mobile phone', textPrimary),
                    const SizedBox(height: 12),
                    _stepRow('2', 'Go to Settings → Linked Devices', textPrimary),
                    const SizedBox(height: 12),
                    _stepRow('3', 'Tap Link a Device and point your phone at this QR code', textPrimary),
                    const SizedBox(height: 20),
                    Text(
                      _statusText,
                      style: TextStyle(
                        fontSize: 13,
                        color: _hasError ? Colors.red.shade400 : textSecondary,
                      ),
                    ),
                  ],
                ),
              );

              final qrBox = Container(
                width: 260,
                height: 290,
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: WebTheme.elevated(context),
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: WebTheme.border(context)),
                ),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    if (_hasError)
                      ElevatedButton.icon(
                        onPressed: _connectPairingSocket,
                        icon: const Icon(Icons.refresh_rounded),
                        label: Text(WebL10n.tr(context, 'retry')),
                      )
                    else if (_qrPayload == null)
                      const CircularProgressIndicator()
                    else ...[
                      // Small white box around QR code so cameras scan reliably
                      Container(
                        width: 204,
                        height: 204,
                        padding: const EdgeInsets.all(10),
                        decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: PrettyQrView.data(data: _qrPayload!),
                      ),
                      const SizedBox(height: 12),
                      Text(
                        'Refreshing in ${_secondsLeft}s',
                        style: TextStyle(fontSize: 12, color: textSecondary),
                      ),
                    ],
                  ],
                ),
              );

              if (isNarrow) {
                return Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    instructions,
                    const SizedBox(height: 24),
                    qrBox,
                  ],
                );
              }
              return Row(
                children: [
                  instructions,
                  const SizedBox(width: 40),
                  qrBox,
                ],
              );
            },
          ),
        ),
        ),
      ),
    );
  }

  Widget _stepRow(String num, String text, Color textColor) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        CircleAvatar(
          radius: 12,
          backgroundColor: WebTheme.primary,
          child: Text(
            num,
            style: const TextStyle(color: Color(0xFFF2F0FF), fontSize: 12, fontWeight: FontWeight.w600),
          ),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Text(
            text,
            style: TextStyle(fontSize: 15, color: textColor),
          ),
        ),
      ],
    );
  }
}
