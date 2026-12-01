# GĐ5 – Audit Dữ liệu Progress Intelligence (`g5_0_progress_data_audit.md`)

## 1. Nguồn dữ liệu thực tế đã kiểm tra

### 1.1. `WorkoutSession` (`lib/models/fitness_models.dart`)
- **Trường cốt lõi**: `id`, `accountId`, `title`, `category`, `startedAt` (UTC), `endedAt` (UTC?), `durationMinutes` (`int`), `status` (`WorkoutStatus`: `completed | incomplete | cancelled`), `notes`, `exercises` (`List<WorkoutExerciseLog>`), `sets` (`List<SetLog>`), `deletedAt` (UTC?), `syncStatus`, `version`.
- **Xác định buổi tập hợp lệ**:
  - Chỉ tính các buổi tập có `!session.isDeleted && session.status == WorkoutStatus.completed`.
  - Loại trừ `WorkoutStatus.cancelled`, `WorkoutStatus.incomplete`, và không tính `ActiveWorkoutState` (buổi tập đang diễn ra chưa kết thúc).
  - **Phát hiện khi audit**: Hiện tại một số getter trong `FitTrackProvider` (`sessionsThisWeek`, `activeDaysThisWeek`, `totalMinutes`, `totalVolume`, `totalSetsCount`, `totalRepsCount`, `muscleGroupFrequency`) chưa lọc `status == WorkoutStatus.completed`. GĐ5 phải dùng tập buổi tập đã lọc hợp lệ (không làm hỏng dữ liệu lưu trữ).
- **Thời lượng tập**: Dùng trực tiếp `durationMinutes` từ `WorkoutSession`, không suy diễn từ `TrainingPlan`.
- **Phân loại loại hình tập luyện (Workout Type Distribution)**:
  - Trên `WorkoutExerciseLog.exerciseType` có 4 giá trị chuẩn: `'Strength'`, `'Cardio'`, `'Bodyweight'`, `'Flexibility'`.
  - Trên `WorkoutSession.category` có các giá trị thực tế: `'Gym'`, `'Tập tại nhà'`, `'Chạy bộ'`, `'Đạp xe'`, `'HIIT'`, `'Mobility'`, hoặc giá trị tự do khác.
  - Quy tắc phân loại không tự đoán sai:
    1. Nếu `session.exercises.isNotEmpty`, xác định loại hình ưu thế của buổi tập theo `exerciseType` của các bài tập trong buổi (`Strength` → `Gym / Strength`, `Cardio` → `Cardio`, `Bodyweight` → `Bodyweight`, `Flexibility` → `Flexibility`).
    2. Nếu `session.exercises.isEmpty`, ánh xạ `session.category`: `'Gym'` → `Gym / Strength`; `'Chạy bộ'` / `'Đạp xe'` / `'Cardio'` / `'HIIT'` → `Cardio`; `'Tập tại nhà'` / `'Bodyweight'` → `Bodyweight`; `'Mobility'` / `'Yoga'` / `'Flexibility'` → `Flexibility`; các giá trị không xác định khác → `'Khác'`.
- **Tính Volume, Sets, Reps**:
  - `SetLog.volume`: `(completed && weightKg > 0 && reps > 0) ? weightKg * reps : 0.0`.
  - `WorkoutExerciseLog.totalVolume`: trả `0.0` nếu `isCardio` (`exerciseType == 'Cardio'`); ngược lại cộng `SetLog.volume` (do đó Bodyweight với `weightKg == 0` tự động có volume `0.0`, không tự gán cân nặng cơ thể thành tạ).
  - `WorkoutSession.totalVolume`, `totalCompletedSets`, `totalReps`: sử dụng trực tiếp getter chuẩn của `WorkoutSession` trên các buổi `completed`.
- **Tần suất nhóm cơ (Muscle Group Frequency)**:
  - Chỉ tính từ các `WorkoutSession` có `status == WorkoutStatus.completed && !isDeleted`.
  - Lấy `ex.muscleGroup` (nhóm cơ chính) từ `session.exercises` (mỗi buổi tính tối đa 1 lần cho mỗi nhóm cơ chính có ít nhất 1 hiệp hoàn thành hoặc thuộc buổi đã hoàn thành; không tự suy luận `secondaryMuscles` nếu không có). Nếu `session.exercises` rỗng, không tự gán nhóm cơ từ `category` thành nhóm cơ giả (chỉ thống kê bài tập có dữ liệu nhóm cơ thực tế, hoặc tách rõ nếu cần).

### 1.2. `HealthMetric` (`lib/models/fitness_models.dart`, `HealthMetricRepository`)
- **Trường cốt lõi**: `id`, `accountId`, `type` (`'Cân nặng'`, `'Chiều cao'`, `'Nhịp tim nghỉ'`, `'Huyết áp tâm thu'`, `'Huyết áp tâm trương'`), `value` (`double`), `unit`, `recordedAt` (UTC), `deletedAt` (UTC?).
- **Quy tắc phân tích**:
  - Tách riêng từng `type` với đúng đơn vị (`kg`, `cm`, `bpm`, `mmHg`). Không ghép các đơn vị khác nhau lên cùng trục.
  - Cần tối thiểu 2 điểm dữ liệu trở lên mới tính chênh lệch/xu hướng; nếu `< 2` điểm, hiển thị trạng thái thiếu dữ liệu, không vẽ đường nối gây hiểu nhầm.

### 1.3. `SleepRecord`, `WellnessCheckIn` & `RecoveryEngine` (`lib/models/recovery_models.dart`, `lib/services/recovery_engine.dart`)
- **SleepRecord**: `date` (`YYYY-MM-DD` theo `Asia/Ho_Chi_Minh`), `bedTime`, `wakeTime`, `durationMinutes` (`int`), `quality` (`1..5`).
- **WellnessCheckIn**: `date` (`YYYY-MM-DD` theo `Asia/Ho_Chi_Minh`), `sleepDurationMinutes?`, `sleepQuality?` (`1..5`), `fatigue?` (`1..5`), `muscleSoreness` (`Map<String, int>` `0..10`), `stress?` (`1..5`), `mood?`, `perceivedRecovery?` (`1..5` enum), `redFlags`.
- **RecoveryEngine**: Giữ nguyên thuật toán `RecoveryEngine.assess(...)` hiện có để đánh giá trạng thái (`Ready`, `Moderate`, `RecoveryNeeded`, `SafetyAlert`, `InsufficientData`) cho từng ngày có dữ liệu trong khoảng lọc.

### 1.4. `TrainingPlan` & `TrainingProfile`
- Dùng để lấy mục tiêu tuần (`weeklyGoal` hoặc số ngày kế hoạch) phục vụ đối chiếu mục tiêu hoàn thành; **không** dùng buổi tập dự kiến trong kế hoạch thay thế cho buổi tập thực tế đã hoàn thành.

### 1.5. Timezone & Account Isolation
- Toàn bộ mốc ngày/tuần dùng `DateTimeUtils` (`Asia/Ho_Chi_Minh`, UTC+7): `startOfVietnamDay`, `startOfVietnamWeek` (Thứ 2 → Chủ nhật), `toVietnamWallClock`, `toVietnamDateString`, `parseVietnamDateOrUtc`.
- Toàn bộ dữ liệu đọc từ `FitTrackProvider` đã được cô lập theo `accountId` thông qua `LocalStore` và các Repository. Không trộn dữ liệu giữa các tài khoản.

## 2. Kết luận sẵn sàng triển khai
- Dữ liệu local hiện có **đủ** để triển khai toàn bộ GĐ5 (Tổng quan, Tập luyện, Cơ thể, Phục hồi, Bộ lọc thời gian, Insight Engine) mà **không** cần thay đổi database schema hay API contract.
