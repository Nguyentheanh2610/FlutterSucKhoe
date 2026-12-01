# GĐ8.3 – Backend & API Integration QA (`g8_3_backend_integration_qa.md`)

## 1. Kiểm tra Laravel Backend (`backend/fittrack-api`)
- **Migrations**: `C:\php84\php.exe artisan migrate:status` xác nhận 10/10 migrations ở trạng thái `[Ran]` trên MySQL.
- **Automated Tests**: `C:\php84\php.exe artisan test` đạt **12/12 tests PASSED** (`93 assertions`, `10.09s`).
- **Bảo mật & Contract**:
  - Sanctum bảo vệ toàn bộ endpoint đồng bộ; request không có token trả `401`.
  - Dữ liệu gắn với `auth()->user()->id`, không tin `account_id` từ client; request sai schema trả `422`.
- **Giới hạn kiểm chứng**: Live API E2E trực tiếp từ app Flutter tới server Laravel đang chạy chưa được thực hiện trong phiên này (chỉ kiểm chứng qua Laravel Feature tests và Flutter mocked sync tests).
