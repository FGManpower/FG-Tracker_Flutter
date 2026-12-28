import 'dart:async';
import 'dart:developer';
import 'package:fgtracker/app/Core/constant/pref_res.dart';
import 'package:fgtracker/app/Core/values/global.dart';
import 'package:fgtracker/app/Core/values/logoutuser.dart';
import 'package:fgtracker/app/Data/Services/GroupCountService.dart';
import 'package:fgtracker/app/Data/Services/contact_services.dart';
import 'package:fgtracker/app/Data/Services/notification_marker_service.dart';
import 'package:fgtracker/app/Data/Services/NotificationServices.dart';
import 'package:fgtracker/app/modules/Safe_Zone/Widgets/safe_notification_card.dart';
import 'package:fgtracker/app/modules/Safe_Zone/controller/safety_dashboard_controller.dart';
import 'package:flutter/widgets.dart';
import 'package:socket_io_client/socket_io_client.dart' as IO;
import 'package:get/get.dart';

class SocketService extends GetxService with WidgetsBindingObserver {
  static SocketService get instance => Get.put(SocketService());

  IO.Socket? _socket;
  bool get isSocketConnected => _socket?.connected == true;

  final Set<String> connectedGroupIds = {};
  final List<Map<String, dynamic>> _offlineLocationQueue = [];
  static const int _maxOfflineQueue = 50;
  DateTime? _lastContactSyncAt;
  Timer? _contactSyncTimer;

  void _syncContactsIfDue({Duration delay = const Duration(seconds: 2)}) {
    final now = DateTime.now();
    if (_lastContactSyncAt != null &&
        now.difference(_lastContactSyncAt!) < const Duration(minutes: 30)) {
      return;
    }
    _contactSyncTimer?.cancel();
    _contactSyncTimer = Timer(delay, () {
      final refreshedNow = DateTime.now();
      if (_lastContactSyncAt != null &&
          refreshedNow.difference(_lastContactSyncAt!) <
              const Duration(minutes: 30)) {
        return;
      }
      _lastContactSyncAt = refreshedNow;
      unawaited(ContactService().syncContactsToServer());
    });
  }

  final StreamController<Map<String, dynamic>> _safeLiveUpdateController =
      StreamController<Map<String, dynamic>>.broadcast();
  final StreamController<Map<String, dynamic>> _safeConsentUpdateController =
      StreamController<Map<String, dynamic>>.broadcast();
  final StreamController<Map<String, dynamic>> _contactLocationController =
      StreamController<Map<String, dynamic>>.broadcast();

  Stream<Map<String, dynamic>> get safeLiveUpdateStream => _safeLiveUpdateController.stream;
  Stream<Map<String, dynamic>> get safeConsentUpdateStream => _safeConsentUpdateController.stream;
  Stream<Map<String, dynamic>> get contactLocationStream => _contactLocationController.stream;

  IO.Socket get socket {
    if (_socket == null) {
      log(" Socket accessed before initialization");
      throw Exception("Socket not initialized");
    }
    return _socket!;
  }

  @override
  void onInit() {
    super.onInit();
    WidgetsBinding.instance.addObserver(this);
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      log("[LocationSocket] App resumed, syncing counts & markers");
      if (isSocketConnected) {
        requestNotificationMarkers();
        requestGroupCount();
      }
    }
  }

  Future<void> init(String socketUrl) async {
    if (_socket != null && _socket!.connected) return;

    _socket = IO.io("$socketUrl/location", {
      "transports": ["websocket"],
      "autoConnect": true,
    });

    _socket?.onConnect((_) {
      log("Location Socket connected");
      for (String groupId in connectedGroupIds) {
        _rejoinGroup(groupId);
      }
      _flushOfflineLocations();
      requestNotificationMarkers();
      requestGroupCount();
      _syncContactsIfDue();
    });

    _socket?.onReconnect((_) {
      log("Location Socket reconnected");
      for (String groupId in connectedGroupIds) {
        _rejoinGroup(groupId);
      }
      _flushOfflineLocations();
      requestNotificationMarkers();
      requestGroupCount();
      _syncContactsIfDue();
    });

    _socket?.off('force_logout');
    _socket?.on('force_logout', (data) {
      log("force_logout received on location socket: $data");
      LogoutUser().handleForceLogout();
    });

    void handleSafeAlert(dynamic res) {
      try {
        if (res is Map) {
          final map = Map<String, dynamic>.from(res);
          if (Get.isRegistered<SafetyDashboardController>()) {
            Get.find<SafetyDashboardController>().onIncomingSocketAlert(map);
          }
          final data = Map<String, dynamic>.from((map['data'] as Map?) ?? map);
          final alertAdminId = data['adminUserId']?.toString();
          final myId = Global.storageServices.get(PrefConst.userId)?.toString();
          if (alertAdminId != null &&
              alertAdminId.isNotEmpty &&
              myId != null &&
              myId.isNotEmpty &&
              alertAdminId != myId) {
            return;
          }
          final cat = (data['alertCategory'] ?? data['category'] ?? 'safe_zone').toString();
          final msg = (data['message'] ?? '').toString();
          if (msg.isNotEmpty) {
            SafeNotificationOverlay.show(
              data: {
                ...data,
                'category': cat,
                'type': (data['alertType'] ?? '').toString(),
                'senderName': (data['targetUserName'] ?? 'Safe Monitor').toString(),
                'referenceName': (data['referenceName'] ?? '').toString(),
                'isAssignment': 'false',
              },
              title: cat == 'safe_route' ? 'Safe Route Alert' : 'Safe Zone Alert',
              body: msg,
            );
          }
        }
      } catch (e) {
        log("Error parsing safe alert: $e");
      }
    }

    _socket?.off('safe-zone-alert');
    _socket?.on('safe-zone-alert', handleSafeAlert);
    _socket?.off('safe-route-alert');
    _socket?.on('safe-route-alert', handleSafeAlert);

    _socket?.off('safe-zone-assigned');
    _socket?.on('safe-zone-assigned', (res) {
      if (res is Map) {
        NotificationMarkerService.instance.setSafeZoneMarker(true);
        requestNotificationMarkers();
        final data = Map<String, dynamic>.from((res['data'] as Map?) ?? res);
        SafeNotificationOverlay.show(
          data: {
            ...data,
            'category': 'safe_zone',
            'type': 'safe-zone-assigned',
            'referenceName': (data['name'] ?? '').toString(),
            'senderName': (data['adminName'] ?? 'Admin').toString(),
            'isAssignment': 'true',
          },
          title: 'Safe Zone Assigned',
          body: '${data['adminName'] ?? 'Admin'} added you to Safe Zone "${data['name'] ?? ''}"',
        );
      }
    });

    _socket?.off('safe-route-assigned');
    _socket?.on('safe-route-assigned', (res) {
      if (res is Map) {
        NotificationMarkerService.instance.setSafeZoneMarker(true);
        requestNotificationMarkers();
        final data = Map<String, dynamic>.from((res['data'] as Map?) ?? res);
        SafeNotificationOverlay.show(
          data: {
            ...data,
            'category': 'safe_route',
            'type': 'safe-route-assigned',
            'referenceName': (data['name'] ?? '').toString(),
            'senderName': (data['adminName'] ?? 'Admin').toString(),
            'isAssignment': 'true',
          },
          title: 'Safe Route Assigned',
          body: '${data['adminName'] ?? 'Admin'} assigned you to Safe Route "${data['name'] ?? ''}"',
        );
      }
    });

    _socket?.off('safe-route-started');
    _socket?.on('safe-route-started', (res) {
      if (res is Map) {
        final data = Map<String, dynamic>.from((res['data'] as Map?) ?? res);
        SafeNotificationOverlay.show(
          data: {
            ...data,
            'category': 'safe_route',
            'type': 'safe-route-started',
            'referenceId': (data['safeRouteId'] ?? '0').toString(),
            'referenceName': (data['name'] ?? '').toString(),
            'senderName': (data['targetLabel'] ?? 'Member').toString(),
            'isAssignment': 'false',
          },
          title: 'Safe Route Started',
          body: 'Safe Route "${data['name'] ?? ''}" has started for ${data['targetLabel'] ?? 'Member'}.',
        );
      }
    });

    void handleLiveUpdate(String category, dynamic res) {
      if (res is Map) {
        final data = Map<String, dynamic>.from((res['data'] as Map?) ?? res);
        data['category'] = category;
        _safeLiveUpdateController.add(data);
      }
    }

    _socket?.off('safe-zone-live-update');
    _socket?.on('safe-zone-live-update', (res) => handleLiveUpdate('safe_zone', res));
    _socket?.off('safe-route-live-update');
    _socket?.on('safe-route-live-update', (res) => handleLiveUpdate('safe_route', res));

    void handleConsentUpdate(String category, dynamic res) {
      if (res is Map) {
        final data = Map<String, dynamic>.from((res['data'] as Map?) ?? res);
        data['category'] = category;
        _safeConsentUpdateController.add(data);
        requestNotificationMarkers();
        // FCM push delivers the notification banner; stream updates the live map immediately.
      }
    }

    _socket?.off('safe-zone-consent-updated');
    _socket?.on('safe-zone-consent-updated', (res) => handleConsentUpdate('safe_zone', res));
    _socket?.off('safe-route-consent-updated');
    _socket?.on('safe-route-consent-updated', (res) => handleConsentUpdate('safe_route', res));

    _socket?.off("group_dashboard_counts");
    _socket?.on("group_dashboard_counts", (res) {
      try {
        dynamic payload = res;
        if (res is Map && res.containsKey('data') && res['data'] != null) {
          payload = res['data'];
        }
        if (payload != null && payload.toString().isNotEmpty) {
          if (Get.isRegistered<GroupCountService>()) {
            GroupCountService.instance.updateFromSocket(payload);
          }
        }
      } catch (e) {
        log("Error parsing group_dashboard_counts: $e");
      }
    });

    _socket?.off("group-dashboard-counts");
    _socket?.on("group-dashboard-counts", (res) {
      try {
        dynamic payload = res;
        if (res is Map && res.containsKey('data') && res['data'] != null) {
          payload = res['data'];
        }
        if (payload != null && payload.toString().isNotEmpty) {
          if (Get.isRegistered<GroupCountService>()) {
            GroupCountService.instance.updateFromSocket(payload);
          }
        }
      } catch (e) {
        log("Error parsing group-dashboard-counts: $e");
      }
    });

    _socket?.off("user-offline");
    _socket?.on("user-offline", (res) {
      log("[LocationSocket] user-offline received: $res");
      requestGroupCount();
    });

    _socket?.off("contact-location-update");
    _socket?.on("contact-location-update", (res) {
      try {
        if (res is Map) {
          _contactLocationController.add(Map<String, dynamic>.from(res));
        }
      } catch (e) {
        log("Error parsing contact-location-update: $e");
      }
    });

    _socket?.off("location-update-success");
    _socket?.on("location-update-success", (res) {
      try {
        if (res is Map) {
          final dataMap = res['data'];
          if (dataMap is Map) {
            dynamic payload = dataMap['dashboardCounts'];
            if (payload != null && payload.toString().isNotEmpty) {
              if (Get.isRegistered<GroupCountService>()) {
                GroupCountService.instance.updateFromSocket(payload);
              }
            }

            // Option A: notificationMarkers inside location-update-success
            final markers = dataMap['notificationMarkers'];
            if (markers is Map) {
              NotificationMarkerService.instance.updateFromMap(markers);
            }
          }
        }
      } catch (e) {
        log("Error parsing location-update-success: $e");
      }
    });

    void handleMarkers(dynamic res) {
      try {
        if (res is Map) {
          final data = res['data'] ?? res;
          if (data is Map) {
            NotificationMarkerService.instance.updateFromMap(data);
          }
        }
      } catch (e) {
        log("Error parsing notification_markers: $e");
      }
    }

    _socket?.off("notification_markers");
    _socket?.on("notification_markers", handleMarkers);
    _socket?.off("notification-markers");
    _socket?.on("notification-markers", handleMarkers);

    _socket?.off("location-update-error");
    _socket?.on("location-update-error", (err) {
      log("Error Response:$err");
    });

    _socket?.onDisconnect((_) => log(" Socket disconnected"));
    _socket?.onError((err) => log("Socket error: $err"));
    _socket?.onAny((event, data) {});
  }

  void joinGroup({required String groupId, required String userId}) {
    if (!connectedGroupIds.contains(groupId)) {
      _socket?.emit("join-group", {
        "groupId": groupId,
        "userId": userId,
      });
      connectedGroupIds.add(groupId);
      log(" Joined group $groupId");
    }
  }

  void leaveGroup({required String groupId, required String userId}) {
    _socket?.emit("leave-group", {
      "groupId": groupId,
      "userId": userId,
    });
    connectedGroupIds.remove(groupId);
  }

  void _flushOfflineLocations() {
    if (!isSocketConnected || _offlineLocationQueue.isEmpty) return;
    final batch = List<Map<String, dynamic>>.from(_offlineLocationQueue);
    _offlineLocationQueue.clear();
    for (final pt in batch) {
      _socket?.emitWithAck("send-location", pt);
    }
    log("[LocationSocket] Flushed ${batch.length} offline queued GPS points");
  }

  void emitLocation(String userId, dynamic lat, dynamic lng,
      {String? address,
      String? area,
      String? city,
      int? battery,
      double? accuracy}) {
    if (userId.isEmpty || lat == null || lng == null) {
      log("Invalid data: userId=$userId, lat=$lat, lng=$lng");
      return;
    }

    final String? cleanAddress =
        (address != null && address.trim().isNotEmpty) ? address.trim() : null;
    final String? cleanArea =
        (area != null && area.trim().isNotEmpty) ? area.trim() : null;
    final String? cleanCity =
        (city != null && city.trim().isNotEmpty) ? city.trim() : null;
    final int sendBattery = battery ?? 85;

    final payload = <String, dynamic>{
      "userId": userId,
      "lat": lat,
      "lng": lng,
      "battery": sendBattery,
      if (accuracy != null) "accuracy": accuracy,
      if (cleanAddress != null) "address": cleanAddress,
      if (cleanAddress != null) "location": cleanAddress,
      if (cleanArea != null) "area": cleanArea,
      if (cleanCity != null) "city": cleanCity,
    };

    if (!isSocketConnected) {
      if (_offlineLocationQueue.length >= _maxOfflineQueue) {
        _offlineLocationQueue.removeAt(0);
      }
      _offlineLocationQueue.add({
        ...payload,
        "queuedAt": DateTime.now().toIso8601String(),
      });
      return;
    }

    _socket?.emitWithAck(
      "send-location",
      payload,
    );
  }

  void onGroupLocationUpdate(Function(dynamic) callback) {
    _socket?.on("group-location-update", (data) {
      log("[SocketService] group-location-update received: $data");
      final myUserId = Global.storageServices.get(PrefConst.userId)?.toString();

      if (data is List) {
        for (var item in data) {
          if (item is Map &&
              item["userId"] != null &&
              item["userId"].toString() != myUserId) {
            callback(item);
          }
        }
      } else if (data is Map) {
        final dynamic groupId = data["groupId"];

        // 1. If wrapper contains updatedUser (the specific user who moved/emitted location)
        if (data["updatedUser"] is Map) {
          final updated = Map<String, dynamic>.from(data["updatedUser"] as Map);
          if (groupId != null && updated["groupId"] == null) {
            updated["groupId"] = groupId;
          }
          if (updated["userId"] != null &&
              updated["userId"].toString() != myUserId) {
            callback(updated);
          }
        } else if (data["userId"] != null &&
            data["userId"].toString() != myUserId) {
          // Direct map for a single user
          callback(data);
        }
      }
    });
  }

  void onGroupLocationUpdateOff() {
    _socket?.off("group-location-update");
  }

  void onSendLocation(Function(dynamic) callback) {
    _socket?.on("send-location", (data) {
      log("[SocketService] send-location received: $data");
      if (data is List) {
        for (var item in data) {
          if (item is Map &&
              item["userId"].toString() !=
                  Global.storageServices.get(PrefConst.userId).toString()) {
            callback(item);
          }
        }
      } else if (data is Map) {
        if (data["userId"].toString() !=
            Global.storageServices.get(PrefConst.userId).toString()) {
          callback(data);
        }
      }
    });
  }

  void onSendLocationOff() {
    _socket?.off("send-location");
  }

  void onUserLeft(Function(String userId) callback) {
    _socket?.on("user-left", (data) {
      callback(data["userId"]);
    });
  }

  void onUserOffline(Function(String userId) callback) {
    _socket?.on("user-offline", (data) {
      callback(data["userId"]);
    });
  }

  void onGroupDeleted(Function(String groupId) callback) {
    _socket?.on("group-deleted", (data) {
      final groupId = data["groupId"];
      if (groupId != null) {
        connectedGroupIds.remove(groupId);
        callback(groupId);
      }
    });
  }

  void allSocketEventLogger() {
    _socket?.onAny((event, data) {
      log("Received event: $event => $data");
    });
  }

  void _rejoinGroup(String groupId) {
    final userId = Global.storageServices.get(PrefConst.userId).toString();
    _socket?.emit("join-group", {
      "groupId": groupId,
      "userId": userId,
    });
    log(" Rejoined group after reconnect: $groupId");
  }

  void requestNotificationMarkers() {
    if (isSocketConnected) {
      final userId = Global.storageServices.get(PrefConst.userId)?.toString();
      _socket?.emit("get_notification_markers", {
        if (userId != null && userId.isNotEmpty) "userId": userId,
      });
      log("[SocketService] Emitted get_notification_markers for $userId");
    }
  }

  void requestGroupCount() {
    if (isSocketConnected) {
      final userId = Global.storageServices.get(PrefConst.userId)?.toString();
      if (userId != null && userId.isNotEmpty) {
        _socket?.emit("get_group_dashboard_counts", {
          "userId": userId,
        });
        log("[SocketService] Emitted get_group_dashboard_counts for $userId");
      }
    }
  }

  void markCallHistoryViewed() {
    NotificationMarkerService.instance.clearCallingMarker();
    final userId = Global.storageServices.get(PrefConst.userId)?.toString();
    if (userId != null && userId.isNotEmpty && isSocketConnected) {
      _socket?.emit("call_history_viewed", {"userId": userId});
      log("[SocketService] Emitted call_history_viewed for $userId");
    }
  }

  void markChatListViewed() {
    NotificationMarkerService.instance.onChatListViewed();
    final userId = Global.storageServices.get(PrefConst.userId)?.toString();
    if (userId != null && userId.isNotEmpty && isSocketConnected) {
      _socket?.emit("chat_list_viewed", {"userId": userId});
      log("[SocketService] Emitted chat_list_viewed for $userId");
    }
  }

  void deleteGroup({required String groupId}) {
    if (isSocketConnected) {
      _socket?.emit("delete-group", {
        "groupId": groupId,
      });
      connectedGroupIds.remove(groupId);
      log("Deleted group: $groupId");
    } else {
      log("Cannot delete group. Socket not connected.");
    }
  }

  void disconnect() {
    try {
      _contactSyncTimer?.cancel();
      _contactSyncTimer = null;
      connectedGroupIds.clear();
      _socket?.clearListeners();
      _socket?.disconnect();
      _socket?.dispose();
      _socket = null;
    } catch (_) {}
  }

  @override
  void onClose() {
    _contactSyncTimer?.cancel();
    _contactSyncTimer = null;
    WidgetsBinding.instance.removeObserver(this);
    disconnect();
    super.onClose();
  }
}
