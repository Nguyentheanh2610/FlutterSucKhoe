# Kiến trúc Đồng bộ Offline-First (GĐ1 – Sync Architecture)

## 1. Nguyên tắc Cốt lõi
1. **Local-first**: UI luôn đọc dữ liệu từ `LocalStore` (`SharedPreferences`) thông qua `FitTrackProvider` và `Repository`. Mọi thao tác tạo/sửa/xóa đều ghi vào thiết bị trước, không phụ thuộc kết nối Internet.
2. **Account-isolated Queue**: Mỗi mục hàng đợi (`SyncQueueItem`) gắn chặt với `accountId`. Khi chuyển tài khoản hoặc đăng xuất, hàng đợi của tài khoản cũ vẫn được bảo toàn dưới namespace riêng và không bao giờ gửi nhầm lên tài khoản mới.
3. **Batch & Concurrency Safety**: `SyncRepository` gửi tối đa 500 items/batch. Khi cập nhật hàng đợi sau response từ server, `LocalStore.mutateSyncQueue` chỉ xóa các `queueId` đã được server xác nhận (`acceptedIds`), giữ nguyên mọi item mới được người dùng thêm trong lúc HTTP request đang chạy.

---

## 2. Chu kỳ Đồng bộ (`SyncRepository.syncAccount`)

```
1. Kiểm tra Connectivity (chỉ là tín hiệu ban đầu)
   └─ none -> Trả về SyncStateStatus.offline
2. Kiểm tra Bearer token
   └─ rỗng -> Trả về SyncStateStatus.authRequired
3. Đẩy hàng đợi (Push) theo batch <= 500 items đủ điều kiện (không bị failed/conflict và đã qua backoff):
   ├─ Gửi POST /api/sync
   ├─ Parse acceptedIds, rejected, conflicts (tương thích ngược với {'accepted': N})
   ├─ Xóa acceptedIds khỏi queue, cập nhật SyncStatus.synced cho entity tương ứng
   ├─ Đánh dấu rejected -> SyncQueueStatus.failed (không retry vô hạn)
   └─ Đánh dấu conflicts -> SyncQueueStatus.conflict (giữ nguyên dữ liệu để kiểm tra)
4. Kéo dữ liệu từ server (Pull) có phân trang đầy đủ (GET /api/workouts?include_deleted=1, GET /api/metrics?include_deleted=1)
5. Hợp nhất (Conflict-safe Merge):
   ├─ Nếu local đang pending/conflict và local.updatedAt > remote.updatedAt (hoặc local.version > remote.version): giữ bản local.
   ├─ Nếu cả hai cùng sửa và remote mới hơn: đánh dấu SyncStatus.conflict, không âm thầm ghi đè.
   └─ Nếu remote mới hơn và local đã synced (kể cả remote có deleted_at): cập nhật bản local (tombstone).
```

---

## 3. Chiến lược Retry & Xử lý Lỗi

| Tình huống | Hành vi | Trạng thái hiển thị |
|---|---|---|
| Mất mạng / Timeout / 5xx | Tăng `retryCount`, ghi `lastAttemptAt`, áp dụng exponential backoff `min(300s, 2^retryCount * 2s)`. Quá `maxRetryAttempts` (5) chuyển `failed`. | `Đang chờ đồng bộ` / `Chưa thể đồng bộ – sẽ thử lại sau` |
| `401` / `403` | Dừng đồng bộ ngay, giữ nguyên hàng đợi pending. | `Phiên đăng nhập hết hạn – vui lòng đăng nhập lại` |
| `422` (Validation) | Đánh dấu batch hiện tại `SyncQueueStatus.failed`, không retry vô hạn. | Thông báo lỗi dữ liệu tiếng Việt |
| Conflict phiên bản | Server trả về trong `conflicts[]`; client đánh dấu `SyncStatus.conflict`, bảo toàn cả hai phiên bản. | `Có N mục xung đột phiên bản cần kiểm tra` |

---

## 4. Đồng bộ Xóa (Tombstone)
- Khi xóa mềm ở client (`softDeleteSession` / `softDeleteMetric`), bản ghi được gán `deletedAt` (UTC), tăng `version` và đẩy `operation: delete` vào hàng đợi.
- Khi xóa qua API hoặc đồng bộ lên server, Laravel dùng `SoftDeletes` (`deleted_at`) và tăng `version`.
- Client fetch với `?include_deleted=1` để nhận biết bản ghi đã xóa trên thiết bị khác và giữ trạng thái `deletedAt` ở local, tránh bản ghi tự xuất hiện lại.
