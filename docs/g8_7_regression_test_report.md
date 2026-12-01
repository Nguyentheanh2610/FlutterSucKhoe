# GĐ8.7 – Báo cáo Kiểm thử Hồi quy (`g8_7_regression_test_report.md`)

## 1. Kết quả kiểm thử tự động (sau lần chỉnh sửa cuối cùng)
- **`flutter analyze`**: **PASS** (`No issues found! (ran in 18.7s)`).
- **`flutter test`**: **PASS** (`65/65 tests passed`, bao gồm toàn bộ GĐ2–GĐ8 và UI/UX tests).
- **`C:\php84\php.exe artisan test` (`backend/fittrack-api`)**: **PASS** (`12/12 tests`, `93 assertions`).
- **`C:\php84\php.exe artisan migrate:status`**: **PASS** (10/10 migrations `[Ran]` trên MySQL).

## 2. Các ca kiểm thử hồi quy GĐ8 (`test/g8_regression_test.dart`)
1. Đăng xuất / chuyển tài khoản giữ nguyên `pending` sync queue và cô lập dữ liệu hoàn toàn giữa `acc_1` và `acc_2`.
2. Hoàn thành `ActiveWorkout`, loại trừ `cancelled`, và xóa buổi tập đã tính XP cập nhật nhất quán Analytics & Gamification (`totalCompletedWorkouts` về `0`).
3. `RecoveryStatus.safetyAlert` chặn đề xuất tập luyện từ FitTrack Assistant.
4. `CalendarScreen` mở và lưu dialog sửa buổi tập (`_EditSessionDialog`) không gây lỗi `_dependents.isEmpty`.

## 3. Android Build
- `flutter build apk --debug`: **FAIL** ở bước cuối `:app:packageDebug` do `java.io.IOException: There is not enough space on the disk` (lỗi `:flutter_local_notifications` thiếu `coreLibraryDesugaring` trước đó đã được sửa và biên dịch qua bước kiểm tra metadata).
- `flutter build apk --release`: **NOT RUN** (do ổ đĩa hết dung lượng trống khi đóng gói APK debug).
