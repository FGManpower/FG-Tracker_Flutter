import Flutter
import FamilyControls

enum ScreenTimeChannel {
    static func register(messenger: FlutterBinaryMessenger) {
        let channel = FlutterMethodChannel(name: "fgtracker/screen_time",
                                           binaryMessenger: messenger)
        channel.setMethodCallHandler { call, result in
            guard #available(iOS 16.0, *) else { result("unsupported"); return }

            switch call.method {
            case "status":
                result(statusName())
            case "request":
                Task { @MainActor in
                    do {
                        try await AuthorizationCenter.shared.requestAuthorization(for: .child)
                        result(statusName())
                    } catch {
                        result(FlutterError(code: "AUTH_FAILED",
                                            message: error.localizedDescription,
                                            details: nil))
                    }
                }
            default:
                result(FlutterMethodNotImplemented)
            }
        }
    }

    @available(iOS 16.0, *)
    private static func statusName() -> String {
        switch AuthorizationCenter.shared.authorizationStatus {
        case .approved: return "approved"
        case .denied: return "denied"
        case .notDetermined: return "notDetermined"
        default: return "unknown"
        }
    }
}
