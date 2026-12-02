import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';

class ApiService {
  static const String _envBaseUrl =
      String.fromEnvironment('API_BASE_URL');
  static const String _lanBaseUrl = 'http://192.168.1.11:8000/api';

  // Flutter web/desktop use the local host; mobile devices connect over LAN.
  static String get baseUrl {
    if (_envBaseUrl.isNotEmpty) return _envBaseUrl;
    if (kIsWeb) return 'http://127.0.0.1:8000/api';
    switch (defaultTargetPlatform) {
      case TargetPlatform.android:
      case TargetPlatform.iOS:
      case TargetPlatform.fuchsia:
        return _lanBaseUrl;
      case TargetPlatform.macOS:
      case TargetPlatform.windows:
      case TargetPlatform.linux:
        return 'http://127.0.0.1:8000/api';
    }
  }

  final Dio _dio;

  ApiService({Dio? dio})
      : _dio = dio ??
            Dio(BaseOptions(
              baseUrl: baseUrl,
              connectTimeout: const Duration(seconds: 12),
              receiveTimeout: const Duration(seconds: 12),
              headers: {
                'Accept': 'application/json',
                'Content-Type': 'application/json',
              },
            ));

  String? get currentToken {
    final auth = _dio.options.headers['Authorization'];
    if (auth is String && auth.startsWith('Bearer ')) {
      return auth.substring(7);
    }
    return null;
  }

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
      'password_confirmation': confirm,
    });
    return Map<String, dynamic>.from(r.data as Map);
  }

  Future<Map<String, dynamic>> login(String email, String password) async {
    final r =
        await _dio.post('/login', data: {'email': email, 'password': password});
    return Map<String, dynamic>.from(r.data as Map);
  }

  Future<void> logout() async {
    await _dio.post('/logout');
  }

  Future<Map<String, dynamic>> sync(Map<String, dynamic> payload) async {
    final r = await _dio.post('/sync', data: payload);
    return Map<String, dynamic>.from(r.data as Map);
  }

  Future<List<Map<String, dynamic>>> fetchWorkouts({
    bool includeDeleted = true,
  }) async {
    return _fetchAllPages(
      '/workouts',
      extraQuery: includeDeleted ? {'include_deleted': 1} : const {},
    );
  }

  Future<List<Map<String, dynamic>>> fetchMetrics({
    bool includeDeleted = true,
  }) async {
    return _fetchAllPages(
      '/metrics',
      extraQuery: includeDeleted ? {'include_deleted': 1} : const {},
    );
  }

  Future<Map<String, dynamic>?> fetchTrainingProfile() async {
    final r = await _dio.get('/training-profile');
    final data = r.data is Map ? r.data['data'] : null;
    if (data is Map) return Map<String, dynamic>.from(data);
    return null;
  }

  Future<List<Map<String, dynamic>>> fetchTrainingPlans({
    bool includeDeleted = true,
  }) async {
    return _fetchAllPages(
      '/training-plans',
      extraQuery: includeDeleted ? {'include_deleted': 1} : const {},
    );
  }

  Future<List<Map<String, dynamic>>> fetchSleepRecords({
    bool includeDeleted = true,
  }) async {
    return _fetchAllPages(
      '/sleep-records',
      extraQuery: includeDeleted ? {'include_deleted': 1} : const {},
    );
  }

  Future<List<Map<String, dynamic>>> fetchWellnessCheckIns({
    bool includeDeleted = true,
  }) async {
    return _fetchAllPages(
      '/wellness-checkins',
      extraQuery: includeDeleted ? {'include_deleted': 1} : const {},
    );
  }

  Future<List<Map<String, dynamic>>> _fetchAllPages(
    String path, {
    Map<String, dynamic> extraQuery = const {},
  }) async {
    final rows = <Map<String, dynamic>>[];
    var page = 1;
    var lastPage = 1;
    const maxPagesGuard = 1000;

    do {
      final response = await _dio.get(path, queryParameters: {
        'per_page': 100,
        'page': page,
        ...extraQuery,
      });
      final body = Map<String, dynamic>.from(response.data as Map);
      final pageRows = body['data'] as List? ?? const [];
      if (pageRows.isEmpty) break;
      rows.addAll(
        pageRows.whereType<Map>().map((row) => Map<String, dynamic>.from(row)),
      );
      final parsedLastPage = (body['last_page'] as num?)?.toInt() ?? page;
      lastPage = parsedLastPage < page ? page : parsedLastPage;
      page++;
    } while (page <= lastPage && page <= maxPagesGuard);

    return rows;
  }

  Future<Map<String, dynamic>> me() async {
    final r = await _dio.get('/me');
    return Map<String, dynamic>.from(r.data['data'] as Map);
  }
}
