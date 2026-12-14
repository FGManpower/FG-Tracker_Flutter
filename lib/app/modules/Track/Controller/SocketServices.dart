import 'dart:async';
import 'dart:developer';
import 'package:fgtracker/app/Core/constant/pref_res.dart';
import 'package:fgtracker/app/Core/values/global.dart';
import 'package:fgtracker/app/Core/values/logoutuser.dart';
import 'package:fgtracker/app/Data/Services/GroupCountService.dart';
import 'package:fgtracker/app/Data/Services/contact_services.dart';
import 'package:fgtracker/app/Data/Services/notification_marker_service.dart';
import 'package:fgtracker/app/modules/Safe_Zone/controller/safety_dashboard_controller.dart';
import 'package:flutter/widgets.dart';
import 'package:socket_io_client/socket_io_client.dart' as IO;
import 'package:get/get.dart';

class SocketService extends GetxService with WidgetsBindingObserver {
  static SocketService get instance => Get.put(SocketService());

  IO.Socket? _socket;
  bool get isSocketConnected => _socket?.connected == true;

  final Set<String> connectedGroupIds = {};

  final StreamController<Map<String, dynamic>> _safeLiveUpdateController =
      StreamController<Map<String, dynamic>>.broadcast();
  final StreamController<Map<String, dynamic>> _safeConsentUpdateController =
      StreamController<Map<String, dynamic>>.broadcast();
  final StreamController<Map<String, dynamic>> _contactLocationController =
      StreamController<Map<String, dynamic>>.broadcast();
  final StreamController<Map<String, dynamic>>
  _childLiveLocationController =
  StreamController<Map<String, dynamic>>.broadcast();

  Stream<Map<String, dynamic>> get childLiveLocationStream =>
      _childLiveLocationController.stream;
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
      requestNotificationMarkers();
      requestGroupCount();
      unawaited(ContactService().syncContactsToServer());
    });

    _socket?.onReconnect((_) {
      log("Location Socket reconnected");
      for (String groupId in connectedGroupIds) {
        _rejoinGroup(groupId);
      }
      requestNotificationMarkers();
      requestGroupCount();
      unawaited(ContactService().syncContactsToServer());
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
          // FCM push handles the notification banner + custom sound so we don't fire a duplicate snackbar.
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
    _socket?.on('safe-zone-assigned', (_) {
      // Handled via FCM custom Safe Zone notification card (no duplicate socket snackbar).
    });

    _socket?.off('safe-route-assigned');
    _socket?.on('safe-route-assigned', (_) {
      // Handled via FCM custom Safe Route notification card (no duplicate socket snackbar).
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
    listenChildLiveLocation();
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

  void emitLocation(String userId, dynamic lat, dynamic lng,
      {String? address, String? area, String? city, int? battery}) {
    if (!isSocketConnected) return;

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

    // if (connectedGroupIds.isEmpty) {
    final payload = <String, dynamic>{
      "userId": userId,
      "lat": lat,
      "lng": lng,
      // "latitude": lat,
      // "longitude": lng,
      "battery": sendBattery,
      if (cleanAddress != null) "address": cleanAddress,
      if (cleanAddress != null) "location": cleanAddress,
      if (cleanArea != null) "area": cleanArea,
      if (cleanCity != null) "city": cleanCity,
    };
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
    NotificationMarkerService.instance.clearChattingMarker();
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

  void listenChildLiveLocation() {
    _socket?.off('user-live-location');

    _socket?.on('user-live-location', (res) {
      try {
        if (res is Map) {
          final payload = Map<String, dynamic>.from(res);

          log('[ChildTracking] Live Location: $payload');

          if (!_childLiveLocationController.isClosed) {
            _childLiveLocationController.add(payload);
          }
        }
      } catch (e) {
        log('[ChildTracking] Error: $e');
      }
    });
  }


  void disconnect() {
    try {
      connectedGroupIds.clear();
      _socket?.clearListeners();
      _socket?.disconnect();
      _socket?.dispose();
      _socket = null;
    } catch (_) {}
  }

  @override
  void onClose() {
    WidgetsBinding.instance.removeObserver(this);

    if (!_childLiveLocationController.isClosed) {
      _childLiveLocationController.close();
    }

    disconnect();
    super.onClose();
  }
}
