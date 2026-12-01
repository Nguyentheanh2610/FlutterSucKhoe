# GĐ7 – Audit Kiến trúc Gamification & Smart Notifications (`g7_0_gamification_audit.md`)

## 1. Kiến trúc dữ liệu & Cô lập tài khoản
- `LocalStore` (`lib/data/local_store.dart`) dùng namespace `fittrack_u_${accountId}_<suffix>` và `guestNamespace = 'guest'`, đảm bảo đồng bộ hóa ghi tuần tự qua `_synchronized(...)`.
- Dữ liệu buổi tập hợp lệ: `!session.isDeleted && session.status == WorkoutStatus.completed`.
- Múi giờ chuẩn: `Asia/Ho_Chi_Minh` thông qua `DateTimeUtils`.

## 2. Hệ thống tái sử dụng từ GĐ1–GĐ6
- `ProgressAnalyticsService`: Thống kê buổi tập hoàn thành, tổng phút, tần suất tuần, phân loại loại hình, nhóm cơ chính.
- `RecoveryEngine`: Đánh giá `Ready`, `Moderate`, `RecoveryNeeded`, `SafetyAlert`, `InsufficientData` để đảm bảo Gamification & Notification không thưởng hay thúc giục tập khi người dùng cần nghỉ hoặc có cảnh báo an toàn.
- `AdaptivePlanEngine`: Lịch tập tuần và trạng thái buổi tập kế hoạch.
- `FitTrackAssistantEngine`: Mở rộng nhận diện intent hỏi về level, XP, huy hiệu, thử thách và streak tuần.

## 3. Audit Notification Infrastructure
- **Đã có**: `flutter_local_notifications` + `timezone` trong `NotificationService` (`lib/services/notification_service.dart`), khởi tạo `Asia/Ho_Chi_Minh`, channel `fittrack_reminders` & `fittrack_sync`.
- **Khoảng trống phát hiện**:
  1. `android/app/src/main/AndroidManifest.xml` chưa khai báo `<uses-permission android:name="android.permission.POST_NOTIFICATIONS"/>` cho Android 13+.
  2. `NotificationService` cần platform guard rõ ràng cho Web (`kIsWeb`) và Desktop (Windows/Linux/macOS chưa cấu hình native local notifications đầy đủ), tránh gọi plugin native trên nền tảng không hỗ trợ, và tách riêng `initialize(requestPermission: false)` với `requestPermission()` để chỉ xin quyền khi người dùng chủ động bật thông báo.
