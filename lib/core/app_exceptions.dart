import 'package:dio/dio.dart';

/// Base application exception with user-friendly Vietnamese message.
sealed class AppException implements Exception {
  final String message;
  final int? statusCode;

  const AppException(this.message, {this.statusCode});

  @override
  String toString() => message;
}

class NetworkException extends AppException {
  const NetworkException([
    super.message = 'Không thể kết nối máy chủ. Dữ liệu vẫn được lưu trên thiết bị.',
  ]);
}

class AuthenticationException extends AppException {
  const AuthenticationException([
    super.message = 'Phiên đăng nhập đã hết hạn. Vui lòng đăng nhập lại.',
    int? statusCode,
  ]) : super(statusCode: statusCode);
}

class ValidationException extends AppException {
  final Map<String, List<String>> fieldErrors;

  const ValidationException(
    super.message, {
    this.fieldErrors = const {},
    super.statusCode = 422,
  });
}

class StorageException extends AppException {
  const StorageException([
    super.message = 'Không thể đọc hoặc ghi dữ liệu trên thiết bị.',
  ]);
}

class SyncException extends AppException {
  const SyncException([
    super.message = 'Đồng bộ dữ liệu chưa hoàn tất. Hệ thống sẽ thử lại sau.',
    int? statusCode,
  ]) : super(statusCode: statusCode);
}

class UnknownException extends AppException {
  const UnknownException([
    super.message = 'Đã xảy ra lỗi không mong muốn. Vui lòng thử lại.',
  ]);
}

/// Maps raw exceptions (such as DioException) into typed [AppException]s.
AppException mapToAppException(Object error) {
  if (error is AppException) return error;

  if (error is DioException) {
    final statusCode = error.response?.statusCode;
    final data = error.response?.data;

    if (error.type == DioExceptionType.connectionTimeout ||
        error.type == DioExceptionType.sendTimeout ||
        error.type == DioExceptionType.receiveTimeout ||
        error.type == DioExceptionType.connectionError) {
      return const NetworkException();
    }

    if (statusCode == 401 || statusCode == 403) {
      return AuthenticationException(
        'Phiên đăng nhập không hợp lệ hoặc đã hết hạn. Vui lòng đăng nhập lại.',
        statusCode,
      );
    }

    if (statusCode == 422) {
      final fieldErrors = <String, List<String>>{};
      String message = 'Dữ liệu chưa hợp lệ. Vui lòng kiểm tra lại.';
      if (data is Map) {
        final rawMessage = data['message'];
        if (rawMessage is String && rawMessage.trim().isNotEmpty) {
          message = rawMessage;
        }
        final rawErrors = data['errors'];
        if (rawErrors is Map) {
          for (final entry in rawErrors.entries) {
            final key = entry.key.toString();
            final val = entry.value;
            if (val is List) {
              fieldErrors[key] = val.map((e) => e.toString()).toList();
            } else if (val != null) {
              fieldErrors[key] = [val.toString()];
            }
          }
        }
      }
      return ValidationException(message, fieldErrors: fieldErrors);
    }

    if (statusCode != null && statusCode >= 500) {
      return SyncException(
        'Máy chủ đang bận hoặc gặp sự cố tạm thời. Dữ liệu sẽ được thử đồng bộ lại.',
        statusCode,
      );
    }

    if (data is Map && data['message'] is String) {
      return SyncException(data['message'] as String, statusCode);
    }

    return const NetworkException();
  }

  return const UnknownException();
}
