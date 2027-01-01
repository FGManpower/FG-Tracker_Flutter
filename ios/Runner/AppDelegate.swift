import UIKit
import Foundation
import Flutter
import Network
import Firebase
import GoogleMaps
import PushKit
import CallKit
import AVFAudio
import AVFoundation
import AVKit
import UserNotifications
import Intents
import CryptoKit
import WebRTC
import flutter_callkit_incoming
import StoreKit

// private let apiBaseUrl = "http://10.57.204.163:4000/api"
// Production AWS default (runtime resolves push payload apiBaseUrl -> UserDefaults flutter.native_api_base_url)
private let apiBaseUrl = "https://api.fgtracker.fgmanpower.co.in/api"
private let callingStatusEndpoints = ["/calling-status"]
private let candidateTokenPrefKeys = [
    "flutter.user_token_key",
    "user_token_key",
    "flutter.native_access_token",
    "flutter.token",
    "flutter.access_token"
]

@main
@objc class AppDelegate: FlutterAppDelegate, PKPushRegistryDelegate, CallkitIncomingAppDelegate, CXCallObserverDelegate {

    private var voipRegistry: PKPushRegistry?
    private var audioRouteChannel: FlutterMethodChannel?
    private var activeChatChannel: FlutterMethodChannel?
    private var networkTypeChannel: FlutterMethodChannel?
    private var iosReviewChannel: FlutterMethodChannel?
    private var appGroupContactsChannel: FlutterMethodChannel?
    private var currentIsWifi = false
    private var pathMonitor: Any?
    /// Chat open on screen + my user id, sent by Dart ActiveChatTracker.
    private var activeChat: [String: String] = [:]
    private var pendingIosNotificationTap: [String: String]?
    private var notificationTapChannel: FlutterMethodChannel?
    private var hasLaunchedIntoForeground = false
    private var enteredBackgroundAt: Date?
    private let socketSuspensionThresholdSeconds: TimeInterval = 25.0
    private var audioGeneration = 0
    private var currentCallIsVideo = false
    private var manualAudioRoute: String?
    private var bluetoothKnownName: String?
    private var bluetoothSeenInCall = false
    private var routeObserverToken: NSObjectProtocol?
    private var isApplyingAudioRoute = false
    private var routeChangeQuietUntil: Date?
    private let routeChangeQuietWindow: TimeInterval = 0.45
    private var userSelectedRoute = false
    private var lastAppliedRoute: String?
    private var lastAppliedAt: Date?
    private let duplicateApplyWindow: TimeInterval = 0.4
    private var lastCategoryKey: String?

    private var activeBgTasks: [UUID: UIBackgroundTaskIdentifier] = [:]
    private var handledDeclineCallIds = Set<String>()
    private var handledRingingCallIds = Set<String>()
    private var callDisplayNames: [String: String] = [:]
    private var callApiBaseUrls: [String: String] = [:]
    private var callActionTokens: [String: String] = [:]
    private var pendingRecentsCallback: [String: Any]?
    private var nativePendingIncomingExtras: [String: [String: Any]] = [:]
    private var nativeAcceptedPendingCall: [String: Any]?
    private let nativePendingAcceptDefaultsKey = "pending_native_callkit_accept"
    private var deferredRouteCheck: DispatchWorkItem?
    private var nativeCallKitProvider: CXProvider?
    private var shareIntakeChannel: FlutterMethodChannel?
    private var shareIntakeEventSink: FlutterEventSink?
    private var pendingSharePayload: [String: Any]?
    private var pendingShareFromLaunchUrl = false
    private let shareAppGroupId = "group.com.fg.fgtracker"
    private let shareDefaultsKey = "pending_share_payload"
    private let sharePendingFileName = "pending_payload.json"
    private let staleAppGroupShareMaxAgeMs: Double = 90_000
    private var pipChannel: FlutterMethodChannel?
    private var isAutoPipEnabled = false
    private var pipControllerObj: AnyObject?
    private let systemCallObserver = CXCallObserver()
    private var ownCallUuids = Set<String>()
    private var interruptionObserverToken: NSObjectProtocol?
    private var isCallInterruptionMonitoring = false
    private var lastExternalCallHold = false
    private var audioSessionInterrupted = false

    override func application(
        _ application: UIApplication,
        didFinishLaunchingWithOptions launchOptions: [UIApplication.LaunchOptionsKey: Any]?
    ) -> Bool {
        FirebaseApp.configure()
        GMSServices.provideAPIKey("AIzaSyAgt-V8kmcQJb_6Cj6LHArWfhWjVPh7N_Q")
        GeneratedPluginRegistrant.register(with: self)

        configureDefaultWebRTCAudio(isVideo: false)

        let mainQueue = DispatchQueue.main
        let registry = PKPushRegistry(queue: mainQueue)
        registry.delegate = self
        registry.desiredPushTypes = [PKPushType.voIP]
        self.voipRegistry = registry
        systemCallObserver.setDelegate(self, queue: mainQueue)

        if #available(iOS 10.0, *) {
            UNUserNotificationCenter.current().delegate = self as UNUserNotificationCenterDelegate
            setupWalkieNotificationCategories()
        }

        var effectiveLaunchOptions = launchOptions
        if let launchUrl = launchOptions?[.url] as? URL,
           launchUrl.scheme == "fgtracker",
           launchUrl.host == "share-intake" {
            pendingShareFromLaunchUrl = true
            var cleaned = launchOptions
            cleaned?.removeValue(forKey: .url)
            effectiveLaunchOptions = cleaned
        }

        let launched = super.application(application, didFinishLaunchingWithOptions: effectiveLaunchOptions)
        setupAudioRouteChannelIfNeeded()
        setupPipChannelIfNeeded()
        setupActiveChatChannel()
        setupNotificationTapChannel()
        setupNetworkTypeChannel()
        setupIosReviewChannel()
        setupAppGroupContactsChannelIfNeeded()
        setupShareIntakeChannelsIfNeeded()
        if pendingShareFromLaunchUrl {
            deliverAppGroupShareIfPresent(ignoreAge: true)
        }
        if let vc = window?.rootViewController as? FlutterViewController {
            WalkieLiveActivityManager.shared.setup(binaryMessenger: vc.binaryMessenger)
        }
        return launched
    }

    private func setupNetworkTypeChannel() {
        guard let vc = window?.rootViewController as? FlutterViewController else { return }
        if #available(iOS 12.0, *) {
            let monitor = NWPathMonitor()
            monitor.pathUpdateHandler = { [weak self] path in
                self?.currentIsWifi = path.usesInterfaceType(.wifi)
            }
            monitor.start(queue: DispatchQueue.global(qos: .utility))
            self.pathMonitor = monitor
        }
        let ch = FlutterMethodChannel(
            name: "com.fgtracker/network_type",
            binaryMessenger: vc.binaryMessenger
        )
        ch.setMethodCallHandler { [weak self] call, result in
            if call.method == "isOnWifi" {
                result(self?.currentIsWifi ?? false)
            } else {
                result(FlutterMethodNotImplemented)
            }
        }
        networkTypeChannel = ch
    }

    private func setupIosReviewChannel() {
        guard iosReviewChannel == nil,
              let vc = window?.rootViewController as? FlutterViewController else {
            return
        }
        let ch = FlutterMethodChannel(
            name: "com.fgtracker/ios_review",
            binaryMessenger: vc.binaryMessenger
        )
        ch.setMethodCallHandler { call, result in
            guard call.method == "requestReview" else {
                result(FlutterMethodNotImplemented)
                return
            }
            DispatchQueue.main.async {
                let windowScenes = UIApplication.shared.connectedScenes
                    .compactMap { $0 as? UIWindowScene }
                let activeScene = windowScenes.first(where: {
                    $0.activationState == .foregroundActive
                }) ?? windowScenes.first

                if #available(iOS 16.0, *) {
                    guard let scene = activeScene else {
                        NSLog("[IosReview] No active UIWindowScene found")
                        result(false)
                        return
                    }
                    NSLog("[IosReview] Requesting review via AppStore.requestReview(in:) on active UIWindowScene")
                    AppStore.requestReview(in: scene)
                    result(true)
                } else if #available(iOS 14.0, *) {
                    guard let scene = activeScene else {
                        NSLog("[IosReview] No active UIWindowScene found (iOS 14+)")
                        result(false)
                        return
                    }
                    NSLog("[IosReview] Requesting review via SKStoreReviewController.requestReview(in:)")
                    SKStoreReviewController.requestReview(in: scene)
                    result(true)
                } else {
                    NSLog("[IosReview] Requesting review via SKStoreReviewController.requestReview()")
                    SKStoreReviewController.requestReview()
                    result(true)
                }
            }
        }
        iosReviewChannel = ch
    }

    private func setupAppGroupContactsChannelIfNeeded() {
        guard appGroupContactsChannel == nil,
              let vc = window?.rootViewController as? FlutterViewController else {
            return
        }
        let ch = FlutterMethodChannel(
            name: "com.fgtracker/app_group_contacts",
            binaryMessenger: vc.binaryMessenger
        )
        ch.setMethodCallHandler { [weak self] call, result in
            guard let self = self else {
                result(false)
                return
            }
            let defaults = UserDefaults(suiteName: self.shareAppGroupId)
            switch call.method {
            case "saveContactCache":
                if let args = call.arguments as? [String: Any],
                   let json = args["json"] as? String {
                    defaults?.set(json, forKey: "contact_name_cache_v1")
                    defaults?.synchronize()
                    result(true)
                } else {
                    result(false)
                }
            case "clearContactCache":
                defaults?.removeObject(forKey: "contact_name_cache_v1")
                defaults?.synchronize()
                result(true)
            default:
                result(FlutterMethodNotImplemented)
            }
        }
        appGroupContactsChannel = ch
    }

    override func applicationDidBecomeActive(_ application: UIApplication) {
        hasLaunchedIntoForeground = true
        enteredBackgroundAt = nil
        setupAudioRouteChannelIfNeeded()
        setupPipChannelIfNeeded()
        stopIosPipIfActive()
        if isCallInterruptionMonitoring && !hasActiveExternalSystemCall() && audioSessionInterrupted {
            audioSessionInterrupted = false
            evaluateNativeCallInterruption(source: "ios_did_become_active")
        }
        setupShareIntakeChannelsIfNeeded()
        deliverAppGroupShareIfPresent(ignoreAge: pendingShareFromLaunchUrl)
        pendingShareFromLaunchUrl = false
        DispatchQueue.main.asyncAfter(deadline: .now() + 1.2) { [weak self] in
            self?.flushRecentsCallback()
        }
        super.applicationDidBecomeActive(application)
    }

    override func applicationDidEnterBackground(_ application: UIApplication) {
        enteredBackgroundAt = Date()
        startIosPipIfNeeded()
        super.applicationDidEnterBackground(application)
    }

    override func applicationWillEnterForeground(_ application: UIApplication) {
        stopIosPipIfActive()
        super.applicationWillEnterForeground(application)
    }

    private func setupPipChannelIfNeeded() {
        guard pipChannel == nil,
              let vc = window?.rootViewController as? FlutterViewController else {
            return
        }
        let channel = FlutterMethodChannel(
            name: "com.fgtracker/pip",
            binaryMessenger: vc.binaryMessenger
        )
        channel.setMethodCallHandler { [weak self] call, result in
            guard let self = self else {
                result(nil)
                return
            }
            switch call.method {
            case "setAutoPip":
                let args = call.arguments as? [String: Any]
                let enabled = (args?["enabled"] as? Bool) ?? false
                self.isAutoPipEnabled = enabled
                self.configureIosPipControllerIfSupported(enabled: enabled)
                result(true)
            case "enterPip":
                let started = self.startIosPipIfNeeded(force: true)
                result(started)
            case "stopPip":
                self.stopIosPipIfActive()
                result(true)
            default:
                result(FlutterMethodNotImplemented)
            }
        }
        pipChannel = channel
    }

    private func configureIosPipControllerIfSupported(enabled: Bool) {
        if #available(iOS 15.0, *),
           AVPictureInPictureController.isPictureInPictureSupported() {
            if !enabled {
                stopIosPipIfActive()
                if let pip = pipControllerObj as? AVPictureInPictureController {
                    pip.canStartPictureInPictureAutomaticallyFromInline = false
                }
                pipControllerObj = nil
                return
            }
            guard let sourceView = window?.rootViewController?.view else { return }
            if pipControllerObj == nil {
                let pipVideoVC = AVPictureInPictureVideoCallViewController()
                pipVideoVC.preferredContentSize = CGSize(width: 180, height: 320)
                let contentSource = AVPictureInPictureController.ContentSource(
                    activeVideoCallSourceView: sourceView,
                    contentViewController: pipVideoVC
                )
                let pip = AVPictureInPictureController(contentSource: contentSource)
                pip.canStartPictureInPictureAutomaticallyFromInline = true
                pip.delegate = self
                pipControllerObj = pip
            } else if let pip = pipControllerObj as? AVPictureInPictureController {
                pip.canStartPictureInPictureAutomaticallyFromInline = true
            }
        }
    }

    @discardableResult
    private func startIosPipIfNeeded(force: Bool = false) -> Bool {
        guard force || isAutoPipEnabled else { return false }
        if #available(iOS 15.0, *),
           AVPictureInPictureController.isPictureInPictureSupported() {
            configureIosPipControllerIfSupported(enabled: true)
            if let pip = pipControllerObj as? AVPictureInPictureController,
               !pip.isPictureInPictureActive {
                pip.startPictureInPicture()
                return true
            }
        }
        return false
    }

    private func stopIosPipIfActive() {
        if #available(iOS 15.0, *),
           let pip = pipControllerObj as? AVPictureInPictureController,
           pip.isPictureInPictureActive {
            pip.stopPictureInPicture()
        }
    }

    override func applicationWillTerminate(_ application: UIApplication) {
        hasLaunchedIntoForeground = false
        super.applicationWillTerminate(application)
    }

    private func setupAudioRouteChannelIfNeeded() {
        guard audioRouteChannel == nil,
              let vc = window?.rootViewController as? FlutterViewController else {
            return
        }
        let channel = FlutterMethodChannel(
            name: "com.fgtracker.audio_route",
            binaryMessenger: vc.binaryMessenger
        )
        channel.setMethodCallHandler { [weak self] call, result in
            guard let self = self else {
                result(nil)
                return
            }
            switch call.method {
            case "setAudioRoute":
                let args = call.arguments as? [String: Any]
                let route = (args?["route"] as? String) ?? "earpiece"
                let isVideo = (args?["isVideo"] as? Bool) ?? self.currentCallIsVideo
                let isManual = (args?["isManual"] as? Bool) ?? true
                let force = (args?["force"] as? Bool) ?? false
                let state = self.applyRequestedAudioRoute(
                    route: route,
                    isVideo: isVideo,
                    userInitiated: isManual,
                    force: force
                )
                result(state)
            case "getAudioState":
                result(self.readAudioState())
            case "getScreenCaptureState":
                var payload: [String: Any] = [
                    "isCaptured": UIScreen.main.isCaptured
                ]
                if let group = Bundle.main.object(
                    forInfoDictionaryKey: "RTCAppGroupIdentifier"
                ) as? String {
                    payload["appGroup"] = group
                }
                if let ext = Bundle.main.object(
                    forInfoDictionaryKey: "RTCScreenSharingExtension"
                ) as? String {
                    payload["extension"] = ext
                }
                var groupOK = false
                if let group = payload["appGroup"] as? String {
                    groupOK = FileManager.default.containerURL(
                        forSecurityApplicationGroupIdentifier: group
                    ) != nil
                }
                payload["appGroupAccessible"] = groupOK
                result(payload)
            case "resetAudioRoute":
                self.manualAudioRoute = nil
                self.bluetoothKnownName = nil
                self.bluetoothSeenInCall = false
                self.userSelectedRoute = false
                self.lastAppliedRoute = nil
                self.lastAppliedAt = nil
                self.lastCategoryKey = nil
                self.clearPreferredInputSelection()
                result(nil)
            case "startAudioRouteMonitoring":
                let args = call.arguments as? [String: Any]
                if let isVideo = args?["isVideo"] as? Bool {
                    self.currentCallIsVideo = isVideo
                }
                self.startAudioRouteMonitoring()
                result(self.readAudioState())
            case "prepareCallKitAudio":
                // Outgoing call reported to CallKit (calling doc 02 §7,
                // BUG-CALL-12): same manual-audio path as incoming calls.
                // CallKit's didActivateAudioSession then enables WebRTC
                // audio. Safety net: if CallKit never activates the session,
                // enable audio after 2 s so the call is never silent.
                let args = call.arguments as? [String: Any]
                let isVideo = (args?["isVideo"] as? Bool) ?? false
                self.currentCallIsVideo = isVideo
                self.audioGeneration += 1
                let expectedGen = self.audioGeneration
                self.prepareCallKitManualAudio(isVideo: isVideo)
                DispatchQueue.main.asyncAfter(deadline: .now() + 2.0) { [weak self] in
                    guard let self = self, self.audioGeneration == expectedGen else { return }
                    let rtcAudio = RTCAudioSession.sharedInstance()
                    if !rtcAudio.isAudioEnabled {
                        print("[AppDelegate] prepareCallKitAudio fallback: enabling audio")
                        rtcAudio.audioSessionDidActivate(AVAudioSession.sharedInstance())
                        rtcAudio.isAudioEnabled = true
                        self.applyInitialOutputPort(isVideo: isVideo)
                    }
                }
                result(true)
            case "stopAudioRouteMonitoring":
                self.stopAudioRouteMonitoring()
                result(nil)
            case "setMicrophoneMute":
                let args = call.arguments as? [String: Any]
                let muted = (args?["muted"] as? Bool) ?? false
                let callIdStr = (args?["callId"] as? String) ?? ""
                self.setMicrophoneMuteOnCallKit(muted: muted, callId: callIdStr)
                result(true)
            case "startCallInterruptionMonitor":
                self.startCallInterruptionMonitor()
                result(true)
            case "stopCallInterruptionMonitor":
                self.stopCallInterruptionMonitor()
                result(nil)
            case "registerOwnCallUuid":
                let args = call.arguments as? [String: Any]
                let uuid = (args?["uuid"] as? String) ?? ""
                self.registerOwnCallUuid(uuid)
                result(true)
            case "clearOwnCallUuid":
                let args = call.arguments as? [String: Any]
                let uuid = (args?["uuid"] as? String) ?? ""
                self.clearOwnCallUuid(uuid)
                result(true)
            case "consumePendingNativeAccept":
                result(self.consumePendingNativeAccept())
            case "consumePendingRecentsCallback":
                result(self.pendingRecentsCallback)
            case "confirmPendingRecentsCallback":
                self.pendingRecentsCallback = nil
                result(true)
            default:
                result(FlutterMethodNotImplemented)
            }
        }
        audioRouteChannel = channel
    }

    override func application(
        _ app: UIApplication,
        open url: URL,
        options: [UIApplication.OpenURLOptionsKey: Any] = [:]
    ) -> Bool {
        if url.scheme == "fgtracker", url.host == "share-intake" {
            setupShareIntakeChannelsIfNeeded()
            deliverAppGroupShareIfPresent(ignoreAge: true)
            return true
        }

        if let vc = window?.rootViewController as? FlutterViewController {
            let channel = FlutterMethodChannel(
                name: "com.yourapp.notifications",
                binaryMessenger: vc.binaryMessenger
            )
            channel.invokeMethod("handleDeepLink", arguments: url.absoluteString)

            if url.scheme == "fgtracker", url.host == "walkie" {
                var queryItems: [String: String] = [:]
                if let comps = URLComponents(url: url, resolvingAgainstBaseURL: false), let items = comps.queryItems {
                    for item in items {
                        queryItems[item.name] = item.value
                    }
                }
                let action = queryItems["action"] ?? "accept"
                let groupId = queryItems["groupId"] ?? ""

                if action == "cancel" && !groupId.isEmpty {
                    #if canImport(ActivityKit)
                    if #available(iOS 16.1, *) {
                        WalkieLiveActivityManager.shared.stopLiveActivity(groupId: groupId)
                    }
                    #endif
                }

                let walkieChannel = FlutterMethodChannel(
                    name: "com.fg.walkie/notification",
                    binaryMessenger: vc.binaryMessenger
                )
                walkieChannel.invokeMethod("onWalkieAction", arguments: [
                    "action": action,
                    "groupId": groupId
                ])
            }
        }
        return super.application(app, open: url, options: options)
    }

    override func application(
        _ application: UIApplication,
        continue userActivity: NSUserActivity,
        restorationHandler: @escaping ([UIUserActivityRestoring]?) -> Void
    ) -> Bool {
        if handleRecentsCallback(userActivity) {
            return true
        }
        return super.application(
            application,
            continue: userActivity,
            restorationHandler: restorationHandler
        )
    }

    override func userNotificationCenter(
        _ center: UNUserNotificationCenter,
        willPresent notification: UNNotification,
        withCompletionHandler completionHandler: @escaping (UNNotificationPresentationOptions) -> Void
    ) {
        // Backend v2.8.0 §14.2: no foreground banner for my own chat message
        // or for the chat open on screen (already shown live).
        if shouldHideChatBanner(notification.request.content.userInfo) {
            completionHandler([])
            return
        }

        let userInfo = notification.request.content.userInfo
        let categoryId = notification.request.content.categoryIdentifier
        let dataDict = userInfo["data"] as? [String: Any]
        let screenName = (userInfo["screen_name"] as? String) ?? (dataDict?["screen_name"] as? String)
        let isWalkie = categoryId == "WALKIE_INVITE" || categoryId == "walkie_invite_category" || categoryId == "group_walkie"
            || categoryId == "walkie_admin_alert"
            || screenName == "group_walkie"

        if isWalkie {
            func s(_ key: String) -> String? {
                if let v = userInfo[key] as? String, !v.isEmpty { return v }
                if let v = userInfo[key] as? NSNumber { return v.stringValue }
                if let data = dataDict {
                    if let v = data[key] as? String, !v.isEmpty { return v }
                    if let v = data[key] as? NSNumber { return v.stringValue }
                }
                return nil
            }
            let notifGid = s("groupId") ?? s("group_id") ?? ""
            if let activeWalkie = activeChat["walkieGroupId"], !activeWalkie.isEmpty, notifGid == activeWalkie {
                // User is actively looking at / connected to this exact Walkie channel! Suppress foreground banner & sound.
                completionHandler([])
                return
            }

            // In foreground on iOS, suppress system .banner because Flutter's WalkieInviteDialog renders the rich custom UI.
            // Play custom ringtone sound and update badge.
            completionHandler([.sound, .badge])
            return
        }

        let msgType = (userInfo["type"] as? String) ?? (dataDict?["type"] as? String)
        let isSafe = categoryId == "SAFE_ASSIGNMENT" || categoryId == "SAFE_ALERT"
            || screenName == "safetyDashboard"
            || msgType == "safe-zone-assigned" || msgType == "safe-route-assigned"
        if isSafe {
            // In foreground on iOS, Flutter's SafeNotificationOverlay renders the interactive card.
            let silentFlag = (userInfo["silentNotification"] as? String)
                ?? (dataDict?["silentNotification"] as? String)
                ?? ""
            if silentFlag == "true" || silentFlag == "1" {
                completionHandler([.badge])
            } else {
                completionHandler([.sound, .badge])
            }
            return
        }

        super.userNotificationCenter(
            center,
            willPresent: notification,
            withCompletionHandler: completionHandler
        )
    }

    private func extractFlatPayload(from userInfo: [AnyHashable: Any]) -> [String: String] {
        var flatPayload: [String: String] = [:]
        for (k, v) in userInfo {
            let keyStr = String(describing: k)
            if keyStr == "aps" || keyStr == "data" { continue }
            if let sv = Self.stringValue(v) {
                flatPayload[keyStr] = sv
            }
        }
        if let nested = userInfo["data"] as? [AnyHashable: Any] {
            for (k, v) in nested {
                let keyStr = String(describing: k)
                if let sv = Self.stringValue(v) {
                    flatPayload[keyStr] = sv
                }
            }
        }
        return flatPayload
    }

    private func setupNotificationTapChannel() {
        guard notificationTapChannel == nil,
              let controller = window?.rootViewController as? FlutterViewController else { return }
        let channel = FlutterMethodChannel(
            name: "fgtracker/notification_tap",
            binaryMessenger: controller.binaryMessenger
        )
        channel.setMethodCallHandler { [weak self] call, result in
            if call.method == "getInitialNotificationTap" {
                let pending = self?.pendingIosNotificationTap
                self?.pendingIosNotificationTap = nil
                result(pending)
            } else {
                result(FlutterMethodNotImplemented)
            }
        }
        notificationTapChannel = channel
    }

    private func setupActiveChatChannel() {
        guard activeChatChannel == nil,
              let controller = window?.rootViewController as? FlutterViewController else { return }
        let channel = FlutterMethodChannel(
            name: "fgtracker/active_chat",
            binaryMessenger: controller.binaryMessenger
        )
        channel.setMethodCallHandler { [weak self] call, result in
            switch call.method {
            case "set":
                if let args = call.arguments as? [String: Any] {
                    self?.activeChat = args.compactMapValues { $0 as? String }
                    if let rawUrl = args["apiBaseUrl"] as? String, !rawUrl.isEmpty {
                        UserDefaults.standard.set(rawUrl, forKey: "flutter.api_base_url")
                    }
                }
                result(nil)
            case "clearThread":
                let args = call.arguments as? [String: Any]
                let threadIds = (args?["threadIds"] as? [String]) ?? []
                self?.removeDeliveredChatNotifications(threadIds: threadIds)
                result(nil)
            case "clearAllChatNotifications":
                let args = call.arguments as? [String: Any]
                let badgeCount = (args?["badgeCount"] as? Int) ?? 0
                self?.removeAllDeliveredChatNotifications(badgeCount: badgeCount)
                result(nil)
            case "setBadgeCount":
                let args = call.arguments as? [String: Any]
                let count = (args?["count"] as? Int) ?? 0
                DispatchQueue.main.async {
                    UIApplication.shared.applicationIconBadgeNumber = max(0, count)
                }
                result(nil)
            default:
                result(FlutterMethodNotImplemented)
            }
        }
        activeChatChannel = channel
    }

    private func resolveNativeApiBaseUrl() -> String {
        let saved = UserDefaults.standard.string(forKey: "flutter.api_base_url")
        let raw = (saved != nil && !saved!.isEmpty) ? saved! : apiBaseUrl
        return raw.hasSuffix("/") ? String(raw.dropLast()) : raw
    }

    private func removeDeliveredChatNotifications(threadIds: [String]) {
        guard #available(iOS 10.0, *), !threadIds.isEmpty else { return }
        let center = UNUserNotificationCenter.current()
        center.getDeliveredNotifications { notifications in
            let ids = notifications.compactMap { notif -> String? in
                let content = notif.request.content
                if threadIds.contains(content.threadIdentifier) {
                    return notif.request.identifier
                }
                let info = content.userInfo
                let infoThread = (info["threadId"] as? String)
                    ?? (info["thread_id"] as? String)
                    ?? ((info["data"] as? [String: Any])?["threadId"] as? String)
                if let t = infoThread, threadIds.contains(t) {
                    return notif.request.identifier
                }
                return nil
            }
            if !ids.isEmpty {
                center.removeDeliveredNotifications(withIdentifiers: ids)
            }
        }
    }

    private func removeAllDeliveredChatNotifications(badgeCount: Int) {
        guard #available(iOS 10.0, *) else { return }
        let center = UNUserNotificationCenter.current()
        center.getDeliveredNotifications { notifications in
            let chatIds = notifications.compactMap { notif -> String? in
                let cat = notif.request.content.categoryIdentifier
                let info = notif.request.content.userInfo
                let screen = (info["screen_name"] as? String)
                    ?? ((info["data"] as? [String: Any])?["screen_name"] as? String)
                if cat == "CHAT_MESSAGE" || cat == "GROUP_CHAT_MESSAGE"
                    || screen == "chatScreen" || screen == "groupChatScreen" {
                    return notif.request.identifier
                }
                return nil
            }
            if !chatIds.isEmpty {
                center.removeDeliveredNotifications(withIdentifiers: chatIds)
            }
            DispatchQueue.main.async {
                UIApplication.shared.applicationIconBadgeNumber = max(0, badgeCount)
            }
        }
    }

    /// Same rules as Android: chat notifications only; hide my own message
    /// and the chat that is open.
    private func shouldHideChatBanner(_ info: [AnyHashable: Any]) -> Bool {
        let dataDict = info["data"] as? [AnyHashable: Any]
        func s(_ key: String) -> String? {
            if let v = info[key] as? String, !v.isEmpty { return v }
            if let v = info[key] as? NSNumber { return v.stringValue }
            if let d = dataDict {
                if let v = d[key] as? String, !v.isEmpty { return v }
                if let v = d[key] as? NSNumber { return v.stringValue }
            }
            return nil
        }
        let screen = s("screen_name") ?? s("screenName")
        let type = (s("type") ?? "").uppercased()
        let isGroupScreen = screen == "groupChatScreen" || screen == "groupChat" || s("chatType") == "group"
        let isPrivateScreen = screen == "chatScreen" || s("chatType") == "private"
        guard isGroupScreen || isPrivateScreen || type == "CHAT_MESSAGE" else { return false }

        var sender = s("senderId")
        if sender == nil,
           let raw = s("memberData"),
           let data = raw.data(using: .utf8),
           let member = (try? JSONSerialization.jsonObject(with: data)) as? [String: Any] {
            sender = (member["userId"] as? NSNumber)?.stringValue
                ?? (member["userId"] as? String)
                ?? (member["id"] as? NSNumber)?.stringValue
                ?? (member["id"] as? String)
        }

        if let me = activeChat["myUserId"], !me.isEmpty, sender == me { return true }

        if isGroupScreen {
            guard let groupId = s("groupId") ?? s("chatId") else { return false }
            return groupId == activeChat["groupId"]
        }
        if let chatId = s("chatId") ?? s("conversationId"), chatId == activeChat["chatId"] {
            return true
        }
        if let sender = sender, sender == activeChat["peerId"] { return true }
        return false
    }

    override func userNotificationCenter(
        _ center: UNUserNotificationCenter,
        didReceive response: UNNotificationResponse,
        withCompletionHandler completionHandler: @escaping () -> Void
    ) {
        if response.actionIdentifier == CallkitNotificationManager.CALLBACK_ACTION {
            let data = response.notification.request.content.userInfo as? [String: Any]
            SwiftFlutterCallkitIncomingPlugin.sharedInstance?.sendCallbackEvent(data)
            completionHandler()
            return
        }

        let action = response.actionIdentifier
        let userInfo = response.notification.request.content.userInfo
        let categoryId = response.notification.request.content.categoryIdentifier

        var isWalkie = categoryId == "WALKIE_INVITE" || categoryId == "walkie_invite_category" || categoryId == "group_walkie" || categoryId == "walkie_admin_alert"
        var walkieGroupId = ""
        var walkieGroupName = ""
        var walkieSpeakerName = ""

        if let screen = userInfo["screen_name"] as? String, screen == "group_walkie" {
            isWalkie = true
        }
        if let data = userInfo["data"] as? [String: Any] {
            if let screen = data["screen_name"] as? String, screen == "group_walkie" {
                isWalkie = true
            }
            walkieGroupId = Self.stringValue(data["groupId"]) ?? Self.stringValue(data["group_id"]) ?? ""
            walkieGroupName = Self.stringValue(data["groupName"]) ?? Self.stringValue(data["group_name"]) ?? ""
            walkieSpeakerName = Self.stringValue(data["speakerName"]) ?? Self.stringValue(data["speaker_name"]) ?? ""
        }
        if walkieGroupId.isEmpty {
            walkieGroupId = Self.stringValue(userInfo["groupId"]) ?? Self.stringValue(userInfo["group_id"]) ?? ""
        }
        if walkieGroupName.isEmpty {
            walkieGroupName = Self.stringValue(userInfo["groupName"]) ?? Self.stringValue(userInfo["group_name"]) ?? ""
        }
        if walkieSpeakerName.isEmpty {
            walkieSpeakerName = Self.stringValue(userInfo["speakerName"]) ?? Self.stringValue(userInfo["speaker_name"]) ?? ""
        }

        if action == "CHAT_REPLY" || action == "CHAT_MARK_READ" {
            handleNativeChatNotificationAction(
                action: action,
                response: response,
                completionHandler: completionHandler
            )
            return
        }

        if categoryId == "CHAT_MESSAGE" || categoryId == "GROUP_CHAT_MESSAGE" {
            let tid = response.notification.request.content.threadIdentifier
            if !tid.isEmpty {
                removeDeliveredChatNotifications(threadIds: [tid])
            }
        }

        if isWalkie {
            print("[AppDelegate] Walkie notification action: \(action) for groupId=\(walkieGroupId)")
            if action == "WALKIE_CANCEL" || action == UNNotificationDismissActionIdentifier {
                #if canImport(ActivityKit)
                if #available(iOS 16.1, *) {
                    WalkieLiveActivityManager.shared.stopLiveActivity(groupId: walkieGroupId)
                }
                #endif
                if let vc = window?.rootViewController as? FlutterViewController {
                    let walkieChannel = FlutterMethodChannel(
                        name: "com.fg.walkie/notification",
                        binaryMessenger: vc.binaryMessenger
                    )
                    walkieChannel.invokeMethod("onWalkieAction", arguments: [
                        "action": "cancel",
                        "groupId": walkieGroupId
                    ])
                }
                completionHandler()
                return
            } else if action == "WALKIE_ACCEPT" || action == UNNotificationDefaultActionIdentifier {
                if let vc = window?.rootViewController as? FlutterViewController {
                    let walkieChannel = FlutterMethodChannel(
                        name: "com.fg.walkie/notification",
                        binaryMessenger: vc.binaryMessenger
                    )
                    walkieChannel.invokeMethod("onWalkieAction", arguments: [
                        "action": "accept",
                        "groupId": walkieGroupId,
                        "groupName": walkieGroupName,
                        "speakerName": walkieSpeakerName
                    ])
                }
            }
        }

        let isSafeAction = action == "SAFE_ACCEPT" || action == "SAFE_VIEW_MAP" || action == "SAFE_REJECT" || action == "SAFE_DISMISS"
        if isSafeAction && (action == "SAFE_DISMISS" || action == "SAFE_REJECT") {
            if action == "SAFE_REJECT" {
                // Forward reject to Flutter if active/backgrounded; if cold start, user just dismissed
                var flatPayload = extractFlatPayload(from: userInfo)
                flatPayload["_iosAction"] = action
                if UIApplication.shared.applicationState != .inactive,
                   let ch = notificationTapChannel {
                    ch.invokeMethod("onIosNotificationTap", arguments: flatPayload)
                }
            }
            completionHandler()
            return
        }

        if !isWalkie && (action == "SAFE_ACCEPT" || action == "SAFE_VIEW_MAP" || action == UNNotificationDefaultActionIdentifier) {
            var flatPayload = extractFlatPayload(from: userInfo)
            if action != UNNotificationDefaultActionIdentifier {
                flatPayload["_iosAction"] = action
            }
            let isFcmRemote = userInfo["gcm.message_id"] != nil
            let isCustomAction = action != UNNotificationDefaultActionIdentifier
            let isForeground = UIApplication.shared.applicationState == .active
            // In foreground: only invoke for custom actions or local notifications (FCM default tap is handled by super -> onMessageOpenedApp).
            // In background/terminated: queue for cold start via getInitialNotificationTap AND invoke if channel is already live.
            if !flatPayload.isEmpty {
                if isForeground {
                    if isCustomAction || !isFcmRemote {
                        if let ch = notificationTapChannel {
                            ch.invokeMethod("onIosNotificationTap", arguments: flatPayload)
                        } else if let vc = window?.rootViewController as? FlutterViewController {
                            let ch = FlutterMethodChannel(name: "fgtracker/notification_tap", binaryMessenger: vc.binaryMessenger)
                            ch.invokeMethod("onIosNotificationTap", arguments: flatPayload)
                        }
                    }
                } else if isCustomAction || !isFcmRemote {
                    pendingIosNotificationTap = flatPayload
                    if let ch = notificationTapChannel {
                        pendingIosNotificationTap = nil
                        ch.invokeMethod("onIosNotificationTap", arguments: flatPayload)
                    }
                }
            }
        }

        super.userNotificationCenter(
            center,
            didReceive: response,
            withCompletionHandler: completionHandler
        )
    }

    override func application(
        _ application: UIApplication,
        didReceiveRemoteNotification userInfo: [AnyHashable: Any],
        fetchCompletionHandler completionHandler: @escaping (UIBackgroundFetchResult) -> Void
    ) {
        var dict = userInfo
        if let data = userInfo["data"] as? [String: Any] {
            dict = data
        }

        let screen = (dict["screen_name"] as? String) ?? (userInfo["screen_name"] as? String)
        let type = (dict["type"] as? String) ?? (userInfo["type"] as? String)
        let signalType = (dict["signal_type"] as? String) ?? (userInfo["signal_type"] as? String)

        let bgEndSignals: Set<String> = [
            "endCall", "callEnded", "call_ended", "cancelCall", "callRejected",
            "callCancelled", "call_cancelled", "callCanceled", "call_canceled",
            "groupCallEnded", "group_call_ended", "end_group_call", "missedGroupCall",
        ]
        if bgEndSignals.contains(type ?? "") || bgEndSignals.contains(signalType ?? "") || bgEndSignals.contains(screen ?? "") {
            let sidRaw = Self.stringValue(dict["sessionId"])
                ?? Self.stringValue(dict["session_id"])
                ?? Self.stringValue(dict["id"])
                ?? Self.stringValue(userInfo["sessionId"])
                ?? Self.stringValue(userInfo["session_id"])
                ?? ""
            if !sidRaw.isEmpty {
                let uuid = Self.ensureValidUuid(sidRaw)
                releaseCallKitManualAudio()
                let endData = flutter_callkit_incoming.Data(id: uuid, nameCaller: "Call", handle: "FG Tracker", type: 0)
                endData.appName = "FG Tracker"
                SwiftFlutterCallkitIncomingPlugin.sharedInstance?.endCall(endData)
                nativeEndCall(uuidString: uuid)
            }
        }

        var isWalkie = screen == "group_walkie" || screen == "walkie" || type == "WALKIE_INVITE" || type == "WALKIE_ADMIN_ALERT"

        let aps = userInfo["aps"] as? [String: Any]
        if let cat = (dict["category"] as? String) ?? (userInfo["category"] as? String) ?? (aps?["category"] as? String) {
            if cat == "WALKIE_INVITE" || cat == "walkie_invite_category" || cat == "group_walkie" || cat == "walkie" || cat == "walkie_admin_alert" {
                isWalkie = true
            }
        }

        if isWalkie {
            var groupId = (dict["groupId"] as? String) ?? (dict["group_id"] as? String) ?? (userInfo["groupId"] as? String) ?? (userInfo["group_id"] as? String) ?? ""
            var groupName = (dict["groupName"] as? String) ?? (dict["group_name"] as? String) ?? (userInfo["groupName"] as? String) ?? (userInfo["group_name"] as? String) ?? ""
            var speakerName = (dict["speakerName"] as? String) ?? (dict["speaker_name"] as? String) ?? (userInfo["speakerName"] as? String) ?? (userInfo["speaker_name"] as? String) ?? (dict["adminName"] as? String) ?? ""
            let speakerImage = (dict["speakerImage"] as? String) ?? (dict["speaker_image"] as? String) ?? (userInfo["speakerImage"] as? String) ?? (userInfo["speaker_image"] as? String) ?? (dict["adminImage"] as? String) ?? ""
            let countStr = (dict["joinedMemberCount"] as? String) ?? (dict["joinedCount"] as? String) ?? (userInfo["joinedMemberCount"] as? String) ?? (userInfo["joinedCount"] as? String) ?? "0"
            let joinedCount = Int(countStr) ?? 0

            // Fallback from alert title and body if needed
            if let alert = aps?["alert"] as? [String: Any] {
                if groupName.isEmpty {
                    groupName = (alert["title"] as? String) ?? "Field Team"
                }
                if speakerName.isEmpty, let body = alert["body"] as? String {
                    if body.contains(" is speaking") {
                        speakerName = body.components(separatedBy: " is speaking").first ?? "Someone"
                    } else if body.contains(" (Admin)") {
                        speakerName = body.components(separatedBy: " (Admin)").first ?? "Admin"
                    } else {
                        speakerName = (dict["adminName"] as? String) ?? "Admin"
                    }
                }
            }

            if groupName.isEmpty { groupName = "Field Team" }
            if speakerName.isEmpty { speakerName = "Someone" }

            print("[AppDelegate] didReceiveRemoteNotification starting Live Activity for group=\(groupId), name=\(groupName), speaker=\(speakerName)")

            #if canImport(ActivityKit)
            if #available(iOS 16.1, *) {
                WalkieLiveActivityManager.shared.startLiveActivity(
                    groupId: groupId,
                    groupName: groupName,
                    speakerName: speakerName,
                    speakerImage: speakerImage,
                    joinedCount: joinedCount
                )
            }
            #endif
        }

        super.application(application, didReceiveRemoteNotification: userInfo, fetchCompletionHandler: completionHandler)
    }

    private func setupWalkieNotificationCategories() {
        if #available(iOS 10.0, *) {
            let acceptAction = UNNotificationAction(
                identifier: "WALKIE_ACCEPT",
                title: "✓ Accept",
                options: [.foreground]
            )
            let cancelAction = UNNotificationAction(
                identifier: "WALKIE_CANCEL",
                title: "✕ Cancel",
                options: [.destructive]
            )
            let cat1 = UNNotificationCategory(
                identifier: "WALKIE_INVITE",
                actions: [acceptAction, cancelAction],
                intentIdentifiers: [],
                options: [.customDismissAction]
            )
            let cat2 = UNNotificationCategory(
                identifier: "walkie_invite_category",
                actions: [acceptAction, cancelAction],
                intentIdentifiers: [],
                options: [.customDismissAction]
            )
            let cat3 = UNNotificationCategory(
                identifier: "group_walkie",
                actions: [acceptAction, cancelAction],
                intentIdentifiers: [],
                options: [.customDismissAction]
            )
            let cat4 = UNNotificationCategory(
                identifier: "walkie_admin_alert",
                actions: [acceptAction, cancelAction],
                intentIdentifiers: [],
                options: [.customDismissAction]
            )
            let replyAction = UNTextInputNotificationAction(
                identifier: "CHAT_REPLY",
                title: "Reply",
                options: [],
                textInputButtonTitle: "Send",
                textInputPlaceholder: "Type a reply..."
            )
            let markReadAction = UNNotificationAction(
                identifier: "CHAT_MARK_READ",
                title: "Mark as Read",
                options: []
            )
            let chatCat = UNNotificationCategory(
                identifier: "CHAT_MESSAGE",
                actions: [replyAction, markReadAction],
                intentIdentifiers: [],
                options: [.customDismissAction]
            )
            let groupChatCat = UNNotificationCategory(
                identifier: "GROUP_CHAT_MESSAGE",
                actions: [replyAction, markReadAction],
                intentIdentifiers: [],
                options: [.customDismissAction]
            )
            let safeAcceptAction = UNNotificationAction(
                identifier: "SAFE_ACCEPT",
                title: "Accept",
                options: [.foreground]
            )
            let safeRejectAction = UNNotificationAction(
                identifier: "SAFE_REJECT",
                title: "Reject",
                options: [.destructive]
            )
            let safeAssignCat = UNNotificationCategory(
                identifier: "SAFE_ASSIGNMENT",
                actions: [safeAcceptAction, safeRejectAction],
                intentIdentifiers: [],
                options: [.customDismissAction]
            )
            let safeViewMapAction = UNNotificationAction(
                identifier: "SAFE_VIEW_MAP",
                title: "View Live Map",
                options: [.foreground]
            )
            let safeDismissAction = UNNotificationAction(
                identifier: "SAFE_DISMISS",
                title: "Dismiss",
                options: []
            )
            let safeAlertCat = UNNotificationCategory(
                identifier: "SAFE_ALERT",
                actions: [safeViewMapAction, safeDismissAction],
                intentIdentifiers: [],
                options: [.customDismissAction]
            )
            UNUserNotificationCenter.current().getNotificationCategories { existing in
                var updated = existing
                updated.insert(cat1)
                updated.insert(cat2)
                updated.insert(cat3)
                updated.insert(cat4)
                updated.insert(chatCat)
                updated.insert(groupChatCat)
                updated.insert(safeAssignCat)
                updated.insert(safeAlertCat)
                UNUserNotificationCenter.current().setNotificationCategories(updated)
            }
        }
    }

    private func handleNativeChatNotificationAction(
        action: String,
        response: UNNotificationResponse,
        completionHandler: @escaping () -> Void
    ) {
        let userInfo = response.notification.request.content.userInfo
        let dataDict = userInfo["data"] as? [AnyHashable: Any]
        func str(_ key: String) -> String? {
            if let v = userInfo[key] as? String, !v.isEmpty, v != "null" { return v }
            if let v = userInfo[key] as? NSNumber { return v.stringValue }
            if let d = dataDict {
                if let v = d[key] as? String, !v.isEmpty, v != "null" { return v }
                if let v = d[key] as? NSNumber { return v.stringValue }
            }
            return nil
        }

        let threadId = !response.notification.request.content.threadIdentifier.isEmpty
            ? response.notification.request.content.threadIdentifier
            : (str("threadId") ?? str("thread_id") ?? "")
        if !threadId.isEmpty {
            removeDeliveredChatNotifications(threadIds: [threadId])
        }

        guard let token = Self.readAccessToken(), !token.isEmpty else {
            completionHandler()
            return
        }

        let screen = str("screen_name") ?? str("screenName") ?? ""
        let isGroup = screen == "groupChatScreen" || str("chatType") == "group"
        let groupId = str("groupId")
        let chatId = str("chatId") ?? str("conversationId")
        var receiverId = str("senderId")
        if receiverId == nil,
           let rawMember = str("memberData"),
           let rawData = rawMember.data(using: .utf8),
           let member = (try? JSONSerialization.jsonObject(with: rawData)) as? [String: Any] {
            receiverId = (member["userId"] as? NSNumber)?.stringValue
                ?? (member["userId"] as? String)
                ?? (member["id"] as? NSNumber)?.stringValue
                ?? (member["id"] as? String)
        }

        let base = resolveNativeApiBaseUrl()
        var taskId = UIBackgroundTaskIdentifier.invalid
        taskId = UIApplication.shared.beginBackgroundTask(withName: "ChatNotifAction") {
            if taskId != .invalid {
                UIApplication.shared.endBackgroundTask(taskId)
                taskId = .invalid
            }
        }

        func finish() {
            if taskId != .invalid {
                UIApplication.shared.endBackgroundTask(taskId)
                taskId = .invalid
            }
            completionHandler()
        }

        let endpointPath: String
        var payload: [String: Any] = [
            "chatType": isGroup ? "group" : "private"
        ]
        if let gid = groupId, isGroup { payload["groupId"] = gid }
        if let cid = chatId { payload["chatId"] = cid }

        if action == "CHAT_REPLY",
           let textResp = response as? UNTextInputNotificationResponse {
            let replyText = textResp.userText.trimmingCharacters(in: .whitespacesAndNewlines)
            if replyText.isEmpty {
                finish()
                return
            }
            endpointPath = "/quick-reply"
            payload["content"] = replyText
            if !isGroup, let rid = receiverId {
                payload["receiverId"] = rid
            }
        } else {
            endpointPath = "/mark-read"
            if !isGroup, let rid = receiverId {
                payload["otherUserId"] = rid
            }
        }

        guard let url = URL(string: "\(base)\(endpointPath)"),
              let bodyData = try? JSONSerialization.data(withJSONObject: payload, options: []) else {
            finish()
            return
        }

        var req = URLRequest(url: url, timeoutInterval: 12)
        req.httpMethod = "POST"
        req.setValue("application/json", forHTTPHeaderField: "Content-Type")
        req.setValue("application/json", forHTTPHeaderField: "Accept")
        req.setValue("Bearer \(token)", forHTTPHeaderField: "Authorization")
        req.httpBody = bodyData

        URLSession.shared.dataTask(with: req) { data, _, _ in
            if let data = data,
               let json = (try? JSONSerialization.jsonObject(with: data)) as? [String: Any],
               let badge = (json["unreadBadge"] as? NSNumber)?.intValue {
                DispatchQueue.main.async {
                    UIApplication.shared.applicationIconBadgeNumber = max(0, badge)
                }
            }
            finish()
        }.resume()
    }

    func pushRegistry(
        _ registry: PKPushRegistry,
        didUpdate credentials: PKPushCredentials,
        for type: PKPushType
    ) {
        guard type == .voIP else { return }
        let token = credentials.token.map { String(format: "%02x", $0) }.joined()
        print("[AppDelegate] PushKit VoIP token updated (len=\(token.count))")
        SwiftFlutterCallkitIncomingPlugin.sharedInstance?.setDevicePushTokenVoIP(token)
        UserDefaults.standard.set(token, forKey: "voip_token_hex")
        UserDefaults.standard.set(token, forKey: "flutter.voip_token_uploaded_v1")
        uploadVoipTokenViaApi(token: token)
    }

    func pushRegistry(_ registry: PKPushRegistry, didInvalidatePushTokenFor type: PKPushType) {
        guard type == .voIP else { return }
        print("[AppDelegate] PushKit VoIP token invalidated")
        SwiftFlutterCallkitIncomingPlugin.sharedInstance?.setDevicePushTokenVoIP("")
    }

    func pushRegistry(
        _ registry: PKPushRegistry,
        didReceiveIncomingPushWith payload: PKPushPayload,
        for type: PKPushType,
        completion: @escaping () -> Void
    ) {
        guard type == .voIP else {
            print("[AppDelegate][VoIP] push type is NOT voip, ignoring")
            completion()
            return
        }

        let p = payload.dictionaryPayload
        print(
            "[AppDelegate][VoIP] PUSH RECEIVED keys=\(Array(p.keys.map { String(describing: $0) })) "
                + "appState=\(UIApplication.shared.applicationState.rawValue) "
                + "pluginReady=\(SwiftFlutterCallkitIncomingPlugin.sharedInstance != nil)"
        )

        let rawId = Self.stringValue(p["id"])
            ?? Self.stringValue(p["sessionId"])
            ?? Self.stringValue(p["session_id"])
        let id = Self.ensureValidUuid(rawId)

        var signal = Self.stringValue(p["signal_type"])
            ?? Self.stringValue(p["type_signal"])
            ?? Self.stringValue(p["action"])
            ?? "startCall"

        let avatar = Self.stringValue(p["avatar"]) ?? Self.stringValue(p["callerAvatar"]) ?? ""
        let isVideo = Self.parseIsVideo(p)

        var extraDict: [String: Any] = [:]
        if let nestedDict = p["extra"] as? [String: Any] {
            extraDict.merge(nestedDict) { _, new in new }
        } else if let nestedJson = p["extra"] as? String,
                  let jsonData = nestedJson.data(using: .utf8),
                  let parsed = (try? JSONSerialization.jsonObject(with: jsonData)) as? [String: Any] {
            extraDict.merge(parsed) { _, new in new }
        }
        for key in ["callId", "call_id", "caller_id", "groupId", "group_id", "groupName", "group_name", "groupProfile", "callerProfileImage", "screen_name", "screenName", "isEscalated", "callType", "sessionId", "session_id", "callerId", "callerPhone", "caller_phone", "phone", "mobile", "apiBaseUrl", "api_base_url", "callActionToken", "call_action_token", "userId", "user_id"] {
            if extraDict[key] == nil, let topVal = p[key] {
                extraDict[key] = topVal
            }
        }
        if extraDict["sessionId"] == nil {
            extraDict["sessionId"] = id
        }
        extraDict = sanitizedExtra(extraDict)

        let name = resolvedCallerName(payload: p, extra: extraDict, id: id)
        print("[AppDelegate][VoIP] parsed signal=\(signal) id=\(id) name=\(name) video=\(isVideo)")

        // Same names as lib/app/modules/mediaStream/Services/call_events.dart
        // (today's + the ones agreed with the backend: call_cancelled ...).
        let endSignals: Set<String> = [
            "endCall", "callEnded", "call_ended", "cancelCall", "callRejected",
            "missedCall", "missCall",
            "callCancelled", "call_cancelled", "callCanceled", "call_canceled",
            "groupCallEnded", "group_call_ended", "end_group_call", "missedGroupCall",
        ]
        // The backend may send the cancel as `type: "call_cancelled"`.
        // `type` only counts when it is an end signal.
        if !endSignals.contains(signal),
           let t = Self.stringValue(p["type"]), endSignals.contains(t) {
            signal = t
        }
        print("[AppDelegate][VoIP] branch=\(endSignals.contains(signal) ? "END" : "INCOMING")")
        if endSignals.contains(signal) {
            releaseCallKitManualAudio()
            let handleValue = resolvedCallerHandle(
                payload: p,
                extra: extraDict,
                fallbackName: name
            )
            let isPhone = isPurePhoneNumber(handleValue)
            let real = flutter_callkit_incoming.Data(
                id: id,
                nameCaller: name,
                handle: handleValue,
                type: isVideo ? 1 : 0
            )
            real.normalHandle = isPhone ? 1 : 0
            real.appName = "FG Tracker"

            let hasLiveCall = CXCallController().callObserver.calls.contains {
                $0.uuid.uuidString.caseInsensitiveCompare(id) == .orderedSame
            }
            print("[AppDelegate] endCall push received for id=\(id) name=\(name) hasLiveCall=\(hasLiveCall)")
            if hasLiveCall {
                SwiftFlutterCallkitIncomingPlugin.sharedInstance?.endCall(real)
                nativeEndCall(uuidString: id)
                completion()
            } else {
                // iOS 13+ PushKit requirement: every .voIP push wakeup must report a CallKit call
                // before finishing or the OS terminates the app and revokes VoIP pushes.
                let provider = getNativeCallKitProvider(isVideo: isVideo)
                if let uuid = UUID(uuidString: id) {
                    let update = CXCallUpdate()
                    update.remoteHandle = CXHandle(type: isPhone ? .phoneNumber : .generic, value: handleValue)
                    update.localizedCallerName = name
                    update.hasVideo = isVideo
                    provider.reportNewIncomingCall(with: uuid, update: update) { _ in
                        provider.reportCall(with: uuid, endedAt: Date(), reason: .remoteEnded)
                        SwiftFlutterCallkitIncomingPlugin.sharedInstance?.endCall(real)
                        completion()
                    }
                } else {
                    SwiftFlutterCallkitIncomingPlugin.sharedInstance?.endCall(real)
                    completion()
                }
            }
        } else {
            manualAudioRoute = nil
            currentCallIsVideo = isVideo

            var incomingCallId = Self.stringValue(extraDict["callId"])
                ?? Self.stringValue(extraDict["call_id"])
                ?? ""
            if incomingCallId.isEmpty || incomingCallId == "null" {
                incomingCallId = id
            }
            if let pushBase = Self.stringValue(extraDict["apiBaseUrl"]) ?? Self.stringValue(extraDict["api_base_url"]), !pushBase.isEmpty {
                let cleanBase = pushBase.trimmingCharacters(in: CharacterSet(charactersIn: "/ "))
                callApiBaseUrls[incomingCallId] = cleanBase
                callApiBaseUrls[id] = cleanBase
            }
            if let pushActionToken = Self.stringValue(extraDict["callActionToken"]) ?? Self.stringValue(extraDict["call_action_token"]), !pushActionToken.isEmpty {
                callActionTokens[incomingCallId] = pushActionToken
                callActionTokens[id] = pushActionToken
            }
            let callerIdInt = Int(
                Self.stringValue(extraDict["callerId"])
                    ?? Self.stringValue(extraDict["caller_id"])
                    ?? "0"
            ) ?? 0

            updateCallingStatusViaApi(
                callId: incomingCallId,
                remoteUserId: callerIdInt,
                callingStatus: "Ringing"
            )

            rememberCallerName(name, id: id, extra: extraDict)

            let handleValue = resolvedCallerHandle(
                payload: p,
                extra: extraDict,
                fallbackName: name
            )
            let isPhone = isPurePhoneNumber(handleValue)

            let data = flutter_callkit_incoming.Data(
                id: id,
                nameCaller: name,
                handle: handleValue,
                type: isVideo ? 1 : 0
            )
            data.normalHandle = isPhone ? 1 : 0
            data.appName = "FG Tracker"
            data.supportsVideo = isVideo
            data.audioSessionMode = isVideo ? "videoChat" : "voiceChat"
            if !avatar.isEmpty {
                data.avatar = avatar
            }
            data.extra = NSDictionary(dictionary: extraDict)

            // Server ring deadline (expiresAt, UTC). Same rule as Android
            // (call_events.dart remainingRingTime): ring for the time left,
            // 10 s ... 45 s; stale (expired > 60 s ago) = report + end at once,
            // because iOS requires EVERY VoIP push to be reported to CallKit.
            let ring = Self.ringMillis(
                expiresAt: p["expiresAt"] ?? extraDict["expiresAt"]
            )
            let isStaleExpired = (ring == 0)
            // Ring for remaining server deadline, or end immediately if already expired (>60s old).
            data.duration = isStaleExpired ? 1000 : ((ring != nil && ring! > 0) ? ring! : 45000)

            if let plugin = SwiftFlutterCallkitIncomingPlugin.sharedInstance {
                if let native = self.nativeCallKitProvider {
                    native.invalidate()
                    self.nativeCallKitProvider = nil
                }
                self.registerOwnCallUuid(id)
                self.registerOwnCallUuid(data.uuid)
                plugin.showCallkitIncoming(
                    data,
                    fromPushKit: true
                ) { [weak self] in
                    print(
                        "[AppDelegate][VoIP] REPORTED to CallKit via plugin id=\(id) name=\(name) "
                            + "video=\(isVideo) state=\(UIApplication.shared.applicationState.rawValue) ring=\(ring ?? -1)"
                    )
                    if isStaleExpired {
                        plugin.endCall(data)
                        self?.nativeEndCall(uuidString: id, reason: .unanswered)
                    }
                    completion()
                }
            } else {
                print("[AppDelegate][VoIP] plugin instance is nil -> reporting via native CXProvider fallback id=\(id)")
                self.showNativeCallKitIncoming(
                    id: id,
                    callerName: name,
                    handle: handleValue,
                    isVideo: isVideo,
                    extra: extraDict,
                    completion: completion
                )
            }
        }
    }

    func onAccept(_ call: Call, _ action: CXAnswerCallAction) {
        print("[AppDelegate] onAccept")
        registerOwnCallUuid(call.uuid.uuidString)
        registerOwnCallUuid(call.data.uuid)
        var bgTask: UIBackgroundTaskIdentifier = .invalid
        bgTask = UIApplication.shared.beginBackgroundTask(withName: "CallAcceptConnect") {
            if bgTask != .invalid {
                UIApplication.shared.endBackgroundTask(bgTask)
                bgTask = .invalid
            }
        }
        let isVideo = call.data.type == 1
        currentCallIsVideo = isVideo
        configureDefaultWebRTCAudio(isVideo: isVideo)
        audioGeneration += 1
        let expectedGen = audioGeneration
        RTCAudioSession.sharedInstance().useManualAudio = true
        action.fulfill()

        DispatchQueue.main.asyncAfter(deadline: .now() + 25.0) {
            if bgTask != .invalid {
                UIApplication.shared.endBackgroundTask(bgTask)
                bgTask = .invalid
            }
        }

        DispatchQueue.main.asyncAfter(deadline: .now() + 0.75) { [weak self] in
            guard let self = self, self.audioGeneration == expectedGen else { return }
            let rtcAudio = RTCAudioSession.sharedInstance()
            if !rtcAudio.isAudioEnabled {
                rtcAudio.audioSessionDidActivate(AVAudioSession.sharedInstance())
                rtcAudio.isAudioEnabled = true
            }
            if let manual = self.manualAudioRoute {
                _ = self.applyRequestedAudioRoute(
                    route: manual,
                    isVideo: self.currentCallIsVideo,
                    force: true
                )
            } else {
                self.applyInitialOutputPort(isVideo: isVideo)
            }
        }
    }

    func onDecline(_ call: Call, _ action: CXEndCallAction) {
        registerOwnCallUuid(call.uuid.uuidString)
        registerOwnCallUuid(call.data.uuid)
        let declinedUuid = !call.data.uuid.isEmpty ? call.data.uuid : call.uuid.uuidString
        if !hasOtherActiveCallKitCall(excludingUuid: declinedUuid) {
            audioGeneration += 1
            releaseCallKitManualAudio()
        } else {
            print("[AppDelegate] onDecline: preserving manual audio for remaining active CallKit call")
        }

        let extra = call.data.extra as? [String: Any] ?? [:]
        let cachedExtra = nativePendingIncomingExtras[call.uuid.uuidString.uppercased()]
            ?? nativePendingIncomingExtras[declinedUuid.uppercased()]
            ?? [:]
        var callId = Self.stringValue(extra["callId"])
            ?? Self.stringValue(extra["call_id"])
            ?? Self.stringValue(cachedExtra["callId"])
            ?? Self.stringValue(cachedExtra["call_id"])
            ?? ""
        if callId.isEmpty {
            callId = declinedUuid
        }
        let groupId = Self.stringValue(extra["groupId"])
            ?? Self.stringValue(extra["group_id"])
        let callerId = Self.stringValue(extra["callerId"])
            ?? Self.stringValue(extra["caller_id"])
            ?? Self.stringValue(extra["from"])
        let userId = Self.stringValue(extra["userId"])
            ?? Self.stringValue(extra["user_id"])
            ?? Self.readUserId()

        print("[AppDelegate] onDecline callId=\(callId) callerId=\(callerId ?? "nil") userId=\(userId ?? "nil") groupId=\(groupId ?? "nil")")

        rejectCallViaApi(callId: callId, groupId: groupId, callerId: callerId, userId: userId)
        action.fulfill()
    }

    func onEnd(_ call: Call, _ action: CXEndCallAction) {
        print("[AppDelegate] onEnd")
        registerOwnCallUuid(call.uuid.uuidString)
        let endedUuid = !call.data.uuid.isEmpty ? call.data.uuid : call.uuid.uuidString
        let hasOtherCall = hasOtherActiveCallKitCall(excludingUuid: endedUuid)
        var bgTask: UIBackgroundTaskIdentifier = .invalid
        bgTask = UIApplication.shared.beginBackgroundTask(withName: "CallEndCleanup") {
            if bgTask != .invalid {
                UIApplication.shared.endBackgroundTask(bgTask)
                bgTask = .invalid
            }
        }
        if !hasOtherCall {
            audioGeneration += 1
            releaseCallKitManualAudio()
        } else {
            print("[AppDelegate] onEnd: preserving manual audio for remaining active CallKit call")
        }
        action.fulfill()
        DispatchQueue.main.asyncAfter(deadline: .now() + 5.0) {
            if bgTask != .invalid {
                UIApplication.shared.endBackgroundTask(bgTask)
                bgTask = .invalid
            }
        }
    }

    func onTimeOut(_ call: Call) {
        print("[AppDelegate] onTimeOut")
        registerOwnCallUuid(call.uuid.uuidString)
        let timedOutUuid = !call.data.uuid.isEmpty ? call.data.uuid : call.uuid.uuidString
        if !hasOtherActiveCallKitCall(excludingUuid: timedOutUuid) {
            audioGeneration += 1
            releaseCallKitManualAudio()
        } else {
            print("[AppDelegate] onTimeOut: preserving manual audio for remaining active CallKit call")
        }
    }

    func didActivateAudioSession(_ audioSession: AVAudioSession) {
        startAudioRouteMonitoring()
        configureDefaultWebRTCAudio(isVideo: currentCallIsVideo)
        let rtcAudio = RTCAudioSession.sharedInstance()
        rtcAudio.useManualAudio = true
        if !rtcAudio.isAudioEnabled {
            rtcAudio.audioSessionDidActivate(audioSession)
            rtcAudio.isAudioEnabled = true
        }
        if let manual = manualAudioRoute {
            _ = applyRequestedAudioRoute(
                route: manual,
                isVideo: currentCallIsVideo,
                force: true
            )
        } else {
            applyInitialOutputPort(isVideo: currentCallIsVideo)
        }
    }

    func didDeactivateAudioSession(_ audioSession: AVAudioSession) {
        audioGeneration += 1
        manualAudioRoute = nil
        let rtcAudio = RTCAudioSession.sharedInstance()
        if rtcAudio.isAudioEnabled {
            rtcAudio.audioSessionDidDeactivate(audioSession)
            rtcAudio.isAudioEnabled = false
        }
        rtcAudio.useManualAudio = false
    }

    func providerDidReset() {
        print("[AppDelegate] providerDidReset")
        audioGeneration += 1
        releaseCallKitManualAudio()
        handledDeclineCallIds.removeAll()
        handledRingingCallIds.removeAll()
        callDisplayNames.removeAll()
    }

    func onMute(_ call: Call, _ action: CXSetMutedCallAction) {
        print("[AppDelegate] onMute from flutter_callkit_incoming: isMuted=\(action.isMuted)")
        let isMuted = action.isMuted
        if let vc = window?.rootViewController as? FlutterViewController {
            let channel = FlutterMethodChannel(name: "com.fgtracker.audio_route", binaryMessenger: vc.binaryMessenger)
            channel.invokeMethod("onCallKitMuteChanged", arguments: ["muted": isMuted, "callId": call.uuid.uuidString])
        }
        action.fulfill()
    }

    private func resolvedCallerName(
        payload: [AnyHashable: Any],
        extra: [String: Any],
        id: String
    ) -> String {
        let gid = (Self.stringValue(extra["groupId"]) ?? Self.stringValue(extra["group_id"]) ?? Self.stringValue(payload["groupId"]) ?? Self.stringValue(payload["group_id"]) ?? "").trimmingCharacters(in: .whitespacesAndNewlines)
        var candidates: [String?] = []
        if !gid.isEmpty && gid != "0" && gid.lowercased() != "null" {
            candidates.append(Self.stringValue(payload["groupName"]))
            candidates.append(Self.stringValue(payload["group_name"]))
            candidates.append(Self.stringValue(extra["groupName"]))
            candidates.append(Self.stringValue(extra["group_name"]))
        }
        candidates.append(contentsOf: [
            Self.stringValue(payload["nameCaller"]),
            Self.stringValue(payload["callerName"]),
            Self.stringValue(payload["caller_name"]),
            Self.stringValue(extra["callerName"]),
            Self.stringValue(extra["caller_name"]),
            Self.stringValue(extra["nameCaller"]),
            Self.stringValue(payload["handle"]),
            Self.stringValue(payload["caller"]),
            callDisplayNames[id]
        ])
        for key in ["callId", "call_id", "sessionId", "session_id"] {
            if let value = Self.stringValue(extra[key]) {
                candidates.append(callDisplayNames[value])
            }
        }
        for candidate in candidates {
            if let display = Self.displayableName(candidate) {
                return display
            }
        }
        return "Unknown"
    }

    private func resolvedCallerHandle(
        payload: [AnyHashable: Any],
        extra: [String: Any],
        fallbackName: String
    ) -> String {
        let gid = (Self.stringValue(extra["groupId"]) ?? Self.stringValue(extra["group_id"]) ?? Self.stringValue(payload["groupId"]) ?? Self.stringValue(payload["group_id"]) ?? "").trimmingCharacters(in: .whitespacesAndNewlines)
        if !gid.isEmpty && gid != "0" && gid.lowercased() != "null" {
            return "group:\(gid)"
        }
        let phoneKeys = ["callerPhone", "caller_phone", "phone", "mobile", "callerNumber"]
        for key in phoneKeys {
            if let value = Self.stringValue(extra[key]), !value.isEmpty {
                return value
            }
        }
        for key in phoneKeys {
            if let value = Self.stringValue(payload[key]), !value.isEmpty {
                return value
            }
        }
        if let supplied = Self.stringValue(payload["handle"]),
           !supplied.isEmpty,
           Self.displayableName(supplied) != nil {
            return supplied
        }
        for key in ["callerId", "caller_id"] {
            if let value = Self.stringValue(extra[key]), !value.isEmpty, value != "0" {
                return value
            }
        }
        if let display = Self.displayableName(fallbackName) {
            return display
        }
        return "Unknown"
    }

    private func sanitizedExtra(_ extra: [String: Any]) -> [String: Any] {
        let blocked = ["token", "jwt", "authorization", "bearer", "password", "secret", "cookie", "api_key", "apikey"]
        var clean: [String: Any] = [:]
        for (key, value) in extra {
            let lowered = key.lowercased()
            if lowered == "callactiontoken" || lowered == "call_action_token" {
                clean[key] = value
                continue
            }
            if blocked.contains(where: { lowered.contains($0) }) { continue }
            clean[key] = value
        }
        return clean
    }

    private func hasLiveCall(id: String) -> Bool {
        let observer = CXCallObserver()
        observer.setDelegate(nil, queue: nil)
        return observer.calls.contains {
            $0.uuid.uuidString.caseInsensitiveCompare(id) == .orderedSame
        }
    }

    private static func displayableName(_ raw: String?) -> String? {
        let trimmed = (raw ?? "").trimmingCharacters(in: .whitespacesAndNewlines)
        if trimmed.isEmpty { return nil }
        let rejected: Set<String> = ["someone", "unknown", "null", "nil", "none", "0"]
        if rejected.contains(trimmed.lowercased()) { return nil }
        if looksLikeToken(trimmed) { return nil }
        return trimmed
    }

    private static func looksLikeToken(_ value: String) -> Bool {
        if value.count < 32 { return false }
        if value.contains(" ") { return false }
        let allowed = CharacterSet(
            charactersIn: "ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789-_.=+/"
        )
        return value.unicodeScalars.allSatisfy { allowed.contains($0) }
    }

    private func rememberCallerName(_ name: String, id: String, extra: [String: Any]) {
        guard let trimmed = Self.displayableName(name) else { return }
        if callDisplayNames.count > 60 {
            callDisplayNames.removeAll()
        }
        callDisplayNames[id] = trimmed
        for key in ["callId", "call_id", "sessionId", "session_id"] {
            if let value = Self.stringValue(extra[key]), !value.isEmpty {
                callDisplayNames[value] = trimmed
            }
        }
        print("[AppDelegate] caller name cached id=\(id) name=\(trimmed)")
    }

    private func configureDefaultWebRTCAudio(isVideo: Bool) {
        let config = RTCAudioSessionConfiguration.webRTC()
        config.category = AVAudioSession.Category.playAndRecord.rawValue
        config.mode = isVideo
            ? AVAudioSession.Mode.videoChat.rawValue
            : AVAudioSession.Mode.voiceChat.rawValue
        config.categoryOptions = categoryOptions(
            forRoute: manualAudioRoute,
            isVideo: isVideo
        )
        RTCAudioSessionConfiguration.setWebRTC(config)
    }

    private func categoryOptions(
        forRoute route: String?,
        isVideo: Bool
    ) -> AVAudioSession.CategoryOptions {
        let name = route ?? ""

        if name == "earpiece" || name == "headset" {
            if shouldSuppressBluetooth(forRoute: name) {
                return []
            }
            return [.allowBluetooth, .allowBluetoothA2DP]
        }

        if name == "speaker" {
            return [.allowBluetooth, .allowBluetoothA2DP, .defaultToSpeaker]
        }

        if name == "bluetooth" {
            return [.allowBluetooth, .allowBluetoothA2DP]
        }

        return isVideo
            ? [.allowBluetooth, .allowBluetoothA2DP, .defaultToSpeaker]
            : [.allowBluetooth, .allowBluetoothA2DP]
    }

    private func bluetoothPort(
        in ports: [AVAudioSessionPortDescription]
    ) -> AVAudioSessionPortDescription? {
        return ports.first {
            $0.portType == .bluetoothHFP ||
                $0.portType == .bluetoothLE ||
                $0.portType == .carAudio
        }
    }

    private func currentBluetoothPort() -> AVAudioSessionPortDescription? {
        return bluetoothPort(in: AVAudioSession.sharedInstance().availableInputs ?? [])
    }

    private func isBluetoothSuppressed() -> Bool {
        return manualAudioRoute == "earpiece" || manualAudioRoute == "headset"
    }

    private func shouldSuppressBluetooth(forRoute route: String) -> Bool {
        guard route == "earpiece" || route == "headset" else { return false }
        guard userSelectedRoute else { return false }
        if let port = currentBluetoothPort() {
            rememberBluetoothPort(port)
            return true
        }
        bluetoothSeenInCall = false
        return false
    }

    private func evaluateBluetoothAvailability() {
        let session = AVAudioSession.sharedInstance()
        let inputs = session.availableInputs ?? []
        guard let port = bluetoothPort(in: inputs) else {
            print("[AppDelegate] bluetooth route not exposed yet (category options?)")
            return
        }
        rememberBluetoothPort(port)
        let autoSelect = shouldAutoSelectBluetooth() ||
            (manualAudioRoute == nil && !userSelectedRoute)
        guard autoSelect else {
            print("[AppDelegate] bluetooth available, keeping \(manualAudioRoute ?? "nil")")
            return
        }
        print("[AppDelegate] bluetooth connected -> auto selecting bluetooth")
        manualAudioRoute = "bluetooth"
        _ = applyRequestedAudioRoute(
            route: "bluetooth",
            isVideo: currentCallIsVideo
        )
    }

    private func reassertSpeakerOverrideIfNeeded() {
        guard manualAudioRoute == "speaker", !isApplyingAudioRoute else { return }
        let outputs = AVAudioSession.sharedInstance().currentRoute.outputs.map { $0.portType }
        let onSpeaker = outputs.contains(.builtInSpeaker)
        print("[AppDelegate] route check speaker onSpeaker=\(onSpeaker) outputs=\(outputs.map { $0.rawValue })")
        guard !onSpeaker else { return }
        print("[AppDelegate] speaker override lost, re-applying")
        _ = applyRequestedAudioRoute(
            route: "speaker",
            isVideo: currentCallIsVideo,
            force: true
        )
    }

    private func scheduleDeferredRouteCheck(after delay: TimeInterval) {
        deferredRouteCheck?.cancel()
        let work = DispatchWorkItem { [weak self] in
            guard let self = self,
                  self.routeObserverToken != nil,
                  !self.isApplyingAudioRoute else { return }
            self.evaluateBluetoothAvailability()
            self.reassertSpeakerOverrideIfNeeded()
            self.pushAudioState()
        }
        deferredRouteCheck = work
        DispatchQueue.main.asyncAfter(
            deadline: .now() + max(0.2, delay),
            execute: work
        )
    }

    private func rememberBluetoothPort(_ port: AVAudioSessionPortDescription?) {
        guard let port = port else { return }
        bluetoothSeenInCall = true
        if !port.portName.isEmpty {
            bluetoothKnownName = port.portName
        }
    }

    private func startAudioRouteMonitoring() {
        guard routeObserverToken == nil else { return }

        userSelectedRoute = false
        lastAppliedRoute = nil
        lastAppliedAt = nil

        routeObserverToken = NotificationCenter.default.addObserver(
            forName: AVAudioSession.routeChangeNotification,
            object: nil,
            queue: .main
        ) { [weak self] notification in
            self?.handleAudioRouteChange(notification)
        }
    }

    private func stopAudioRouteMonitoring() {
        if let token = routeObserverToken {
            NotificationCenter.default.removeObserver(token)
            routeObserverToken = nil
        }
        deferredRouteCheck?.cancel()
        deferredRouteCheck = nil
    }

    private func registerOwnCallUuid(_ uuid: String) {
        let normalized = uuid.trimmingCharacters(in: .whitespacesAndNewlines).lowercased()
        guard !normalized.isEmpty else { return }
        ownCallUuids.insert(normalized)
    }

    private func clearOwnCallUuid(_ uuid: String) {
        let normalized = uuid.trimmingCharacters(in: .whitespacesAndNewlines).lowercased()
        guard !normalized.isEmpty else { return }
        ownCallUuids.remove(normalized)
    }

    private func hasActiveExternalSystemCall() -> Bool {
        return systemCallObserver.calls.contains { call in
            !call.hasEnded && !ownCallUuids.contains(call.uuid.uuidString.lowercased())
        }
    }

    private func startCallInterruptionMonitor() {
        isCallInterruptionMonitoring = true
        lastExternalCallHold = false
        audioSessionInterrupted = false
        if let token = interruptionObserverToken {
            NotificationCenter.default.removeObserver(token)
            interruptionObserverToken = nil
        }
        interruptionObserverToken = NotificationCenter.default.addObserver(
            forName: AVAudioSession.interruptionNotification,
            object: nil,
            queue: .main
        ) { [weak self] notification in
            self?.handleAudioSessionInterruption(notification)
        }
        evaluateNativeCallInterruption(source: "ios_monitor_start")
    }

    private func stopCallInterruptionMonitor() {
        isCallInterruptionMonitoring = false
        audioSessionInterrupted = false
        lastExternalCallHold = false
        if let token = interruptionObserverToken {
            NotificationCenter.default.removeObserver(token)
            interruptionObserverToken = nil
        }
    }

    private func handleAudioSessionInterruption(_ notification: Notification) {
        guard isCallInterruptionMonitoring else { return }
        guard let rawType = notification.userInfo?[AVAudioSessionInterruptionTypeKey] as? UInt,
              let type = AVAudioSession.InterruptionType(rawValue: rawType) else {
            return
        }
        switch type {
        case .began:
            let ownActiveCount = systemCallObserver.calls.filter {
                !$0.hasEnded && ownCallUuids.contains($0.uuid.uuidString.lowercased())
            }.count
            if ownActiveCount < 2 || hasActiveExternalSystemCall() {
                audioSessionInterrupted = true
                evaluateNativeCallInterruption(source: "ios_audio_interruption_began")
            }
        case .ended:
            audioSessionInterrupted = false
            evaluateNativeCallInterruption(source: "ios_audio_interruption_ended")
        @unknown default:
            break
        }
    }

    private func evaluateNativeCallInterruption(source: String) {
        guard isCallInterruptionMonitoring else { return }
        let shouldHold = hasActiveExternalSystemCall() || audioSessionInterrupted
        guard shouldHold != lastExternalCallHold else { return }
        lastExternalCallHold = shouldHold
        audioRouteChannel?.invokeMethod(
            "onNativeCallHoldChanged",
            arguments: ["held": shouldHold, "source": source]
        )
    }

    func callObserver(_ callObserver: CXCallObserver, callChanged call: CXCall) {
        let callUuid = call.uuid.uuidString.lowercased()
        let isOwn = ownCallUuids.contains(callUuid)
        print("[AppDelegate] CXCallObserver callChanged uuid=\(callUuid) isOutgoing=\(call.isOutgoing) hasConnected=\(call.hasConnected) hasEnded=\(call.hasEnded) isOnHold=\(call.isOnHold) isOwn=\(isOwn)")
        if call.hasEnded && !isOwn && !hasActiveExternalSystemCall() {
            audioSessionInterrupted = false
        }
        evaluateNativeCallInterruption(source: "ios_cx_call_observer")
        if call.hasEnded {
            ownCallUuids.remove(callUuid)
        }
    }

    private func pushAudioState() {
        guard let channel = audioRouteChannel else { return }
        channel.invokeMethod("onAudioRouteChanged", arguments: readAudioState())
    }

    private func handleAudioRouteChange(_ notification: Notification) {
        guard routeObserverToken != nil else { return }
        guard !isApplyingAudioRoute else {
            scheduleDeferredRouteCheck(after: 0.5)
            return
        }
        if let until = routeChangeQuietUntil, Date() < until {
            scheduleDeferredRouteCheck(after: until.timeIntervalSinceNow + 0.2)
            return
        }

        guard
            let raw = notification.userInfo?[AVAudioSessionRouteChangeReasonKey] as? UInt,
            let reason = AVAudioSession.RouteChangeReason(rawValue: raw)
        else {
            pushAudioState()
            return
        }

        let session = AVAudioSession.sharedInstance()
        let inputs = session.availableInputs ?? []

        switch reason {
        case .newDeviceAvailable, .categoryChange, .routeConfigurationChange:
            evaluateBluetoothAvailability()

        case .oldDeviceUnavailable:
            let stillConnected = bluetoothPort(in: inputs) != nil ||
                bluetoothPort(in: Array(session.currentRoute.outputs)) != nil

            if !stillConnected && !isBluetoothSuppressed() {
                bluetoothSeenInCall = false
                bluetoothKnownName = nil
            }

            if manualAudioRoute == "bluetooth" {
                let fallback = currentCallIsVideo ? "speaker" : "earpiece"
                manualAudioRoute = fallback
                userSelectedRoute = false
                _ = applyRequestedAudioRoute(
                    route: fallback,
                    isVideo: currentCallIsVideo
                )
            }

        default:
            break
        }

        reassertSpeakerOverrideIfNeeded()
        pushAudioState()
    }

    private func shouldAutoSelectBluetooth() -> Bool {
        if userSelectedRoute { return false }
        guard let current = manualAudioRoute else { return false }
        if current == "bluetooth" { return false }
        return current == "earpiece" || current == "speaker"
    }

    private func applyRequestedAudioRoute(
        route: String,
        isVideo: Bool,
        userInitiated: Bool = false,
        force: Bool = false
    ) -> [String: Any] {
        if userInitiated {
            userSelectedRoute = true
        }

        if !force,
           !userInitiated,
           route == lastAppliedRoute,
           let appliedAt = lastAppliedAt,
           Date().timeIntervalSince(appliedAt) < duplicateApplyWindow {
            return readAudioState()
        }

        manualAudioRoute = route
        currentCallIsVideo = isVideo
        lastAppliedRoute = route
        lastAppliedAt = Date()
        isApplyingAudioRoute = true
        routeChangeQuietUntil = Date().addingTimeInterval(routeChangeQuietWindow)
        defer {
            isApplyingAudioRoute = false
        }

        let rtcSession = RTCAudioSession.sharedInstance()
        let session = AVAudioSession.sharedInstance()

        let options = categoryOptions(forRoute: route, isVideo: isVideo)
        let categoryKey = [
            isVideo ? "video" : "voice",
            options.contains(.allowBluetooth) ? "bt" : "nobt",
            options.contains(.defaultToSpeaker) ? "speaker" : "plain"
        ].joined(separator: "-")

        if force || categoryKey != lastCategoryKey {
            let config = RTCAudioSessionConfiguration.webRTC()
            config.category = AVAudioSession.Category.playAndRecord.rawValue
            config.mode = isVideo
                ? AVAudioSession.Mode.videoChat.rawValue
                : AVAudioSession.Mode.voiceChat.rawValue
            config.categoryOptions = options
            RTCAudioSessionConfiguration.setWebRTC(config)

            rtcSession.lockForConfiguration()
            defer { rtcSession.unlockForConfiguration() }

            do {
                try rtcSession.setConfiguration(config)
                lastCategoryKey = categoryKey
            } catch {
                print("[AppDelegate] setConfiguration(\(route)) error: \(error.localizedDescription)")
            }
        }

        let inputs = session.availableInputs ?? []
        let builtInMic = inputs.first { $0.portType == .builtInMic }
        let bluetoothPort = inputs.first {
            $0.portType == .bluetoothHFP ||
                $0.portType == .bluetoothLE ||
                $0.portType == .carAudio
        }
        let wiredPort = inputs.first {
            $0.portType == .headsetMic || $0.portType == .usbAudio
        }

        switch route {
        case "speaker":
            try? rtcSession.overrideOutputAudioPort(.none)
            try? rtcSession.overrideOutputAudioPort(.speaker)
            if let builtInMic {
                try? session.setPreferredInput(builtInMic)
            } else {
                try? session.setPreferredInput(nil)
            }
            let outputs = session.currentRoute.outputs.map { $0.portType.rawValue }
            print("[AppDelegate] speaker route applied outputs=\(outputs)")

        case "bluetooth":
            try? rtcSession.overrideOutputAudioPort(.none)
            if let port = bluetoothPort {
                try? rtcSession.setPreferredInput(port)
                rememberBluetoothPort(port)
            } else {
                bluetoothSeenInCall = false
                bluetoothKnownName = nil
                try? session.setPreferredInput(nil)
            }

        case "headset":
            try? rtcSession.overrideOutputAudioPort(.none)
            if let port = wiredPort {
                try? rtcSession.setPreferredInput(port)
            }

        default:
            try? rtcSession.overrideOutputAudioPort(.none)
            try? session.setPreferredInput(builtInMic)
        }

        return readAudioState()
    }

    private func clearPreferredInputSelection() {
        let rtcSession = RTCAudioSession.sharedInstance()
        rtcSession.lockForConfiguration()
        defer { rtcSession.unlockForConfiguration() }
        try? AVAudioSession.sharedInstance().setPreferredInput(nil)
        try? rtcSession.overrideOutputAudioPort(.none)
    }

    private func readAudioState() -> [String: Any] {
        let session = AVAudioSession.sharedInstance()
        let inputs = session.availableInputs ?? []
        let outputs = session.currentRoute.outputs

        var isBt = false
        var btName = bluetoothKnownName ?? "Bluetooth"
        var isWired = false
        var hsName = "Headset"

        for port in inputs + outputs {
            if port.portType == .bluetoothHFP ||
                   port.portType == .bluetoothLE ||
                   port.portType == .bluetoothA2DP ||
                   port.portType == .carAudio {
                isBt = true
                if !port.portName.isEmpty {
                    btName = port.portName
                    bluetoothKnownName = port.portName
                }
            } else if port.portType == .headsetMic ||
                          port.portType == .headphones ||
                          port.portType == .usbAudio {
                isWired = true
                if !port.portName.isEmpty && hsName == "Headset" {
                    hsName = port.portName
                }
            }
        }

        if isBt {
            bluetoothSeenInCall = true
        } else if bluetoothSeenInCall && isBluetoothSuppressed() {
            isBt = true
            if let known = bluetoothKnownName, !known.isEmpty {
                btName = known
            }
        }

        var activeOutput = "earpiece"
        if let out = outputs.first {
            switch out.portType {
            case .builtInSpeaker:
                activeOutput = "speaker"
            case .bluetoothHFP, .bluetoothA2DP, .bluetoothLE, .carAudio:
                activeOutput = "bluetooth"
            case .headphones, .headsetMic, .usbAudio:
                activeOutput = "headset"
            default:
                activeOutput = "earpiece"
            }
        }

        return [
            "isBluetoothConnected": isBt,
            "bluetoothName": btName,
            "isHeadsetConnected": isWired,
            "headsetName": hsName,
            "activeOutput": activeOutput
        ]
    }

    private func applyInitialOutputPort(isVideo: Bool) {
        let session = AVAudioSession.sharedInstance()
        let inputs = session.availableInputs ?? []

        if let port = bluetoothPort(in: inputs) {
            rememberBluetoothPort(port)
            manualAudioRoute = "bluetooth"
            _ = applyRequestedAudioRoute(
                route: "bluetooth",
                isVideo: isVideo
            )
            return
        }

        let wiredPort = inputs.first {
            $0.portType == .headsetMic || $0.portType == .usbAudio
        }

        if wiredPort != nil {
            manualAudioRoute = "headset"
            _ = applyRequestedAudioRoute(
                route: "headset",
                isVideo: isVideo
            )
            return
        }

        let fallback = isVideo ? "speaker" : "earpiece"
        manualAudioRoute = fallback
        _ = applyRequestedAudioRoute(
            route: fallback,
            isVideo: isVideo
        )
    }

    private func prepareCallKitManualAudio(isVideo: Bool) {
        configureDefaultWebRTCAudio(isVideo: isVideo)
        let rtcAudio = RTCAudioSession.sharedInstance()
        rtcAudio.useManualAudio = true
        rtcAudio.isAudioEnabled = false
    }

    private func hasOtherActiveCallKitCall(excludingUuid: String?) -> Bool {
        let target = (excludingUuid ?? "").trimmingCharacters(in: .whitespacesAndNewlines)
        return CXCallController().callObserver.calls.contains { call in
            if call.hasEnded { return false }
            if !target.isEmpty && call.uuid.uuidString.caseInsensitiveCompare(target) == .orderedSame {
                return false
            }
            return true
        }
    }

    private func releaseCallKitManualAudio() {
        stopAudioRouteMonitoring()
        isApplyingAudioRoute = false
        routeChangeQuietUntil = nil
        userSelectedRoute = false
        lastAppliedRoute = nil
        lastAppliedAt = nil
        lastCategoryKey = nil
        manualAudioRoute = nil
        currentCallIsVideo = false
        bluetoothKnownName = nil
        bluetoothSeenInCall = false
        clearPreferredInputSelection()
        configureDefaultWebRTCAudio(isVideo: false)
        let rtcAudio = RTCAudioSession.sharedInstance()
        if rtcAudio.isAudioEnabled {
            rtcAudio.audioSessionDidDeactivate(AVAudioSession.sharedInstance())
            rtcAudio.isAudioEnabled = false
        }
        rtcAudio.useManualAudio = false
    }

    private func updateCallingStatusViaApi(
        callId: String,
        remoteUserId: Int,
        callingStatus: String,
        endpointIndex: Int = 0
    ) {
        guard !callId.isEmpty, callId != "null" else {
            print("[AppDelegate] updateCallingStatusViaApi ABORTED: callId is empty")
            return
        }

        if endpointIndex == 0 {
            if handledRingingCallIds.contains(callId) {
                return
            }
            handledRingingCallIds.insert(callId)
        }

        guard endpointIndex < callingStatusEndpoints.count else {
            return
        }

        let token = Self.readAccessToken() ?? ""
        let resolvedBase = resolveApiBaseUrl(for: callId)
        let actionToken = resolveCallActionToken(for: callId)

        let path = callingStatusEndpoints[endpointIndex]
        guard let url = URL(string: "\(resolvedBase)\(path)") else {
            return
        }

        var bodyDict: [String: Any] = [
            "callId": callId,
            "remoteUserId": remoteUserId,
            "callerId": remoteUserId,
            "callingStatus": callingStatus
        ]
        if let actionToken = actionToken, !actionToken.isEmpty {
            bodyDict["actionToken"] = actionToken
        }

        guard let bodyData = try? JSONSerialization.data(withJSONObject: bodyDict, options: []) else {
            return
        }

        var req = URLRequest(url: url, timeoutInterval: 10)
        req.httpMethod = "POST"
        req.httpBody = bodyData
        req.setValue("application/json", forHTTPHeaderField: "Content-Type")
        req.setValue("application/json", forHTTPHeaderField: "Accept")
        if !token.isEmpty {
            req.setValue("Bearer \(token)", forHTTPHeaderField: "Authorization")
        }
        if let actionToken = actionToken, !actionToken.isEmpty {
            req.setValue(actionToken, forHTTPHeaderField: "X-Call-Action-Token")
        }

        let taskKey = UUID()
        let bgId = UIApplication.shared.beginBackgroundTask(withName: "callingStatus.\(callId)") { [weak self] in
            self?.finishBackgroundTask(for: taskKey)
        }
        activeBgTasks[taskKey] = bgId

        URLSession.shared.dataTask(with: req) { [weak self] data, response, error in
            if let error = error {
                print("[AppDelegate] updateCallingStatusViaApi error: \(error.localizedDescription)")
                DispatchQueue.main.async {
                    self?.handledRingingCallIds.remove(callId)
                    self?.finishBackgroundTask(for: taskKey)
                }
                return
            }

            if let http = response as? HTTPURLResponse {
                let body = data.flatMap { String(data: $0, encoding: .utf8) } ?? ""
                print("[AppDelegate] updateCallingStatusViaApi \(path) HTTP status=\(http.statusCode) body=\(body)")
                if http.statusCode == 404 && endpointIndex + 1 < callingStatusEndpoints.count {
                    DispatchQueue.main.async {
                        self?.finishBackgroundTask(for: taskKey)
                        self?.updateCallingStatusViaApi(
                            callId: callId,
                            remoteUserId: remoteUserId,
                            callingStatus: callingStatus,
                            endpointIndex: endpointIndex + 1
                        )
                    }
                    return
                }
            }

            DispatchQueue.main.async {
                self?.finishBackgroundTask(for: taskKey)
            }
        }.resume()
    }

    private func rejectCallViaApi(callId: String?, groupId: String?, callerId: String? = nil, userId: String? = nil) {
        let cleanCallId = (callId ?? "").trimmingCharacters(in: .whitespacesAndNewlines)
        let effectiveUserId = userId ?? Self.readUserId()
        let effectiveCallerId = callerId

        if (cleanCallId.isEmpty || cleanCallId == "null") && (effectiveUserId == nil || effectiveUserId!.isEmpty) && (effectiveCallerId == nil || effectiveCallerId!.isEmpty) {
            print("[AppDelegate] rejectCallViaApi ABORTED: no identifiers provided")
            return
        }

        let deDupeKey = (!cleanCallId.isEmpty && cleanCallId != "null") ? cleanCallId : "user_\(effectiveUserId ?? "")_caller_\(effectiveCallerId ?? "")"
        if handledDeclineCallIds.contains(deDupeKey) {
            print("[AppDelegate] rejectCallViaApi skipped duplicate key=\(deDupeKey)")
            return
        }
        handledDeclineCallIds.insert(deDupeKey)

        let token = Self.readAccessToken()
        let resolvedBase = resolveApiBaseUrl(for: cleanCallId)
        let actionToken = resolveCallActionToken(for: cleanCallId)

        var comps = URLComponents(string: "\(resolvedBase)/callRejected")
        var items: [URLQueryItem] = []
        if !cleanCallId.isEmpty && cleanCallId != "null" {
            items.append(URLQueryItem(name: "callId", value: cleanCallId))
        }
        if let g = groupId, !g.isEmpty, g != "null" {
            items.append(URLQueryItem(name: "groupId", value: g))
        } else {
            items.append(URLQueryItem(name: "reason", value: "declined"))
        }
        if let c = effectiveCallerId, !c.isEmpty, c != "null" {
            items.append(URLQueryItem(name: "callerId", value: c))
        }
        if let u = effectiveUserId, !u.isEmpty, u != "null" {
            items.append(URLQueryItem(name: "userId", value: u))
        }
        if let actionToken = actionToken, !actionToken.isEmpty {
            items.append(URLQueryItem(name: "actionToken", value: actionToken))
        }
        comps?.queryItems = items

        guard let url = comps?.url else {
            print("[AppDelegate] rejectCallViaApi ABORTED: malformed URL")
            handledDeclineCallIds.remove(deDupeKey)
            return
        }

        var req = URLRequest(url: url, timeoutInterval: 10)
        req.httpMethod = "GET"
        req.setValue("application/json", forHTTPHeaderField: "Content-Type")
        req.setValue("application/json", forHTTPHeaderField: "Accept")
        if let auth = token, !auth.isEmpty {
            req.setValue("Bearer \(auth)", forHTTPHeaderField: "Authorization")
        }
        if let actionToken = actionToken, !actionToken.isEmpty {
            req.setValue(actionToken, forHTTPHeaderField: "X-Call-Action-Token")
        }

        let taskKey = UUID()
        let bgId = UIApplication.shared.beginBackgroundTask(withName: "rejectCall.\(deDupeKey)") { [weak self] in
            self?.finishBackgroundTask(for: taskKey)
        }
        activeBgTasks[taskKey] = bgId

        URLSession.shared.dataTask(with: req) { [weak self] data, response, error in
            if let error = error {
                print("[AppDelegate] rejectCallViaApi error: \(error.localizedDescription)")
                DispatchQueue.main.async {
                    self?.handledDeclineCallIds.remove(deDupeKey)
                }
            } else if let http = response as? HTTPURLResponse {
                let body = data.flatMap { String(data: $0, encoding: .utf8) } ?? ""
                print("[AppDelegate] rejectCallViaApi HTTP status=\(http.statusCode) body=\(body)")
            }
            DispatchQueue.main.async {
                self?.finishBackgroundTask(for: taskKey)
            }
        }.resume()
    }

    private func finishBackgroundTask(for key: UUID) {
        if let bgId = activeBgTasks.removeValue(forKey: key), bgId != .invalid {
            UIApplication.shared.endBackgroundTask(bgId)
        }
    }

    private func handleRecentsCallback(_ activity: NSUserActivity) -> Bool {
        guard let interaction = activity.interaction else { return false }
        var personHandle: String?
        var isVideo = false
        if let intent = interaction.intent as? INStartVideoCallIntent {
            personHandle = intent.contacts?.first?.personHandle?.value
            isVideo = true
        } else if let intent = interaction.intent as? INStartAudioCallIntent {
            personHandle = intent.contacts?.first?.personHandle?.value
            isVideo = false
        } else if #available(iOS 13.0, *), let intent = interaction.intent as? INStartCallIntent {
            personHandle = intent.contacts?.first?.personHandle?.value
            isVideo = intent.callCapability == .videoCall
        }
        guard let handle = personHandle, !handle.isEmpty else { return false }
        print("[AppDelegate] recents callback handle=\(handle) isVideo=\(isVideo)")
        sendRecentsCallback(handle: handle, isVideo: isVideo)
        return true
    }

    private func sendRecentsCallback(handle: String, isVideo: Bool) {
        pendingRecentsCallback = [
            "handle": handle,
            "isVideo": isVideo,
            "issuedAt": Int(Date().timeIntervalSince1970)
        ]
        flushRecentsCallback()
    }

    private func flushRecentsCallback() {
        guard let payload = pendingRecentsCallback else { return }
        guard let controller = window?.rootViewController as? FlutterViewController else {
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.6) { [weak self] in
                self?.flushRecentsCallback()
            }
            return
        }
        let channel = FlutterMethodChannel(
            name: "com.fgtracker.callkit_events",
            binaryMessenger: controller.binaryMessenger
        )
        channel.invokeMethod("recentsCallback", arguments: payload) { [weak self] result in
            if let delivered = result as? Bool, delivered == true {
                self?.pendingRecentsCallback = nil
                print("[AppDelegate] recents callback delivered to Dart")
                return
            }
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.8) {
                guard let pending = self?.pendingRecentsCallback else { return }
                channel.invokeMethod("recentsCallback", arguments: pending) { secondResult in
                    if let delivered = secondResult as? Bool, delivered == true {
                        self?.pendingRecentsCallback = nil
                        print("[AppDelegate] recents callback delivered to Dart on retry")
                    }
                }
            }
        }
    }

    private static func readAccessToken() -> String? {
        let defaults = UserDefaults.standard
        for key in candidateTokenPrefKeys {
            if let val = defaults.string(forKey: key), !val.isEmpty {
                return val
            }
        }
        return nil
    }

    private static func stringValue(_ raw: Any?) -> String? {
        guard let raw = raw else { return nil }
        let str = "\(raw)".trimmingCharacters(in: .whitespacesAndNewlines)
        return (str.isEmpty || str == "<null>" || str == "null") ? nil : str
    }

    /// Ring time in ms from the server `expiresAt` (ISO-8601 UTC, or epoch
    /// seconds / ms). nil = no usable value (use 45 s); 0 = stale (expired
    /// more than 60 s ago: phone clocks may be off, never drop a real call);
    /// otherwise the time left clamped to 10 s ... 45 s.
    /// Mirrors remainingRingTime in lib/.../Services/call_events.dart.
    static func ringMillis(expiresAt raw: Any?, now: Date = Date()) -> Int? {
        guard let s = stringValue(raw) else { return nil }
        var exp: Date?
        if let n = Double(s), n > 0 {
            exp = Date(timeIntervalSince1970: n < 10_000_000_000 ? n : n / 1000)
        } else {
            let f = ISO8601DateFormatter()
            f.formatOptions = [.withInternetDateTime, .withFractionalSeconds]
            exp = f.date(from: s) ?? ISO8601DateFormatter().date(from: s)
        }
        guard let expiry = exp else { return nil }
        let left = expiry.timeIntervalSince(now)
        if left <= -60 { return 0 }
        return Int(min(max(left, 10), 45) * 1000)
    }

    private static func ensureValidUuid(_ raw: String?) -> String {
        guard let raw = raw, !raw.isEmpty else {
            return UUID().uuidString.lowercased()
        }
        if UUID(uuidString: raw) != nil {
            return raw.lowercased()
        }
        var bytes = Array(SHA256.hash(data: Foundation.Data(raw.utf8)).prefix(16))
        bytes[6] = (bytes[6] & 0x0f) | 0x50
        bytes[8] = (bytes[8] & 0x3f) | 0x80
        let hex = bytes.map { String(format: "%02x", $0) }.joined()
        let p1 = hex.prefix(8)
        let p2 = hex.dropFirst(8).prefix(4)
        let p3 = hex.dropFirst(12).prefix(4)
        let p4 = hex.dropFirst(16).prefix(4)
        let p5 = hex.dropFirst(20).prefix(12)
        return "\(p1)-\(p2)-\(p3)-\(p4)-\(p5)"
    }

    private static func parseIsVideo(_ p: [AnyHashable: Any]) -> Bool {
        if let boolVal = p["isVideo"] as? Bool { return boolVal }
        if let strVideo = stringValue(p["isVideo"])?.lowercased(),
           strVideo == "true" || strVideo == "1" {
            return true
        }
        for key in ["type", "call_type", "callType"] {
            if let num = p[key] as? NSNumber {
                return num.intValue == 1
            }
            if let str = stringValue(p[key])?.lowercased(),
               str == "1" || str == "video" {
                return true
            }
        }
        return false
    }

    private func isPurePhoneNumber(_ s: String) -> Bool {
        let trimmed = s.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else { return false }
        let stripped = trimmed.hasPrefix("+") ? String(trimmed.dropFirst()) : trimmed
        return !stripped.isEmpty && stripped.allSatisfy { $0.isNumber }
    }

    private func getNativeCallKitProvider(isVideo: Bool) -> CXProvider {
        if let provider = self.nativeCallKitProvider {
            return provider
        }
        let config = CXProviderConfiguration(localizedName: "FG Tracker")
        config.supportsVideo = isVideo
        config.maximumCallGroups = 2
        config.maximumCallsPerCallGroup = 1
        config.supportedHandleTypes = [.phoneNumber, .generic]
        if #available(iOS 11.0, *) {
            config.includesCallsInRecents = true
        }
        let provider = CXProvider(configuration: config)
        provider.setDelegate(self, queue: nil)
        self.nativeCallKitProvider = provider
        return provider
    }

    private func saveNativeIncomingExtra(id: String, callerName: String, isVideo: Bool, extra: [String: Any]) {
        var stored = extra
        stored["uuid"] = id
        stored["sessionId"] = Self.stringValue(extra["sessionId"]) ?? Self.stringValue(extra["session_id"]) ?? id
        stored["callId"] = Self.stringValue(extra["callId"]) ?? Self.stringValue(extra["call_id"]) ?? id
        stored["callerName"] = callerName
        stored["isVideo"] = isVideo
        nativePendingIncomingExtras[id.uppercased()] = stored
    }

    private func consumePendingNativeAccept() -> [String: Any]? {
        var payload = nativeAcceptedPendingCall
        nativeAcceptedPendingCall = nil
        if let raw = UserDefaults.standard.string(forKey: nativePendingAcceptDefaultsKey),
           !raw.isEmpty {
            UserDefaults.standard.removeObject(forKey: nativePendingAcceptDefaultsKey)
            UserDefaults.standard.synchronize()
            if payload == nil,
               let data = raw.data(using: .utf8),
               let dict = try? JSONSerialization.jsonObject(with: data) as? [String: Any] {
                payload = dict
            }
        }
        guard let resultPayload = payload else { return nil }
        if let acceptedAt = resultPayload["acceptedAtMs"] as? Double {
            let nowMs = Date().timeIntervalSince1970 * 1000.0
            if (nowMs - acceptedAt) > 45_000 {
                return nil
            }
        }
        return resultPayload
    }

    private func showNativeCallKitIncoming(
        id: String,
        callerName: String,
        handle: String,
        isVideo: Bool,
        extra: [String: Any],
        completion: @escaping () -> Void
    ) {
        saveNativeIncomingExtra(id: id, callerName: callerName, isVideo: isVideo, extra: extra)
        let provider = getNativeCallKitProvider(isVideo: isVideo)
        registerOwnCallUuid(id)
        guard let uuid = UUID(uuidString: id) else {
            print("[AppDelegate][VoIP] Invalid UUID for native CallKit: \(id)")
            completion()
            return
        }

        let isPhone = isPurePhoneNumber(handle)
        let cxHandle = CXHandle(type: isPhone ? .phoneNumber : .generic, value: handle)
        let update = CXCallUpdate()
        update.remoteHandle = cxHandle
        update.localizedCallerName = callerName
        update.hasVideo = isVideo
        update.supportsDTMF = false
        update.supportsHolding = true
        update.supportsGrouping = false
        update.supportsUngrouping = false

        provider.reportNewIncomingCall(with: uuid, update: update) { [weak self] error in
            if let error = error {
                print("[AppDelegate][VoIP] native CallKit reportNewIncomingCall FAILED: \(error.localizedDescription)")
            } else {
                print("[AppDelegate][VoIP] native CallKit reportNewIncomingCall SUCCEEDED id=\(id) name=\(callerName)")
            }
            completion()
        }
    }

    private func nativeEndCall(uuidString: String, reason: CXCallEndedReason = .remoteEnded) {
        guard let uuid = UUID(uuidString: uuidString) else { return }
        nativeCallKitProvider?.reportCall(with: uuid, endedAt: Date(), reason: reason)
    }

    private func setMicrophoneMuteOnCallKit(muted: Bool, callId: String) {
        guard let uuid = UUID(uuidString: callId) else {
            print("[AppDelegate] setMicrophoneMuteOnCallKit: invalid UUID '\(callId)'")
            return
        }
        let controller = CXCallController()
        let action = CXSetMutedCallAction(call: uuid, muted: muted)
        let transaction = CXTransaction(action: action)
        controller.request(transaction) { error in
            if let error = error {
                print("[AppDelegate] CXSetMutedCallAction request error: \(error.localizedDescription)")
            } else {
                print("[AppDelegate] CXSetMutedCallAction request succeeded: muted=\(muted) uuid=\(uuid.uuidString)")
            }
        }
    }

    private func resolveApiBaseUrl(for callId: String? = nil) -> String {
        if let cid = callId?.trimmingCharacters(in: .whitespacesAndNewlines),
           !cid.isEmpty,
           let mapped = callApiBaseUrls[cid],
           !mapped.isEmpty {
            return mapped.hasSuffix("/api") ? mapped : "\(mapped)/api"
        }
        let defaults = UserDefaults.standard
        for key in ["flutter.native_api_base_url", "native_api_base_url"] {
            if let saved = defaults.string(forKey: key)?
                .trimmingCharacters(in: CharacterSet(charactersIn: "/ ")),
               !saved.isEmpty {
                return saved.hasSuffix("/api") ? saved : "\(saved)/api"
            }
        }
        return apiBaseUrl
    }

    private func resolveCallActionToken(for callId: String? = nil) -> String? {
        guard let cid = callId?.trimmingCharacters(in: .whitespacesAndNewlines),
              !cid.isEmpty else {
            return nil
        }
        return callActionTokens[cid]
    }

    private func uploadVoipTokenViaApi(token: String) {
        guard !token.isEmpty else { return }
        let resolvedBase = resolveApiBaseUrl(for: nil)
        guard let url = URL(string: "\(resolvedBase)/update-voip-token") else { return }

        var req = URLRequest(url: url, timeoutInterval: 10)
        req.httpMethod = "POST"
        req.setValue("application/json", forHTTPHeaderField: "Content-Type")
        req.setValue("application/json", forHTTPHeaderField: "Accept")

        if let auth = Self.readAccessToken(), !auth.isEmpty {
            req.setValue("Bearer \(auth)", forHTTPHeaderField: "Authorization")
        }

        var body: [String: Any] = [
            "voipToken": token,
            "platform": "ios"
        ]
        if let uid = Self.readUserId(), !uid.isEmpty {
            body["userId"] = uid
        }

        guard let httpBody = try? JSONSerialization.data(withJSONObject: body) else { return }
        req.httpBody = httpBody

        let taskKey = UUID()
        let bgId = UIApplication.shared.beginBackgroundTask(withName: "uploadVoipToken") { [weak self] in
            self?.finishBackgroundTask(for: taskKey)
        }
        activeBgTasks[taskKey] = bgId

        URLSession.shared.dataTask(with: req) { [weak self] data, response, error in
            if let error = error {
                print("[AppDelegate] uploadVoipToken error: \(error.localizedDescription)")
            } else if let http = response as? HTTPURLResponse {
                print("[AppDelegate] uploadVoipToken HTTP status=\(http.statusCode)")
            }
            DispatchQueue.main.async {
                self?.finishBackgroundTask(for: taskKey)
            }
        }.resume()
    }

    private static func readUserId() -> String? {
        let defaults = UserDefaults.standard
        let candidateKeys = [
            "flutter.userId",
            "userId",
            "flutter.user_id",
            "user_id",
            "flutter.profile_id",
            "profile_id"
        ]
        for key in candidateKeys {
            if let val = defaults.string(forKey: key), !val.isEmpty {
                return val
            }
            if let intVal = defaults.object(forKey: key) as? Int, intVal > 0 {
                return String(intVal)
            }
        }
        return nil
    }

    private func setupShareIntakeChannelsIfNeeded() {
        guard shareIntakeChannel == nil,
              let vc = window?.rootViewController as? FlutterViewController else {
            return
        }

        let methodChannel = FlutterMethodChannel(
            name: "com.fgtracker/share_intake",
            binaryMessenger: vc.binaryMessenger
        )
        methodChannel.setMethodCallHandler { [weak self] call, result in
            guard let self = self else {
                result(nil)
                return
            }
            if call.method == "getInitialSharedPayload" {
                if let pending = self.pendingSharePayload {
                    self.pendingSharePayload = nil
                    result(pending)
                } else {
                    result(self.popAppGroupSharePayload(ignoreAge: self.pendingShareFromLaunchUrl))
                }
            } else {
                result(FlutterMethodNotImplemented)
            }
        }
        shareIntakeChannel = methodChannel

        let eventChannel = FlutterEventChannel(
            name: "com.fgtracker/share_intake_events",
            binaryMessenger: vc.binaryMessenger
        )
        eventChannel.setStreamHandler(ShareIntakeStreamHandler(delegate: self))
    }

    fileprivate func setShareEventSink(_ sink: FlutterEventSink?) {
        shareIntakeEventSink = sink
        if let sink = sink {
            if let pending = pendingSharePayload {
                pendingSharePayload = nil
                sink(pending)
            } else if let payload = popAppGroupSharePayload(ignoreAge: pendingShareFromLaunchUrl) {
                sink(payload)
            }
        }
    }

    private func deliverAppGroupShareIfPresent(ignoreAge: Bool = false) {
        guard let payload = popAppGroupSharePayload(ignoreAge: ignoreAge) else { return }
        if let sink = shareIntakeEventSink {
            sink(payload)
        } else {
            pendingSharePayload = payload
        }
    }

    private func popAppGroupSharePayload(ignoreAge: Bool = false) -> [String: Any]? {
        var rawData: Foundation.Data?

        if let containerUrl = FileManager.default.containerURL(forSecurityApplicationGroupIdentifier: shareAppGroupId) {
            let fileUrl = containerUrl
                .appendingPathComponent("share_intake", isDirectory: true)
                .appendingPathComponent(sharePendingFileName)
            if FileManager.default.fileExists(atPath: fileUrl.path) {
                rawData = try? Foundation.Data(contentsOf: fileUrl)
                try? FileManager.default.removeItem(at: fileUrl)
            }
        }

        if let defaults = UserDefaults(suiteName: shareAppGroupId) {
            if rawData == nil,
               let raw = defaults.string(forKey: shareDefaultsKey),
               !raw.isEmpty {
                rawData = raw.data(using: .utf8)
            }
            if defaults.object(forKey: shareDefaultsKey) != nil {
                defaults.removeObject(forKey: shareDefaultsKey)
                defaults.synchronize()
            }
        }

        guard let data = rawData,
              let dict = try? JSONSerialization.jsonObject(with: data) as? [String: Any] else {
            return nil
        }

        if !ignoreAge, let createdAt = dict["createdAtMs"] as? NSNumber {
            let nowMs = Date().timeIntervalSince1970 * 1000.0
            if (nowMs - createdAt.doubleValue) > staleAppGroupShareMaxAgeMs {
                return nil
            }
        }
        return dict
    }
}

private class ShareIntakeStreamHandler: NSObject, FlutterStreamHandler {
    weak var delegate: AppDelegate?

    init(delegate: AppDelegate) {
        self.delegate = delegate
    }

    func onListen(withArguments arguments: Any?, eventSink events: @escaping FlutterEventSink) -> FlutterError? {
        delegate?.setShareEventSink(events)
        return nil
    }

    func onCancel(withArguments arguments: Any?) -> FlutterError? {
        delegate?.setShareEventSink(nil)
        return nil
    }
}

extension AppDelegate: CXProviderDelegate {
    func providerDidReset(_ provider: CXProvider) {
        print("[AppDelegate] native CXProvider didReset")
        audioGeneration += 1
        releaseCallKitManualAudio()
        handledDeclineCallIds.removeAll()
        handledRingingCallIds.removeAll()
        callDisplayNames.removeAll()
    }

    func provider(_ provider: CXProvider, perform action: CXStartCallAction) {
        registerOwnCallUuid(action.callUUID.uuidString)
        let handle = action.handle.value
        let isVideo = action.isVideo
        print("[AppDelegate] native CXProvider perform CXStartCallAction uuid=\(action.callUUID.uuidString) handle=\(handle) isVideo=\(isVideo)")
        configureDefaultWebRTCAudio(isVideo: isVideo)
        audioGeneration += 1
        RTCAudioSession.sharedInstance().useManualAudio = true
        action.fulfill()
        sendRecentsCallback(handle: handle, isVideo: isVideo)
    }

    func provider(_ provider: CXProvider, perform action: CXAnswerCallAction) {
        let uuidStr = action.callUUID.uuidString
        registerOwnCallUuid(uuidStr)
        print("[AppDelegate] native CXProvider perform CXAnswerCallAction uuid=\(uuidStr)")
        var acceptPayload = nativePendingIncomingExtras.removeValue(forKey: uuidStr.uppercased()) ?? [:]
        if acceptPayload.isEmpty {
            acceptPayload = [
                "uuid": uuidStr,
                "sessionId": uuidStr,
                "callId": uuidStr,
                "isVideo": currentCallIsVideo
            ]
        }
        acceptPayload["acceptedAtMs"] = Date().timeIntervalSince1970 * 1000.0
        nativeAcceptedPendingCall = acceptPayload
        if let jsonData = try? JSONSerialization.data(withJSONObject: sanitizedExtra(acceptPayload)),
           let jsonStr = String(data: jsonData, encoding: .utf8) {
            UserDefaults.standard.set(jsonStr, forKey: nativePendingAcceptDefaultsKey)
            UserDefaults.standard.synchronize()
        }
        configureDefaultWebRTCAudio(isVideo: currentCallIsVideo)
        audioGeneration += 1
        RTCAudioSession.sharedInstance().useManualAudio = true
        action.fulfill()
    }

    func provider(_ provider: CXProvider, perform action: CXEndCallAction) {
        let uuidStr = action.callUUID.uuidString
        print("[AppDelegate] native CXProvider perform CXEndCallAction uuid=\(uuidStr)")
        if !hasOtherActiveCallKitCall(excludingUuid: uuidStr) {
            audioGeneration += 1
            releaseCallKitManualAudio()
        } else {
            print("[AppDelegate] native CXEndCallAction: preserving manual audio for remaining active CallKit call")
        }
        let extra = nativePendingIncomingExtras.removeValue(forKey: uuidStr.uppercased()) ?? [:]
        if let pending = nativeAcceptedPendingCall,
           Self.stringValue(pending["uuid"])?.caseInsensitiveCompare(uuidStr) == .orderedSame {
            nativeAcceptedPendingCall = nil
            UserDefaults.standard.removeObject(forKey: nativePendingAcceptDefaultsKey)
            UserDefaults.standard.synchronize()
        }
        let callId = Self.stringValue(extra["callId"]) ?? Self.stringValue(extra["call_id"]) ?? uuidStr
        let groupId = Self.stringValue(extra["groupId"]) ?? Self.stringValue(extra["group_id"])
        let callerId = Self.stringValue(extra["callerId"]) ?? Self.stringValue(extra["caller_id"])
        let userId = Self.stringValue(extra["userId"]) ?? Self.readUserId()
        rejectCallViaApi(callId: callId, groupId: groupId, callerId: callerId, userId: userId)
        action.fulfill()
    }

    func provider(_ provider: CXProvider, perform action: CXSetMutedCallAction) {
        print("[AppDelegate] native CXProvider perform CXSetMutedCallAction: isMuted=\(action.isMuted)")
        let isMuted = action.isMuted
        if let vc = window?.rootViewController as? FlutterViewController {
            let channel = FlutterMethodChannel(name: "com.fgtracker.audio_route", binaryMessenger: vc.binaryMessenger)
            channel.invokeMethod("onCallKitMuteChanged", arguments: ["muted": isMuted, "callId": action.callUUID.uuidString])
        }
        action.fulfill()
    }

    func provider(_ provider: CXProvider, perform action: CXSetHeldCallAction) {
        print("[AppDelegate] native CXProvider perform CXSetHeldCallAction: onHold=\(action.isOnHold)")
        let isOnHold = action.isOnHold
        if let vc = window?.rootViewController as? FlutterViewController {
            let channel = FlutterMethodChannel(name: "com.fgtracker.audio_route", binaryMessenger: vc.binaryMessenger)
            channel.invokeMethod("onCallKitHoldChanged", arguments: ["held": isOnHold, "callId": action.callUUID.uuidString])
        }
        action.fulfill()
    }

    func provider(_ provider: CXProvider, didActivate audioSession: AVAudioSession) {
        print("[AppDelegate] native CXProvider didActivate audioSession")
        didActivateAudioSession(audioSession)
    }

    func provider(_ provider: CXProvider, didDeactivate audioSession: AVAudioSession) {
        print("[AppDelegate] native CXProvider didDeactivate audioSession")
        didDeactivateAudioSession(audioSession)
    }
}

@available(iOS 15.0, *)
extension AppDelegate: AVPictureInPictureControllerDelegate {
    func pictureInPictureControllerDidStartPictureInPicture(_ pictureInPictureController: AVPictureInPictureController) {
        pipChannel?.invokeMethod("onPipChanged", arguments: true)
    }

    func pictureInPictureControllerDidStopPictureInPicture(_ pictureInPictureController: AVPictureInPictureController) {
        pipChannel?.invokeMethod("onPipChanged", arguments: false)
    }
}
