# Hướng dẫn Migration Dữ liệu GĐ1 (Migration Guide)

## 1. Local Storage Migration (`SharedPreferences`: v1 → v2)

### Mục tiêu
Chuyển đổi từ các key toàn cục ở bản 1.1.0 (`fittrack_sessions_v1`, `fittrack_metrics_v1`, `fittrack_pending_sync_v1`, ...) sang cấu trúc có version (`fittrack_storage_version = 2`) và phân tách theo `accountId` (`fittrack_u_<accountId>_<suffix>`).

### Quy trình An toàn trong `LocalStore.ensureInitialized()`
1. Đọc `fittrack_storage_version` (mặc định `1` nếu chưa có).
2. Nếu `version < 2`:
   - Kiểm tra sự tồn tại của các key v1.
   - Đọc và parse từng danh sách sang model GĐ1 (tự động điền `createdAt`, `updatedAt`, `version = 1`, `syncStatus` mặc định).
   - Ghi bản sao đã chuẩn hóa vào namespace `legacy` (`fittrack_u_legacy_*`).
   - **Không xóa key v1 gốc** trước hoặc sau khi migration để đảm bảo có thể khôi phục nếu cần.
   - Chỉ ghi `fittrack_storage_version = 2` sau khi toàn bộ quá trình ghi thành công.
3. Nếu xảy ra ngoại lệ trong quá trình migration:
   - Ghi nhận lỗi vào `LocalStore.lastMigrationError`.
   - Ném `StorageException` và **không** nâng `fittrack_storage_version`, giữ nguyên dữ liệu cũ.

---

## 2. Database Migration (Laravel / MySQL)

### File migration mới
`backend/fittrack-api/database/migrations/2026_11_30_000001_add_sync_metadata_to_workouts_and_health_metrics.php`

### Thay đổi Schema (Không phá hủy dữ liệu)
Trên cả hai bảng `workouts` và `health_metrics`:
- Thêm `version` (`unsignedInteger`, mặc định `1`).
- Thêm `client_updated_at` (`timestamp`, nullable).
- Thêm `deleted_at` (`softDeletes()`, nullable).
- Thêm composite index `['user_id', 'updated_at']`.

### Lệnh áp dụng trên máy có PHP >= 8.4.1
```powershell
cd backend\fittrack-api
php artisan migrate
```

### Rollback an toàn (`down()`)
Migration có đầy đủ hàm `down()` để xóa index và 3 cột mới (`version`, `client_updated_at`, `deleted_at`) mà không làm mất bảng `workouts` hay `health_metrics`.
> **Lưu ý**: Tuyệt đối không chạy `php artisan migrate:fresh` hoặc `migrate:refresh` trên database đang có dữ liệu thật.
