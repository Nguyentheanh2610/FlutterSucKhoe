# GĐ6 – Progress & Recovery Assistant (`g6_4_progress_and_recovery_assistant.md`)

## 1. Phân tích tiến độ (`_handleProgress`, `_handleWeightAnalysis`)
- Tái sử dụng 100% `ProgressAnalyticsService` và `ProgressInsightEngine` của GĐ5.
- Chỉ tính `WorkoutSession` có `status == WorkoutStatus.completed && !isDeleted`.
- Khi `< 2` buổi tập hoàn thành hoặc `< 2` bản ghi cân nặng trong 30 ngày, thông báo rõ chưa đủ dữ liệu để đánh giá xu hướng.

## 2. Phân tích phục hồi, giấc ngủ & bỏ lỡ lịch (`_handleRecovery`, `_handleSleepAnalysis`, `_handlePlanAndMissed`)
- Giải thích trực tiếp kết quả `RecoveryEngine` và dữ liệu `SleepRecord` tự ghi nhận (không chẩn đoán bệnh, không kê đơn thuốc).
- Khi bỏ lỡ buổi tập, dùng `AdaptivePlanEngine.resolveWeeklyStatuses` và `calculateProgress` để giải thích các phương án (giữ nguyên lịch và tập tiếp, chuyển ngày trống, giảm nhẹ khối lượng), tuyệt đối không tự động thay đổi `TrainingPlan` hay dồn 2 buổi vào 1 ngày.
