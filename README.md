# FitTrack VN

Ứng dụng Flutter tiếng Việt để ghi buổi tập, theo dõi chỉ số sức khỏe, đặt mục tiêu tuần và xem tiến độ. Dữ liệu được lưu trên thiết bị trước; khi đăng nhập và có mạng, ứng dụng đồng bộ với Laravel API và MySQL.

## Chạy trên Windows

### Chuẩn bị một lần

- Cài Flutter SDK, PHP và Composer.
- Mở XAMPP Control Panel và bật **MySQL**. Apache không cần thiết khi dùng máy chủ phát triển Laravel.
- Tại phpMyAdmin (`http://localhost/phpmyadmin`), tạo database:

  ```sql
  CREATE DATABASE IF NOT EXISTS fittrack_vn
  CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci;
  ```

- Mở `backend/fittrack-api/.env`. Đảm bảo chỉ có một dòng `DB_CONNECTION` và cấu hình như sau:

  ```env
  DB_CONNECTION=mysql
  DB_HOST=127.0.0.1
  DB_PORT=3306
  DB_DATABASE=fittrack_vn
  DB_USERNAME=root
  DB_PASSWORD=
  ```

- Trong terminal ở `backend/fittrack-api`, tạo/cập nhật các bảng:

  ```powershell
  & "C:\xampp\php\php.exe" artisan migrate
  ```

### Mỗi lần chạy

Mở hai terminal PowerShell trong VS Code.

**Terminal 1 — Laravel API** (giữ terminal mở):

```powershell
cd "D:\theo dõi sức khoẻ\backend\fittrack-api"
& "C:\xampp\php\php.exe" artisan serve --host=127.0.0.1 --port=8000
```

Đợi dòng `Server running on http://127.0.0.1:8000`.

**Terminal 2 — Flutter web:**

```powershell
cd "D:\theo dõi sức khoẻ"
flutter pub get
flutter run -d chrome
```

Trong ứng dụng, đăng ký tài khoản trước rồi đăng nhập. `flutter pub get` thường chỉ cần chạy lại khi dependencies thay đổi.

## URL API theo thiết bị

`lib/services/api_service.dart` tự chọn địa chỉ:

- Chrome trên cùng máy: `http://127.0.0.1:8000/api`
- Android Emulator: `http://10.0.2.2:8000/api`
- iOS Simulator/macOS/Windows/Linux: `http://127.0.0.1:8000/api`
- Điện thoại thật: sửa `baseUrl` sang địa chỉ IPv4 LAN của máy chạy Laravel; điện thoại và máy tính phải cùng mạng.

HTTP chỉ phù hợp phát triển cục bộ. Triển khai thật cần HTTPS, cấu hình bảo mật, sao lưu và giám sát.

## Chức năng hiện có

- Đăng ký, đăng nhập, đăng xuất bằng Laravel Sanctum.
- Ghi buổi tập và các set; chỉnh sửa buổi tập từ Lịch tập.
- Ghi và chỉnh sửa cân nặng, chiều cao, nhịp tim nghỉ.
- Mục tiêu tuần, chọn ngày tập dự kiến, lịch sử tập và biểu đồ tiến độ.
- Lưu cục bộ trước, xếp dữ liệu chờ đồng bộ khi kết nối chưa sẵn có.
- Nhắc lịch cục bộ trên nền tảng được hỗ trợ; nhắc lịch không khả dụng trên Chrome.

## Giới hạn

Đây là bản phát triển/MVP. Chưa có xác minh email, quên mật khẩu, refresh token, xóa bản ghi đồng bộ an toàn, lịch nhắc trên máy chủ hoặc triển khai production. Kế hoạch ngày tập hiện lưu trên thiết bị. Ứng dụng không chẩn đoán bệnh.
