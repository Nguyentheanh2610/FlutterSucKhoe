# Báo cáo Khảo sát Hiện trạng trước GĐ4 (Initial Audit)

Ngày khảo sát: 2026-11-30  
Workspace: `c:\Flutter PJ\fluttersuckhoe`  
Baseline đã xác nhận:
- `flutter analyze`: PASS (0 issues)
- `flutter test`: PASS (24/24)
- `C:\php84\php.exe artisan test`: PASS (11/11 tests, 77 assertions)
- MySQL migrations: 9/9 `[Ran]` trên database `fittrack_vn`

---

## 1. Thành phần Hiện có Liên quan đến GĐ4
- **HealthMetric**: `lib/models/fitness_models.dart`, `lib/repositories/health_metric_repository.dart`, `lib/screens/profile_screen.dart` (đã có nhập/sửa Cân nặng, Chiều cao, Nhịp tim nghỉ; chưa có xóa có xác nhận trên UI, chưa có so sánh với lần trước và chưa có Huyết áp).
- **LocalStore & Sync**: `lib/data/local_store.dart`, `lib/repositories/sync_repository.dart`, `backend/fittrack-api/app/Http/Controllers/Api/SyncController.php`.
- **Smart Plan (GĐ3)**: `FitTrackProvider.startPlannedWorkout`, `HomeScreen` (`_SmartPlanTodayCard`), `TrainingPlanScreen`, `PlannedWorkoutDetailScreen`.
- **Navigation**: 5 tab trong `AppShell` (`Trang chủ`, `Tập luyện`, `Lịch tập`, `Tiến bộ`, `Cá nhân`).

---

## 2. Phương án Triển khai GĐ4
1. **Tận dụng `HealthMetricRepository` & `HealthMetric`**: Bổ sung Huyết áp tâm thu/tâm trương, xóa chỉ số có xác nhận, so sánh với lần ghi nhận trước và biểu đồ 7/30 ngày ngay trên nền tảng hiện có.
2. **Sleep Tracking & Daily Wellness Check-in**: Lưu `SleepRecord` và `WellnessCheckIn` theo `accountId` trong `LocalStore` (ngày `YYYY-MM-DD` theo `Asia/Ho_Chi_Minh`, duy nhất 1 check-in/ngày/tài khoản).
3. **Recovery Engine (`RecoveryEngine`)**: Thuật toán nội bộ thuần Dart, xử lý Red Flag Safety Override trước mọi công thức, xử lý thiếu dữ liệu minh bạch, không tự động sửa `TrainingPlan`.
4. **Sync & Backend**: Mở rộng `SyncRepository` và `SyncController` thêm `sleep_record` và `wellness_checkin` với migration additive an toàn.
