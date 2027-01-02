import 'dart:typed_data';
import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:get/get.dart' hide Response, FormData, MultipartFile;
import 'package:image_picker/image_picker.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:fgtracker/app/Core/constant/const_res.dart';
import 'package:fgtracker/app/Core/constant/pref_res.dart';

class WebSettingsWorkspace extends StatefulWidget {
  const WebSettingsWorkspace({
    super.key,
    required this.webToken,
    required this.userId,
    required this.initialName,
    required this.initialPhone,
    required this.isPrivateModeOn,
    required this.onLogout,
    required this.onAccountDeleted,
    required this.onNotificationsTap,
    required this.onProfileUpdated,
    required this.onPrivateModeChanged,
  });

  final String webToken;
  final String userId;
  final String initialName;
  final String initialPhone;
  final bool isPrivateModeOn;
  final VoidCallback onLogout;
  final Future<void> Function() onAccountDeleted;
  final VoidCallback onNotificationsTap;
  final void Function(String name, String phone) onProfileUpdated;
  final void Function(bool nextPrivate) onPrivateModeChanged;

  @override
  State<WebSettingsWorkspace> createState() => _WebSettingsWorkspaceState();
}

class _WebSettingsWorkspaceState extends State<WebSettingsWorkspace> {
  static const String _legalBaseUrl = 'https://fgtracker.fgmanpower.com/';
  static const String _supportEmail = 'fgtracker@fgmanpower.com';
  static const String _supportWhatsApp = '919372723727';

  static const List<({String code, String label})> _languages = [
    (code: 'en', label: 'English'),
    (code: 'hi', label: 'Hindi (हिन्दी)'),
    (code: 'gu', label: 'Gujarati (ગુજરાતી)'),
    (code: 'mr', label: 'Marathi (मराठी)'),
  ];

  static const List<({String title, String subtitle, String path})> _legalDocs = [
    (
      title: 'Global Privacy Policy',
      subtitle: 'How we collect, use, and protect your data',
      path: 'privacy-policy/',
    ),
    (
      title: 'Terms & EULA',
      subtitle: 'Terms of service and end-user license agreement',
      path: 'terms/',
    ),
    (
      title: 'Enterprise Service Agreement',
      subtitle: 'Terms for business and organization accounts',
      path: 'enterprise-service-agreement/',
    ),
    (
      title: 'Data Processing Agreement',
      subtitle: 'GDPR and data processing commitments',
      path: 'data-processing-agreement/',
    ),
    (
      title: 'Data Retention & Deletion Policy',
      subtitle: 'How long data is kept and how deletion works',
      path: 'data-retention-policy/',
    ),
    (
      title: 'Data Protection & Security Policy',
      subtitle: 'Security controls and encryption standards',
      path: 'information-security-policy/',
    ),
  ];

  bool _loading = true;
  bool _togglingPrivacy = false;
  bool _deletingAccount = false;
  String? _error;

  String _name = '';
  String _phone = '';
  String _email = '';
  String _gender = 'male';
  String _profileImage = '';
  bool _privateMode = false;
  String _languageCode = 'en';
  ThemeMode _themeMode = ThemeMode.light;

  @override
  void initState() {
    super.initState();
    _name = widget.initialName;
    _phone = widget.initialPhone;
    _privateMode = widget.isPrivateModeOn;
    _loadSettingsAndProfile();
  }

  Dio _dio() {
    final d = ConstRes().sendRequest;
    d.options.headers['Authorization'] = 'Bearer ${widget.webToken}';
    return d;
  }

  String _resolveImageUrl(String raw) {
    final trimmed = raw.trim();
    if (trimmed.isEmpty ||
        trimmed.toLowerCase() == 'null' ||
        trimmed.toLowerCase() == 'unknown') {
      return '';
    }
    if (trimmed.startsWith('http://') || trimmed.startsWith('https://')) {
      return trimmed;
    }
    final base = ConstRes.aImageBaseUrl.endsWith('/')
        ? ConstRes.aImageBaseUrl
        : '${ConstRes.aImageBaseUrl}/';
    final clean = trimmed.startsWith('/') ? trimmed.substring(1) : trimmed;
    return '$base$clean';
  }

  String _cleanField(dynamic raw) {
    if (raw == null) return '';
    final s = raw.toString().trim();
    if (s.isEmpty ||
        s.toLowerCase() == 'null' ||
        s.toLowerCase() == 'unknown') {
      return '';
    }
    return s;
  }

  void _showSnack(String msg, {bool isError = false, bool isSuccess = false}) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).clearSnackBars();
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(msg),
        behavior: SnackBarBehavior.floating,
        backgroundColor: isError
            ? const Color(0xFFB91C1C)
            : (isSuccess ? const Color(0xFF16A34A) : const Color(0xFF131129)),
      ),
    );
  }

  Future<void> _loadSettingsAndProfile() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final prefs = await SharedPreferences.getInstance();
      final cachedEmail = _cleanField(prefs.getString(PrefConst.userEmail));
      final cachedImg = _cleanField(prefs.getString(PrefConst.profileImage));
      final savedLang = prefs.getString('selected_language_code') ?? 'en';
      final savedTheme = prefs.getString('web_theme_mode') ?? 'light';
      final localPrivate = !(prefs.getBool(PrefConst.locationSharing) ?? true);

      final res = await _dio().get('getProfile');
      final body = res.data;
      final data = body is Map && body['data'] is Map
          ? Map<String, dynamic>.from(body['data'] as Map)
          : (body is Map ? Map<String, dynamic>.from(body) : <String, dynamic>{});

      final name = _cleanField(data['name'] ?? data['Name']);
      final phone = _cleanField(data['mobileNo'] ?? data['MobileNo'] ?? data['phone']);
      final email = _cleanField(data['email'] ?? data['Email']);
      final gender = _cleanField(data['gender'] ?? data['Gender']).toLowerCase();
      final img = _cleanField(data['profileImage'] ?? data['ProfileImage'] ?? data['avatar']);

      if (name.isNotEmpty) await prefs.setString(PrefConst.userName, name);
      if (phone.isNotEmpty) await prefs.setString(PrefConst.userPhone, phone);
      if (email.isNotEmpty) await prefs.setString(PrefConst.userEmail, email);
      if (img.isNotEmpty) await prefs.setString(PrefConst.profileImage, img);

      if (!mounted) return;
      setState(() {
        if (name.isNotEmpty) _name = name;
        if (phone.isNotEmpty) _phone = phone;
        _email = email.isNotEmpty ? email : cachedEmail;
        if (gender == 'male' || gender == 'female' || gender == 'other') {
          _gender = gender;
        }
        _profileImage = img.isNotEmpty ? img : cachedImg;
        _languageCode = savedLang;
        _themeMode = savedTheme == 'dark'
            ? ThemeMode.dark
            : (savedTheme == 'system' ? ThemeMode.system : ThemeMode.light);
        _privateMode = localPrivate;
        _loading = false;
      });
      widget.onProfileUpdated(_name, _phone);
    } on DioException catch (e) {
      if (!mounted) return;
      final data = e.response?.data;
      final msg = data is Map && data['message'] != null
          ? data['message'].toString()
          : (e.message ?? 'Could not load profile');
      setState(() {
        _loading = false;
        _error = msg;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _loading = false;
        _error = 'Could not load profile: $e';
      });
    }
  }

  Future<void> _openEditProfileDialog() async {
    final nameCtrl = TextEditingController(text: _name);
    final emailCtrl = TextEditingController(text: _email);
    String gender = _gender;
    Uint8List? pickedBytes;
    String pickedFilename = 'profile.jpg';
    String? dialogError;
    bool saving = false;

    final updated = await showDialog<bool>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDlgState) => AlertDialog(
          title: const Text('Edit Profile'),
          content: SizedBox(
            width: 400,
            child: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Center(
                    child: Stack(
                      children: [
                        CircleAvatar(
                          radius: 40,
                          backgroundColor: const Color(0xFFEDE9FE),
                          backgroundImage: pickedBytes != null
                              ? MemoryImage(pickedBytes!)
                              : (_resolveImageUrl(_profileImage).isNotEmpty
                                  ? NetworkImage(_resolveImageUrl(_profileImage))
                                      as ImageProvider
                                  : null),
                          child: (pickedBytes == null &&
                                  _resolveImageUrl(_profileImage).isEmpty)
                              ? Text(
                                  _name.isNotEmpty ? _name[0].toUpperCase() : 'U',
                                  style: const TextStyle(
                                    fontSize: 26,
                                    fontWeight: FontWeight.w700,
                                    color: Color(0xFF5B4CE6),
                                  ),
                                )
                              : null,
                        ),
                        Positioned(
                          right: 0,
                          bottom: 0,
                          child: InkWell(
                            onTap: saving
                                ? null
                                : () async {
                                    try {
                                      final picker = ImagePicker();
                                      final file = await picker.pickImage(
                                        source: ImageSource.gallery,
                                      );
                                      if (file == null) return;
                                      final bytes = await file.readAsBytes();
                                      setDlgState(() {
                                        pickedBytes = bytes;
                                        pickedFilename = file.name.isNotEmpty
                                            ? file.name
                                            : 'profile.jpg';
                                      });
                                    } catch (e) {
                                      setDlgState(() =>
                                          dialogError = 'Could not pick image: $e');
                                    }
                                  },
                            child: Container(
                              padding: const EdgeInsets.all(6),
                              decoration: const BoxDecoration(
                                color: Color(0xFF5B4CE6),
                                shape: BoxShape.circle,
                              ),
                              child: const Icon(
                                Icons.camera_alt_rounded,
                                size: 16,
                                color: Colors.white,
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 16),
                  TextField(
                    controller: nameCtrl,
                    decoration: const InputDecoration(
                      labelText: 'Full Name',
                      border: OutlineInputBorder(),
                    ),
                  ),
                  const SizedBox(height: 12),
                  TextField(
                    controller: emailCtrl,
                    keyboardType: TextInputType.emailAddress,
                    decoration: const InputDecoration(
                      labelText: 'Email (optional)',
                      border: OutlineInputBorder(),
                    ),
                  ),
                  const SizedBox(height: 12),
                  DropdownButtonFormField<String>(
                    value: (gender == 'male' || gender == 'female' || gender == 'other')
                        ? gender
                        : 'male',
                    decoration: const InputDecoration(
                      labelText: 'Gender',
                      border: OutlineInputBorder(),
                    ),
                    items: const [
                      DropdownMenuItem(value: 'male', child: Text('Male')),
                      DropdownMenuItem(value: 'female', child: Text('Female')),
                      DropdownMenuItem(value: 'other', child: Text('Other')),
                    ],
                    onChanged: saving
                        ? null
                        : (v) {
                            if (v != null) setDlgState(() => gender = v);
                          },
                  ),
                  if (dialogError != null) ...[
                    const SizedBox(height: 10),
                    Text(
                      dialogError!,
                      style: const TextStyle(color: Color(0xFFB91C1C), fontSize: 12.5),
                    ),
                  ],
                ],
              ),
            ),
          ),
          actions: [
            TextButton(
              onPressed: saving ? null : () => Navigator.pop(ctx, false),
              child: const Text('Cancel'),
            ),
            ElevatedButton(
              onPressed: saving
                  ? null
                  : () async {
                      final trimmedName = nameCtrl.text.trim();
                      if (trimmedName.isEmpty) {
                        setDlgState(() => dialogError = 'Name cannot be empty.');
                        return;
                      }
                      setDlgState(() {
                        saving = true;
                        dialogError = null;
                      });
                      try {
                        final formMap = <String, dynamic>{
                          'Name': trimmedName,
                          'name': trimmedName,
                          'Gender': gender,
                          'gender': gender,
                        };
                        if (_phone.isNotEmpty) {
                          formMap['MobileNo'] = _phone;
                          formMap['mobileNo'] = _phone;
                        }
                        final emailVal = emailCtrl.text.trim();
                        if (emailVal.isNotEmpty) {
                          formMap['Email'] = emailVal;
                          formMap['email'] = emailVal;
                          formMap['email_id'] = emailVal;
                          formMap['EmailId'] = emailVal;
                          formMap['userEmail'] = emailVal;
                          formMap['UserEmail'] = emailVal;
                        }
                        if (pickedBytes != null) {
                          formMap['ProfileImage'] = MultipartFile.fromBytes(
                            pickedBytes!,
                            filename: pickedFilename,
                          );
                        }
                        final res = await _dio().post(
                          'updateProfile',
                          data: FormData.fromMap(formMap),
                        );
                        final body = res.data;
                        if (body is Map && body['status'] == false) {
                          setDlgState(() {
                            saving = false;
                            dialogError =
                                (body['message'] ?? 'Failed to update profile').toString();
                          });
                          return;
                        }
                        if (ctx.mounted) Navigator.pop(ctx, true);
                      } on DioException catch (e) {
                        final body = e.response?.data;
                        final msg = body is Map && body['message'] != null
                            ? body['message'].toString()
                            : (e.message ?? 'Failed to update profile');
                        if (ctx.mounted) {
                          setDlgState(() {
                            saving = false;
                            dialogError = msg;
                          });
                        }
                      } catch (e) {
                        if (ctx.mounted) {
                          setDlgState(() {
                            saving = false;
                            dialogError = 'Failed to update profile: $e';
                          });
                        }
                      }
                    },
              style: ElevatedButton.styleFrom(
                backgroundColor: const Color(0xFF5B4CE6),
                foregroundColor: Colors.white,
              ),
              child: saving
                  ? const SizedBox(
                      width: 16,
                      height: 16,
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                        color: Colors.white,
                      ),
                    )
                  : const Text('Save Changes'),
            ),
          ],
        ),
      ),
    );

    nameCtrl.dispose();
    emailCtrl.dispose();

    if (updated == true && mounted) {
      _showSnack('Profile updated successfully.', isSuccess: true);
      await _loadSettingsAndProfile();
    }
  }

  Future<void> _togglePrivacy(bool nextPrivate) async {
    if (_togglingPrivacy) return;
    setState(() => _togglingPrivacy = true);
    try {
      await _dio().post('location-sharing/update', data: {
        'userId': int.tryParse(widget.userId) ?? widget.userId,
        'locationSharing': !nextPrivate,
      });
      final prefs = await SharedPreferences.getInstance();
      await prefs.setBool(PrefConst.locationSharing, !nextPrivate);
      if (!mounted) return;
      setState(() {
        _privateMode = nextPrivate;
        _togglingPrivacy = false;
      });
      widget.onPrivateModeChanged(nextPrivate);
      _showSnack(
        nextPrivate
            ? 'Private Mode ON · Live location sharing paused'
            : 'Private Mode OFF · Live location sharing active',
        isSuccess: true,
      );
    } on DioException catch (e) {
      if (!mounted) return;
      setState(() => _togglingPrivacy = false);
      final data = e.response?.data;
      final msg = data is Map && data['message'] != null
          ? data['message'].toString()
          : (e.message ?? 'Could not update privacy setting');
      _showSnack(msg, isError: true);
    } catch (e) {
      if (!mounted) return;
      setState(() => _togglingPrivacy = false);
      _showSnack('Could not update privacy setting: $e', isError: true);
    }
  }

  Future<void> _openLanguageDialog() async {
    final chosen = await showDialog<String>(
      context: context,
      builder: (ctx) => SimpleDialog(
        title: const Text('Language'),
        children: _languages.map((lang) {
          final selected = lang.code == _languageCode;
          return RadioListTile<String>(
            value: lang.code,
            groupValue: _languageCode,
            title: Text(lang.label),
            selected: selected,
            onChanged: (v) => Navigator.pop(ctx, v),
          );
        }).toList(),
      ),
    );
    if (chosen == null || chosen == _languageCode) return;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('selected_language_code', chosen);
    Get.updateLocale(Locale(chosen));
    if (!mounted) return;
    setState(() => _languageCode = chosen);
    final label = _languages.firstWhere((l) => l.code == chosen).label;
    _showSnack('Language set to $label (saved on this browser).', isSuccess: true);
  }

  Future<void> _openThemeDialog() async {
    final chosen = await showDialog<ThemeMode>(
      context: context,
      builder: (ctx) => SimpleDialog(
        title: const Text('Theme'),
        children: [
          RadioListTile<ThemeMode>(
            value: ThemeMode.light,
            groupValue: _themeMode,
            title: const Text('Light'),
            onChanged: (v) => Navigator.pop(ctx, v),
          ),
          RadioListTile<ThemeMode>(
            value: ThemeMode.dark,
            groupValue: _themeMode,
            title: const Text('Dark'),
            onChanged: (v) => Navigator.pop(ctx, v),
          ),
          RadioListTile<ThemeMode>(
            value: ThemeMode.system,
            groupValue: _themeMode,
            title: const Text('System default'),
            onChanged: (v) => Navigator.pop(ctx, v),
          ),
        ],
      ),
    );
    if (chosen == null || chosen == _themeMode) return;
    final prefs = await SharedPreferences.getInstance();
    final str = chosen == ThemeMode.dark
        ? 'dark'
        : (chosen == ThemeMode.system ? 'system' : 'light');
    await prefs.setString('web_theme_mode', str);
    Get.changeThemeMode(chosen);
    if (!mounted) return;
    setState(() => _themeMode = chosen);
    _showSnack('Theme updated to ${str[0].toUpperCase()}${str.substring(1)}.', isSuccess: true);
  }

  Future<void> _openLegalDialog() async {
    await showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Legal'),
        content: SizedBox(
          width: 460,
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: _legalDocs.map((doc) {
                return ListTile(
                  contentPadding: EdgeInsets.zero,
                  leading: const CircleAvatar(
                    backgroundColor: Color(0xFFEDE9FE),
                    child: Icon(Icons.description_outlined, color: Color(0xFF5B4CE6), size: 20),
                  ),
                  title: Text(doc.title, style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 14)),
                  subtitle: Text(doc.subtitle, style: const TextStyle(fontSize: 12)),
                  trailing: const Icon(Icons.open_in_new_rounded, size: 18),
                  onTap: () async {
                    final uri = Uri.parse('$_legalBaseUrl${doc.path}');
                    final ok = await launchUrl(uri, webOnlyWindowName: '_blank');
                    if (!ok && mounted) {
                      _showSnack('Could not open ${doc.title}.', isError: true);
                    }
                  },
                );
              }).toList(),
            ),
          ),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Close')),
        ],
      ),
    );
  }

  Future<void> _openSupportDialog() async {
    await showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Help & Support'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text('Reach FG Tracker Support via email or WhatsApp:'),
            const SizedBox(height: 12),
            ListTile(
              contentPadding: EdgeInsets.zero,
              leading: const Icon(Icons.email_outlined, color: Color(0xFF5B4CE6)),
              title: const Text(_supportEmail),
              subtitle: const Text('Send an email'),
              onTap: () async {
                final uri = Uri.parse('mailto:$_supportEmail?subject=FG%20Tracker%20Web%20Support');
                await launchUrl(uri, webOnlyWindowName: '_blank');
              },
            ),
            ListTile(
              contentPadding: EdgeInsets.zero,
              leading: const Icon(Icons.chat_outlined, color: Color(0xFF16A34A)),
              title: const Text('WhatsApp Support'),
              subtitle: const Text('Open WhatsApp chat'),
              onTap: () async {
                final uri = Uri.parse('https://wa.me/$_supportWhatsApp');
                await launchUrl(uri, webOnlyWindowName: '_blank');
              },
            ),
          ],
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Close')),
        ],
      ),
    );
  }

  Future<void> _shareApp() async {
    await Clipboard.setData(const ClipboardData(text: _legalBaseUrl));
    _showSnack('App link copied: $_legalBaseUrl', isSuccess: true);
  }

  Future<void> _confirmLogout() async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Log out Web session?'),
        content: const Text(
          'This will disconnect your current browser session. Your mobile app session will stay signed in.',
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Cancel')),
          ElevatedButton(
            onPressed: () => Navigator.pop(ctx, true),
            style: ElevatedButton.styleFrom(
              backgroundColor: const Color(0xFF5B4CE6),
              foregroundColor: Colors.white,
            ),
            child: const Text('Log out'),
          ),
        ],
      ),
    );
    if (confirm == true) {
      widget.onLogout();
    }
  }

  Future<void> _confirmDeleteAccount() async {
    if (_deletingAccount) return;
    String selectedReason = 'I no longer need this account';
    const reasons = [
      'I no longer need this account',
      'Privacy concerns',
      'Too many notifications / battery',
      'Switching to another app or device',
      'Other reason',
    ];

    final confirmed = await showDialog<bool>(
      context: context,
      barrierDismissible: false,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDlgState) => AlertDialog(
          title: const Row(
            children: [
              Icon(Icons.warning_amber_rounded, color: Color(0xFFDC2626)),
              SizedBox(width: 8),
              Expanded(
                child: Text(
                  'Delete Account',
                  style: TextStyle(color: Color(0xFFDC2626), fontWeight: FontWeight.w700),
                ),
              ),
            ],
          ),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'Are you sure you want to permanently delete your FG Tracker account?',
                style: TextStyle(fontWeight: FontWeight.w600),
              ),
              const SizedBox(height: 8),
              const Text(
                'This action cannot be undone and removes your account from both web and mobile.',
                style: TextStyle(fontSize: 12.5, color: Colors.black54),
              ),
              const SizedBox(height: 14),
              const Text(
                'Reason for leaving',
                style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600),
              ),
              const SizedBox(height: 6),
              DropdownButtonFormField<String>(
                value: selectedReason,
                isExpanded: true,
                decoration: const InputDecoration(border: OutlineInputBorder()),
                items: reasons
                    .map((r) => DropdownMenuItem(value: r, child: Text(r)))
                    .toList(),
                onChanged: (v) {
                  if (v != null) setDlgState(() => selectedReason = v);
                },
              ),
            ],
          ),
          actions: [
            TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Cancel')),
            ElevatedButton(
              onPressed: () => Navigator.pop(ctx, true),
              style: ElevatedButton.styleFrom(
                backgroundColor: const Color(0xFFDC2626),
                foregroundColor: Colors.white,
              ),
              child: const Text('Delete Forever'),
            ),
          ],
        ),
      ),
    );
    if (confirmed != true) return;

    setState(() => _deletingAccount = true);
    try {
      final res = await _dio().post('delete-account', data: {'reason': selectedReason});
      final body = res.data;
      if (body is Map && body['status'] == false) {
        if (!mounted) return;
        setState(() => _deletingAccount = false);
        _showSnack((body['message'] ?? 'Failed to delete account').toString(), isError: true);
        return;
      }
      if (!mounted) return;
      _showSnack('Account deleted.', isSuccess: true);
      await widget.onAccountDeleted();
    } on DioException catch (e) {
      if (!mounted) return;
      setState(() => _deletingAccount = false);
      if (e.response?.statusCode == 401) {
        await widget.onAccountDeleted();
        return;
      }
      final body = e.response?.data;
      final msg = body is Map && body['message'] != null
          ? body['message'].toString()
          : (e.message ?? 'Failed to delete account');
      _showSnack(msg, isError: true);
    } catch (e) {
      if (!mounted) return;
      setState(() => _deletingAccount = false);
      _showSnack('Failed to delete account: $e', isError: true);
    }
  }

  String get _currentLanguageLabel =>
      _languages.firstWhere((l) => l.code == _languageCode, orElse: () => _languages.first).label;

  String get _currentThemeLabel => switch (_themeMode) {
        ThemeMode.dark => 'Dark',
        ThemeMode.system => 'System default',
        _ => 'Light',
      };

  @override
  Widget build(BuildContext context) {
    final avatarUrl = _resolveImageUrl(_profileImage);
    final initial = _name.isNotEmpty ? _name[0].toUpperCase() : 'U';

    return Scaffold(
      backgroundColor: Theme.of(context).scaffoldBackgroundColor,
      body: RefreshIndicator(
        onRefresh: _loadSettingsAndProfile,
        child: ListView(
          padding: const EdgeInsets.all(24),
          children: [
            Row(
              children: [
                const Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Settings',
                        style: TextStyle(fontSize: 22, fontWeight: FontWeight.w700),
                      ),
                      SizedBox(height: 2),
                      Text(
                        'Profile, privacy, notifications, language, theme, legal & account',
                        style: TextStyle(fontSize: 13, color: Color(0xFF6B7280)),
                      ),
                    ],
                  ),
                ),
                IconButton(
                  tooltip: 'Refresh settings',
                  onPressed: _loading ? null : _loadSettingsAndProfile,
                  icon: const Icon(Icons.refresh_rounded, color: Color(0xFF5B4CE6)),
                ),
              ],
            ),
            const SizedBox(height: 18),
            if (_error != null)
              Container(
                margin: const EdgeInsets.only(bottom: 16),
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: const Color(0xFFFEF2F2),
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: const Color(0xFFFECACA)),
                ),
                child: Row(
                  children: [
                    const Icon(Icons.error_outline, color: Color(0xFFB91C1C)),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Text(
                        _error!,
                        style: const TextStyle(color: Color(0xFFB91C1C), fontSize: 13),
                      ),
                    ),
                    TextButton(
                      onPressed: _loadSettingsAndProfile,
                      child: const Text('Retry'),
                    ),
                  ],
                ),
              ),
            // Profile card
            Container(
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(
                color: Theme.of(context).cardColor,
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: const Color(0xFFE6E8F0)),
              ),
              child: _loading
                  ? const Center(
                      child: Padding(
                        padding: EdgeInsets.all(20),
                        child: CircularProgressIndicator(),
                      ),
                    )
                  : Wrap(
                      spacing: 16,
                      runSpacing: 16,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      alignment: WrapAlignment.spaceBetween,
                      children: [
                        Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            CircleAvatar(
                              radius: 34,
                              backgroundColor: const Color(0xFFEDE9FE),
                              child: avatarUrl.isNotEmpty
                                  ? ClipOval(
                                      child: Image.network(
                                        avatarUrl,
                                        width: 68,
                                        height: 68,
                                        fit: BoxFit.cover,
                                        errorBuilder: (_, __, ___) => Text(
                                          initial,
                                          style: const TextStyle(
                                            fontSize: 22,
                                            fontWeight: FontWeight.w700,
                                            color: Color(0xFF5B4CE6),
                                          ),
                                        ),
                                      ),
                                    )
                                  : Text(
                                      initial,
                                      style: const TextStyle(
                                        fontSize: 22,
                                        fontWeight: FontWeight.w700,
                                        color: Color(0xFF5B4CE6),
                                      ),
                                    ),
                            ),
                            const SizedBox(width: 16),
                            Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  _name.isNotEmpty ? _name : 'FG Tracker User',
                                  style: const TextStyle(
                                    fontSize: 18,
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                                if (_phone.isNotEmpty) ...[
                                  const SizedBox(height: 2),
                                  Text(
                                    _phone,
                                    style: const TextStyle(fontSize: 13, color: Color(0xFF6B7280)),
                                  ),
                                ],
                                if (_email.isNotEmpty) ...[
                                  const SizedBox(height: 2),
                                  Text(
                                    _email,
                                    style: const TextStyle(fontSize: 13, color: Color(0xFF6B7280)),
                                  ),
                                ],
                              ],
                            ),
                          ],
                        ),
                        ElevatedButton.icon(
                          onPressed: _openEditProfileDialog,
                          icon: const Icon(Icons.edit_outlined, size: 18),
                          label: const Text('Edit Profile'),
                          style: ElevatedButton.styleFrom(
                            backgroundColor: const Color(0xFF5B4CE6),
                            foregroundColor: Colors.white,
                            padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 12),
                            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                          ),
                        ),
                      ],
                    ),
            ),
            const SizedBox(height: 18),
            // Settings list matching mobile SettingsScreen order + web extras
            Container(
              decoration: BoxDecoration(
                color: Theme.of(context).cardColor,
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: const Color(0xFFE6E8F0)),
              ),
              child: Column(
                children: [
                  _settingsTile(
                    icon: Icons.translate_rounded,
                    title: 'Language',
                    subtitle: _currentLanguageLabel,
                    onTap: _openLanguageDialog,
                  ),
                  const Divider(height: 1),
                  _settingsTile(
                    icon: Icons.palette_outlined,
                    title: 'Theme',
                    subtitle: _currentThemeLabel,
                    onTap: _openThemeDialog,
                  ),
                  const Divider(height: 1),
                  SwitchListTile(
                    secondary: const CircleAvatar(
                      backgroundColor: Color(0xFFEDE9FE),
                      child: Icon(Icons.visibility_off_outlined, color: Color(0xFF5B4CE6)),
                    ),
                    title: const Text('Private Mode (Location Privacy)', style: TextStyle(fontWeight: FontWeight.w600)),
                    subtitle: Text(
                      _privateMode
                          ? 'Live location sharing is paused (synced with app)'
                          : 'Live location sharing is active (synced with app)',
                    ),
                    value: _privateMode,
                    onChanged: _togglingPrivacy ? null : _togglePrivacy,
                  ),
                  const Divider(height: 1),
                  _settingsTile(
                    icon: Icons.notifications_outlined,
                    title: 'Notifications',
                    subtitle: 'View recent notifications',
                    onTap: widget.onNotificationsTap,
                  ),
                  const Divider(height: 1),
                  _settingsTile(
                    icon: Icons.gavel_rounded,
                    title: 'Legal',
                    subtitle: 'Privacy policy, terms, agreements & security',
                    onTap: _openLegalDialog,
                  ),
                  const Divider(height: 1),
                  _settingsTile(
                    icon: Icons.help_outline_rounded,
                    title: 'Help & Support',
                    subtitle: 'Contact FG Tracker support via email or WhatsApp',
                    onTap: _openSupportDialog,
                  ),
                  const Divider(height: 1),
                  _badgeTile(
                    icon: Icons.data_saver_on_rounded,
                    title: 'Data & Storage',
                    subtitle: 'Network usage, call data saver & auto-download',
                    badge: 'Coming Soon',
                    onTap: () => _showSnack('Data & Storage is coming soon on FG Tracker Web.'),
                  ),
                  const Divider(height: 1),
                  _badgeTile(
                    icon: Icons.system_update_rounded,
                    title: 'Update App',
                    subtitle: 'Over-the-air mobile app updates',
                    badge: 'Available in the mobile app',
                    onTap: () => _showSnack('Update App is available in the mobile app.'),
                  ),
                  const Divider(height: 1),
                  _settingsTile(
                    icon: Icons.share_rounded,
                    title: 'Share App',
                    subtitle: 'Copy FG Tracker invite link',
                    onTap: _shareApp,
                  ),
                  const Divider(height: 1),
                  _badgeTile(
                    icon: Icons.star_rate_rounded,
                    title: 'Rate App',
                    subtitle: 'Rate us on Play Store or App Store',
                    badge: 'Available in the mobile app',
                    onTap: () => _showSnack('Rate App is available in the mobile app.'),
                  ),
                  const Divider(height: 1),
                  ListTile(
                    leading: CircleAvatar(
                      backgroundColor: Colors.orange.shade50,
                      child: Icon(Icons.logout_rounded, color: Colors.orange.shade800),
                    ),
                    title: Text(
                      'Log out Web session',
                      style: TextStyle(fontWeight: FontWeight.w600, color: Colors.orange.shade900),
                    ),
                    subtitle: const Text('Disconnect this browser from your account'),
                    onTap: _confirmLogout,
                  ),
                ],
              ),
            ),
            const SizedBox(height: 18),
            SizedBox(
              width: double.infinity,
              height: 48,
              child: ElevatedButton.icon(
                onPressed: _deletingAccount ? null : _confirmDeleteAccount,
                icon: _deletingAccount
                    ? const SizedBox(
                        width: 18,
                        height: 18,
                        child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white),
                      )
                    : const Icon(Icons.delete_forever_rounded),
                label: const Text(
                  'Delete Account',
                  style: TextStyle(fontWeight: FontWeight.w700),
                ),
                style: ElevatedButton.styleFrom(
                  backgroundColor: const Color(0xFFDC2626),
                  foregroundColor: Colors.white,
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _settingsTile({
    required IconData icon,
    required String title,
    required String subtitle,
    required VoidCallback onTap,
  }) {
    return ListTile(
      leading: CircleAvatar(
        backgroundColor: const Color(0xFFEDE9FE),
        child: Icon(icon, color: const Color(0xFF5B4CE6)),
      ),
      title: Text(title, style: const TextStyle(fontWeight: FontWeight.w600)),
      subtitle: Text(subtitle),
      trailing: const Icon(Icons.chevron_right_rounded, color: Color(0xFF7E69F7)),
      onTap: onTap,
    );
  }

  Widget _badgeTile({
    required IconData icon,
    required String title,
    required String subtitle,
    required String badge,
    required VoidCallback onTap,
  }) {
    return ListTile(
      leading: CircleAvatar(
        backgroundColor: const Color(0xFFF3F4F6),
        child: Icon(icon, color: const Color(0xFF9CA3AF)),
      ),
      title: Text(title, style: const TextStyle(fontWeight: FontWeight.w600, color: Color(0xFF6B7280))),
      subtitle: Text(subtitle, style: const TextStyle(color: Color(0xFF9CA3AF))),
      trailing: Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
        decoration: BoxDecoration(
          color: const Color(0xFFEDE9FE),
          borderRadius: BorderRadius.circular(999),
        ),
        child: Text(
          badge,
          style: const TextStyle(fontSize: 10.5, fontWeight: FontWeight.w700, color: Color(0xFF5B4CE6)),
        ),
      ),
      onTap: onTap,
    );
  }
}
