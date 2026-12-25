import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:fgtracker/app/Core/constant/const_res.dart';

class WebAttendanceWorkspace extends StatefulWidget {
  const WebAttendanceWorkspace({
    super.key,
    required this.webToken,
  });

  final String webToken;

  @override
  State<WebAttendanceWorkspace> createState() => _WebAttendanceWorkspaceState();
}

class _WebAttendanceWorkspaceState extends State<WebAttendanceWorkspace> {
  bool _loading = true;
  Map<String, dynamic>? _plan;
  List<Map<String, dynamic>> _members = [];

  @override
  void initState() {
    super.initState();
    _loadAttendanceAdmin();
  }

  Dio _dio() {
    final d = ConstRes().sendRequest;
    d.options.headers['Authorization'] = 'Bearer ${widget.webToken}';
    return d;
  }

  Future<void> _loadAttendanceAdmin() async {
    setState(() => _loading = true);
    try {
      final results = await Future.wait([
        _dio().get('attendance/my-plan'),
        _dio().get('attendance/my-members'),
      ]);

      final planRaw = results[0].data;
      final memRaw = results[1].data;

      List<dynamic> memList = [];
      if (memRaw is List) {
        memList = memRaw;
      } else if (memRaw is Map) {
        if (memRaw['members'] is List) {
          memList = memRaw['members'] as List;
        } else if (memRaw['data'] is List) {
          memList = memRaw['data'] as List;
        }
      }

      if (mounted) {
        setState(() {
          _plan = planRaw is Map ? Map<String, dynamic>.from(planRaw) : null;
          _members = memList.map((e) => Map<String, dynamic>.from(e as Map)).toList();
          _loading = false;
        });
      }
    } catch (_) {
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.all(24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Expanded(
                child: Text(
                  'Attendance Admin & Seat Management',
                  style: TextStyle(fontSize: 22, fontWeight: FontWeight.w700),
                ),
              ),
              IconButton(
                tooltip: 'Refresh',
                icon: const Icon(Icons.refresh_rounded),
                onPressed: _loadAttendanceAdmin,
              ),
            ],
          ),
          const SizedBox(height: 12),
          Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: const Color(0xFFEFF6FF),
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: const Color(0xFFBFDBFE)),
            ),
            child: const Row(
              children: [
                Icon(Icons.info_outline_rounded, color: Color(0xFF1D4ED8)),
                SizedBox(width: 10),
                Expanded(
                  child: Text(
                    'Employee Selfie Punch-In requires ML Kit Anti-Video Liveness and Anti-Mock GPS on the FG-Tracker Mobile App. Web provides Admin Plan, Seat Management, and Reporting.',
                    style: TextStyle(fontSize: 13, color: Color(0xFF1E3A8A)),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 20),
          if (_loading)
            const Expanded(child: Center(child: CircularProgressIndicator()))
          else
            Expanded(
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(
                    child: Card(
                      child: Padding(
                        padding: const EdgeInsets.all(18),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            const Text('My Attendance Plan', style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700)),
                            const SizedBox(height: 10),
                            Text(
                              _plan?['message']?.toString() ??
                                  (_plan?['hasActiveSubscription'] == true
                                      ? 'Active Attendance Subscription'
                                      : 'No active admin subscription found'),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 16),
                  Expanded(
                    flex: 2,
                    child: Card(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Padding(
                            padding: EdgeInsets.all(16),
                            child: Text('Assigned Team Seats', style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700)),
                          ),
                          const Divider(height: 1),
                          Expanded(
                            child: _members.isEmpty
                                ? const Center(child: Text('No assigned attendance members'))
                                : ListView.separated(
                                    itemCount: _members.length,
                                    separatorBuilder: (_, __) => const Divider(height: 1),
                                    itemBuilder: (_, i) {
                                      final m = _members[i];
                                      return ListTile(
                                        leading: const CircleAvatar(child: Icon(Icons.person)),
                                        title: Text((m['Name'] ?? m['name'] ?? 'Member').toString()),
                                        subtitle: Text((m['status'] ?? 'assigned').toString()),
                                      );
                                    },
                                  ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ),
        ],
      ),
    );
  }
}
