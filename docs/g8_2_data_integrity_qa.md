# GĐ8.2 – Data Integrity & Offline-First QA (`g8_2_data_integrity_qa.md`)

## 1. Account Isolation & LocalStore
- Toàn bộ dữ liệu (`sessions`, `metrics`, `templates`, `active_workout`, `training_profile`, `training_plans`, `sleep_records`, `wellness_checkins`, `assistant_messages`, `gamification_state`, `notification_prefs`, `notification_history`, `sync_queue`) đều được lưu theo namespace `fittrack_u_${accountId}_*` (và `guest`).
- Kiểm chứng qua `local_store_test.dart`, `sync_and_repository_test.dart`, `g7_gamification_test.dart` và `g8_regression_test.dart`: chuyển tài khoản hoặc đăng xuất không rò rỉ dữ liệu và giữ nguyên `pending` queue của tài khoản cũ.

## 2. Offline-First & Sync Integrity
- Tạo/sửa/xóa workout offline lưu local và xếp hàng đợi `SyncQueueItem` với `client_id` + tombstone `deletedAt`.
- Xử lý 401/403 (dừng sync yêu cầu đăng nhập lại), 422 (đánh dấu failed, không retry vô hạn), conflict resolution và concurrent queue update.
- **Cập nhật GĐ8**: `FitTrackProvider.syncNow()` nay gọi `_reconcileGamification(recordHighlight: false)` sau khi kéo dữ liệu từ server để XP/Huy hiệu đồng bộ ngay với dữ liệu mới.
