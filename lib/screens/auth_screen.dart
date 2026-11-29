import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import '../services/auth_service.dart';

class AuthScreen extends StatefulWidget {
  final AuthService auth;
  final VoidCallback onSuccess;
  const AuthScreen({super.key, required this.auth, required this.onSuccess});
  @override
  State<AuthScreen> createState() => _AuthScreenState();
}

class _AuthScreenState extends State<AuthScreen> {
  final _form = GlobalKey<FormState>();
  final _name = TextEditingController();
  final _email = TextEditingController();
  final _password = TextEditingController();
  final _confirm = TextEditingController();
  bool register = false, busy = false, obscure = true;
  String? error;
  @override
  void dispose() {
    _name.dispose();
    _email.dispose();
    _password.dispose();
    _confirm.dispose();
    super.dispose();
  }

  Future<void> submit() async {
    if (!_form.currentState!.validate()) return;
    setState(() {
      busy = true;
      error = null;
    });
    try {
      if (register) {
        await widget.auth.signUp(_name.text.trim(), _email.text.trim(),
            _password.text, _confirm.text);
      } else {
        await widget.auth.signIn(_email.text.trim(), _password.text);
      }
      widget.onSuccess();
    } catch (e) {
      setState(() => error = _authErrorMessage(e));
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
      body: Center(
          child: SingleChildScrollView(
              padding: const EdgeInsets.all(24),
              child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 460),
                  child: Form(
                      key: _form,
                      child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            const Icon(Icons.monitor_heart,
                                size: 64, color: Color(0xFF16A36A)),
                            const SizedBox(height: 12),
                            const Text('FitTrack VN',
                                textAlign: TextAlign.center,
                                style: TextStyle(
                                    fontSize: 30, fontWeight: FontWeight.bold)),
                            const Text('Khỏe hơn mỗi ngày',
                                textAlign: TextAlign.center),
                            const SizedBox(height: 28),
                            Text(register ? 'Tạo tài khoản' : 'Đăng nhập',
                                style:
                                    Theme.of(context).textTheme.headlineSmall),
                            const SizedBox(height: 16),
                            if (register)
                              TextFormField(
                                  controller: _name,
                                  decoration: const InputDecoration(
                                      labelText: 'Họ và tên',
                                      prefixIcon: Icon(Icons.person)),
                                  validator: (v) =>
                                      (v == null || v.trim().isEmpty)
                                          ? 'Nhập họ tên'
                                          : null),
                            if (register) const SizedBox(height: 12),
                            TextFormField(
                                controller: _email,
                                keyboardType: TextInputType.emailAddress,
                                decoration: const InputDecoration(
                                    labelText: 'Email',
                                    prefixIcon: Icon(Icons.email)),
                                validator: (v) =>
                                    (v == null || !v.contains('@'))
                                        ? 'Email không hợp lệ'
                                        : null),
                            const SizedBox(height: 12),
                            TextFormField(
                                controller: _password,
                                obscureText: obscure,
                                decoration: InputDecoration(
                                    labelText: 'Mật khẩu',
                                    prefixIcon: const Icon(Icons.lock),
                                    suffixIcon: IconButton(
                                        icon: Icon(obscure
                                            ? Icons.visibility
                                            : Icons.visibility_off),
                                        onPressed: () => setState(
                                            () => obscure = !obscure))),
                                validator: (v) => (v == null || v.length < 8)
                                    ? 'Mật khẩu tối thiểu 8 ký tự'
                                    : null),
                            if (register) ...[
                              const SizedBox(height: 12),
                              TextFormField(
                                  controller: _confirm,
                                  obscureText: true,
                                  decoration: const InputDecoration(
                                      labelText: 'Nhập lại mật khẩu'),
                                  validator: (v) => v != _password.text
                                      ? 'Mật khẩu nhập lại chưa khớp'
                                      : null)
                            ],
                            if (error != null)
                              Padding(
                                  padding: const EdgeInsets.only(top: 12),
                                  child: Text(error!,
                                      style:
                                          const TextStyle(color: Colors.red))),
                            const SizedBox(height: 20),
                            FilledButton(
                                onPressed: busy ? null : submit,
                                child: Padding(
                                    padding: const EdgeInsets.all(12),
                                    child: Text(busy
                                        ? 'Đang xử lý...'
                                        : (register
                                            ? 'Đăng ký'
                                            : 'Đăng nhập')))),
                            TextButton(
                                onPressed: busy
                                    ? null
                                    : () => setState(() {
                                          register = !register;
                                          error = null;
                                        }),
                                child: Text(register
                                    ? 'Đã có tài khoản? Đăng nhập'
                                    : 'Chưa có tài khoản? Đăng ký')),
                            const SizedBox(height: 12),
                            const Text(
                                'Cần kết nối máy chủ để đăng ký hoặc đăng nhập lần đầu.',
                                textAlign: TextAlign.center,
                                style: TextStyle(
                                    color: Colors.black54, fontSize: 12)),
                          ]))))));
}

String _authErrorMessage(Object error) {
  if (error is! DioException) {
    return error.toString().replaceFirst('Exception: ', '');
  }

  final response = error.response;
  if (response != null) {
    final data = response.data;
    if (data is Map) {
      final errors = data['errors'];
      if (errors is Map && errors.isNotEmpty) {
        final messages = errors.values.first;
        if (messages is List && messages.isNotEmpty) {
          return messages.first.toString();
        }
      }

      if (response.statusCode == 401) {
        return 'Email hoặc mật khẩu không chính xác.';
      }
      if ((response.statusCode ?? 0) >= 500) {
        return 'Máy chủ gặp lỗi. Hãy kiểm tra Laravel và kết nối MySQL.';
      }
      if (data['message'] is String) return data['message'] as String;
    }

    return 'Máy chủ trả về lỗi HTTP ${response.statusCode ?? "không rõ"}.';
  }

  return switch (error.type) {
    DioExceptionType.connectionTimeout ||
    DioExceptionType.sendTimeout ||
    DioExceptionType.receiveTimeout =>
      'Máy chủ phản hồi quá lâu. Kiểm tra Laravel đang chạy ở cổng 8000.',
    DioExceptionType.connectionError =>
      'Không kết nối được máy chủ. Hãy bật MySQL và chạy Laravel tại http://127.0.0.1:8000.',
    _ => 'Lỗi mạng: ${error.message ?? "không xác định"}',
  };
}
