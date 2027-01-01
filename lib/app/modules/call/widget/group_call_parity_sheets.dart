import 'dart:async';
import 'package:awesome_notifications/awesome_notifications.dart';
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
import 'package:fgtracker/l10n/l10n.dart';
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
  int _segment = 0; // 0 = All, 1 = Contacts, 2 = Your groups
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
    return _candidates.where((c) {
      if (_segment == 1 && !c.isSavedContact) return false;
      if (_segment == 2 && !c.isInOtherGroup) return false;
      if (q.isEmpty) return true;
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
          Utils().fluttertoast(context.l10n.call_maxParticipantsToast);
          return;
        }
        _selectedIds.add(uid);
      }
    });
  }

  Future<void> _start({required bool isVideo}) async {
    if (_selectedIds.isEmpty) {
      Utils().fluttertoast(context.l10n.call_selectAtLeastOne);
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
    final selectedCandidates = _candidates
        .where((c) => _selectedIds.contains(c.userId))
        .toList();
    final int n = _selectedIds.length;

    return KeyboardAwareModalSheet(
      maxHeight: MediaQuery.sizeOf(context).height * 0.85,
      child: Column(
        children: [
          _CallsSheetHeader(
            title: 'New group call',
            subtitle: '$n of 31 selected',
            onClose: () => Navigator.of(context).pop(),
          ),
          if (selectedCandidates.isNotEmpty)
            SizedBox(
              height: 68.h,
              child: ListView.separated(
                scrollDirection: Axis.horizontal,
                padding: EdgeInsets.symmetric(horizontal: 16.w, vertical: 4.h),
                itemCount: selectedCandidates.length,
                separatorBuilder: (_, __) => SizedBox(width: 12.w),
                itemBuilder: (_, idx) {
                  final c = selectedCandidates[idx];
                  final firstName = c.displayName.split(' ').first;
                  return SizedBox(
                    width: 52.w,
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Stack(
                          clipBehavior: Clip.none,
                          children: [
                            _CandidateAvatar(candidate: c, radius: 18),
                            Positioned(
                              right: -4,
                              top: -4,
                              child: GestureDetector(
                                onTap: () => _toggle(c.userId),
                                child: Container(
                                  width: 18.w,
                                  height: 18.w,
                                  decoration: const BoxDecoration(
                                    color: Color(0xFF1E1B39),
                                    shape: BoxShape.circle,
                                  ),
                                  child: Icon(
                                    Icons.close_rounded,
                                    size: 11.sp,
                                    color: Colors.white,
                                  ),
                                ),
                              ),
                            ),
                          ],
                        ),
                        SizedBox(height: 3.h),
                        Text(
                          firstName,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontSize: 11.sp,
                            color: const Color(0xFF1E1B39),
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                      ],
                    ),
                  );
                },
              ),
            ),
          Padding(
            padding: EdgeInsets.fromLTRB(16.w, 6.h, 16.w, 8.h),
            child: TextField(
              controller: _searchCtrl,
              onChanged: (v) => setState(() => _query = v),
              decoration: InputDecoration(
                hintText: 'Search contacts or group members',
                hintStyle: const TextStyle(color: Color(0xFF6B6880)),
                prefixIcon: const Icon(Icons.search_rounded,
                    color: Color(0xFF6B6880)),
                filled: true,
                fillColor: const Color(0xFFF4F1FA),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(14.r),
                  borderSide: BorderSide.none,
                ),
                contentPadding: EdgeInsets.symmetric(vertical: 10.h),
              ),
            ),
          ),
          Padding(
            padding: EdgeInsets.fromLTRB(16.w, 0, 16.w, 8.h),
            child: Container(
              padding: EdgeInsets.all(3.w),
              decoration: BoxDecoration(
                color: const Color(0xFFF4F1FA),
                borderRadius: BorderRadius.circular(12.r),
              ),
              child: Row(
                children: [
                  _SegmentPill(
                    label: 'All',
                    selected: _segment == 0,
                    onTap: () => setState(() => _segment = 0),
                  ),
                  _SegmentPill(
                    label: 'Contacts',
                    selected: _segment == 1,
                    onTap: () => setState(() => _segment = 1),
                  ),
                  _SegmentPill(
                    label: 'Your groups',
                    selected: _segment == 2,
                    onTap: () => setState(() => _segment = 2),
                  ),
                ],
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
                          context.l10n.call_noContactsOrGroupMembers,
                          style: const TextStyle(color: Color(0xFF6B6880)),
                        ),
                      )
                    : ListView.builder(
                        padding: EdgeInsets.symmetric(horizontal: 14.w),
                        itemCount: filtered.length,
                        itemBuilder: (_, index) {
                          final c = filtered[index];
                          final selected = _selectedIds.contains(c.userId);
                          return _CallsCandidateRow(
                            candidate: c,
                            selected: selected,
                            onTap: () => _toggle(c.userId),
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
                      onPressed: n == 0 ? null : () => _start(isVideo: false),
                      icon: const Icon(Icons.call_rounded, size: 18),
                      label: Text('Voice · $n'),
                      style: OutlinedButton.styleFrom(
                        foregroundColor: const Color(0xFF4A2EEA),
                        disabledForegroundColor:
                            const Color(0xFF4A2EEA).withValues(alpha: 0.4),
                        backgroundColor: const Color(0xFFF4F1FA),
                        side: BorderSide(
                          color: n == 0
                              ? const Color(0xFFECE9F4)
                              : const Color(0xFF4A2EEA).withValues(alpha: 0.3),
                        ),
                        padding: EdgeInsets.symmetric(vertical: 13.h),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(14.r),
                        ),
                      ),
                    ),
                  ),
                  SizedBox(width: 12.w),
                  Expanded(
                    child: _GradientButton(
                      enabled: n > 0,
                      onPressed: n == 0 ? null : () => _start(isVideo: true),
                      icon: Icons.videocam_rounded,
                      label: 'Video · $n',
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
  final theme = Theme.of(context);
  final bg = theme.brightness == Brightness.dark
      ? theme.colorScheme.surface
      : Colors.white;
  await showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    backgroundColor: bg,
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
  bool _titleError = false;
  String? _listError;
  int _reminderMinutes = 15; // 0 = Off, 5, 15, 30
  dynamic _editingId;
  List<Map<String, dynamic>> _items = <Map<String, dynamic>>[];
  final Set<String> _selectedParticipantIds = <String>{};
  List<ConnectedMemberCandidate> _candidates = <ConnectedMemberCandidate>[];
  StreamSubscription<Map<String, dynamic>>? _schedSub;

  @override
  void initState() {
    super.initState();
    if (widget.groupName != null && widget.groupName!.isNotEmpty) {
      _titleCtrl.text =
          appL10n.call_groupSyncDefaultTitle(widget.groupName!);
    }
    _titleCtrl.addListener(_onTitleChanged);
    _fetchList();
    if (widget.groupId == null || widget.groupId!.isEmpty) {
      _loadCandidates();
    }
    _schedSub = Socket_GroupCallService.instance.scheduledCallStream.listen((_) {
      if (mounted) _fetchList();
    });
  }

  void _onTitleChanged() {
    if (!mounted) return;
    if (_titleError && _titleCtrl.text.trim().isNotEmpty) {
      _titleError = false;
    }
    setState(() {});
  }

  @override
  void dispose() {
    _titleCtrl.removeListener(_onTitleChanged);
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
    if (!mounted) return;
    final myId = Global.storageServices.get(PrefConst.userId)?.toString() ?? '';
    final initialCandidates = _candidates.isNotEmpty
        ? _candidates
        : ConnectedMembersHelper.getCachedCandidates(
            myUserId: myId,
            excludeUserIds: {if (myId.isNotEmpty) myId},
          );

    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.white,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20.r)),
      ),
      builder: (_) => _ScheduleParticipantsPickerSheet(
        myUserId: myId,
        initialCandidates: initialCandidates,
        selectedParticipantIds: _selectedParticipantIds,
        onSelectionChanged: () {
          if (mounted) setState(() {});
        },
        onCandidatesLoaded: (loaded) {
          if (mounted) setState(() => _candidates = loaded);
        },
      ),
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
        groupName: (started['groupName'] ??
                started['title'] ??
                appL10n.call_scheduledCall)
            .toString(),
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
      Utils().fluttertoast(appL10n.call_noLinkOrParticipants);
    }
  }

  Future<void> _fetchList() async {
    try {
      if (mounted && _items.isEmpty) {
        setState(() {
          _loadingList = true;
          _listError = null;
        });
      }
      final list = await CallRepo.getScheduledCalls(groupId: widget.groupId);
      if (!mounted) return;
      setState(() {
        _items = list;
        _loadingList = false;
        _listError = null;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _loadingList = false;
        _listError = 'Could not load scheduled calls';
      });
    }
  }

  Future<void> _pickDate() async {
    final now = DateTime.now();
    final d = await showDatePicker(
      context: context,
      initialDate: _scheduledAt.isBefore(now) ? now : _scheduledAt,
      firstDate: DateTime(now.year, now.month, now.day),
      lastDate: now.add(const Duration(days: 365)),
    );
    if (d == null || !mounted) return;
    final candidate = DateTime(
      d.year,
      d.month,
      d.day,
      _scheduledAt.hour,
      _scheduledAt.minute,
    );
    setState(() {
      _scheduledAt = candidate.isBefore(DateTime.now())
          ? DateTime.now().add(const Duration(minutes: 15))
          : candidate;
    });
  }

  Future<void> _pickTime() async {
    final t = await showTimePicker(
      context: context,
      initialTime: TimeOfDay.fromDateTime(_scheduledAt),
    );
    if (t == null || !mounted) return;
    final candidate = DateTime(
      _scheduledAt.year,
      _scheduledAt.month,
      _scheduledAt.day,
      t.hour,
      t.minute,
    );
    if (candidate.isBefore(DateTime.now())) {
      Utils().fluttertoast('Please select a future time');
      return;
    }
    setState(() => _scheduledAt = candidate);
  }

  Future<void> _scheduleReminderNotification({
    required dynamic id,
    required String title,
    required DateTime callAt,
  }) async {
    if (_reminderMinutes <= 0) return;
    final fireAt = callAt.subtract(Duration(minutes: _reminderMinutes));
    if (!fireAt.isAfter(DateTime.now())) return;
    try {
      await AwesomeNotifications().setChannel(
        NotificationChannel(
          channelKey: 'basic_channel',
          channelName: 'Call Reminders',
          channelDescription: 'Scheduled call reminders',
          defaultColor: const Color(0xFF5A35FF),
          ledColor: Colors.white,
          importance: NotificationImportance.High,
          playSound: true,
          enableVibration: true,
        ),
      );
      final notifId = (id?.hashCode ?? callAt.millisecondsSinceEpoch) & 0x7fffffff;
      await AwesomeNotifications().createNotification(
        content: NotificationContent(
          id: notifId,
          channelKey: 'basic_channel',
          title: 'Upcoming Call Reminder',
          body: '$title starts in $_reminderMinutes min',
          notificationLayout: NotificationLayout.Default,
        ),
        schedule: NotificationCalendar.fromDate(date: fireAt),
      );
    } catch (_) {}
  }

  Future<void> _saveOrUpdate() async {
    final title = _titleCtrl.text.trim();
    if (title.isEmpty) {
      setState(() => _titleError = true);
      return;
    }
    if (_scheduledAt.isBefore(DateTime.now())) {
      Utils().fluttertoast('Please select a future time');
      return;
    }
    setState(() {
      _titleError = false;
      _submitting = true;
    });

    final Map<String, dynamic> resp;
    if (_editingId != null) {
      resp = await CallRepo.updateScheduledCall(
        _editingId,
        title: title,
        isVideo: _isVideo,
        scheduledAt: _scheduledAt,
      );
    } else {
      resp = await CallRepo.createScheduledCall(
        groupId: widget.groupId,
        title: title,
        isVideo: _isVideo,
        scheduledAt: _scheduledAt,
        participantIds: _selectedParticipantIds.isEmpty
            ? null
            : _selectedParticipantIds.toList(),
      );
    }

    if (!mounted) return;
    setState(() => _submitting = false);
    if (resp['status'] == true) {
      final createdId = resp['data'] is Map ? resp['data']['id'] : _editingId;
      await _scheduleReminderNotification(
        id: createdId,
        title: title,
        callAt: _scheduledAt,
      );
      if (mounted) {
        ScaffoldMessenger.maybeOf(context)?.showSnackBar(
          SnackBar(
            behavior: SnackBarBehavior.floating,
            backgroundColor: const Color(0xFF1E1B39),
            content: Text(
              _editingId != null
                  ? '$title updated'
                  : '$title scheduled',
            ),
          ),
        );
      }
      _editingId = null;
      _titleCtrl.clear();
      _selectedParticipantIds.clear();
      await _fetchList();
    } else {
      Utils().fluttertoast(
        resp['message']?.toString() ?? context.l10n.call_couldNotScheduleCall,
      );
    }
  }

  void _startEdit(Map<String, dynamic> item) {
    final dt = DateTime.tryParse(item['scheduledAt']?.toString() ?? '')?.toLocal();
    setState(() {
      _editingId = item['id'];
      _titleCtrl.text = item['title']?.toString() ?? '';
      _isVideo = item['isVideo'] == true;
      if (dt != null && dt.isAfter(DateTime.now())) {
        _scheduledAt = dt;
      }
    });
  }

  Future<void> _confirmCancelCall(Map<String, dynamic> item) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dlgCtx) => AlertDialog(
        title: const Text('Cancel Scheduled Call?'),
        content: Text(
          'Remove "${item['title'] ?? 'Scheduled Call'}" for all participants?',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dlgCtx).pop(false),
            child: Text(context.l10n.common_cancel),
          ),
          TextButton(
            onPressed: () => Navigator.of(dlgCtx).pop(true),
            child: Text(
              context.l10n.common_delete,
              style: const TextStyle(color: Colors.redAccent),
            ),
          ),
        ],
      ),
    );
    if (confirmed != true) return;
    if (item['id'] != null) {
      try {
        final notifId = item['id'].hashCode & 0x7fffffff;
        await AwesomeNotifications().cancel(notifId);
      } catch (_) {}
    }
    await CallRepo.cancelScheduledCall(item['id']);
    await _fetchList();
  }

  @override
  Widget build(BuildContext context) {
    final myId = Global.storageServices.get(PrefConst.userId)?.toString() ?? '';
    final hasTitle = _titleCtrl.text.trim().isNotEmpty;
    final selectedCands = _candidates
        .where((c) => _selectedParticipantIds.contains(c.userId))
        .toList();

    return KeyboardAwareModalSheet(
      maxHeight: MediaQuery.sizeOf(context).height * 0.88,
      child: Column(
        children: [
          _CallsSheetHeader(
            title: 'Schedule call',
            subtitle: widget.groupName?.isNotEmpty == true
                ? widget.groupName!
                : 'Plan a group call with reminders',
            onClose: () => Navigator.of(context).pop(),
          ),
          Expanded(
            child: SingleChildScrollView(
              padding: EdgeInsets.fromLTRB(16.w, 6.h, 16.w, 16.h),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Container(
                    padding: EdgeInsets.fromLTRB(14.w, 10.h, 14.w, 10.h),
                    decoration: BoxDecoration(
                      color: _titleError
                          ? const Color(0xFFFEF3F2)
                          : Colors.white,
                      borderRadius: BorderRadius.circular(14.r),
                      border: Border.all(
                        color: _titleError
                            ? const Color(0xFFB42318)
                            : const Color(0xFFECE9F4),
                        width: _titleError ? 1.4 : 1.0,
                      ),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Call title',
                          style: TextStyle(
                            fontSize: 11.sp,
                            fontWeight: FontWeight.w600,
                            color: _titleError
                                ? const Color(0xFFB42318)
                                : const Color(0xFF6B6880),
                          ),
                        ),
                        TextField(
                          controller: _titleCtrl,
                          style: TextStyle(
                            fontSize: 14.5.sp,
                            fontWeight: FontWeight.w600,
                            color: const Color(0xFF1E1B39),
                          ),
                          decoration: const InputDecoration(
                            hintText: 'e.g. Daily standup',
                            hintStyle: TextStyle(color: Color(0xFF9CA3AF)),
                            isDense: true,
                            border: InputBorder.none,
                            contentPadding: EdgeInsets.only(top: 4),
                          ),
                        ),
                      ],
                    ),
                  ),
                  if (_titleError) ...[
                    SizedBox(height: 5.h),
                    Padding(
                      padding: EdgeInsets.only(left: 4.w),
                      child: Text(
                        'Add a title so people know what the call is about',
                        style: TextStyle(
                          fontSize: 12.sp,
                          color: const Color(0xFFB42318),
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                    ),
                  ],
                  SizedBox(height: 10.h),
                  if (widget.groupId == null || widget.groupId!.isEmpty) ...[
                    InkWell(
                      onTap: _pickParticipants,
                      borderRadius: BorderRadius.circular(14.r),
                      child: Container(
                        padding: EdgeInsets.symmetric(
                          horizontal: 14.w,
                          vertical: 11.h,
                        ),
                        decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(14.r),
                          border: Border.all(color: const Color(0xFFECE9F4)),
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'Participants',
                              style: TextStyle(
                                fontSize: 11.sp,
                                fontWeight: FontWeight.w600,
                                color: const Color(0xFF6B6880),
                              ),
                            ),
                            SizedBox(height: 4.h),
                            Row(
                              children: [
                                if (selectedCands.isNotEmpty) ...[
                                  _StackedCandidateAvatars(
                                      candidates: selectedCands),
                                  SizedBox(width: 8.w),
                                  Expanded(
                                    child: Text(
                                      '${_selectedParticipantIds.length} invited',
                                      style: TextStyle(
                                        fontSize: 14.sp,
                                        color: const Color(0xFF1E1B39),
                                        fontWeight: FontWeight.w600,
                                      ),
                                    ),
                                  ),
                                  Text(
                                    'Edit',
                                    style: TextStyle(
                                      fontSize: 13.sp,
                                      color: const Color(0xFF4A2EEA),
                                      fontWeight: FontWeight.w600,
                                    ),
                                  ),
                                ] else ...[
                                  Expanded(
                                    child: Text(
                                      'Add people · optional, or share a link',
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: TextStyle(
                                        fontSize: 13.5.sp,
                                        color: const Color(0xFF6B6880),
                                      ),
                                    ),
                                  ),
                                  const Icon(
                                    Icons.chevron_right_rounded,
                                    color: Color(0xFF6B6880),
                                  ),
                                ],
                              ],
                            ),
                          ],
                        ),
                      ),
                    ),
                    SizedBox(height: 10.h),
                  ],
                  Row(
                    children: [
                      Expanded(
                        child: InkWell(
                          onTap: _pickDate,
                          borderRadius: BorderRadius.circular(14.r),
                          child: Container(
                            padding: EdgeInsets.symmetric(
                              horizontal: 14.w,
                              vertical: 11.h,
                            ),
                            decoration: BoxDecoration(
                              color: Colors.white,
                              borderRadius: BorderRadius.circular(14.r),
                              border:
                                  Border.all(color: const Color(0xFFECE9F4)),
                            ),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  'Date',
                                  style: TextStyle(
                                    fontSize: 11.sp,
                                    fontWeight: FontWeight.w600,
                                    color: const Color(0xFF6B6880),
                                  ),
                                ),
                                SizedBox(height: 3.h),
                                Text(
                                  DateFormat('EEE, d MMM').format(_scheduledAt),
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: TextStyle(
                                    fontSize: 14.sp,
                                    fontWeight: FontWeight.w600,
                                    color: const Color(0xFF1E1B39),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
                      SizedBox(width: 10.w),
                      Expanded(
                        child: InkWell(
                          onTap: _pickTime,
                          borderRadius: BorderRadius.circular(14.r),
                          child: Container(
                            padding: EdgeInsets.symmetric(
                              horizontal: 14.w,
                              vertical: 11.h,
                            ),
                            decoration: BoxDecoration(
                              color: Colors.white,
                              borderRadius: BorderRadius.circular(14.r),
                              border:
                                  Border.all(color: const Color(0xFFECE9F4)),
                            ),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  'Time · ${_scheduledAt.timeZoneName}',
                                  style: TextStyle(
                                    fontSize: 11.sp,
                                    fontWeight: FontWeight.w600,
                                    color: const Color(0xFF6B6880),
                                  ),
                                ),
                                SizedBox(height: 3.h),
                                Text(
                                  DateFormat('h:mm a').format(_scheduledAt),
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: TextStyle(
                                    fontSize: 14.sp,
                                    fontWeight: FontWeight.w600,
                                    color: const Color(0xFF1E1B39),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                  SizedBox(height: 10.h),
                  Container(
                    padding: EdgeInsets.all(3.w),
                    decoration: BoxDecoration(
                      color: const Color(0xFFF4F1FA),
                      borderRadius: BorderRadius.circular(14.r),
                    ),
                    child: Row(
                      children: [
                        _SegmentPill(
                          label: 'Voice',
                          icon: Icons.call_rounded,
                          selected: !_isVideo,
                          onTap: () => setState(() => _isVideo = false),
                        ),
                        _SegmentPill(
                          label: 'Video',
                          icon: Icons.videocam_rounded,
                          selected: _isVideo,
                          onTap: () => setState(() => _isVideo = true),
                        ),
                      ],
                    ),
                  ),
                  SizedBox(height: 12.h),
                  Text(
                    'REMIND EVERYONE',
                    style: TextStyle(
                      fontSize: 11.sp,
                      fontWeight: FontWeight.w700,
                      letterSpacing: 0.6,
                      color: const Color(0xFF6B6880),
                    ),
                  ),
                  SizedBox(height: 8.h),
                  Wrap(
                    spacing: 8.w,
                    runSpacing: 6.h,
                    children: [
                      for (final opt in const [
                        (mins: 0, label: 'Off'),
                        (mins: 5, label: '5 min'),
                        (mins: 15, label: '15 min'),
                        (mins: 30, label: '30 min'),
                      ])
                        ChoiceChip(
                          label: Text(opt.label),
                          selected: _reminderMinutes == opt.mins,
                          showCheckmark: false,
                          labelStyle: TextStyle(
                            fontSize: 12.5.sp,
                            fontWeight: FontWeight.w600,
                            color: _reminderMinutes == opt.mins
                                ? Colors.white
                                : const Color(0xFF1E1B39),
                          ),
                          selectedColor: const Color(0xFF4A2EEA),
                          backgroundColor: Colors.white,
                          side: BorderSide(
                            color: _reminderMinutes == opt.mins
                                ? const Color(0xFF4A2EEA)
                                : const Color(0xFFECE9F4),
                          ),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12.r),
                          ),
                          onSelected: (_) =>
                              setState(() => _reminderMinutes = opt.mins),
                        ),
                    ],
                  ),
                  SizedBox(height: 14.h),
                  Row(
                    children: [
                      if (_editingId != null) ...[
                        TextButton(
                          onPressed: _submitting
                              ? null
                              : () => setState(() {
                                    _editingId = null;
                                    _titleCtrl.clear();
                                    _titleError = false;
                                  }),
                          child: Text(context.l10n.common_cancel),
                        ),
                        SizedBox(width: 8.w),
                      ],
                      Expanded(
                        child: _GradientButton(
                          enabled: hasTitle && !_submitting,
                          onPressed: _submitting ? null : _saveOrUpdate,
                          loading: _submitting,
                          label: _editingId != null ? 'Update' : 'Save',
                        ),
                      ),
                    ],
                  ),
                  SizedBox(height: 18.h),
                  Row(
                    children: [
                      Text(
                        'UPCOMING SCHEDULED CALLS',
                        style: TextStyle(
                          fontSize: 11.sp,
                          fontWeight: FontWeight.w700,
                          letterSpacing: 0.6,
                          color: const Color(0xFF6B6880),
                        ),
                      ),
                      if (_items.isNotEmpty) ...[
                        SizedBox(width: 8.w),
                        Container(
                          padding: EdgeInsets.symmetric(
                            horizontal: 8.w,
                            vertical: 2.h,
                          ),
                          decoration: BoxDecoration(
                            color: const Color(0xFFEDE9FF),
                            borderRadius: BorderRadius.circular(20.r),
                          ),
                          child: Text(
                            '${_items.length}',
                            style: TextStyle(
                              fontSize: 11.sp,
                              fontWeight: FontWeight.w700,
                              color: const Color(0xFF4A2EEA),
                            ),
                          ),
                        ),
                      ],
                    ],
                  ),
                  SizedBox(height: 10.h),
                  if (_loadingList)
                    Container(
                      padding: EdgeInsets.symmetric(
                        vertical: 24.h,
                        horizontal: 16.w,
                      ),
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(16.r),
                        border: Border.all(color: const Color(0xFFECE9F4)),
                      ),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          const SizedBox(
                            width: 22,
                            height: 22,
                            child: CircularProgressIndicator(
                              strokeWidth: 2.4,
                              color: Color(0xFF4A2EEA),
                            ),
                          ),
                          SizedBox(height: 10.h),
                          Text(
                            'Loading scheduled calls...',
                            style: TextStyle(
                              fontSize: 12.5.sp,
                              color: const Color(0xFF6B6880),
                            ),
                          ),
                        ],
                      ),
                    )
                  else if (_listError != null)
                    Container(
                      padding: EdgeInsets.all(16.w),
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(16.r),
                        border: Border.all(color: const Color(0xFFECE9F4)),
                      ),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Container(
                            width: 38.w,
                            height: 38.w,
                            decoration: const BoxDecoration(
                              color: Color(0xFFFEECEB),
                              shape: BoxShape.circle,
                            ),
                            child: Icon(
                              Icons.error_outline_rounded,
                              color: const Color(0xFFB42318),
                              size: 20.sp,
                            ),
                          ),
                          SizedBox(height: 8.h),
                          Text(
                            _listError!,
                            textAlign: TextAlign.center,
                            style: TextStyle(
                              fontSize: 13.sp,
                              color: const Color(0xFF1E1B39),
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                          SizedBox(height: 8.h),
                          TextButton.icon(
                            onPressed: _fetchList,
                            style: TextButton.styleFrom(
                              foregroundColor: const Color(0xFF4A2EEA),
                              backgroundColor: const Color(0xFFEDE9FF),
                              padding: EdgeInsets.symmetric(
                                horizontal: 14.w,
                                vertical: 6.h,
                              ),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(10.r),
                              ),
                            ),
                            icon: Icon(Icons.refresh_rounded, size: 17.sp),
                            label: const Text('Retry'),
                          ),
                        ],
                      ),
                    )
                  else if (_items.isEmpty)
                    Container(
                      padding: EdgeInsets.symmetric(
                        vertical: 20.h,
                        horizontal: 16.w,
                      ),
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(16.r),
                        border: Border.all(color: const Color(0xFFECE9F4)),
                      ),
                      child: Row(
                        children: [
                          Container(
                            width: 40.w,
                            height: 40.w,
                            decoration: BoxDecoration(
                              color: const Color(0xFFEDE9FF),
                              borderRadius: BorderRadius.circular(12.r),
                            ),
                            child: Icon(
                              Icons.event_available_rounded,
                              color: const Color(0xFF4A2EEA),
                              size: 20.sp,
                            ),
                          ),
                          SizedBox(width: 12.w),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  context.l10n.call_noUpcomingScheduledCalls,
                                  style: TextStyle(
                                    fontSize: 13.5.sp,
                                    fontWeight: FontWeight.w600,
                                    color: const Color(0xFF1E1B39),
                                  ),
                                ),
                                SizedBox(height: 2.h),
                                Text(
                                  'Scheduled calls will appear here with reminders',
                                  style: TextStyle(
                                    fontSize: 12.sp,
                                    color: const Color(0xFF6B6880),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    )
                  else
                    Column(
                      children: [
                        for (final item in _items) ...[
                          _buildScheduledCard(item, myId),
                          SizedBox(height: 12.h),
                        ],
                      ],
                    ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildScheduledCard(Map<String, dynamic> item, String myId) {
    final dt = DateTime.tryParse(item['scheduledAt']?.toString() ?? '')
        ?.toLocal();
    final bool isToday = dt != null &&
        dt.year == DateTime.now().year &&
        dt.month == DateTime.now().month &&
        dt.day == DateTime.now().day;
    final bool isVideo = item['isVideo'] == true;
    final dayLabel = dt != null
        ? (isToday
            ? 'TODAY · ${DateFormat('h:mm a').format(dt)}'
            : DateFormat('EEE, d MMM · h:mm a').format(dt).toUpperCase())
        : '';
    final timeAndType = dt != null
        ? '${DateFormat('h:mm a').format(dt)} · ${isVideo ? 'Video' : 'Voice'}'
        : (isVideo ? 'Video' : 'Voice');
    final bool isCreator = item['creatorId']?.toString() == myId;
    final rawIds = (item['participantIds'] as List?) ?? const [];
    final int? remMins = int.tryParse('${item['reminderMinutes'] ?? ''}');
    final String peopleSummary = rawIds.isEmpty
        ? 'Group / open call'
        : '${rawIds.length} ${rawIds.length == 1 ? 'person' : 'people'}';
    final String footerText = (remMins != null && remMins > 0)
        ? '$peopleSummary · remind $remMins min before'
        : peopleSummary;

    final List<Color> avatarPalette = const [
      Color(0xFF4A2EEA),
      Color(0xFF0F7B4A),
      Color(0xFFC2410C),
    ];
    final List<String> avatarInitials = <String>[];
    for (final rawId in rawIds.take(3)) {
      final idStr = rawId.toString();
      ConnectedMemberCandidate? match;
      for (final c in _candidates) {
        if (c.userId == idStr) {
          match = c;
          break;
        }
      }
      final name = (match?.displayName ?? '').trim();
      avatarInitials.add(name.isNotEmpty ? name[0].toUpperCase() : '?');
    }

    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16.r),
        border: Border.all(color: const Color(0xFFECE9F4)),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.04),
            blurRadius: 10,
            offset: const Offset(0, 3),
          ),
        ],
      ),
      clipBehavior: Clip.antiAlias,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Container(
            padding: EdgeInsets.all(14.w),
            decoration: const BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [Color(0xFF5B3DF5), Color(0xFF3F25D8)],
              ),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        dayLabel,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: 11.sp,
                          fontWeight: FontWeight.w700,
                          letterSpacing: 0.5,
                          color: Colors.white.withValues(alpha: 0.88),
                        ),
                      ),
                    ),
                    SizedBox(width: 8.w),
                    Container(
                      padding: EdgeInsets.symmetric(
                        horizontal: 8.w,
                        vertical: 3.h,
                      ),
                      decoration: BoxDecoration(
                        color: Colors.white.withValues(alpha: 0.18),
                        borderRadius: BorderRadius.circular(20.r),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(
                            isVideo
                                ? Icons.videocam_rounded
                                : Icons.call_rounded,
                            size: 12.sp,
                            color: Colors.white,
                          ),
                          SizedBox(width: 4.w),
                          Text(
                            isVideo ? 'Video' : 'Voice',
                            style: TextStyle(
                              fontSize: 10.5.sp,
                              fontWeight: FontWeight.w600,
                              color: Colors.white,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
                SizedBox(height: 5.h),
                Text(
                  item['title']?.toString() ?? 'Scheduled call',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 16.sp,
                    fontWeight: FontWeight.w700,
                    color: Colors.white,
                  ),
                ),
                SizedBox(height: 2.h),
                Text(
                  timeAndType,
                  style: TextStyle(
                    fontSize: 12.sp,
                    color: Colors.white.withValues(alpha: 0.88),
                  ),
                ),
              ],
            ),
          ),
          Padding(
            padding: EdgeInsets.symmetric(horizontal: 12.w, vertical: 10.h),
            child: Row(
              children: [
                if (avatarInitials.isNotEmpty) ...[
                  SizedBox(
                    width: (22 + (avatarInitials.length - 1) * 14).w,
                    height: 24.w,
                    child: Stack(
                      children: [
                        for (int i = 0; i < avatarInitials.length; i++)
                          Positioned(
                            left: (i * 14).w,
                            child: Container(
                              width: 24.w,
                              height: 24.w,
                              decoration: BoxDecoration(
                                color: avatarPalette[i % avatarPalette.length],
                                shape: BoxShape.circle,
                                border: Border.all(
                                  color: Colors.white,
                                  width: 1.5,
                                ),
                              ),
                              alignment: Alignment.center,
                              child: Text(
                                avatarInitials[i],
                                style: TextStyle(
                                  color: Colors.white,
                                  fontSize: 10.sp,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                            ),
                          ),
                      ],
                    ),
                  ),
                  SizedBox(width: 8.w),
                ],
                Expanded(
                  child: Text(
                    footerText,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: 12.sp,
                      color: const Color(0xFF6B6880),
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                ),
                SizedBox(width: 8.w),
                InkWell(
                  borderRadius: BorderRadius.circular(10.r),
                  onTap: () => _startOrJoinScheduledCall(item),
                  child: Container(
                    padding: EdgeInsets.symmetric(
                      horizontal: 12.w,
                      vertical: 7.h,
                    ),
                    decoration: BoxDecoration(
                      color: const Color(0xFFE3F4EB),
                      borderRadius: BorderRadius.circular(10.r),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(
                          isVideo ? Icons.videocam_rounded : Icons.call_rounded,
                          size: 14.sp,
                          color: const Color(0xFF0F7B4A),
                        ),
                        SizedBox(width: 4.w),
                        Text(
                          isCreator ? 'Start' : 'Join',
                          style: TextStyle(
                            fontSize: 12.5.sp,
                            fontWeight: FontWeight.w700,
                            color: const Color(0xFF0F7B4A),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                if (isCreator) ...[
                  SizedBox(width: 6.w),
                  InkWell(
                    borderRadius: BorderRadius.circular(10.r),
                    onTap: () => _startEdit(item),
                    child: Container(
                      width: 32.w,
                      height: 32.w,
                      decoration: BoxDecoration(
                        color: const Color(0xFFEDE9FF),
                        borderRadius: BorderRadius.circular(10.r),
                      ),
                      child: Icon(
                        Icons.edit_outlined,
                        size: 17.sp,
                        color: const Color(0xFF4A2EEA),
                      ),
                    ),
                  ),
                  SizedBox(width: 6.w),
                  InkWell(
                    borderRadius: BorderRadius.circular(10.r),
                    onTap: () => _confirmCancelCall(item),
                    child: Container(
                      width: 32.w,
                      height: 32.w,
                      decoration: BoxDecoration(
                        color: const Color(0xFFFEECEB),
                        borderRadius: BorderRadius.circular(10.r),
                      ),
                      child: Icon(
                        Icons.delete_outline_rounded,
                        size: 17.sp,
                        color: const Color(0xFFB42318),
                      ),
                    ),
                  ),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _ScheduleParticipantsPickerSheet extends StatefulWidget {
  const _ScheduleParticipantsPickerSheet({
    required this.myUserId,
    required this.initialCandidates,
    required this.selectedParticipantIds,
    required this.onSelectionChanged,
    required this.onCandidatesLoaded,
  });

  final String myUserId;
  final List<ConnectedMemberCandidate> initialCandidates;
  final Set<String> selectedParticipantIds;
  final VoidCallback onSelectionChanged;
  final ValueChanged<List<ConnectedMemberCandidate>> onCandidatesLoaded;

  @override
  State<_ScheduleParticipantsPickerSheet> createState() =>
      _ScheduleParticipantsPickerSheetState();
}

class _ScheduleParticipantsPickerSheetState
    extends State<_ScheduleParticipantsPickerSheet> with WidgetsBindingObserver {
  late List<ConnectedMemberCandidate> _candidates;
  bool _loading = false;
  bool _loadFailed = false;
  bool _contactPermissionGranted = true;
  bool _waitingForSettings = false;
  int _loadSeq = 0;
  String _query = '';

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
    final bool hasAccess = await ConnectedMembersHelper.hasContactsPermission();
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
    if (_candidates.isEmpty) {
      setState(() {
        _loading = true;
        _loadFailed = false;
      });
    }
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
        _loadFailed = false;
      });
      widget.onCandidatesLoaded(res.candidates);
    } catch (_) {
      if (!mounted || seq != _loadSeq) return;
      setState(() {
        _loading = false;
        _loadFailed = _candidates.isEmpty;
      });
    }
  }

  void _toggle(String userId) {
    setState(() {
      if (widget.selectedParticipantIds.contains(userId)) {
        widget.selectedParticipantIds.remove(userId);
      } else {
        widget.selectedParticipantIds.add(userId);
      }
    });
    widget.onSelectionChanged();
  }

  List<ConnectedMemberCandidate> get _filtered {
    final q = _query.trim().toLowerCase();
    if (q.isEmpty) return _candidates;
    return _candidates
        .where((c) =>
            c.displayName.toLowerCase().contains(q) ||
            c.phone.toLowerCase().contains(q))
        .toList();
  }

  @override
  Widget build(BuildContext context) {
    final filtered = _filtered;
    final int n = widget.selectedParticipantIds.length;

    return KeyboardAwareModalSheet(
      maxHeight: MediaQuery.sizeOf(context).height * 0.78,
      child: Column(
        children: [
          _CallsSheetHeader(
            title: 'Add participants',
            subtitle: '$n selected',
            onClose: () => Navigator.of(context).pop(),
          ),
          Padding(
            padding: EdgeInsets.symmetric(horizontal: 16.w, vertical: 6.h),
            child: TextField(
              onChanged: (v) => setState(() => _query = v),
              decoration: InputDecoration(
                hintText: 'Search contacts or group members',
                hintStyle: const TextStyle(color: Color(0xFF6B6880)),
                prefixIcon: const Icon(Icons.search_rounded,
                    color: Color(0xFF6B6880)),
                filled: true,
                fillColor: const Color(0xFFF4F1FA),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(14.r),
                  borderSide: BorderSide.none,
                ),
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
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Text(
                              context.l10n.call_noContactsOrGroupMembers,
                              style: const TextStyle(color: Color(0xFF6B6880)),
                            ),
                            if (_loadFailed) ...[
                              SizedBox(height: 10.h),
                              TextButton.icon(
                                onPressed: () => _load(
                                  requestContactPermission: false,
                                  forceRefreshContacts: true,
                                ),
                                icon: const Icon(Icons.refresh_rounded),
                                label: Text(context.l10n.common_retry),
                              ),
                            ],
                          ],
                        ),
                      )
                    : ListView.builder(
                        padding: EdgeInsets.symmetric(horizontal: 14.w),
                        itemCount: filtered.length,
                        itemBuilder: (_, idx) {
                          final c = filtered[idx];
                          final sel =
                              widget.selectedParticipantIds.contains(c.userId);
                          return _CallsCandidateRow(
                            candidate: c,
                            selected: sel,
                            onTap: () => _toggle(c.userId),
                          );
                        },
                      ),
          ),
          SafeArea(
            top: false,
            child: Padding(
              padding: EdgeInsets.fromLTRB(16.w, 8.h, 16.w, 14.h),
              child: SizedBox(
                width: double.infinity,
                child: _GradientButton(
                  enabled: true,
                  onPressed: () => Navigator.of(context).pop(),
                  label: 'Done · $n selected',
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _CallsSheetHeader extends StatelessWidget {
  const _CallsSheetHeader({
    required this.title,
    required this.subtitle,
    required this.onClose,
  });

  final String title;
  final String subtitle;
  final VoidCallback onClose;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.fromLTRB(16.w, 12.h, 16.w, 8.h),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 18.sp,
                    fontWeight: FontWeight.w700,
                    color: const Color(0xFF1E1B39),
                  ),
                ),
                SizedBox(height: 2.h),
                Text(
                  subtitle,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 12.5.sp,
                    color: const Color(0xFF6B6880),
                  ),
                ),
              ],
            ),
          ),
          GestureDetector(
            onTap: onClose,
            child: Container(
              width: 34.w,
              height: 34.w,
              decoration: const BoxDecoration(
                color: Color(0xFFF4F1FA),
                shape: BoxShape.circle,
              ),
              child: Icon(
                Icons.close_rounded,
                size: 18.sp,
                color: const Color(0xFF6B6880),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _SegmentPill extends StatelessWidget {
  const _SegmentPill({
    required this.label,
    required this.selected,
    required this.onTap,
    this.icon,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;
  final IconData? icon;

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: GestureDetector(
        onTap: onTap,
        child: Container(
          padding: EdgeInsets.symmetric(vertical: 8.h, horizontal: 6.w),
          decoration: BoxDecoration(
            color: selected ? Colors.white : Colors.transparent,
            borderRadius: BorderRadius.circular(10.r),
            boxShadow: selected
                ? [
                    BoxShadow(
                      color: Colors.black.withValues(alpha: 0.05),
                      blurRadius: 6,
                      offset: const Offset(0, 2),
                    ),
                  ]
                : null,
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              if (icon != null) ...[
                Icon(
                  icon,
                  size: 15.sp,
                  color: selected
                      ? const Color(0xFF4A2EEA)
                      : const Color(0xFF6B6880),
                ),
                SizedBox(width: 5.w),
              ],
              Flexible(
                child: Text(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 12.5.sp,
                    fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
                    color: selected
                        ? const Color(0xFF4A2EEA)
                        : const Color(0xFF6B6880),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _GradientButton extends StatelessWidget {
  const _GradientButton({
    required this.enabled,
    required this.onPressed,
    required this.label,
    this.icon,
    this.loading = false,
  });

  final bool enabled;
  final VoidCallback? onPressed;
  final String label;
  final IconData? icon;
  final bool loading;

  @override
  Widget build(BuildContext context) {
    return Opacity(
      opacity: enabled ? 1.0 : 0.45,
      child: Material(
        color: Colors.transparent,
        borderRadius: BorderRadius.circular(14.r),
        child: InkWell(
          onTap: enabled ? onPressed : null,
          borderRadius: BorderRadius.circular(14.r),
          child: Ink(
            padding: EdgeInsets.symmetric(vertical: 13.h, horizontal: 14.w),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(14.r),
              gradient: const LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [Color(0xFF5B3DF5), Color(0xFF3F25D8)],
              ),
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                if (loading)
                  SizedBox(
                    width: 18.w,
                    height: 18.w,
                    child: const CircularProgressIndicator(
                      strokeWidth: 2,
                      color: Colors.white,
                    ),
                  )
                else ...[
                  if (icon != null) ...[
                    Icon(icon, size: 18.sp, color: Colors.white),
                    SizedBox(width: 6.w),
                  ],
                  Flexible(
                    child: Text(
                      label,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 14.sp,
                        fontWeight: FontWeight.w700,
                        color: Colors.white,
                      ),
                    ),
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _CandidateAvatar extends StatelessWidget {
  const _CandidateAvatar({required this.candidate, this.radius = 20});

  final ConnectedMemberCandidate candidate;
  final double radius;

  @override
  Widget build(BuildContext context) {
    final name = candidate.displayName;
    final letter = name.isNotEmpty ? name[0].toUpperCase() : '?';
    return CircleAvatar(
      radius: radius.r,
      backgroundColor: const Color(0xFFEDE9FF),
      child: Text(
        letter,
        style: TextStyle(
          fontSize: (radius * 0.7).sp,
          fontWeight: FontWeight.w700,
          color: const Color(0xFF4A2EEA),
        ),
      ),
    );
  }
}

class _StackedCandidateAvatars extends StatelessWidget {
  const _StackedCandidateAvatars({required this.candidates});

  final List<ConnectedMemberCandidate> candidates;

  @override
  Widget build(BuildContext context) {
    final shown = candidates.take(3).toList();
    return SizedBox(
      width: (shown.length * 16 + 14).w,
      height: 26.w,
      child: Stack(
        children: [
          for (int i = 0; i < shown.length; i++)
            Positioned(
              left: (i * 15).w,
              child: Container(
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  border: Border.all(color: Colors.white, width: 1.5),
                ),
                child: _CandidateAvatar(candidate: shown[i], radius: 11),
              ),
            ),
        ],
      ),
    );
  }
}

class _CallsCandidateRow extends StatelessWidget {
  const _CallsCandidateRow({
    required this.candidate,
    required this.selected,
    required this.onTap,
  });

  final ConnectedMemberCandidate candidate;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final bool isContact = candidate.isSavedContact;
    final bool isGroup = !isContact && candidate.isInOtherGroup;

    return Padding(
      padding: EdgeInsets.only(bottom: 6.h),
      child: Material(
        color: selected ? const Color(0xFFEDE9FF) : Colors.white,
        borderRadius: BorderRadius.circular(14.r),
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(14.r),
          child: Container(
            padding: EdgeInsets.symmetric(horizontal: 12.w, vertical: 10.h),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(14.r),
              border: Border.all(
                color: selected
                    ? const Color(0xFF4A2EEA).withValues(alpha: 0.35)
                    : const Color(0xFFECE9F4),
              ),
            ),
            child: Row(
              children: [
                _CandidateAvatar(candidate: candidate, radius: 20),
                SizedBox(width: 12.w),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        candidate.displayName,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: 14.sp,
                          fontWeight: FontWeight.w600,
                          color: const Color(0xFF1E1B39),
                        ),
                      ),
                      SizedBox(height: 2.h),
                      Row(
                        children: [
                          if (candidate.phone.isNotEmpty) ...[
                            Flexible(
                              child: Text(
                                candidate.phone,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(
                                  fontSize: 12.sp,
                                  color: const Color(0xFF6B6880),
                                ),
                              ),
                            ),
                            SizedBox(width: 6.w),
                          ],
                          if (isContact)
                            Container(
                              padding: EdgeInsets.symmetric(
                                horizontal: 7.w,
                                vertical: 1.5.h,
                              ),
                              decoration: BoxDecoration(
                                color: const Color(0xFFE3F4EB),
                                borderRadius: BorderRadius.circular(6.r),
                              ),
                              child: Text(
                                'Contact',
                                style: TextStyle(
                                  fontSize: 10.5.sp,
                                  fontWeight: FontWeight.w600,
                                  color: const Color(0xFF0F7B4A),
                                ),
                              ),
                            )
                          else if (isGroup)
                            Container(
                              padding: EdgeInsets.symmetric(
                                horizontal: 7.w,
                                vertical: 1.5.h,
                              ),
                              decoration: BoxDecoration(
                                color: const Color(0xFFEDE9FF),
                                borderRadius: BorderRadius.circular(6.r),
                              ),
                              child: Text(
                                'Group',
                                style: TextStyle(
                                  fontSize: 10.5.sp,
                                  fontWeight: FontWeight.w600,
                                  color: const Color(0xFF4A2EEA),
                                ),
                              ),
                            ),
                        ],
                      ),
                    ],
                  ),
                ),
                SizedBox(width: 8.w),
                Checkbox(
                  value: selected,
                  activeColor: const Color(0xFF4A2EEA),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(5.r),
                  ),
                  onChanged: (_) => onTap(),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
