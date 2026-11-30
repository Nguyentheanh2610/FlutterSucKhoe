# Báo cáo Triển khai GĐ1 – Architecture & Data Foundation

## 1. Tổng quan những gì đã thực hiện
GĐ1 đã chuẩn hóa nền tảng kiến trúc dữ liệu, lưu trữ cục bộ và đồng bộ offline-first cho **FitTrack VN** mà không làm phá vỡ giao diện hay chức năng hiện có:
- Chuẩn hóa **Data Models** (`WorkoutSession`, `HealthMetric`, `SyncQueueItem`) với metadata đồng bộ, tương thích ngược JSON cũ và chuẩn hóa thời gian UTC + múi giờ `Asia/Ho_Chi_Minh`.
- Nâng cấp **LocalStore** hỗ trợ quản lý phiên bản (`fittrack_storage_version = 2`), migration an toàn v1 → v2, khóa tuần tự hóa chống race condition và phân tách dữ liệu hoàn toàn theo `accountId`.
- Tách tầng **Repository** (`WorkoutRepository`, `HealthMetricRepository`, `UserPreferencesRepository`, `SyncRepository`) và **AppException** thống nhất, giảm tải cho `FitTrackProvider`.
- Xây dựng **Sync Engine** hỗ trợ queue chi tiết, batch `<= 500`, backoff retry, phân loại lỗi `401/403` & `422`, conflict-safe merge và soft-delete tombstone.
- Mở rộng **Laravel Backend** với migration bổ sung an toàn, `SoftDeletes`, kiểm tra xung đột phiên bản và response đồng bộ chi tiết (`acceptedIds`, `rejected`, `conflicts`).

---

## 2. Kiến trúc Trước và Sau

| Trước GĐ1 | Sau GĐ1 |
|---|---|
| `UI -> FitTrackProvider -> LocalStore / ApiService` (Provider ôm cả JSON, queue, sync, retry) | `UI -> FitTrackProvider -> Repositories (Workout, Metric, Preferences, Sync) -> LocalStore / ApiService` |
| Key `SharedPreferences` dùng chung toàn cục | Key `SharedPreferences` namespace theo `accountId` + `fittrack_storage_version` |
| Queue chỉ có `{type, data}` | `SyncQueueItem` có `queueId`, `operation`, `accountId`, `retryCount`, `lastAttemptAt`, `lastError`, `status` |
| Pull từ server ghi đè thẳng local | So sánh `version` + `updatedAt`, bảo toàn bản local pending/conflict và hỗ trợ tombstone `deletedAt` |

---

## 3. Danh sách File Tạo mới

### Flutter & Tài liệu
- `lib/core/app_exceptions.dart`
- `lib/core/date_time_utils.dart`
- `lib/models/sync_models.dart`
- `lib/repositories/workout_repository.dart`
- `lib/repositories/health_metric_repository.dart`
- `lib/repositories/user_preferences_repository.dart`
- `lib/repositories/sync_repository.dart`
- `test/models_test.dart`
- `test/local_store_test.dart`
- `test/sync_and_repository_test.dart`
- `docs/g1_0_initial_audit.md`
- `docs/g1_1_data_architecture.md`
- `docs/g1_2_future_data_contracts.md`
- `docs/g1_3_sync_architecture.md`
- `docs/g1_4_migration_guide.md`
- `docs/g1_5_test_report.md`
- `docs/g1_implementation_report.md`

### Laravel
- `backend/fittrack-api/database/migrations/2026_11_30_000001_add_sync_metadata_to_workouts_and_health_metrics.php`

---

## 4. Danh sách File Chỉnh sửa
- `lib/models/fitness_models.dart`
- `lib/data/local_store.dart`
- `lib/services/api_service.dart`
- `lib/providers/fittrack_provider.dart`
- `lib/main.dart`
- `lib/screens/progress_screen.dart`
- `lib/screens/calendar_screen.dart`
- `lib/screens/profile_screen.dart`
- `backend/fittrack-api/app/Models/Workout.php`
- `backend/fittrack-api/app/Models/HealthMetric.php`
- `backend/fittrack-api/app/Http/Controllers/Api/WorkoutController.php`
- `backend/fittrack-api/app/Http/Controllers/Api/MetricController.php`
- `backend/fittrack-api/app/Http/Controllers/Api/SyncController.php`
- `backend/fittrack-api/tests/Feature/Api/SyncControllerTest.php`

---

## 5. Thay đổi Database & API
- **Database**: Migration `2026_11_30_000001` thêm `version`, `client_updated_at`, `deleted_at` và index `['user_id', 'updated_at']` vào `workouts` và `health_metrics` (có `up()` và `down()`, không phá hủy dữ liệu cũ).
- **API**: Giữ nguyên toàn bộ route `/api/*` hiện có. `POST /api/sync` hỗ trợ thêm `queueId`, `operation`, `updatedAt`, `version`, `deletedAt` và trả thêm `acceptedIds`, `rejected`, `conflicts` trong khi vẫn giữ `accepted` và `message` để tương thích ngược. `GET /api/workouts` và `GET /api/metrics` hỗ trợ `?include_deleted=1`.

---

## 6. Cơ chế Offline-First, Đồng bộ & Dữ liệu cũ
- **Offline-first**: Mọi thao tác tạo/sửa/xóa lưu `LocalStore` trước với `SyncStatus.pending`, sau đó đẩy `SyncQueueItem` vào hàng đợi của đúng `accountId`.
- **Xử lý dữ liệu cũ**: Khi nâng cấp từ v1, `LocalStore.ensureInitialized()` sao chép dữ liệu từ các key v1 sang namespace `legacy` mà không xóa key v1 gốc, và chỉ ghi `fittrack_storage_version = 2` khi thành công.
- **Lỗi phát hiện & khắc phục trong quá trình triển khai**:
  1. Lỗi cú pháp ternary `?.` trong `lib/main.dart:16` -> đã sửa.
  2. Lỗi logic `_mergeRemoteWorkouts`/`_mergeRemoteMetrics` cho phép bản ghi server cũ hơn ghi đè khi cùng `version` -> đã sửa điều kiện kiểm tra `!remote.updatedAt.isBefore(local.updatedAt)`.

---

## 7. Bảng Tổng hợp Nghiệm thu GĐ1

| Hạng mục | Trạng thái | Ghi chú |
|---|---|---|
| Data model | PASS | Chuẩn hóa UTC/VN, tương thích ngược JSON cũ, kiểm chứng bằng `models_test.dart` |
| Local storage | PASS | Version hóa v2, migration an toàn, khóa tuần tự, phân tách `accountId` |
| Repository | PASS | Tách 4 repository + `AppException` thống nhất |
| Provider | PASS | Giữ `ChangeNotifier`, giảm tải logic lưu trữ/HTTP/sync |
| Sync engine | PASS | Queue chi tiết, batch `<= 500`, backoff retry, 401/422, tombstone, conflict-safe merge |
| Backend | PASS (Code & Syntax) | Migration + Controllers + Models hoàn chỉnh, `php -l` pass 7/7 file; chưa chạy `artisan test` do máy cài PHP 8.2.12 (< 8.4.1) |
| Security | PASS (Static review) | Giữ `auth:sanctum`, `user_id` scoping, `destroy` kiểm tra quyền sở hữu 404 |
| Flutter tests | PASS | `flutter analyze` (0 issues), `flutter test` (`14/14` passed) |
| Laravel tests | CHƯA CHẠY | Bị chặn bởi phiên bản PHP trên máy (8.2.12 vs yêu cầu >= 8.4.1 của `vendor`) |
| Regression | PASS (Automated) | `widget_test.dart` pass 2/2; chưa chạy kiểm thử thủ công trên Chrome/Android với server thật |

---

## 8. Giới hạn còn tồn tại & Việc cần làm ở GĐ2
- **Giới hạn**: Cần chạy `php artisan migrate` và `php artisan test` trên môi trường có PHP `>= 8.4.1` (hoặc cập nhật PHP trong XAMPP/Laragon) để xác nhận runtime backend.
- **Chuẩn bị cho GĐ2 (Exercise Library & Workout Engine)**: Dựa trên `WorkoutRepository` và `docs/g1_2_future_data_contracts.md`, GĐ2 sẽ mở rộng thư viện bài tập, màn hình tập luyện trực tiếp (`ActiveWorkout`), nhiều bài tập/nhiều set trong một buổi và lưu kỷ lục cá nhân.
