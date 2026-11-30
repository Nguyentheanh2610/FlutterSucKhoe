# Báo cáo Triển khai GĐ4 – Health & Recovery

Ngày hoàn thành: 2026-12-01  
Dự án: **FitTrack VN** (`fittrack_vn`)

---

## 1. Những tính năng đã triển khai
1. **Health Metrics mở rộng**: Tái sử dụng `HealthMetricRepository`, bổ sung Huyết áp tâm thu/tâm trương (`mmHg`), hiển thị chênh lệch so với lần trước và xóa chỉ số có xác nhận trên `ProfileScreen`.
2. **Sleep Tracking (`SleepTrackingScreen`, `SleepRepository`)**: Ghi nhận giấc ngủ thủ công (hỗ trợ qua đêm, validation 1–1440 phút, chất lượng 1–5), trung bình 7 ngày, biểu đồ 7 ngày và xóa tombstone.
3. **Daily Wellness Check-in (`WellnessCheckInScreen`, `WellnessRepository`)**: Mỗi tài khoản chỉ có 1 check-in/ngày (`YYYY-MM-DD` theo `Asia/Ho_Chi_Minh`), tự liên kết dữ liệu giấc ngủ cùng ngày, đánh giá mệt mỏi (1–5), đau nhức cơ theo nhóm cơ (0–10), stress, tâm trạng, phục hồi cảm nhận, và Red Flag Symptoms.
4. **Recovery Intelligence (`RecoveryEngine`)**: Thuật toán nội bộ minh bạch, ưu tiên `Safety Alert` khi có Red Flag, trả `Insufficient Data` khi thiếu dữ liệu (`< 2` yếu tố), và phân loại `Ready` / `Moderate` / `Recovery Needed` kèm lý do rõ ràng.
5. **Recovery Dashboard & Trends (`RecoveryDashboardScreen`)**: Hiển thị trạng thái phục hồi hôm nay, xu hướng mệt mỏi 7 ngày, nhóm cơ đau nhức thường gặp và lịch sử check-in từng ngày.
6. **Smart Plan Integration (`recovery_check_dialog.dart`)**: Kiểm tra trạng thái phục hồi trước khi bắt đầu buổi tập theo kế hoạch; không tự động sửa `TrainingPlan`.
7. **Offline-first & Sync**: Lưu theo `accountId` namespace trong `LocalStore`, đồng bộ 2 chiều qua `SyncRepository` và `SyncController` (`sleep_record`, `wellness_checkin`) với migration MySQL `2026_11_30_000004`.

---

## 2. Các file đã tạo và sửa

### File tạo mới
- `lib/models/recovery_models.dart`
- `lib/repositories/sleep_repository.dart`
- `lib/repositories/wellness_repository.dart`
- `lib/services/recovery_engine.dart`
- `lib/screens/sleep_tracking_screen.dart`
- `lib/screens/wellness_checkin_screen.dart`
- `lib/screens/recovery_dashboard_screen.dart`
- `lib/screens/recovery_check_dialog.dart`
- `test/g4_recovery_test.dart`
- `backend/fittrack-api/database/migrations/2026_11_30_000004_create_sleep_records_and_wellness_checkins_tables.php`
- `backend/fittrack-api/app/Models/SleepRecord.php`
- `backend/fittrack-api/app/Models/WellnessCheckIn.php`
- `backend/fittrack-api/app/Http/Controllers/Api/RecoveryController.php`
- `docs/g4_0_initial_audit.md` .. `docs/g4_5_test_report.md`, `docs/g4_implementation_report.md`

### File đã sửa
- `lib/data/local_store.dart`
- `lib/services/api_service.dart`
- `lib/repositories/sync_repository.dart`
- `lib/providers/fittrack_provider.dart`
- `lib/screens/profile_screen.dart`
- `lib/screens/progress_screen.dart`
- `lib/screens/home_screen.dart`
- `lib/screens/training_plan_screen.dart`
- `lib/screens/planned_workout_detail_screen.dart`
- `test/sync_and_repository_test.dart`
- `test/g3_acceptance_checklist_test.dart`
- `backend/fittrack-api/routes/api.php`
- `backend/fittrack-api/app/Http/Controllers/Api/SyncController.php`
- `backend/fittrack-api/tests/Feature/Api/SyncControllerTest.php`

---

## 3. Kết quả kiểm thử
- `flutter analyze`: **PASS** (`No issues found! (ran in 14.6s)`).
- `flutter test`: **PASS** (**30/30** tests).
- `C:\php84\php.exe artisan migrate --force` trên MySQL `fittrack_vn`: **PASS** (10/10 migrations `[Ran]`).
- `C:\php84\php.exe artisan test`: **PASS** (**12/12** tests, **93 assertions**).

---

## 4. Giới hạn & Hướng dẫn kiểm tra thủ công
- **Giới hạn**: Chưa chạy kiểm thử tương tác trực tiếp trên Chrome/Android Emulator với MySQL server đang chạy; toàn bộ dữ liệu giấc ngủ và check-in là tự ghi nhận thủ công, không kết nối wearable và không chẩn đoán y khoa.
- **Kiểm tra thủ công**:
  1. Khởi động MySQL trong XAMPP và chạy `C:\php84\php.exe artisan serve --host=127.0.0.1 --port=8000` tại `backend\fittrack-api`.
  2. Chạy `flutter run -d chrome`: vào tab **Cá nhân** -> **Giấc ngủ** (ghi giấc ngủ qua đêm) -> **Check-in** (nhập mệt mỏi, đau nhức cơ hoặc thử chọn Red Flag) -> xem **Phục hồi & Sức khỏe** -> quay lại **Trang chủ** bấm **Bắt đầu tập hôm nay** để kiểm chứng hộp thoại gợi ý phục hồi / cảnh báo an toàn.
