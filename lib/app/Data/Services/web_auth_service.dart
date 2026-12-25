import 'package:dio/dio.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:fgtracker/app/Core/constant/const_res.dart';
import 'package:fgtracker/app/Core/constant/pref_res.dart';

class WebAuthService {
  WebAuthService._();
  static final WebAuthService instance = WebAuthService._();

  Future<Dio> _authedDio() async {
    final prefs = await SharedPreferences.getInstance();
    final token = prefs.getString(PrefConst.STORAGE_USER_TOKEN_KEY) ?? '';
    final dio = ConstRes().sendRequest;
    if (token.isNotEmpty) {
      dio.options.headers['Authorization'] = 'Bearer $token';
    }
    return dio;
  }

  Future<List<Map<String, dynamic>>> fetchLinkedSessions() async {
    final dio = await _authedDio();
    final res = await dio.get('web-auth/sessions');
    final data = res.data;
    if (data is Map && data['data'] is List) {
      return List<Map<String, dynamic>>.from(
        (data['data'] as List).map((e) => Map<String, dynamic>.from(e as Map)),
      );
    }
    return [];
  }

  Future<Map<String, dynamic>> pairWebDevice({
    required String qrToken,
    Map<String, dynamic>? deviceMeta,
  }) async {
    final dio = await _authedDio();
    final res = await dio.post(
      'web-auth/pair',
      data: {
        'qrToken': qrToken,
        if (deviceMeta != null) 'deviceMeta': deviceMeta,
      },
    );
    return Map<String, dynamic>.from(res.data as Map);
  }

  Future<void> revokeWebSession(String sessionId) async {
    final dio = await _authedDio();
    await dio.delete('web-auth/sessions/$sessionId');
  }

  Future<void> logoutWebSession() async {
    final dio = await _authedDio();
    await dio.post('web-auth/logout');
  }
}
