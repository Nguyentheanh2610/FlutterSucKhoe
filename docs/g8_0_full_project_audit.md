# GĐ8.0 – Báo cáo Audit Toàn diện Dự án (`g8_0_full_project_audit.md`)

## 1. Kết quả kiểm tra Baseline
- `flutter analyze`: **PASS** (`No issues found!`, `6.9s`).
- `flutter test`: **PASS** (`61/61 tests passed`).
- `C:\php84\php.exe artisan test` (`backend/fittrack-api`): **PASS** (`12/12 tests`, `93 assertions`).
- `C:\php84\php.exe artisan migrate:status`: **PASS** (10/10 migrations `[Ran]` trên MySQL).

## 2. Phân loại vấn đề phát hiện khi rà soát source code

### Critical
- Không phát hiện lỗi Critical (không có lỗi mất dữ liệu LocalStore, rò rỉ dữ liệu giữa tài khoản, hoặc bypass Safety Alert).

### High
1. **Kiểm chứng Android Debug Build**: Đang kiểm tra `flutter build apk --debug` để xác nhận tương thích Gradle / `flutter_local_notifications` trên Android SDK hiện tại.

### Medium
1. **Đồng bộ xong chưa reconcile lại Gamification (`FitTrackProvider.syncNow`)**: Sau khi `syncAccount` kéo dữ liệu mới từ server về `sessions` và `metrics`, `GamificationState` chưa được `reconcile` ngay lập tức. **Đã sửa** bằng cách gọi `await _reconcileGamification(recordHighlight: false)` trong `syncNow()`.
2. **Lifecycle `TextEditingController` trong `showDialog` (`CalendarScreen`)**: `titleController` và `durationController` được `dispose()` ngay sau `await showDialog(...)`, có nguy cơ gây assertion `_dependents.isEmpty` trên Flutter Web debug mode trong lúc route đóng. **Đã lên phương án chuyển thành `StatefulWidget` dialog**.

### Low
- Một số dialog phụ nhỏ khác (`WorkoutDetailScreen`, `SleepTrackingScreen`) vẫn dùng `try/finally dispose()` sau `showDialog`; chưa ghi nhận crash trên unit/widget test nhưng cần lưu ý khi kiểm thử Flutter Web.
