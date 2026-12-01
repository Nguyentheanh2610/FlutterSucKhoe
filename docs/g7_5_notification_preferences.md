# GĐ7 – Notification Preferences (`g7_5_notification_preferences.md`)

## 1. Lưu trữ & Kiểm soát người dùng (`NotificationPreferences`, `NotificationSettingsScreen`)
- Lưu theo `accountId` trong `LocalStore` (`notification_prefs` và `notification_history`).
- Master switch mặc định `false`, chỉ gọi `requestPermission()` khi người dùng chủ động bật thông báo.
- Cho phép bật/tắt từng loại thông báo, chọn giờ nhắc tập, giờ nhắc nghỉ ngơi, giới hạn số thông báo/ngày và gửi thông báo thử nghiệm trên nền tảng hỗ trợ.
