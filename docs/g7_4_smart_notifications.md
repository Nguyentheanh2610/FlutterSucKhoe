# GĐ7 – Smart Notification Engine (`g7_4_smart_notifications.md`)

## 1. Các loại thông báo (`SmartNotificationType`)
- `workoutReminder`, `workoutCompletion`, `weeklyGoal`, `challengeReminder`, `recoveryReminder`, `sleepReminder`, `comebackReminder`.

## 2. Quy tắc ưu tiên (`SmartNotificationRuleEngine`)
1. Không gửi nếu `masterEnabled == false` hoặc `permissionGranted == false` hoặc nền tảng không hỗ trợ (`!isSupportedPlatform`).
2. Không gửi trong `quietHours` (mặc định 22:00 → 06:00 theo `Asia/Ho_Chi_Minh`) hoặc ngày không nằm trong `allowedWeekdays`.
3. Tôn trọng giới hạn chủ động hằng ngày (`dailyLimit`, mặc định 2/ngày; không tính `workoutCompletion`).
4. Chống trùng lặp bằng `dedupeKey` trong `NotificationHistoryEntry`.
5. Không nhắc tập khi đã tập hôm nay, ngày nghỉ, `RecoveryStatus.recoveryNeeded` hoặc `RecoveryStatus.safetyAlert`.

## 3. Giới hạn nền tảng
- Hỗ trợ lập lịch native trên **Android** (đã thêm `POST_NOTIFICATIONS` trong `AndroidManifest.xml`) và **iOS**.
- **Web** và **Desktop** được chặn an toàn bằng `isSupportedPlatform`, không gọi plugin native và hiển thị giải thích rõ trên UI.
