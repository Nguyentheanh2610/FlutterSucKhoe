# GĐ3 – Adaptive Plan Engine (`lib/services/adaptive_plan_engine.dart`)

## 1. Liên kết Tiến độ Thực tế (`calculateProgress`)
- Chỉ tính các `WorkoutSession` có `status == WorkoutStatus.completed` và `!isDeleted`.
- Khớp buổi tập hoàn thành theo `completedSessionId` hoặc theo ngày thứ trong tuần Việt Nam (`UTC+7`) + tiêu đề/loại hình.
- Tổng hợp: `completedThisWeek`, `missedThisWeek`, `restDaysThisWeek`, `weeklyCompletionRate`, `totalCompletedInPlan`, `totalMinutesInPlan`, `totalSetsInPlan`, `totalVolumeInPlan`, `streakWeeks` và thông điệp đánh giá tiếng Việt.

## 2. Quy tắc Sinh Đề xuất (`evaluateRecommendations`)
Không dùng AI API, không tạo thông báo giả; chỉ sinh `PlanRecommendation` khi có căn cứ từ dữ liệu thật:
1. **Bỏ lỡ >= 2 buổi trong tuần** (`reduceDays`, ưu tiên `high`): Đề xuất giảm 1 buổi/tuần nếu `daysPerWeek > 2`.
2. **Nghỉ tập >= 10 ngày** (`resumeLight`, ưu tiên `medium`): Đề xuất quay lại nhẹ nhàng (giảm số hiệp/thời lượng), không dồn bù buổi đã lỡ.
3. **Duy trì >= 2 tuần liên tiếp và >= 4 buổi hoàn thành** (`increaseDifficulty`, ưu tiên `low`): Đề xuất tăng nhẹ 1 hiệp ở bài chính.
4. **Thay đổi ngày rảnh trong `TrainingProfile`** (`shiftWeekdays`, ưu tiên `medium`): Đề xuất sắp xếp lại các buổi tập vào ngày rảnh mới.

Mọi đề xuất chỉ thay đổi kế hoạch khi người dùng bấm **Áp dụng** (`applyRecommendation`), hoặc có thể bấm **Bỏ qua** (`dismissRecommendation`).
