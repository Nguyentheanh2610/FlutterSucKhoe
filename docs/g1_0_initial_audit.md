# Báo cáo Khảo sát Hiện trạng (GĐ1 – Initial Audit)

Ngày khảo sát: 2026-11-30  
Workspace: `c:\Flutter PJ\fluttersuckhoe`  
Nhánh Git: `main` (commit gốc `a38b797 first commit`, thay đổi chưa commit trước khi bắt đầu: `pubspec.lock` do chạy `flutter pub get`).

---

## 1. Môi trường & Hiện trạng Kiểm thử Baseline

| Thành phần | Công cụ / Phiên bản | Kết quả baseline |
|---|---|---|
| Flutter SDK | `3.47.8` (channel stable), Dart `3.13.7` | Sẵn sàng |
| `flutter pub get` | `pubspec.yaml` (`fittrack_vn` `1.1.0+2`) | Thành công (exit code 0) |
| `flutter analyze` | Dart analyzer + `flutter_lints ^4.0.0` | `No issues found!` |
| `flutter test` | `test/widget_test.dart` | `2/2` tests passed |
| PHP / Laravel | `C:\xampp\php\php.exe` là PHP `8.2.12`; `composer.json` yêu cầu `^8.3`, `vendor/composer/platform_check.php` yêu cầu `>= 8.4.1` | Không thể chạy `php artisan` / `phpunit` trên máy hiện tại do thiếu PHP >= 8.4.1 |

---

## 2. Kiến trúc & Cấu trúc Thư mục Hiện tại

### Flutter (`lib/`)
- `lib/main.dart`: Khởi tạo `FitTrackProvider` và `AuthService(ApiService())`, gọi `fitTrack.load()`, `auth.restore()`, cấu hình `MaterialApp` và chuyển đổi giữa `AuthScreen` và `AppShell`.
- `lib/models/fitness_models.dart`: Chứa 4 model `Exercise`, `SetLog`, `WorkoutSession`, `HealthMetric`.
- `lib/data/local_store.dart`: Wrapper quanh `SharedPreferences` với các key cố định (`fittrack_sessions_v1`, `fittrack_metrics_v1`, `fittrack_weekly_goal_v1`, `fittrack_user_name_v1`, `fittrack_pending_sync_v1`, `fittrack_reminder_enabled_v1`, `fittrack_planned_weekdays_v1`).
- `lib/providers/fittrack_provider.dart`: `ChangeNotifier` đảm nhiệm cả state UI, gọi `LocalStore`, gọi `ApiService`, quản lý hàng đợi sync và lắng nghe `connectivity_plus`.
- `lib/services/api_service.dart`: `Dio` client gọi tới `http://127.0.0.1:8000/api` (Web/Desktop) hoặc `http://10.0.2.2:8000/api` (Android Emulator).
- `lib/services/auth_service.dart`: Quản lý token qua `FlutterSecureStorage` (`fittrack_token`), đăng nhập/đăng ký/đăng xuất/khôi phục phiên.
- `lib/services/notification_service.dart`: Nhắc lịch tập hằng ngày lúc 18:00 theo múi giờ `Asia/Ho_Chi_Minh`.
- `lib/screens/`: `auth_screen.dart`, `app_shell.dart`, `home_screen.dart`, `workout_screen.dart`, `calendar_screen.dart`, `progress_screen.dart`, `profile_screen.dart`.

### Laravel (`backend/fittrack-api/`)
- `routes/api.php`: `/register`, `/login` (public); `/logout`, `/me`, `/workouts` (`index, store, show, destroy`), `/metrics` (`index, store, destroy`), `/sync` (bảo vệ bằng `auth:sanctum`).
- `app/Http/Controllers/Api/`: `AuthController`, `WorkoutController`, `MetricController`, `SyncController`.
- `app/Models/`: `User`, `Workout`, `HealthMetric`.
- `database/migrations/`: `users`, `workouts`, `health_metrics`, `personal_access_tokens`.
- `tests/Feature/Api/SyncControllerTest.php`: Đã có test cơ bản cho auth, validation, idempotency, user isolation, pagination.

---

## 3. Luồng Dữ liệu, Đăng nhập & Đồng bộ Hiện tại

1. **Luồng đăng nhập**: `AuthScreen` → `AuthService.signIn/signUp` → `ApiService.login/register` → lưu token vào `FlutterSecureStorage` → gán token vào `Dio` → gọi `FitTrackProvider.syncNow()`. Khi mở app, `AuthService.restore()` đọc token từ secure storage và gọi `/me`; nếu lỗi mạng vẫn giữ phiên cục bộ, chỉ `signOutLocal()` khi gặp 401/403.
2. **Luồng dữ liệu offline-first**: Người dùng tạo/sửa buổi tập hoặc chỉ số → `FitTrackProvider` cập nhật list in-memory → lưu `LocalStore` (`SharedPreferences`) → thêm `{'type': ..., 'data': ...}` vào `fittrack_pending_sync_v1` → gọi `syncNow()`.
3. **Luồng đồng bộ**: `syncNow()` kiểm tra `Connectivity`, lấy tối đa 500 items từ `fittrack_pending_sync_v1` gửi `POST /api/sync`, xóa item đã gửi khỏi queue, sau đó gọi `GET /api/workouts` và `GET /api/metrics` (có pagination `per_page=100`), merge theo `id`/`client_id` và ghi lại vào `LocalStore`.

---

## 4. Các Lỗi, Rủi ro & Vấn đề Cần Giải quyết trong GĐ1

1. **Rò rỉ / trộn lẫn dữ liệu giữa các tài khoản trên cùng thiết bị**:
   - `LocalStore` dùng các key toàn cục không gắn với `accountId`. Khi tài khoản A đăng xuất và tài khoản B đăng nhập, tài khoản B thấy toàn bộ dữ liệu local của A và hàng đợi `fittrack_pending_sync_v1` của A sẽ bị đẩy lên tài khoản B.
2. **Thiếu version hóa & migration dữ liệu local**:
   - Chưa có `fittrack_storage_version`. Nếu thay đổi cấu trúc lưu trữ mà không có migration an toàn sẽ làm mất dữ liệu cũ của người dùng.
3. **Model thiếu metadata đồng bộ & chuẩn hóa thời gian**:
   - `WorkoutSession` và `HealthMetric` thiếu `createdAt`, `updatedAt`, `syncStatus`, `version`, `deletedAt`, `accountId`.
   - Thời gian chưa chuẩn hóa UTC khi lưu/gửi API và `Asia/Ho_Chi_Minh` khi hiển thị/tính ranh giới ngày/tuần.
4. **Provider quá tải trách nhiệm**:
   - `FitTrackProvider` đang trực tiếp chứa logic JSON, `LocalStore`, `ApiService`, hàng đợi sync và merge dữ liệu. Chưa có tầng `Repository` và `AppException` thống nhất.
5. **Sync Queue thô sơ, thiếu retry/backoff & xử lý xung đột**:
   - Queue item chưa có `queueId`, `operation`, `accountId`, `retryCount`, `lastAttemptAt`, `lastError`, `status`.
   - Không phân biệt lỗi `401/403` (dừng sync, yêu cầu đăng nhập lại), `422` (lỗi dữ liệu, không retry vô hạn), `5xx`/mạng (retry có backoff).
   - Khi fetch từ server, `syncNow()` ghi đè thẳng dữ liệu local mà không so sánh `updatedAt`/`version`.
   - Chưa có cơ chế đồng bộ xóa (tombstone `deletedAt`).
6. **Backend chưa hỗ trợ conflict metadata, soft-delete sync & chi tiết response sync**:
   - Bảng `workouts` và `health_metrics` thiếu `version`, `deleted_at`, `client_updated_at`.
   - `POST /api/sync` chỉ trả `accepted` count, chưa trả danh sách `acceptedIds`, `rejected`, `conflicts`.
7. **Race condition khi ghi `SharedPreferences`**:
   - Nhiều thao tác bất đồng bộ đọc-sửa-ghi cùng lúc có thể ghi đè lẫn nhau do thiếu cơ chế tuần tự hóa (write lock).

---

## 5. Thành phần Cần Giữ nguyên & File Dự kiến Sửa/Tạo

### Giữ nguyên
- Toàn bộ UI 5 tab chính (`HomeScreen`, `WorkoutScreen`, `CalendarScreen`, `ProgressScreen`, `ProfileScreen`), `AuthScreen`, `AppShell`, `NotificationService`.
- `Provider` (`ChangeNotifier`), `SharedPreferences`, `Dio`, `FlutterSecureStorage`, `connectivity_plus`.
- Các endpoint API hiện có (`/register`, `/login`, `/logout`, `/me`, `/workouts`, `/metrics`, `/sync`) và khả năng tương thích ngược JSON cũ.

### Kiến trúc mục tiêu GĐ1
```
UI (Screens)
  ↓
FitTrackProvider (ChangeNotifier - UI State)
  ↓
Repositories (WorkoutRepository, HealthMetricRepository, UserPreferencesRepository, SyncRepository)
  ↓
Data Sources (LocalStore + StorageMigrator | ApiService)
```
