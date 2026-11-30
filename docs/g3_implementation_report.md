# Báo cáo Triển khai GĐ3 – Smart Training Plan

Ngày hoàn thành: 2026-11-30  
Dự án: **FitTrack VN** (`fittrack_vn`)

---

## 1. Các tính năng đã triển khai
1. **Training Profile (`TrainingProfileScreen`)**: Khai báo 6 mục tiêu tập luyện (kèm mô tả tiếng Việt), 3 trình độ, tần suất 2–6 ngày/tuần, thời lượng 20–75 phút, chọn nhiều thiết bị, chọn ngày rảnh trong tuần, thông tin bổ sung tùy chọn (tuổi, cao, nặng), lưu theo `accountId` hoạt động cả khi offline.
2. **Smart Plan Generator (`SmartPlanGenerator`)**: Thuật toán nội bộ (không AI API) lọc bài tập theo thiết bị và trình độ từ `ExerciseRepository` (48 bài), phân bổ lịch `Full Body`, `Upper/Lower`, `Push/Pull/Legs`, `Cardio & Core` theo mục tiêu và ngày rảnh, giới hạn thời lượng ước tính.
3. **Training Plan Management & Weekly Schedule (`TrainingPlanScreen`, `PlannedWorkoutDetailScreen`)**: Xem trước và kích hoạt kế hoạch (lưu trữ kế hoạch cũ sang `archived`), hiển thị lịch 7 ngày theo múi giờ `Asia/Ho_Chi_Minh` (`Today`, `Upcoming`, `Completed`, `Missed`, `Skipped`, `Rest Day`), xử lý buổi bị bỏ lỡ (bỏ qua / chuyển sang ngày nghỉ / giữ nguyên), đổi ngày tập, thay thế bài tập, chỉnh set/reps/nghỉ, tạm dừng/tiếp tục/kết thúc kế hoạch, xem lịch sử kế hoạch, và bắt đầu tập trực tiếp bằng Workout Engine GĐ2.
4. **Plan Progress & Adaptive Plan Engine (`AdaptivePlanEngine`)**: Liên kết trực tiếp với `WorkoutSession` hoàn thành thật, tính tiến độ tuần & chuỗi tuần, sinh đề xuất có căn cứ (`reduceDays`, `reduceDuration`, `resumeLight`, `increaseDifficulty`, `shiftWeekdays`) và chỉ thay đổi kế hoạch khi người dùng bấm **Áp dụng**.
5. **UI Integration**: Tích hợp thẻ **"Hôm nay trong kế hoạch"** vào `HomeScreen` và thẻ truy cập nhanh vào `CalendarScreen`, giữ nguyên cấu trúc 5 tab.
6. **Backend & Sync Extension**: Mở rộng `SyncRepository`, `ApiService`, `SyncController`, `TrainingPlanController`, và thêm migration `2026_11_30_000003_create_training_profiles_and_plans_tables.php`.

---

## 2. Các file đã tạo và sửa

### File tạo mới
- `lib/models/training_plan_models.dart`
- `lib/services/smart_plan_generator.dart`
- `lib/services/adaptive_plan_engine.dart`
- `lib/repositories/training_plan_repository.dart`
- `lib/screens/training_profile_screen.dart`
- `lib/screens/training_plan_screen.dart`
- `lib/screens/planned_workout_detail_screen.dart`
- `test/g3_smart_plan_test.dart`
- `backend/fittrack-api/database/migrations/2026_11_30_000003_create_training_profiles_and_plans_tables.php`
- `backend/fittrack-api/app/Models/TrainingProfile.php`
- `backend/fittrack-api/app/Models/TrainingPlan.php`
- `backend/fittrack-api/app/Http/Controllers/Api/TrainingPlanController.php`
- `docs/g3_0_initial_audit.md`
- `docs/g3_1_data_foundation.md`
- `docs/g3_2_smart_plan_generator.md`
- `docs/g3_3_plan_management.md`
- `docs/g3_4_adaptive_engine.md`
- `docs/g3_5_test_report.md`
- `docs/g3_implementation_report.md`

### File đã sửa
- `lib/data/local_store.dart`
- `lib/services/api_service.dart`
- `lib/repositories/sync_repository.dart`
- `lib/providers/fittrack_provider.dart`
- `lib/screens/home_screen.dart`
- `lib/screens/calendar_screen.dart`
- `test/sync_and_repository_test.dart`
- `test/widget_test.dart`
- `backend/fittrack-api/routes/api.php`
- `backend/fittrack-api/app/Http/Controllers/Api/SyncController.php`
- `backend/fittrack-api/tests/Feature/Api/SyncControllerTest.php`

---

## 3. Kết quả kiểm thử
- `flutter analyze`: **PASS** (`No issues found! (ran in 7.9s)`).
- `flutter test`: **PASS** (**24/24** tests, bao gồm `g3_smart_plan_test.dart` và `g3_acceptance_checklist_test.dart`).
- `C:\php84\php.exe artisan test`: **PASS** (**11/11** tests, **77 assertions**).
- `C:\php84\php.exe artisan migrate --force` trên MySQL `fittrack_vn`: **PASS** (`2026_11_30_000003_create_training_profiles_and_plans_tables` hoàn thành trong `258.66ms`, 9/9 migrations ở trạng thái `[Ran]`).

---

## 4. Lỗi phát hiện và khắc phục trong quá trình làm GĐ3
1. Lỗi cú pháp `import` thay vì `use` trong migration `2026_11_30_000003` và nhánh `else` trước `elseif` trong `SyncController.php` -> đã sửa và pass 11/11 Laravel tests.
2. `FakeApiService` trong `sync_and_repository_test.dart` chưa override `fetchTrainingProfile`/`fetchTrainingPlans` -> đã override để không gọi Dio thật trong test.
3. `widget_test.dart` cần `scrollUntilVisible` vì thêm thẻ Smart Plan trên `HomeScreen` đẩy lưới hoạt động xuống dưới viewport -> đã cập nhật và pass.
4. **Lỗi MySQL `1067 Invalid default value for 'end_date'` khi chạy `php artisan migrate`**:
   - **Nguyên nhân**: Bảng `training_plans` trước đó dùng hai cột `TIMESTAMP NOT NULL` không có giá trị mặc định (`start_date`, `end_date`), bị MySQL strict mode từ chối. Ngoài ra, nếu `training_profiles` đã được tạo trước khi `training_plans` lỗi, lần chạy lại sẽ đụng bảng đã tồn tại.
   - **Cách sửa**: Đổi `start_date` và `end_date` sang kiểu `DATE` (đúng nghĩa ngày bắt đầu/kết thúc kế hoạch), bọc `Schema::hasTable('training_profiles')` và `Schema::hasTable('training_plans')` để chạy lại an toàn không mất dữ liệu; cập nhật `TrainingPlan` cast `date:Y-m-d`, `SyncController` chuẩn hóa `Asia/Ho_Chi_Minh` `toDateString()`, và Flutter `DateTimeUtils.toVietnamDateString` / `parseVietnamDateOrUtc` để không lệch ngày do timezone.
   - **Xác minh MySQL**: Đã chạy `C:\php84\php.exe artisan migrate --force` thành công trên database thật `fittrack_vn` (`258.66ms DONE`, 9/9 migrations `Ran`).

---

## 5. Giới hạn & Hướng dẫn kiểm tra thủ công
- **Giới hạn**: Chưa chạy kiểm thử tương tác trên trình duyệt Chrome hoặc Android Emulator kết nối với backend thật.
- **Kiểm tra thủ công**:
  1. Chạy `C:\php84\php.exe artisan migrate` và `C:\php84\php.exe artisan serve --host=127.0.0.1 --port=8000` tại `backend\fittrack-api`.
  2. Chạy `flutter run -d chrome`: mở thẻ **Kế hoạch tập thông minh** -> khai báo mục tiêu/thiết bị -> **Xem trước** -> **Tạo & Áp dụng kế hoạch** -> xem lịch 7 ngày -> bấm **Tập** để tập qua Active Workout -> kiểm tra tiến độ cập nhật sau khi hoàn thành.
