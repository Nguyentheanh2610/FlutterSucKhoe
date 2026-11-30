import 'package:dio/dio.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'api_service.dart';

class AuthService {
  static const _tokenKey = 'fittrack_token';
  static const _userIdKey = 'fittrack_user_id';
  static const _userNameKey = 'fittrack_user_name';

  final ApiService api;
  final FlutterSecureStorage _secure;

  AuthService(this.api, {FlutterSecureStorage? secureStorage})
      : _secure = secureStorage ?? const FlutterSecureStorage();

  String? token;
  Map<String, dynamic>? user;
  String? _cachedUserId;
  String? _cachedUserName;

  bool get isLoggedIn => token != null && token!.isNotEmpty;
  String? get accountId => user?['id']?.toString() ?? _cachedUserId;
  String? get userName => user?['name']?.toString() ?? _cachedUserName;

  Future<bool> restore() async {
    token = await _secure.read(key: _tokenKey);
    _cachedUserId = await _secure.read(key: _userIdKey);
    _cachedUserName = await _secure.read(key: _userNameKey);

    if (token == null || token!.isEmpty) return false;
    api.setToken(token);
    try {
      user = await api.me();
      final id = user?['id']?.toString();
      final name = user?['name']?.toString();
      if (id != null && id.isNotEmpty) {
        _cachedUserId = id;
        await _secure.write(key: _userIdKey, value: id);
      }
      if (name != null && name.isNotEmpty) {
        _cachedUserName = name;
        await _secure.write(key: _userNameKey, value: name);
      }
      return true;
    } on DioException catch (error) {
      // Keep the locally saved session when the server is unreachable.
      // A rejected token is different: it must send the user to sign in again.
      if (error.response?.statusCode == 401 ||
          error.response?.statusCode == 403) {
        await signOutLocal();
        return false;
      }
      return true;
    } catch (_) {
      await signOutLocal();
      return false;
    }
  }

  Future<void> signIn(String email, String password) async {
    final result = await api.login(email, password);
    await _accept(result);
  }

  Future<void> signUp(
      String name, String email, String password, String confirm) async {
    final result = await api.register(name, email, password, confirm);
    await _accept(result);
  }

  Future<void> _accept(Map<String, dynamic> result) async {
    token = result['token'] as String?;
    user = Map<String, dynamic>.from(result['user'] as Map);
    if (token == null) throw Exception('Máy chủ không trả về token đăng nhập.');
    api.setToken(token);
    await _secure.write(key: _tokenKey, value: token);
    final id = user?['id']?.toString();
    final name = user?['name']?.toString();
    if (id != null && id.isNotEmpty) {
      _cachedUserId = id;
      await _secure.write(key: _userIdKey, value: id);
    }
    if (name != null && name.isNotEmpty) {
      _cachedUserName = name;
      await _secure.write(key: _userNameKey, value: name);
    }
  }

  Future<void> signOut() async {
    try {
      await api.logout();
    } catch (_) {}
    await signOutLocal();
  }

  Future<void> signOutLocal() async {
    token = null;
    user = null;
    _cachedUserId = null;
    _cachedUserName = null;
    api.setToken(null);
    await _secure.delete(key: _tokenKey);
    await _secure.delete(key: _userIdKey);
    await _secure.delete(key: _userNameKey);
  }
}
