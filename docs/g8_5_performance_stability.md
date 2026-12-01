# GĐ8.5 – Performance & Stability (`g8_5_performance_stability.md`)

## 1. Rà soát hiệu năng & Lifecycle
- `FitTrackProvider.progressInsights` được memoize nhẹ và chỉ tính lại khi `notifyListeners()` được gọi.
- `ActiveWorkoutScreen` hủy `_ticker` (`Timer.periodic`) đúng cách trong `dispose()`.
- `NotificationService.cancelNotification` có guard `!isSupportedPlatform || !_initialized` và `try/catch` để không crash khi plugin chưa khởi tạo hoặc trên nền tảng Web/Desktop.
- `LocalStore` dùng `_synchronized` lock tuần tự hóa mọi thao tác ghi tránh race condition.
