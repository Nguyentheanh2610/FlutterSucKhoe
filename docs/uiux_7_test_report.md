# Báo cáo Kiểm thử UI/UX Redesign – FitTrack VN

## 1. Kết quả kiểm tra tự động (sau lần chỉnh sửa cuối cùng)

### 1.1. Phân tích tĩnh (`flutter analyze`)
- **Trạng thái**: PASS (`Command exited with code 0`)
- **Kết quả**: `No issues found! (ran in 8.6s)`

### 1.2. Kiểm thử đơn vị & Widget (`flutter test`)
- **Trạng thái**: PASS (`Command exited with code 0`)
- **Tổng số test**: **34/34 PASSED** (`+34: All tests passed!`)
- **Phân bổ theo file kiểm thử**:
  - `test/g2_workout_engine_test.dart`: 3/3 PASSED (Exercise library, Workout builder/templates/active workout, Volume rules)
  - `test/g3_acceptance_checklist_test.dart`: 1/1 PASSED (12/12 hạng mục nghiệm thu GĐ3)
  - `test/g3_smart_plan_test.dart`: 5/5 PASSED (Models, SmartPlanGenerator, Weekly Schedule, Adaptive Engine, Offline Flow)
  - `test/g4_recovery_test.dart`: 6/6 PASSED (SleepRecord, WellnessRepository, RecoveryEngine, Training Plan Integration)
  - `test/local_store_test.dart`: 3/3 PASSED (Migration v1→v2, Account isolation, Corrupted JSON safety)
  - `test/models_test.dart`: 4/4 PASSED (Backward compatibility, DateTimeUtils UTC+7)
  - `test/sync_and_repository_test.dart`: 6/6 PASSED (Offline queue, Account switch, Concurrency, 401/403/422, Tombstone, Two-way sync)
  - `test/uiux_redesign_test.dart`: 3/3 PASSED
    - `HomeScreen` hiển thị đúng CTA tạo kế hoạch và responsive ở màn hình hẹp 360px (không tràn `RenderFlex`)
    - `ProfileScreen` hiển thị Hồ sơ cơ thể gọn, Huyết áp tổng hợp & cập nhật Chiều cao không tạo bản ghi trùng
    - `CalendarScreen` hiển thị thanh 7 ngày tuần và `ProgressScreen` chuyển đổi 4 section
  - `test/widget_test.dart`: 3/3 PASSED
    - Màn hình đăng nhập hiển thị đúng khi chưa đăng nhập
    - Nhấn loại hoạt động trên `HomeScreen` mở biểu mẫu với đúng loại tập
    - Thêm cân nặng ở `ProfileScreen` không gây lỗi `_dependents.isEmpty`

## 2. Các lỗi phát hiện và đã xử lý trong quá trình kiểm thử UI/UX
1. **`HomeScreen` RenderFlex overflow ở màn hình hẹp 360px**: `Row` tiêu đề "Mục tiêu tuần này" + số buổi bị tràn khi font test (Ahem) hoặc cỡ chữ lớn. Đã bọc text tiêu đề bằng `Expanded` với `TextOverflow.ellipsis`.
2. **`widget_test.dart` `scrollUntilVisible` trong `AppShell`**: Do `AppShell` dùng `IndexedStack` chứa đồng thời 5 `Scrollable`, `scrollUntilVisible` cần truyền rõ `scrollable: find.byType(Scrollable).first` và `find.descendant(of: find.byType(HomeScreen), matching: find.text('Chạy bộ'))`.

## 3. Chưa kiểm chứng trong phiên này
- Kiểm thử thủ công trực tiếp trên thiết bị thật iOS/Android hoặc trình duyệt Chrome Web sau lượt sửa UI/UX cuối cùng (chỉ mới xác minh qua `flutter analyze` và `flutter test` widget/unit tests).
