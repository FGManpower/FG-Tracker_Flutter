import 'dart:js_interop';
import 'dart:js_interop_unsafe';

String getBrowserNotificationPermissionImpl() {
  final notif = globalContext['Notification'];
  if (notif == null || notif.isUndefinedOrNull) return 'unsupported';
  final perm = (notif as JSObject)['permission'];
  return (perm as JSString?)?.toDart ?? 'default';
}

Future<String> requestBrowserNotificationPermissionImpl() async {
  final notif = globalContext['Notification'];
  if (notif == null || notif.isUndefinedOrNull) return 'unsupported';
  final promise = (notif as JSObject).callMethod<JSPromise<JSString>>(
    'requestPermission'.toJS,
  );
  final result = await promise.toDart;
  return result.toDart;
}
