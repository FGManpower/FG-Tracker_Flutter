
import 'package:flutter/services.dart';

class ScreenTimeService {
  static const _channel = MethodChannel('fgtracker/screen_time');

  static Future<String?> status() => _channel.invokeMethod<String>('status');
  static Future<String?> request() => _channel.invokeMethod<String>('request');


}