# GĐ4 – Tích hợp với Smart Training Plan (GĐ3)

## Cơ chế Kiểm tra trước Buổi tập (`recovery_check_dialog.dart`)
- Khi người dùng bấm bắt đầu buổi tập theo kế hoạch từ `HomeScreen`, `TrainingPlanScreen`, hoặc `PlannedWorkoutDetailScreen`, hệ thống gọi `confirmStartPlannedWorkoutWithRecovery`.
- **`Safety Alert`**: Hiển thị cảnh báo đỏ, không cung cấp nút bắt đầu tập.
- **`Moderate` / `Recovery Needed`**: Hiển thị lý do và gợi ý cho người dùng tự chọn: **Tập nhẹ (-1 hiệp)**, **Tập bình thường**, hoặc **Nghỉ hôm nay**.
- **`Insufficient Data`**: Nhắc nhẹ tùy chọn check-in nhanh (có thể bỏ qua để tập ngay).
- **Bảo toàn kế hoạch**: `startPlannedWorkoutWithRecoveryAdjustment(pw, reduceSets: true)` chỉ giảm số hiệp cho phiên `ActiveWorkoutState` đang mở, **không bao giờ tự động sửa `TrainingPlan`** của người dùng.
