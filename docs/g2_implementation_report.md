# Báo cáo Triển khai GĐ2 – Exercise Library & Workout Engine

Ngày hoàn thành: 2026-11-30  
Dự án: **FitTrack VN** (`fittrack_vn`)

---

## 1. Tổng quan GĐ2
GĐ2 nâng cấp FitTrack VN từ ứng dụng ghi nhận buổi tập đơn lẻ thành một hệ thống tập luyện thực tế gồm: **Thư viện bài tập**, **Thiết kế & Mẫu buổi tập**, **Tập luyện trực tiếp (Active Workout + Rest Timer)**, **Lịch sử chi tiết** và **Thống kê Volume & Nhóm cơ** — toàn bộ hoạt động offline-first trên nền tảng GĐ1.

---

## 2. Những chức năng đã hoàn thành
1. **Exercise Library**: 48 bài tập tiếng Việt (kèm tên tiếng Anh) chia theo 12 nhóm cơ, 8 nhóm dụng cụ, 3 cấp độ (`Beginner`/`Intermediate`/`Advanced`), 4 loại (`Strength`/`Cardio`/`Flexibility`/`Bodyweight`), có hướng dẫn từng bước, lưu ý tư thế an toàn, tìm kiếm offline và lọc kết hợp nhiều tiêu chí.
2. **Workout Builder & Templates**: Tạo buổi tập nhiều bài, sắp xếp thứ tự lên/xuống, chỉnh mục tiêu (hiệp, reps, tạ, thời gian nghỉ), lưu thành template cá nhân theo tài khoản, kèm 5 mẫu hệ thống (`Chest Day`, `Back Day`, `Leg Day`, `Full Body`, `Cardio & Core`).
3. **Active Workout & Rest Timer**: Bắt đầu từ template hoặc buổi tập tự tạo, thêm bài tập giữa buổi, theo dõi từng hiệp theo loại bài (Strength/Bodyweight/Cardio), thêm/xóa hiệp, đồng hồ đếm thời gian tập và đồng hồ nghỉ tính theo timestamp UTC (không sai lệch khi vào background), tự động bắt đầu nghỉ, tạm dừng/tiếp tục/`+15s`/bỏ qua, khôi phục buổi tập đang dở nếu app đóng/mở lại, xác nhận kết thúc (`completed`/`incomplete`/`cancelled`).
4. **Workout History**: Lọc lịch sử theo Hôm nay / 7 ngày / 30 ngày / Tất cả, xem chi tiết từng bài và từng hiệp (`WorkoutDetailScreen`), sửa ghi chú, xóa buổi tập có xác nhận (soft-delete tombstone).
5. **Workout Analytics**: Tổng buổi, tổng phút, tổng hiệp, tổng reps, tổng volume tạ, số ngày tập trong tuần, biểu đồ thời lượng 7 ngày, biểu đồ volume 4 tuần gần nhất, biểu đồ phân bổ tần suất nhóm cơ/loại hình.

---

## 3. Các file mới
- `lib/data/exercise_seed.dart`
- `lib/repositories/exercise_repository.dart`
- `lib/screens/exercise_library_screen.dart`
- `lib/screens/exercise_detail_screen.dart`
- `lib/screens/workout_builder_screen.dart`
- `lib/screens/active_workout_screen.dart`
- `lib/screens/workout_detail_screen.dart`
- `test/g2_workout_engine_test.dart`
- `backend/fittrack-api/database/migrations/2026_11_30_000002_add_workout_engine_fields_to_workouts.php`
- `docs/g2_implementation_report.md`

---

## 4. Các file đã chỉnh sửa
- `lib/models/fitness_models.dart`
- `lib/data/local_store.dart`
- `lib/repositories/workout_repository.dart`
- `lib/providers/fittrack_provider.dart`
- `lib/screens/workout_screen.dart`
- `lib/screens/home_screen.dart`
- `lib/screens/calendar_screen.dart`
- `lib/screens/progress_screen.dart`
- `backend/fittrack-api/app/Models/Workout.php`
- `backend/fittrack-api/app/Http/Controllers/Api/SyncController.php`

---

## 5. Model, Repository & Offline-First
- Mở rộng `Exercise`, `SetLog`, `WorkoutSession` (giữ tương thích ngược JSON cũ), bổ sung `WorkoutExerciseLog`, `WorkoutTemplate`, `ActiveWorkoutState`, `WorkoutStatus`.
- `LocalStore` lưu `templates` và `active_workout` theo namespace `accountId` riêng biệt.
- Mọi thao tác lưu/sửa/xóa buổi tập đều ghi vào `LocalStore` trước và đẩy qua `SyncRepository` của GĐ1 (giữ nguyên `client_id`, `version`, `tombstone`, `idempotency`, `accountId`).

---

## 6. Backend Migration & Sync Contract
- **Migration mới**: `2026_11_30_000002_add_workout_engine_fields_to_workouts.php` thêm `status`, `notes`, `exercises` (JSON nullable) vào bảng `workouts`.
- **SyncController**: Mở rộng rule `workout` và `sets.*` để chấp nhận các trường tùy chọn GĐ2 (`status`, `notes`, `exercises`, `setId`, `exerciseId`, `exerciseName`, `durationSeconds`, `distanceMeters`, `completedAt`, `notes`) mà vẫn tương thích ngược 100% với payload GĐ1.

---

## 7. Cách Active Workout & Tính Volume hoạt động
- **Active Workout**: Thời gian đã tập (`DateTime.now().toUtc() - startedAt`) và thời gian nghỉ còn lại (`restEndAt - DateTime.now().toUtc()`) được tính từ timestamp UTC thay vì cộng dồn biến đếm mỗi giây, nên vẫn chính xác khi app chuyển nền/mở lại. Mọi thay đổi được lưu ngay vào `fittrack_u_<accountId>_active_workout`.
- **Công thức Volume**:
  $$\text{Volume} = \sum (\text{weightKg} \times \text{reps})$$
  chỉ áp dụng cho các hiệp đã hoàn thành (`completed == true`) có `weightKg > 0` và `reps > 0` của bài tập không phải Cardio. Các bài Cardio và Bodyweight không tạ được loại trừ khỏi volume tạ.

---

## 8. Kết quả Kiểm thử & Rà soát Đồng bộ 2 Chiều

### Đã triển khai & Đã kiểm thử thành công
- **`flutter analyze`**: **PASS** (`No issues found! (ran in 11.8s)`).
- **`flutter test`**: **PASS** (**18/18** tests across `g2_workout_engine_test.dart`, `models_test.dart`, `local_store_test.dart`, `sync_and_repository_test.dart`, `widget_test.dart`).
- **`C:\php84\php.exe artisan test` (Laravel Feature Tests)**: **PASS** (**10/10** tests, **62 assertions**):
  - Xác thực `401` khi thiếu Bearer token, validation `422`, user isolation (tài khoản khác không đọc hoặc xóa được dữ liệu của nhau).
  - Đồng bộ GĐ2 đầy đủ (`status`, `notes`, `exercises`, `sets` mở rộng), đồng bộ lặp lại idempotent không tạo bản ghi trùng.
  - Tương thích ngược với payload GĐ1 cũ, conflict detection theo `version`/`updatedAt`, soft-delete tombstone và pagination.
- **Lỗi phát hiện & đã khắc phục trong quá trình rà soát 2 chiều**:
  - `WorkoutSession.fromJson` và `HealthMetric.fromJson` trong `lib/models/fitness_models.dart` trước đó ưu tiên `json['id']` trước `json['client_id']`, khiến bản ghi tải từ Laravel (có cả MySQL integer `id` và UUID `client_id`) bị nhận nhầm DB `id` thay vì `client_id`. Đã sửa thành `json['client_id'] ?? json['id']` và bổ sung test kiểm chứng ở [sync_and_repository_test.dart](file:///c:/Flutter%20PJ/fluttersuckhoe/test/sync_and_repository_test.dart).

### Chưa kiểm chứng hoặc còn giới hạn
- Chưa chạy kiểm thử tương tác trực tiếp (end-to-end) trên trình duyệt Chrome hoặc Android Emulator kết nối tới MySQL server thật trong phiên làm việc này (toàn bộ luồng đồng bộ được kiểm chứng qua `FakeApiService` ở Flutter và SQLite/test DB ở Laravel PHPUnit).
- `WorkoutTemplate` hiện lưu cục bộ theo `accountId` trên thiết bị, chưa đồng bộ đa thiết bị qua API (sẽ mở rộng ở GĐ3 nếu cần).

---

## 9. Hướng dẫn Kiểm tra Thủ công
1. **Trên máy có PHP >= 8.4.1**: chạy `cd backend\fittrack-api`, `php artisan migrate`, `php artisan test`, và `php artisan serve --host=127.0.0.1 --port=8000`.
2. **Trên Flutter**: chạy `flutter run -d chrome` hoặc Android Emulator:
   - Vào tab **Tập luyện** -> mở **Thư viện bài** -> thử tìm kiếm ("Bench Press", "Squat") và lọc theo nhóm cơ/dụng cụ -> xem chi tiết.
   - Bấm **Tạo buổi tập** -> thêm bài, sắp xếp thứ tự, chỉnh hiệp/reps/tạ/nghỉ -> lưu mẫu hoặc **Bắt đầu buổi tập**.
   - Trong **Active Workout**: tick hoàn thành hiệp -> kiểm tra Rest Timer đếm ngược, `+15s`, tạm dừng, bỏ qua -> hoàn thành buổi tập.
   - Kiểm tra tab **Lịch tập** (lọc Hôm nay / 7 ngày / 30 ngày, bấm vào buổi tập xem chi tiết, sửa ghi chú, xóa) và tab **Tiến bộ** (xem tổng hiệp/reps/volume, biểu đồ volume tuần & tần suất nhóm cơ).
