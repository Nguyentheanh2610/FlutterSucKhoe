# GĐ6 – User Context Builder (`g6_2_context_engine.md`)

## 1. Nguồn dữ liệu đầu vào (`AssistantContextBuilder`)
- Xây dựng `AssistantUserContext` hoàn toàn từ dữ liệu local của tài khoản hiện tại trên `FitTrackProvider`:
  - `TrainingProfile`, `TrainingPlan` (`active`), `todaysPlannedWorkout` (theo ngày trong tuần `Asia/Ho_Chi_Minh`).
  - `completedSessions` (đã lọc `!isDeleted && status == WorkoutStatus.completed` qua `ProgressAnalyticsService`).
  - `ActiveWorkoutState?` (nếu đang tập dở).
  - `WeightTrendSummary` (30 ngày), `sleep7d`, `todaysRecoveryAssessment` (`RecoveryEngine`), `insights` (`ProgressInsightEngine`), `weeklyPlanStatuses` & `planProgress` (`AdaptivePlanEngine`), `exercises` (`ExerciseSeedData.exercises`).
- Theo dõi rõ tình trạng sẵn có qua `AssistantDataAvailability` (`hasCompletedWorkouts`, `hasActivePlan`, `hasTrainingProfile`, `hasSleepData`, `hasCheckInData`, `hasWeightData`).
