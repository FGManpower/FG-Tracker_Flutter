import 'dart:async';
import 'dart:io';

import 'package:cached_network_image/cached_network_image.dart';
import 'package:fgtracker/app/Core/constant/const_res.dart';
import 'package:fgtracker/app/Core/values/Utils.dart';
import 'package:fgtracker/app/Data/Repositories/GroupRepo.dart';
import 'package:fgtracker/app/Data/Services/contact_name_resolver.dart';
import 'package:fgtracker/app/Model/user_profileList_res.dart';
import 'package:fgtracker/app/global_widget/default_profile_avatar.dart';
import 'package:fgtracker/app/modules/Group/controller/Group_Controller.dart';
import 'package:fgtracker/app/modules/Messages/Controller/chat_list_controller.dart';
import 'package:fgtracker/app/modules/Messages/Controller/newChat_controller.dart';
import 'package:fgtracker/app/routes/app_pages.dart';
import 'package:fgtracker/gen/fonts.gen.dart';
import 'package:fgtracker/l10n/l10n.dart';
import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:get/get.dart';
import 'package:image_picker/image_picker.dart';

/// 2-step WhatsApp-style New Group flow from Contacts:
/// Step 1: Select members (with search) -> Step 2: Group name, photo & create.
Future<void> showNewGroupFromContactsSheet(BuildContext context) async {
  await showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    backgroundColor: Colors.transparent,
    builder: (_) => const _NewGroupFromContactsSheet(),
  );
}

class _NewGroupFromContactsSheet extends StatefulWidget {
  const _NewGroupFromContactsSheet();

  @override
  State<_NewGroupFromContactsSheet> createState() =>
      _NewGroupFromContactsSheetState();
}

class _NewGroupFromContactsSheetState
    extends State<_NewGroupFromContactsSheet> {
  static const Color _accent = Color(0xFF5045B9);

  int _step = 0; // 0 = select members, 1 = group info
  final TextEditingController _searchCtrl = TextEditingController();
  final TextEditingController _nameCtrl = TextEditingController();
  final TextEditingController _descCtrl = TextEditingController();
  final GlobalKey<FormState> _formKey = GlobalKey<FormState>();

  final Set<int> _selectedIds = <int>{};
  String _searchQuery = '';
  File? _groupPhoto;
  bool _isCreating = false;
  String? _errorMsg;

  @override
  void dispose() {
    _searchCtrl.dispose();
    _nameCtrl.dispose();
    _descCtrl.dispose();
    super.dispose();
  }

  List<UserListData> _allCandidates() {
    if (!Get.isRegistered<NewChatController>()) return const [];
    final nc = Get.find<NewChatController>();
    return nc.matchedUsers.where((u) => u.userId != null).toList();
  }

  Future<void> _pickPhoto() async {
    try {
      final picked = await ImagePicker().pickImage(
        source: ImageSource.gallery,
        imageQuality: 80,
      );
      if (picked != null && mounted) {
        setState(() => _groupPhoto = File(picked.path));
      }
    } catch (_) {}
  }

  Future<void> _createGroup() async {
    if (_isCreating) return;
    if (!(_formKey.currentState?.validate() ?? false)) return;

    setState(() {
      _isCreating = true;
      _errorMsg = null;
    });

    try {
      final result = await GroupRepo.createGroup(
        {
          'groupName': _nameCtrl.text.trim(),
          'groupDesc': _descCtrl.text.trim(),
        },
        imagePath: _groupPhoto?.path,
      );

      if (result.status != true) {
        setState(() {
          _errorMsg = result.message ?? appL10n.common_somethingWentWrong;
          _isCreating = false;
        });
        return;
      }

      final dataMap = result.data is Map
          ? Map<String, dynamic>.from(result.data as Map)
          : <String, dynamic>{};
      final gid =
          (dataMap['groupId'] ?? dataMap['id'] ?? '').toString().trim();

      if (gid.isNotEmpty && _selectedIds.isNotEmpty) {
        try {
          final memberIds = _selectedIds.map((e) => e.toString()).toList();
          await GroupRepo.addGroupMember({
            'groupId': gid,
            if (memberIds.length == 1)
              'userId': memberIds.first
            else
              'userIds': memberIds,
          });
        } catch (_) {}
      }

      if (Get.isRegistered<GroupController>()) {
        await Get.find<GroupController>().getGroupData();
      }
      if (Get.isRegistered<ChatListController>()) {
        unawaited(
          Get.find<ChatListController>().refreshChats(trigger: 'new_group'),
        );
      }

      if (!mounted) return;
      Navigator.of(context).pop();
      Utils().fluttertoast(result.message ?? 'Group created');

      if (gid.isNotEmpty) {
        Get.toNamed(
          Routes.groupChatScreen,
          arguments: {
            'groupId': int.tryParse(gid) ?? gid,
            'groupName':
                dataMap['groupName']?.toString() ?? _nameCtrl.text.trim(),
            'groupDesc':
                dataMap['groupDesc']?.toString() ?? _descCtrl.text.trim(),
            'groupImage': dataMap['groupProfile']?.toString() ??
                dataMap['groupImage']?.toString() ??
                '',
            'isCreator': true,
          },
        );
      }
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _errorMsg = e.toString();
        _isCreating = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final cs = theme.colorScheme;
    final isDark = theme.brightness == Brightness.dark;
    final sheetBg = isDark ? cs.surface : Colors.white;
    final cardBg = isDark ? cs.surfaceContainerHighest : const Color(0xFFF3F4F8);

    final bottomInset = MediaQuery.viewInsetsOf(context).bottom;
    final maxH = MediaQuery.sizeOf(context).height * 0.86;

    return SafeArea(
      top: false,
      child: Container(
        constraints: BoxConstraints(maxHeight: maxH),
        padding: EdgeInsets.only(bottom: bottomInset),
        decoration: BoxDecoration(
          color: sheetBg,
          borderRadius: BorderRadius.vertical(top: Radius.circular(22.r)),
        ),
        child: _step == 0
            ? _buildSelectMembersStep(cs, cardBg)
            : _buildGroupInfoStep(cs, cardBg),
      ),
    );
  }

  Widget _buildSelectMembersStep(ColorScheme cs, Color cardBg) {
    final all = _allCandidates();
    final q = _searchQuery.trim().toLowerCase();
    final qDigits = q.replaceAll(RegExp(r'[^0-9]'), '');
    final filtered = q.isEmpty
        ? all
        : all.where((u) {
            final name = ContactNameResolver.instance
                .resolve(
                  phone: u.mobileNo,
                  dbName: u.name,
                  fallback: '',
                )
                .toLowerCase();
            final mobile = (u.mobileNo ?? '').toLowerCase();
            if (name.contains(q) || mobile.contains(q)) return true;
            if (qDigits.isNotEmpty) {
              return mobile.replaceAll(RegExp(r'[^0-9]'), '').contains(qDigits);
            }
            return false;
          }).toList();

    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        SizedBox(height: 10.h),
        Container(
          width: 38.w,
          height: 4.h,
          decoration: BoxDecoration(
            color: cs.outline.withValues(alpha: 0.35),
            borderRadius: BorderRadius.circular(2.r),
          ),
        ),
        Padding(
          padding: EdgeInsets.fromLTRB(16.w, 12.h, 12.w, 8.h),
          child: Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'New Group',
                      style: TextStyle(
                        fontSize: 18.sp,
                        fontFamily: FontFamily.interBold,
                        color: cs.onSurface,
                      ),
                    ),
                    Text(
                      '${_selectedIds.length} selected',
                      style: TextStyle(
                        fontSize: 12.5.sp,
                        color: _accent,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ],
                ),
              ),
              TextButton(
                onPressed: () => setState(() => _step = 1),
                style: TextButton.styleFrom(
                  backgroundColor: _accent,
                  foregroundColor: Colors.white,
                  padding: EdgeInsets.symmetric(horizontal: 16.w, vertical: 8.h),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(20.r),
                  ),
                ),
                child: Text(
                  _selectedIds.isEmpty ? 'Skip' : 'Next',
                  style: TextStyle(
                    fontSize: 13.sp,
                    fontFamily: FontFamily.interSemiBold,
                  ),
                ),
              ),
            ],
          ),
        ),
        Padding(
          padding: EdgeInsets.symmetric(horizontal: 16.w),
          child: TextField(
            controller: _searchCtrl,
            onChanged: (v) => setState(() => _searchQuery = v),
            decoration: InputDecoration(
              hintText: 'Search contacts...',
              prefixIcon: const Icon(Icons.search_rounded),
              filled: true,
              fillColor: cardBg,
              isDense: true,
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(14.r),
                borderSide: BorderSide.none,
              ),
            ),
          ),
        ),
        SizedBox(height: 8.h),
        Flexible(
          child: filtered.isEmpty
              ? Padding(
                  padding: EdgeInsets.all(28.w),
                  child: Text(
                    all.isEmpty
                        ? 'No contacts on FG Tracker yet. Tap Skip to create a group.'
                        : 'No matching contacts',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      fontSize: 13.5.sp,
                      color: cs.onSurfaceVariant,
                    ),
                  ),
                )
              : ListView.separated(
                  shrinkWrap: true,
                  itemCount: filtered.length,
                  separatorBuilder: (_, __) => Divider(
                    height: 1,
                    indent: 68.w,
                    color: cs.outline.withValues(alpha: 0.12),
                  ),
                  itemBuilder: (_, idx) {
                    final u = filtered[idx];
                    final uid = u.userId!;
                    final selected = _selectedIds.contains(uid);
                    final name = ContactNameResolver.instance.resolve(
                      phone: u.mobileNo,
                      dbName: u.name,
                      fallback: 'User',
                    );
                    final avatar = u.profileImage ?? '';
                    return ListTile(
                      leading: CircleAvatar(
                        radius: 22.r,
                        backgroundColor: _accent.withValues(alpha: 0.12),
                        backgroundImage: avatar.isNotEmpty
                            ? CachedNetworkImageProvider(
                                ConstRes.aImageBaseUrl + avatar)
                            : null,
                        child: avatar.isEmpty
                            ? DefaultProfileAvatar(size: 44.r, iconSize: 22.sp)
                            : null,
                      ),
                      title: Text(
                        name,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: 14.5.sp,
                          fontFamily: FontFamily.interSemiBold,
                          color: cs.onSurface,
                        ),
                      ),
                      subtitle: Text(
                        u.mobileNo ?? '',
                        style: TextStyle(
                          fontSize: 12.sp,
                          color: cs.onSurfaceVariant,
                        ),
                      ),
                      trailing: Icon(
                        selected
                            ? Icons.check_circle_rounded
                            : Icons.radio_button_unchecked_rounded,
                        color: selected ? _accent : cs.outline,
                      ),
                      onTap: () {
                        setState(() {
                          if (selected) {
                            _selectedIds.remove(uid);
                          } else {
                            _selectedIds.add(uid);
                          }
                        });
                      },
                    );
                  },
                ),
        ),
      ],
    );
  }

  Widget _buildGroupInfoStep(ColorScheme cs, Color cardBg) {
    return SingleChildScrollView(
      padding: EdgeInsets.fromLTRB(16.w, 12.h, 16.w, 20.h),
      child: Form(
        key: _formKey,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                IconButton(
                  icon: Icon(Icons.arrow_back_ios_new_rounded,
                      size: 18.sp, color: cs.onSurface),
                  onPressed: _isCreating ? null : () => setState(() => _step = 0),
                ),
                Expanded(
                  child: Text(
                    'Group Details',
                    style: TextStyle(
                      fontSize: 18.sp,
                      fontFamily: FontFamily.interBold,
                      color: cs.onSurface,
                    ),
                  ),
                ),
                IconButton(
                  icon: Icon(Icons.close_rounded, color: cs.onSurface),
                  onPressed: _isCreating ? null : () => Navigator.of(context).pop(),
                ),
              ],
            ),
            SizedBox(height: 12.h),
            Center(
              child: GestureDetector(
                onTap: _isCreating ? null : _pickPhoto,
                child: Stack(
                  children: [
                    CircleAvatar(
                      radius: 40.r,
                      backgroundColor: _accent.withValues(alpha: 0.12),
                      backgroundImage:
                          _groupPhoto != null ? FileImage(_groupPhoto!) : null,
                      child: _groupPhoto == null
                          ? Icon(Icons.camera_alt_rounded,
                              size: 28.sp, color: _accent)
                          : null,
                    ),
                    Positioned(
                      right: 0,
                      bottom: 0,
                      child: Container(
                        padding: EdgeInsets.all(5.w),
                        decoration: const BoxDecoration(
                          color: _accent,
                          shape: BoxShape.circle,
                        ),
                        child: Icon(Icons.edit_rounded,
                            size: 14.sp, color: Colors.white),
                      ),
                    ),
                  ],
                ),
              ),
            ),
            SizedBox(height: 16.h),
            TextFormField(
              controller: _nameCtrl,
              enabled: !_isCreating,
              validator: (v) => (v == null || v.trim().isEmpty)
                  ? 'Please enter a group name'
                  : null,
              decoration: InputDecoration(
                labelText: 'Group Name *',
                filled: true,
                fillColor: cardBg,
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(14.r),
                  borderSide: BorderSide.none,
                ),
              ),
            ),
            SizedBox(height: 12.h),
            TextFormField(
              controller: _descCtrl,
              enabled: !_isCreating,
              maxLines: 2,
              decoration: InputDecoration(
                labelText: 'Description (optional)',
                filled: true,
                fillColor: cardBg,
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(14.r),
                  borderSide: BorderSide.none,
                ),
              ),
            ),
            if (_selectedIds.isNotEmpty) ...[
              SizedBox(height: 10.h),
              Text(
                '${_selectedIds.length} member(s) will be added to this group',
                style: TextStyle(
                  fontSize: 12.5.sp,
                  color: _accent,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
            if (_errorMsg != null) ...[
              SizedBox(height: 10.h),
              Text(
                _errorMsg!,
                style: TextStyle(color: cs.error, fontSize: 12.5.sp),
              ),
            ],
            SizedBox(height: 18.h),
            ElevatedButton(
              onPressed: _isCreating ? null : _createGroup,
              style: ElevatedButton.styleFrom(
                backgroundColor: _accent,
                foregroundColor: Colors.white,
                padding: EdgeInsets.symmetric(vertical: 14.h),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(14.r),
                ),
              ),
              child: _isCreating
                  ? SizedBox(
                      width: 20.w,
                      height: 20.w,
                      child: const CircularProgressIndicator(
                        strokeWidth: 2.2,
                        color: Colors.white,
                      ),
                    )
                  : Text(
                      'Create Group',
                      style: TextStyle(
                        fontSize: 15.sp,
                        fontFamily: FontFamily.interSemiBold,
                      ),
                    ),
            ),
          ],
        ),
      ),
    );
  }
}
