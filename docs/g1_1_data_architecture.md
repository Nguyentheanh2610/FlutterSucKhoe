# Kiến trúc Dữ liệu GĐ1 (Data Architecture)

## 1. Nguyên tắc Thiết kế Model

1. **Tương thích ngược JSON cũ**: Các `fromJson` phải đọc được dữ liệu đã lưu trước GĐ1 (khi chưa có `createdAt`, `updatedAt`, `syncStatus`, `version`, `deletedAt`, `accountId`).
2. **ID ổn định**: Dùng UUID v4 sinh ở client làm `id` (`client_id` trên Laravel).
3. **Độc lập UI**: Các model trong `lib/models/` không import `flutter/material.dart` hay widget.
4. **An toàn kiểu & null**: Ép kiểu an toàn từ JSON (`num` -> `double`/`int`), cung cấp giá trị mặc định hợp lý khi thiếu trường cũ.

---

## 2. Quy tắc Thời gian (Date & Time Rules)

- **Lưu trữ & Truyền tải**: Tất cả timestamp nghiệp vụ (`startedAt`, `endedAt`, `recordedAt`, `createdAt`, `updatedAt`, `deletedAt`) được chuẩn hóa sang **UTC** (`toUtc().toIso8601String()`) khi serialize sang JSON/gửi API.
- **Khởi tạo & Parse**: Khi parse từ ISO 8601 string, giữ nguyên thông tin timezone và chuyển về `.toUtc()` nếu cần so sánh; khi hiển thị trên UI sử dụng giờ địa phương / `Asia/Ho_Chi_Minh`.
- **Ranh giới ngày/tuần/tháng**: Tiện ích `DateTimeUtils` (`lib/core/date_time_utils.dart`) chuẩn hóa việc tính đầu ngày, đầu tuần (Thứ 2, 00:00:00) theo múi giờ Việt Nam (`UTC+7`) để tránh lệch ngày khi chạy trên thiết bị ở múi giờ khác.

---

## 3. Cấu trúc các Model GĐ1 (`lib/models/fitness_models.dart`)

### `SyncStatus` (enum)
- `pending`: Đang chờ đồng bộ lên server.
- `synced`: Đã đồng bộ với server.
- `failed`: Đồng bộ thất bại (ví dụ lỗi validation 422 từ server).
- `conflict`: Phát hiện xung đột phiên bản cần giữ nguyên để xử lý.

### `Exercise`
- `id` (`String`), `name` (`String`), `category` (`String`), `muscleGroup` (`String`), `description` (`String`).

### `SetLog`
- `setNumber` (`int`), `weightKg` (`double`), `reps` (`int`), `completed` (`bool`).

### `WorkoutSession`
- Trường nghiệp vụ cũ: `id`, `title`, `category`, `startedAt`, `endedAt`, `durationMinutes`, `sets`.
- Trường nền tảng GĐ1:
  - `accountId` (`String?`): ID tài khoản sở hữu dữ liệu trên thiết bị (`legacy` hoặc `<userId>`).
  - `createdAt` (`DateTime`): mặc định `startedAt` nếu đọc từ JSON cũ.
  - `updatedAt` (`DateTime`): mặc định `endedAt ?? startedAt` nếu đọc từ JSON cũ.
  - `deletedAt` (`DateTime?`): hỗ trợ soft-delete / tombstone.
  - `syncStatus` (`SyncStatus`): mặc định `SyncStatus.synced` hoặc `pending` tùy ngữ cảnh.
  - `version` (`int`): mặc định `1`, tăng mỗi lần chỉnh sửa cục bộ.

### `HealthMetric`
- Trường nghiệp vụ cũ: `id`, `type`, `value`, `unit`, `recordedAt`.
- Trường nền tảng GĐ1: `accountId`, `createdAt`, `updatedAt`, `deletedAt`, `syncStatus`, `version`.

### `SyncQueueItem` (`lib/models/sync_models.dart`)
- `queueId` (`String`): UUID của mục hàng đợi.
- `entityType` (`String`): `'workout'` | `'metric'`.
- `entityId` (`String`): ID của bản ghi.
- `operation` (`SyncOperation`): `create` | `update` | `delete`.
- `payload` (`Map<String, dynamic>`): dữ liệu chuẩn hóa gửi API.
- `accountId` (`String`): ID tài khoản sở hữu.
- `createdAt` (`DateTime`)
- `retryCount` (`int`)
- `lastAttemptAt` (`DateTime?`)
- `lastError` (`String?`)
- `status` (`SyncQueueStatus`): `pending` | `inProgress` | `failed` | `conflict`.

---

## 4. Phân tách Dữ liệu theo Tài khoản (Account Isolation)

- Mỗi tài khoản sau khi đăng nhập có `accountId = user['id'].toString()`.
- Key lưu trữ trong `SharedPreferences` được namespace theo `accountId`, ví dụ:
  - `fittrack_u_<accountId>_sessions`
  - `fittrack_u_<accountId>_metrics`
  - `fittrack_u_<accountId>_pending_sync`
  - `fittrack_u_<accountId>_weekly_goal`
  - `fittrack_u_<accountId>_planned_weekdays`
  - `fittrack_u_<accountId>_user_name`
  - `fittrack_u_<accountId>_reminder_enabled`
- **Bảo toàn dữ liệu cũ (Storage Migration v1 -> v2)**:
  - Khi nâng cấp từ bản cũ (chưa có `fittrack_storage_version`), `StorageMigrator` kiểm tra các key cũ (`fittrack_sessions_v1`, `fittrack_metrics_v1`, ...).
  - Nếu tồn tại dữ liệu cũ, không xóa ngay mà sao chép sang vùng `guest` (hoặc tài khoản đang khôi phục phiên đầu tiên nếu chưa có dữ liệu) và chỉ đánh dấu `fittrack_storage_version = 2` sau khi ghi thành công.
  - Khi người dùng đăng xuất, dữ liệu cục bộ và `pending_sync` của tài khoản đó vẫn được giữ nguyên dưới namespace của tài khoản đó, không bị xóa và không hiển thị cho tài khoản khác.
