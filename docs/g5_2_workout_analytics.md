# GĐ5 – Workout Analytics (`g5_2_workout_analytics.md`)

## 1. Công thức & Quy tắc tính toán (`ProgressAnalyticsService`)
- **Tập buổi tập hợp lệ**: Chỉ xét `WorkoutSession` có `!isDeleted && status == WorkoutStatus.completed`.
- **Training Volume**:
  - Sử dụng `WorkoutSession.totalVolume` → `WorkoutExerciseLog.totalVolume` → `SetLog.volume`.
  - `SetLog.volume = (completed && weightKg > 0 && reps > 0) ? weightKg * reps : 0.0`.
  - Cardio (`exerciseType == 'Cardio'`) luôn trả `0.0`.
  - Bodyweight có `weightKg == 0` tự động trả `0.0` (không tự gán cân nặng cơ thể thành mức tạ).
- **Sets & Reps & Exercises**:
  - `totalCompletedSets`: đếm các `SetLog` có `completed == true`.
  - `totalReps`: tổng `reps` của các `SetLog` đã hoàn thành.
  - `uniqueExercisesCount`: số lượng bài tập khác nhau (theo `exerciseId` / `exerciseName`) đã thực hiện trong khoảng lọc.
- **Muscle Group Frequency**:
  - Đếm tần suất theo `muscleGroup` chính từ `session.exercises` (tối đa 1 lần/nhóm cơ/buổi). Không tự suy luận nhóm cơ phụ.
- **Workout Consistency**:
  - Số ngày tập trong tuần hiện tại, tỷ lệ hoàn thành `weeklyGoal`, số tuần có tập, và `weeklyStreak` (chuỗi tuần liên tiếp theo lịch Việt Nam có `>= 1` buổi hoàn thành).
