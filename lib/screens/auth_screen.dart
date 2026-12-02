import 'package:dio/dio.dart';
import 'package:material_ui/material_ui.dart';
import '../services/auth_service.dart';
import '../theme/app_theme.dart';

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
      if (mounted) setState(() => error = _authErrorMessage(e));
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
        body: SafeArea(
          child: Center(
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(AppSpacing.xl),
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 440),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Container(
                      padding: const EdgeInsets.all(AppSpacing.xl),
                      decoration: BoxDecoration(
                        color: AppColors.secondary,
                        borderRadius: BorderRadius.circular(AppRadius.xl),
                      ),
                      child: const Column(
                        children: [
                          Icon(
                            Icons.bolt_rounded,
                            size: 48,
                            color: AppColors.accent,
                          ),
                          SizedBox(height: 8),
                          Text(
                            'FitTrack VN',
                            textAlign: TextAlign.center,
                            style: TextStyle(
                              fontSize: 28,
                              fontWeight: FontWeight.w800,
                              color: Colors.white,
                              letterSpacing: -0.5,
                            ),
                          ),
                          SizedBox(height: 4),
                          Text(
                            'Tập luyện chủ động • Theo dõi phục hồi mỗi ngày',
                            textAlign: TextAlign.center,
                            style: TextStyle(
                              fontSize: 13,
                              color: Colors.white70,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: AppSpacing.lg),
                    Card(
                      child: Padding(
                        padding: const EdgeInsets.all(AppSpacing.xl),
                        child: Form(
                          key: _form,
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              Text(
                                register ? 'Tạo tài khoản mới' : 'Đăng nhập',
                                style: const TextStyle(
                                  fontSize: 20,
                                  fontWeight: FontWeight.w700,
                                  color: AppColors.textPrimary,
                                ),
                              ),
                              const SizedBox(height: AppSpacing.lg),
                              if (register) ...[
                                TextFormField(
                                  controller: _name,
                                  decoration: const InputDecoration(
                                    labelText: 'Họ và tên',
                                    prefixIcon: Icon(Icons.person_outline),
                                  ),
                                  validator: (v) =>
                                      (v == null || v.trim().isEmpty)
                                          ? 'Nhập họ tên'
                                          : null,
                                ),
                                const SizedBox(height: AppSpacing.md),
                              ],
                              TextFormField(
                                controller: _email,
                                keyboardType: TextInputType.emailAddress,
                                decoration: const InputDecoration(
                                  labelText: 'Email',
                                  prefixIcon: Icon(Icons.email_outlined),
                                ),
                                validator: (v) =>
                                    (v == null || !v.contains('@'))
                                        ? 'Email không hợp lệ'
                                        : null,
                              ),
                              const SizedBox(height: AppSpacing.md),
                              TextFormField(
                                controller: _password,
                                obscureText: obscure,
                                decoration: InputDecoration(
                                  labelText: 'Mật khẩu',
                                  prefixIcon: const Icon(Icons.lock_outline),
                                  suffixIcon: IconButton(
                                    icon: Icon(obscure
                                        ? Icons.visibility_outlined
                                        : Icons.visibility_off_outlined),
                                    onPressed: () =>
                                        setState(() => obscure = !obscure),
                                  ),
                                ),
                                validator: (v) => (v == null || v.length < 8)
                                    ? 'Mật khẩu tối thiểu 8 ký tự'
                                    : null,
                              ),
                              if (register) ...[
                                const SizedBox(height: AppSpacing.md),
                                TextFormField(
                                  controller: _confirm,
                                  obscureText: true,
                                  decoration: const InputDecoration(
                                    labelText: 'Nhập lại mật khẩu',
                                    prefixIcon: Icon(Icons.lock_reset_outlined),
                                  ),
                                  validator: (v) => v != _password.text
                                      ? 'Mật khẩu nhập lại chưa khớp'
                                      : null,
                                ),
                              ],
                              if (error != null) ...[
                                const SizedBox(height: AppSpacing.md),
                                Container(
                                  padding: const EdgeInsets.all(AppSpacing.md),
                                  decoration: BoxDecoration(
                                    color: AppColors.errorSoft,
                                    borderRadius:
                                        BorderRadius.circular(AppRadius.sm),
                                  ),
                                  child: Text(
                                    error!,
                                    style: const TextStyle(
                                      color: AppColors.error,
                                      fontSize: 13,
                                      fontWeight: FontWeight.w500,
                                    ),
                                  ),
                                ),
                              ],
                              const SizedBox(height: AppSpacing.xl),
                              FilledButton(
                                onPressed: busy ? null : submit,
                                style: FilledButton.styleFrom(
                                  minimumSize: const Size.fromHeight(50),
                                ),
                                child: busy
                                    ? const SizedBox(
                                        width: 20,
                                        height: 20,
                                        child: CircularProgressIndicator(
                                          strokeWidth: 2,
                                          color: Colors.white,
                                        ),
                                      )
                                    : Text(register ? 'Đăng ký' : 'Đăng nhập'),
                              ),
                              const SizedBox(height: AppSpacing.sm),
                              TextButton(
                                onPressed: busy
                                    ? null
                                    : () => setState(() {
                                          register = !register;
                                          error = null;
                                        }),
                                child: Text(register
                                    ? 'Đã có tài khoản? Đăng nhập'
                                    : 'Chưa có tài khoản? Đăng ký'),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(height: AppSpacing.md),
                    const Text(
                      'Cần kết nối máy chủ để đăng ký hoặc đăng nhập lần đầu.',
                      textAlign: TextAlign.center,
                      style: TextStyle(color: AppColors.textMuted, fontSize: 12),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      );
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
