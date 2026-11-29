# FitTrack VN API

Laravel API dùng Laravel Sanctum và MySQL. Các mã nguồn mẫu nằm ở `backend/app`, `backend/routes` và `backend/database/migrations`. Project Laravel dùng để chạy tại `backend/fittrack-api`.

## Khởi động trên Windows/XAMPP

1. Bật **MySQL** trong XAMPP.
2. Tạo database `fittrack_vn` trong phpMyAdmin nếu chưa có.
3. Kiểm tra `backend/fittrack-api/.env` có `DB_CONNECTION=mysql`, `DB_HOST=127.0.0.1`, `DB_PORT=3306`, `DB_DATABASE=fittrack_vn`, `DB_USERNAME=root`, `DB_PASSWORD=`.
4. Tại `backend/fittrack-api`, chạy migration và API:

   ```powershell
   & "C:\xampp\php\php.exe" artisan migrate
   & "C:\xampp\php\php.exe" artisan serve --host=127.0.0.1 --port=8000
   ```

   Giữ cửa sổ API mở khi sử dụng ứng dụng Flutter.

## Routes

- `POST /api/register`, `POST /api/login`
- `POST /api/logout`, `GET /api/me`
- `/api/workouts` và `/api/metrics` — các thao tác đọc/ghi được bảo vệ bằng Bearer token.
- `POST /api/sync` — nhận hàng đợi buổi tập và chỉ số, nhận diện bản ghi theo `client_id`.

API phát triển dùng HTTP cục bộ. Trước khi triển khai lên Internet cần cấu hình HTTPS, CORS theo domain thật, giới hạn truy cập và sao lưu database.
