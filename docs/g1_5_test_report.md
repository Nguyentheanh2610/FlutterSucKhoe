# Báo cáo Kiểm thử GĐ1 (Test Report)

Ngày chạy: 2026-11-30  
Flutter SDK: `3.47.8` / Dart `3.13.7`

---

## 1. Kết quả Kiểm tra Tĩnh (`flutter analyze`)
- Lệnh: `flutter analyze`
- Kết quả: **PASS** — `No issues found! (ran in 27.1s)`

---

## 2. Kết quả Kiểm thử Tự động Flutter (`flutter test`)
- Lệnh: `flutter test`
- Kết quả: **PASS** — `14/14` tests passed (`All tests passed!`).

| File test | Số lượng | Nội dung kiểm thử | Trạng thái |
|---|---:|---|---|
| [models_test.dart](file:///c:/Flutter%20PJ/fluttersuckhoe/test/models_test.dart) | 4 | Tương thích ngược JSON cũ (`WorkoutSession`, `SyncQueueItem`), xử lý null/kiểu số (`HealthMetric`), ranh giới ngày/tuần `Asia/Ho_Chi_Minh` (`DateTimeUtils`) | PASS |
| [local_store_test.dart](file:///c:/Flutter%20PJ/fluttersuckhoe/test/local_store_test.dart) | 3 | Migration v1 → v2 bảo toàn dữ liệu cũ, phân tách dữ liệu theo tài khoản (`user_a`, `user_b`, `guest`), xử lý JSON hỏng an toàn | PASS |
| [sync_and_repository_test.dart](file:///c:/Flutter%20PJ/fluttersuckhoe/test/sync_and_repository_test.dart) | 5 | Local-first offline, chuyển tài khoản không mất pending queue, concurrent queue update, xử lý lỗi 401/422, conflict-safe merge & delete tombstone | PASS |
| [widget_test.dart](file:///c:/Flutter%20PJ/fluttersuckhoe/test/widget_test.dart) | 2 | Regression UI: màn hình đăng nhập khi chưa đăng nhập, chọn loại hoạt động mở đúng biểu mẫu tập luyện | PASS |

---

## 3. Kết quả Kiểm tra Backend Laravel

- **Kiểm tra cú pháp PHP (`php -l`)**: **PASS** (7/7 file đã tạo/chỉnh sửa không có lỗi cú pháp: `Workout.php`, `HealthMetric.php`, `WorkoutController.php`, `MetricController.php`, `SyncController.php`, `2026_11_30_000001_add_sync_metadata_to_workouts_and_health_metrics.php`, `SyncControllerTest.php`).
- **Chạy `php artisan test`**: **CHƯA CHẠY ĐƯỢC** trên môi trường hiện tại.
  - **Lý do**: PHP trên máy (`C:\xampp\php\php.exe`) là phiên bản `8.2.12`, trong khi `backend/fittrack-api/vendor/composer/platform_check.php` yêu cầu PHP `>= 8.4.1`.
  - **Hướng dẫn chạy lại trên môi trường PHP >= 8.4.1**:
    ```powershell
    cd backend\fittrack-api
    php artisan test
    ```

---

## 4. Kiểm thử Thủ công Web / Android
- **Trạng thái**: Chưa chạy phiên bản tương tác trên Chrome hoặc Android Emulator trong phiên làm việc này (do backend Laravel chưa khởi động được trên PHP 8.2.12). Các luồng UI cốt lõi đã được kiểm chứng qua `widget_test.dart`.
