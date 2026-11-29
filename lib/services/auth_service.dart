import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:dio/dio.dart';
import 'api_service.dart';

class AuthService {
  final ApiService api;
  final FlutterSecureStorage _secure = const FlutterSecureStorage();
  AuthService(this.api);
  String? token;
  Map<String, dynamic>? user;
  bool get isLoggedIn => token != null && token!.isNotEmpty;

  Future<bool> restore() async {
    token = await _secure.read(key: 'fittrack_token');
    if (token == null) return false;
    api.setToken(token);
    try {
      user = await api.me();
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
    await _secure.write(key: 'fittrack_token', value: token);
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
    api.setToken(null);
    await _secure.delete(key: 'fittrack_token');
  }
}
