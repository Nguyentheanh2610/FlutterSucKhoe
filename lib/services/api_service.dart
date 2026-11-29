import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';

class ApiService {
  // Flutter web uses the computer hosting the browser. Android emulators
  // reach that same computer through 10.0.2.2.
  static String get baseUrl {
    if (kIsWeb) return 'http://127.0.0.1:8000/api';
    switch (defaultTargetPlatform) {
      case TargetPlatform.android:
        return 'http://10.0.2.2:8000/api';
      case TargetPlatform.iOS:
      case TargetPlatform.macOS:
      case TargetPlatform.windows:
      case TargetPlatform.linux:
        return 'http://127.0.0.1:8000/api';
      case TargetPlatform.fuchsia:
        return 'http://10.0.2.2:8000/api';
    }
  }

  final Dio _dio = Dio(BaseOptions(
    baseUrl: baseUrl,
    connectTimeout: const Duration(seconds: 12),
    receiveTimeout: const Duration(seconds: 12),
    headers: {'Accept': 'application/json', 'Content-Type': 'application/json'},
  ));

  void setToken(String? token) {
    if (token == null || token.isEmpty) {
      _dio.options.headers.remove('Authorization');
    } else {
      _dio.options.headers['Authorization'] = 'Bearer $token';
    }
  }

  Future<Map<String, dynamic>> register(
      String name, String email, String password, String confirm) async {
    final r = await _dio.post('/register', data: {
      'name': name,
      'email': email,
      'password': password,
      'password_confirmation': confirm
    });
    return Map<String, dynamic>.from(r.data);
  }

  Future<Map<String, dynamic>> login(String email, String password) async {
    final r =
        await _dio.post('/login', data: {'email': email, 'password': password});
    return Map<String, dynamic>.from(r.data);
  }

  Future<void> logout() async {
    await _dio.post('/logout');
  }

  Future<Map<String, dynamic>> sync(Map<String, dynamic> payload) async {
    final r = await _dio.post('/sync', data: payload);
    return Map<String, dynamic>.from(r.data);
  }

  Future<List<Map<String, dynamic>>> fetchWorkouts() async {
    return _fetchAllPages('/workouts');
  }

  Future<List<Map<String, dynamic>>> fetchMetrics() async {
    return _fetchAllPages('/metrics');
  }

  Future<List<Map<String, dynamic>>> _fetchAllPages(String path) async {
    final rows = <Map<String, dynamic>>[];
    var page = 1;
    var lastPage = 1;

    do {
      final response = await _dio.get(path, queryParameters: {
        'per_page': 100,
        'page': page,
      });
      final body = Map<String, dynamic>.from(response.data);
      final pageRows = body['data'] as List? ?? const [];
      rows.addAll(pageRows.map((row) => Map<String, dynamic>.from(row)));
      lastPage = (body['last_page'] as num?)?.toInt() ?? page;
      page++;
    } while (page <= lastPage);

    return rows;
  }

  Future<Map<String, dynamic>> me() async {
    final r = await _dio.get('/me');
    return Map<String, dynamic>.from(r.data['data']);
  }
}
