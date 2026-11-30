# GĐ3 – Data Foundation (`TrainingProfile`, `TrainingPlan`, `PlanRecommendation`)

## 1. Các Model Mới (`lib/models/training_plan_models.dart`)
- **`TrainingGoal`** (6 mục tiêu): `muscleGain`, `fatLoss`, `endurance`, `generalFitness`, `maintenance`, `strength` (kèm tên và mô tả tiếng Việt).
- **`TrainingLevel`**: `beginner`, `intermediate`, `advanced` (map trực tiếp sang `Exercise.level`).
- **`TrainingProfile`**: Lưu mục tiêu, trình độ, tần suất (2–6 ngày/tuần), thời lượng buổi (20–75 phút), danh sách thiết bị, ngày rảnh trong tuần (`1..7`), thông tin bổ sung tùy chọn (`age`, `heightCm`, `weightKg`, `activityLevel`), `updatedAt`, `version`, `syncStatus`.
- **`TrainingPlan`** & **`PlannedWorkout`**: `TrainingPlan` có trạng thái `draft`, `active`, `paused`, `completed`, `archived`. Mỗi `PlannedWorkout` chứa `weekday`, `estimatedMinutes`, `primaryMuscleGroup`, `guidance`, danh sách `WorkoutExerciseLog` (tái sử dụng từ GĐ2), `completedSessionId`, `isSkipped`.
- **`PlanRecommendation`**: Lưu đề xuất điều chỉnh từ `AdaptivePlanEngine` với `priority`, `actionType`, `reason`, `status` (`unread`, `applied`, `dismissed`).

## 2. Lưu trữ & Phân tách Tài khoản (`LocalStore` + `TrainingPlanRepository`)
- Key lưu trong `SharedPreferences` theo namespace `accountId`:
  - `fittrack_u_<accountId>_training_profile`
  - `fittrack_u_<accountId>_training_plans`
  - `fittrack_u_<accountId>_plan_recommendations`
- Khi tạo kế hoạch mới (`saveNewActivePlan`), các kế hoạch `active` cũ tự động chuyển sang `archived` mà không bị ghi đè mất lịch sử.
- Mỗi thay đổi profile/plan được đẩy vào `SyncQueueItem` (`training_profile`, `training_plan`) để đồng bộ qua `SyncRepository`.
