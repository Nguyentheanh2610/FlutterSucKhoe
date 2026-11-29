# Ghi chú triển khai FitTrack VN

## Luồng xác thực
Flutter gọi `POST /register` hoặc `/login`; Laravel trả `token` Sanctum và `user`. Token được lưu trong flutter_secure_storage. Mọi request riêng tư dùng `Authorization: Bearer <token>`. Đăng xuất thu hồi token phía máy chủ và xóa token trên máy.

## Luồng offline-first
Khi ghi buổi tập/chỉ số: tạo UUID phía thiết bị -> lưu SharedPreferences -> thêm item vào `fittrack_pending_sync_v1` -> thử gửi `/sync`. Nếu mất mạng/lỗi, hàng đợi vẫn còn. Khi connectivity báo có mạng, app thử gửi lại. Backend dùng unique key `(user_id, client_id)` để request gửi lặp không tạo bản ghi trùng.

## Cấu trúc dữ liệu MySQL
- users: Laravel users, id, name, email, password, timestamps.
- workouts: id, user_id, client_id, title, category, started_at, ended_at, duration_minutes, sets JSON, timestamps.
- health_metrics: id, user_id, client_id, type, value decimal, unit, recorded_at, timestamps.

## An toàn và riêng tư
- Mật khẩu được Laravel Hash băm; không lưu mật khẩu trong Flutter.
- Token đặt trong secure storage.
- API dùng auth:sanctum và truy vấn luôn giới hạn user_id.
- Khi triển khai Internet phải bật HTTPS, APP_DEBUG=false, APP_KEY hợp lệ, giới hạn request và sao lưu database.
- Số đo cơ thể là dữ liệu cá nhân; chỉ thu thập dữ liệu cần thiết, cung cấp chính sách quyền riêng tư và chức năng xóa tài khoản/dữ liệu trước khi phát hành.

## Kiểm thử nghiệm thu
1. Đăng ký email mới thành công; email trùng bị từ chối.
2. Đăng nhập sai mật khẩu bị từ chối; đúng mật khẩu nhận token.
3. Mở lại app giữ phiên đăng nhập; đăng xuất thu hồi token.
4. Ghi buổi tập offline vẫn thấy trong lịch sử và hàng đợi tăng.
5. Bật mạng, hàng đợi được gửi; gửi lại cùng client_id không tạo bản ghi trùng.
6. Hai tài khoản không đọc được dữ liệu của nhau.
7. Biểu đồ 7 ngày phản ánh đúng phút tập theo ngày.
8. Bật nhắc lịch và cấp quyền hệ điều hành thì nhận thông báo theo lịch; tắt thì không còn lịch nhắc.
