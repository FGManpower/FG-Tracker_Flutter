import 'dart:async';
import 'package:fgtracker/app/Core/constant/pref_res.dart';
import 'package:fgtracker/app/Core/values/Utils.dart';
import 'package:fgtracker/app/Core/values/global.dart';
import 'package:fgtracker/app/Data/Repositories/call_repo.dart';
import 'package:fgtracker/app/Data/Services/Socket/Socket_Group_Calling.dart';
import 'package:fgtracker/app/Data/Services/connected_members_helper.dart';
import 'package:fgtracker/app/Data/Services/contact_services.dart';
import 'package:fgtracker/app/Data/Services/group_call_service.dart';
import 'package:fgtracker/app/global_widget/connected_member_picker_widgets.dart';
import 'package:fgtracker/app/modules/call/Controller/call_link_handler.dart';
import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:intl/intl.dart';

/// Shows the WhatsApp-style "New Group Call" multi-contact picker reusing
/// [ConnectedMembersHelper] and [ConnectedMemberRowTile].
Future<void> showDirectGroupCallPicker(BuildContext context) async {
  final myId = Global.storageServices.get(PrefConst.userId)?.toString() ?? '';
  final initialCandidates = ConnectedMembersHelper.getCachedCandidates(
    myUserId: myId,
    excludeUserIds: {if (myId.isNotEmpty) myId},
  );

  await showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    backgroundColor: Colors.white,
    shape: RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(22.r)),
    ),
    builder: (sheetCtx) {
      return _DirectGroupCallSheet(
        myUserId: myId,
        initialCandidates: initialCandidates,
        parentContext: context,
      );
    },
  );
}

class _DirectGroupCallSheet extends StatefulWidget {
  const _DirectGroupCallSheet({
    required this.myUserId,
    required this.initialCandidates,
    required this.parentContext,
  });

  final String myUserId;
  final List<ConnectedMemberCandidate> initialCandidates;
  final BuildContext parentContext;

  @override
  State<_DirectGroupCallSheet> createState() => _DirectGroupCallSheetState();
}

class _DirectGroupCallSheetState extends State<_DirectGroupCallSheet>
    with WidgetsBindingObserver {
  late List<ConnectedMemberCandidate> _candidates;
  final Set<String> _selectedIds = <String>{};
  bool _loading = false;
  bool _contactPermissionGranted = true;
  bool _waitingForSettings = false;
  int _loadSeq = 0;
  String _query = '';
  final TextEditingController _searchCtrl = TextEditingController();

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _candidates = List<ConnectedMemberCandidate>.from(widget.initialCandidates);
    _load();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _searchCtrl.dispose();
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state != AppLifecycleState.resumed) return;
    if (_waitingForSettings || !_contactPermissionGranted) {
      _recheckOnResume();
    }
  }

  Future<void> _recheckOnResume() async {
    final bool wasWaiting = _waitingForSettings;
    _waitingForSettings = false;
    final bool hasAccess =
        await ConnectedMembersHelper.hasContactsPermission();
    if (!mounted) return;
    if (hasAccess || wasWaiting) {
      if (hasAccess) ContactService.clearCache();
      await _load(
        requestContactPermission: false,
        forceRefreshContacts: hasAccess,
      );
    }
  }

  Future<void> _onEnableContacts() async {
    final outcome =
        await ConnectedMembersHelper.requestOrOpenContactsSettings();
    if (!mounted) return;
    if (outcome.granted) {
      _waitingForSettings = false;
      ContactService.clearCache();
      await _load(
        requestContactPermission: false,
        forceRefreshContacts: true,
      );
    } else if (outcome.openedSettings) {
      _waitingForSettings = true;
    }
  }

  Future<void> _load({
    bool requestContactPermission = true,
    bool forceRefreshContacts = false,
  }) async {
    final int seq = ++_loadSeq;
    if (_candidates.isEmpty) setState(() => _loading = true);
    try {
      final res = await ConnectedMembersHelper.fetchConnectedMembers(
        myUserId: widget.myUserId,
        excludeUserIds: {if (widget.myUserId.isNotEmpty) widget.myUserId},
        requestContactPermission: requestContactPermission,
        forceRefreshContacts: forceRefreshContacts,
      );
      if (!mounted || seq != _loadSeq) return;
      setState(() {
        _contactPermissionGranted = res.contactPermissionGranted;
        _candidates = res.candidates;
        _loading = false;
      });
    } catch (_) {
      if (mounted && seq == _loadSeq) setState(() => _loading = false);
    }
  }

  List<ConnectedMemberCandidate> get _filtered {
    final q = _query.trim().toLowerCase();
    if (q.isEmpty) return _candidates;
    return _candidates.where((c) {
      return c.displayName.toLowerCase().contains(q) ||
          c.phone.toLowerCase().contains(q);
    }).toList();
  }

  void _toggle(String uid) {
    setState(() {
      if (_selectedIds.contains(uid)) {
        _selectedIds.remove(uid);
      } else {
        if (_selectedIds.length >= 31) {
          Utils().fluttertoast('Maximum 32 participants supported in a call');
          return;
        }
        _selectedIds.add(uid);
      }
    });
  }

  Future<void> _start({required bool isVideo}) async {
    if (_selectedIds.isEmpty) {
      Utils().fluttertoast('Select at least one person');
      return;
    }
    final ids = _selectedIds.toList();
    Navigator.of(context).pop();
    await GroupCallService.instance.startDirectGroupCall(
      widget.parentContext,
      participantIds: ids,
      isVideo: isVideo,
    );
  }

  @override
  Widget build(BuildContext context) {
    final filtered = _filtered;
    return KeyboardAwareModalSheet(
      maxHeight: MediaQuery.sizeOf(context).height * 0.82,
      child: Column(
        children: [
          ConnectedMemberPickerHeader(
            title: 'New Group Call',
            subtitle: _selectedIds.isEmpty
                ? 'Select up to 31 contacts or group members'
                : '${_selectedIds.length} selected',
            onClose: () => Navigator.of(context).pop(),
          ),
          Padding(
            padding: EdgeInsets.symmetric(horizontal: 16.w, vertical: 6.h),
            child: TextField(
              controller: _searchCtrl,
              onChanged: (v) => setState(() => _query = v),
              decoration: InputDecoration(
                hintText: 'Search contacts or group members',
                prefixIcon: const Icon(Icons.search_rounded),
                filled: true,
                fillColor: const Color(0xFFF3F4F8),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(14.r),
                  borderSide: BorderSide.none,
                ),
                contentPadding: EdgeInsets.symmetric(vertical: 10.h),
              ),
            ),
          ),
          if (!_contactPermissionGranted && !_loading)
            ConnectedMemberPermissionBanner(
              onEnablePressed: _onEnableContacts,
            ),
          Expanded(
            child: _loading && filtered.isEmpty
                ? const Center(child: CircularProgressIndicator())
                : filtered.isEmpty
                    ? Center(
                        child: Text(
                          'No contacts or group members available',
                          style: TextStyle(color: Colors.grey.shade600),
                        ),
                      )
                    : ListView.builder(
                        padding: EdgeInsets.symmetric(horizontal: 12.w),
                        itemCount: filtered.length,
                        itemBuilder: (_, index) {
                          final c = filtered[index];
                          final selected = _selectedIds.contains(c.userId);
                          return ConnectedMemberRowTile(
                            candidate: c,
                            onTap: () => _toggle(c.userId),
                            trailing: Checkbox(
                              value: selected,
                              activeColor: ConnectedMemberPickerStyles.primaryPurple,
                              onChanged: (_) => _toggle(c.userId),
                            ),
                          );
                        },
                      ),
          ),
          SafeArea(
            top: false,
            child: Padding(
              padding: EdgeInsets.fromLTRB(16.w, 8.h, 16.w, 12.h),
              child: Row(
                children: [
                  Expanded(
                    child: OutlinedButton.icon(
                      onPressed:
                          _selectedIds.isEmpty ? null : () => _start(isVideo: false),
                      icon: const Icon(Icons.call_rounded),
                      label: const Text('Voice Call'),
                      style: OutlinedButton.styleFrom(
                        foregroundColor: ConnectedMemberPickerStyles.primaryPurple,
                        padding: EdgeInsets.symmetric(vertical: 12.h),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(14.r),
                        ),
                      ),
                    ),
                  ),
                  SizedBox(width: 12.w),
                  Expanded(
                    child: ElevatedButton.icon(
                      onPressed:
                          _selectedIds.isEmpty ? null : () => _start(isVideo: true),
                      icon: const Icon(Icons.videocam_rounded),
                      label: const Text('Video Call'),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: ConnectedMemberPickerStyles.primaryPurple,
                        foregroundColor: Colors.white,
                        padding: EdgeInsets.symmetric(vertical: 12.h),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(14.r),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// Shows upcoming scheduled calls & lets the user create or cancel a scheduled
/// group call (P2 WhatsApp scheduled calls parity).
Future<void> showScheduleCallSheet(
  BuildContext context, {
  String? groupId,
  String? groupName,
}) async {
  await showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    backgroundColor: Colors.white,
    shape: RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(22.r)),
    ),
    builder: (ctx) => _ScheduledCallSheet(
      groupId: groupId,
      groupName: groupName,
    ),
  );
}

class _ScheduledCallSheet extends StatefulWidget {
  const _ScheduledCallSheet({this.groupId, this.groupName});

  final String? groupId;
  final String? groupName;

  @override
  State<_ScheduledCallSheet> createState() => _ScheduledCallSheetState();
}

class _ScheduledCallSheetState extends State<_ScheduledCallSheet> {
  final TextEditingController _titleCtrl = TextEditingController();
  DateTime _scheduledAt = DateTime.now().add(const Duration(hours: 1));
  bool _isVideo = true;
  bool _submitting = false;
  bool _loadingList = true;
  List<Map<String, dynamic>> _items = <Map<String, dynamic>>[];
  final Set<String> _selectedParticipantIds = <String>{};
  List<ConnectedMemberCandidate> _candidates = <ConnectedMemberCandidate>[];
  StreamSubscription<Map<String, dynamic>>? _schedSub;

  @override
  void initState() {
    super.initState();
    if (widget.groupName != null && widget.groupName!.isNotEmpty) {
      _titleCtrl.text = '${widget.groupName} Sync';
    }
    _fetchList();
    if (widget.groupId == null || widget.groupId!.isEmpty) {
      _loadCandidates();
    }
    _schedSub = Socket_GroupCallService.instance.scheduledCallStream.listen((_) {
      if (mounted) _fetchList();
    });
  }

  @override
  void dispose() {
    _schedSub?.cancel();
    _titleCtrl.dispose();
    super.dispose();
  }

  Future<void> _loadCandidates() async {
    final myId = Global.storageServices.get(PrefConst.userId)?.toString() ?? '';
    final cached = ConnectedMembersHelper.getCachedCandidates(
      myUserId: myId,
      excludeUserIds: {if (myId.isNotEmpty) myId},
    );
    if (mounted) setState(() => _candidates = cached);
    final res = await ConnectedMembersHelper.fetchConnectedMembers(
      myUserId: myId,
      excludeUserIds: {if (myId.isNotEmpty) myId},
      requestContactPermission: false,
    );
    if (mounted && res.candidates.isNotEmpty) {
      setState(() => _candidates = res.candidates);
    }
  }

  Future<void> _pickParticipants() async {
    if (_candidates.isEmpty) {
      await _loadCandidates();
    }
    if (!mounted) return;
    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.white,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20.r)),
      ),
      builder: (pickerCtx) {
        String q = '';
        return StatefulBuilder(
          builder: (ctx, setPickerState) {
            final filtered = q.trim().isEmpty
                ? _candidates
                : _candidates.where((c) =>
                    c.displayName.toLowerCase().contains(q.toLowerCase()) ||
                    c.phone.toLowerCase().contains(q.toLowerCase())).toList();
            return KeyboardAwareModalSheet(
              maxHeight: MediaQuery.sizeOf(ctx).height * 0.72,
              child: Column(
                children: [
                  ConnectedMemberPickerHeader(
                    title: 'Select Participants',
                    subtitle: '${_selectedParticipantIds.length} selected',
                    onClose: () => Navigator.of(pickerCtx).pop(),
                  ),
                  Padding(
                    padding: EdgeInsets.symmetric(horizontal: 16.w, vertical: 6.h),
                    child: TextField(
                      onChanged: (v) => setPickerState(() => q = v),
                      decoration: InputDecoration(
                        hintText: 'Search contacts or group members',
                        prefixIcon: const Icon(Icons.search_rounded),
                        filled: true,
                        fillColor: const Color(0xFFF3F4F8),
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(12.r),
                          borderSide: BorderSide.none,
                        ),
                      ),
                    ),
                  ),
                  Expanded(
                    child: filtered.isEmpty
                        ? Center(
                            child: Text(
                              'No contacts or group members available',
                              style: TextStyle(color: Colors.grey.shade600),
                            ),
                          )
                        : ListView.builder(
                            padding: EdgeInsets.symmetric(horizontal: 12.w),
                            itemCount: filtered.length,
                            itemBuilder: (_, idx) {
                              final c = filtered[idx];
                              final sel = _selectedParticipantIds.contains(c.userId);
                              return ConnectedMemberRowTile(
                                candidate: c,
                                onTap: () {
                                  setPickerState(() {
                                    if (sel) {
                                      _selectedParticipantIds.remove(c.userId);
                                    } else {
                                      _selectedParticipantIds.add(c.userId);
                                    }
                                  });
                                  if (mounted) setState(() {});
                                },
                                trailing: Checkbox(
                                  value: sel,
                                  activeColor: ConnectedMemberPickerStyles.primaryPurple,
                                  onChanged: (_) {
                                    setPickerState(() {
                                      if (sel) {
                                        _selectedParticipantIds.remove(c.userId);
                                      } else {
                                        _selectedParticipantIds.add(c.userId);
                                      }
                                    });
                                    if (mounted) setState(() {});
                                  },
                                ),
                              );
                            },
                          ),
                  ),
                  SafeArea(
                    top: false,
                    child: Padding(
                      padding: EdgeInsets.all(14.w),
                      child: SizedBox(
                        width: double.infinity,
                        child: ElevatedButton(
                          style: ElevatedButton.styleFrom(
                            backgroundColor: ConnectedMemberPickerStyles.primaryPurple,
                            foregroundColor: Colors.white,
                            padding: EdgeInsets.symmetric(vertical: 12.h),
                          ),
                          onPressed: () => Navigator.of(pickerCtx).pop(),
                          child: const Text('Done'),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            );
          },
        );
      },
    );
  }

  Future<void> _startOrJoinScheduledCall(Map<String, dynamic> item) async {
    final parentCtx = context;
    final resp = await CallRepo.startScheduledCall(item['id']);
    final started = (resp['status'] == true && resp['data'] is Map)
        ? Map<String, dynamic>.from(resp['data'] as Map)
        : item;
    if (mounted) Navigator.of(context).pop();

    final String? gId = started['groupId']?.toString();
    final String? tok = started['linkToken']?.toString();
    final bool isVid = started['isVideo'] == true;
    if (gId != null && gId.isNotEmpty && gId != 'null') {
      await GroupCallService.instance.startGroupCall(
        parentCtx,
        groupId: gId,
        groupName: (started['groupName'] ?? started['title'] ?? 'Scheduled Call').toString(),
        isVideo: isVid,
      );
      return;
    }
    if (tok != null && tok.isNotEmpty && tok != 'null') {
      await CallLinkHandler.joinCallLink(tok);
      return;
    }
    final rawIds = (started['participantIds'] as List?) ?? const [];
    final myId = Global.storageServices.get(PrefConst.userId)?.toString() ?? '';
    final otherIds = rawIds
        .map((e) => e.toString())
        .where((id) => id.isNotEmpty && id != myId)
        .toList();
    if (otherIds.isNotEmpty) {
      await GroupCallService.instance.startDirectGroupCall(
        parentCtx,
        participantIds: otherIds,
        isVideo: isVid,
        callName: started['title']?.toString(),
      );
    } else {
      Utils().fluttertoast('No call link or participants configured for this call');
    }
  }

  Future<void> _fetchList() async {
    final list = await CallRepo.getScheduledCalls(groupId: widget.groupId);
    if (!mounted) return;
    setState(() {
      _items = list;
      _loadingList = false;
    });
  }

  Future<void> _pickDateTime() async {
    final d = await showDatePicker(
      context: context,
      initialDate: _scheduledAt,
      firstDate: DateTime.now(),
      lastDate: DateTime.now().add(const Duration(days: 365)),
    );
    if (d == null || !mounted) return;
    final t = await showTimePicker(
      context: context,
      initialTime: TimeOfDay.fromDateTime(_scheduledAt),
    );
    if (t == null || !mounted) return;
    setState(() {
      _scheduledAt = DateTime(d.year, d.month, d.day, t.hour, t.minute);
    });
  }

  Future<void> _create() async {
    final title = _titleCtrl.text.trim();
    if (title.isEmpty) {
      Utils().fluttertoast('Please enter a call title');
      return;
    }
    setState(() => _submitting = true);
    final resp = await CallRepo.createScheduledCall(
      groupId: widget.groupId,
      title: title,
      isVideo: _isVideo,
      scheduledAt: _scheduledAt,
      participantIds: _selectedParticipantIds.isEmpty
          ? null
          : _selectedParticipantIds.toList(),
    );
    if (!mounted) return;
    setState(() => _submitting = false);
    if (resp['status'] == true) {
      Utils().fluttertoast('Call scheduled');
      _titleCtrl.clear();
      _selectedParticipantIds.clear();
      await _fetchList();
    } else {
      Utils().fluttertoast(resp['message']?.toString() ?? 'Could not schedule call');
    }
  }

  @override
  Widget build(BuildContext context) {
    final myId = Global.storageServices.get(PrefConst.userId)?.toString() ?? '';
    return KeyboardAwareModalSheet(
      maxHeight: MediaQuery.sizeOf(context).height * 0.78,
      child: Padding(
        padding: EdgeInsets.fromLTRB(16.w, 12.h, 16.w, 16.h),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            ConnectedMemberPickerHeader(
              title: 'Schedule Call',
              subtitle: widget.groupName?.isNotEmpty == true
                  ? widget.groupName!
                  : 'Plan an upcoming group call with reminders',
              onClose: () => Navigator.of(context).pop(),
            ),
            SizedBox(height: 8.h),
            TextField(
              controller: _titleCtrl,
              decoration: InputDecoration(
                hintText: 'Call title (e.g., Daily Standup)',
                filled: true,
                fillColor: const Color(0xFFF3F4F8),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12.r),
                  borderSide: BorderSide.none,
                ),
              ),
            ),
            SizedBox(height: 10.h),
            if (widget.groupId == null || widget.groupId!.isEmpty) ...[
              InkWell(
                onTap: _pickParticipants,
                borderRadius: BorderRadius.circular(12.r),
                child: Container(
                  padding: EdgeInsets.symmetric(horizontal: 12.w, vertical: 10.h),
                  decoration: BoxDecoration(
                    color: const Color(0xFFF3F4F8),
                    borderRadius: BorderRadius.circular(12.r),
                  ),
                  child: Row(
                    children: [
                      Icon(
                        Icons.group_add_rounded,
                        size: 18.sp,
                        color: ConnectedMemberPickerStyles.primaryPurple,
                      ),
                      SizedBox(width: 8.w),
                      Expanded(
                        child: Text(
                          _selectedParticipantIds.isEmpty
                              ? 'Invite participants (optional · or share link)'
                              : '${_selectedParticipantIds.length} participant(s) invited',
                          style: TextStyle(
                            fontSize: 13.sp,
                            color: const Color(0xFF1E1B4B),
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                      ),
                      const Icon(Icons.chevron_right_rounded, color: Colors.grey),
                    ],
                  ),
                ),
              ),
              SizedBox(height: 10.h),
            ],
            Row(
              children: [
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: _pickDateTime,
                    icon: const Icon(Icons.event_rounded, size: 18),
                    label: Text(
                      DateFormat('MMM d, h:mm a').format(_scheduledAt),
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                ),
                SizedBox(width: 8.w),
                ChoiceChip(
                  label: Text(_isVideo ? 'Video' : 'Voice'),
                  selected: _isVideo,
                  onSelected: (v) => setState(() => _isVideo = v),
                ),
                SizedBox(width: 8.w),
                ElevatedButton(
                  onPressed: _submitting ? null : _create,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: ConnectedMemberPickerStyles.primaryPurple,
                    foregroundColor: Colors.white,
                  ),
                  child: _submitting
                      ? const SizedBox(
                          width: 16,
                          height: 16,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            color: Colors.white,
                          ),
                        )
                      : const Text('Save'),
                ),
              ],
            ),
            SizedBox(height: 12.h),
            Text(
              'Upcoming Scheduled Calls',
              style: TextStyle(
                fontSize: 13.sp,
                fontWeight: FontWeight.w700,
                color: const Color(0xFF1E1B4B),
              ),
            ),
            SizedBox(height: 6.h),
            Expanded(
              child: _loadingList
                  ? const Center(child: CircularProgressIndicator())
                  : _items.isEmpty
                      ? Center(
                          child: Text(
                            'No upcoming scheduled calls',
                            style: TextStyle(color: Colors.grey.shade600),
                          ),
                        )
                      : ListView.separated(
                          itemCount: _items.length,
                          separatorBuilder: (_, __) => const Divider(height: 1),
                          itemBuilder: (_, idx) {
                            final item = _items[idx];
                            final dt = DateTime.tryParse(
                                    item['scheduledAt']?.toString() ?? '')
                                ?.toLocal();
                            final whenStr = dt != null
                                ? DateFormat('EEE, MMM d · h:mm a').format(dt)
                                : '';
                            final bool canCancel =
                                item['creatorId']?.toString() == myId;
                            return ListTile(
                              contentPadding: EdgeInsets.zero,
                              leading: CircleAvatar(
                                backgroundColor: const Color(0xFFEDE9FE),
                                child: Icon(
                                  item['isVideo'] == true
                                      ? Icons.videocam_rounded
                                      : Icons.call_rounded,
                                  color: ConnectedMemberPickerStyles.primaryPurple,
                                ),
                              ),
                              title: Text(
                                item['title']?.toString() ?? 'Scheduled Call',
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                              ),
                              subtitle: Text(whenStr),
                              trailing: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  TextButton(
                                    onPressed: () => _startOrJoinScheduledCall(item),
                                    style: TextButton.styleFrom(
                                      foregroundColor: ConnectedMemberPickerStyles.primaryPurple,
                                      padding: EdgeInsets.symmetric(horizontal: 10.w),
                                    ),
                                    child: Text(
                                      canCancel ? 'Start' : 'Join',
                                      style: const TextStyle(fontWeight: FontWeight.w700),
                                    ),
                                  ),
                                  if (canCancel)
                                    IconButton(
                                      icon: const Icon(Icons.delete_outline,
                                          color: Colors.redAccent),
                                      onPressed: () async {
                                        await CallRepo.cancelScheduledCall(
                                            item['id']);
                                        await _fetchList();
                                      },
                                    ),
                                ],
                              ),
                            );
                          },
                        ),
            ),
          ],
        ),
      ),
    );
  }
}
