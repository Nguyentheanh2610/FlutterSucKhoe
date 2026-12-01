# GĐ6 – Conversation History & Actionable Navigation (`g6_5_conversation_and_actions.md`)

## 1. Lưu trữ hội thoại local (`LocalStore`)
- `AssistantMessage` lưu tại key `fittrack_u_${accountId}_assistant_messages` (tách riêng từng tài khoản và `guest`), giới hạn tối đa 100 tin nhắn gần nhất, không đưa vào `SyncRepository`.
- Không lưu `UserContext` hay dữ liệu sức khỏe thô nhạy cảm vào metadata tin nhắn.
- `clearAssistantHistory()` chỉ xóa tin nhắn trò chuyện, giữ nguyên toàn bộ dữ liệu tập luyện, kế hoạch và sức khỏe.

## 2. Hành động điều hướng (`AssistantAction` trong `FitTrackAssistantScreen`)
- Hỗ trợ điều hướng trực tiếp đến màn hình thật: `PlannedWorkoutDetailScreen`, `TrainingPlanScreen`, `TrainingProfileScreen`, `ExerciseLibraryScreen`, `ExerciseDetailScreen`, `ActiveWorkoutScreen`, `SleepTrackingScreen`, `WellnessCheckInScreen`, `RecoveryDashboardScreen`, `HealthMetricsHistoryScreen`, hoặc chuyển tab `ProgressScreen`/`WorkoutScreen`.
- Không tự ý tạo, bắt đầu, kết thúc hay xóa `WorkoutSession` hoặc `TrainingPlan`.
