# GĐ6 – Audit Kiến trúc & Dữ liệu FitTrack Assistant (`g6_0_assistant_architecture_audit.md`)

## 1. Dữ liệu & Service tái sử dụng từ GĐ1–GĐ5

### 1.1. Lưu trữ & Cô lập tài khoản (`LocalStore`)
- `LocalStore` (`lib/data/local_store.dart`) dùng namespace `fittrack_u_${accountId}_<suffix>` (tự động dùng `guest` khi `accountId` rỗng/null) và `_synchronized(...)` để tránh ghi đè đồng thời.
- **Tích hợp GĐ6**: Lịch sử hội thoại `AssistantMessage` được lưu local theo `account_id` (`assistant_messages`), giới hạn tối đa 100 tin nhắn gần nhất, không đưa vào `SyncRepository`, và khi xóa lịch sử hội thoại hoàn toàn không tác động đến dữ liệu tập luyện/sức khỏe.

### 1.2. Dữ liệu hiện có trên `FitTrackProvider`
- `trainingProfile` (`TrainingProfile?`): `goal`, `level`, `daysPerWeek`, `sessionDurationMinutes`, `availableEquipment`, `availableWeekdays`.
- `currentPlan` (`TrainingPlan?`) & `todaysPlannedWorkout` (`PlannedWorkout?`): lịch tập đang áp dụng và buổi tập hôm nay theo múi giờ `Asia/Ho_Chi_Minh`.
- `sessions` (`List<WorkoutSession>`) & `completedSessions`: buổi tập hoàn thành thực tế (`!isDeleted && status == WorkoutStatus.completed`).
- `activeWorkout` (`ActiveWorkoutState?`): buổi tập đang thực hiện (nếu có).
- `exerciseRepo.getAll()` (`List<Exercise>`): thư viện 48 bài tập thật kèm `muscleGroup`, `equipment`, `level`, `exerciseType`, `description`, `instructions`, `safetyNotes`.
- `metrics` (`List<HealthMetric>`), `sleepRecords` (`List<SleepRecord>`), `wellnessCheckIns` (`List<WellnessCheckIn>`).

### 1.3. Các Intelligence Engines tái sử dụng trực tiếp
- `ProgressAnalyticsService` & `ProgressInsightEngine` (GĐ5): Dùng lại 100% cho mọi câu hỏi về tần suất, thời lượng, volume, nhóm cơ, cân nặng và tiến độ.
- `RecoveryEngine` (`todaysRecoveryAssessment`) (GĐ4): Dùng lại 100% cho đánh giá mức độ sẵn sàng tập luyện, nghỉ ngơi và `SafetyAlert`.
- `AdaptivePlanEngine` (`getWeeklyPlanStatuses()`, `recommendations`) (GĐ3): Dùng lại để nhận diện buổi tập bị bỏ lỡ (`PlannedSessionStatus.missed`) và đề xuất xử lý lịch tập.

### 1.4. Điều hướng hiện có (`AppShell` & Screens)
- `AppShell` giữ nguyên 5 tab: Trang chủ, Tập luyện, Lịch tập, Tiến độ, Cá nhân. Không thêm tab thứ 6.
- Các màn hình đích hợp lệ có sẵn để điều hướng từ Actionable Responses:
  - `PlannedWorkoutDetailScreen` (chi tiết buổi tập kế hoạch)
  - `TrainingPlanScreen` / `TrainingProfileScreen`
  - `ExerciseLibraryScreen` / `ExerciseDetailScreen`
  - `ActiveWorkoutScreen` (nếu `activeWorkout != null`)
  - `SleepTrackingScreen`, `WellnessCheckInScreen`, `RecoveryDashboardScreen`
  - `HealthMetricsHistoryScreen` / chuyển tab `ProgressScreen` / `ProfileScreen` / `WorkoutScreen`.
