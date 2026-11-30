# Báo cáo Khảo sát Hiện trạng trước GĐ3 (Initial Audit)

Ngày khảo sát: 2026-11-30  
Workspace: `c:\Flutter PJ\fluttersuckhoe`  
Baseline đã xác nhận:
- `flutter analyze`: PASS (0 issues)
- `flutter test`: PASS (18/18)
- `C:\php84\php.exe artisan test`: PASS (10/10 tests, 62 assertions)

---

## 1. Cấu trúc Hiện tại Liên quan đến GĐ3
- **Models**: `lib/models/fitness_models.dart` (`Exercise`, `SetLog`, `WorkoutExerciseLog`, `WorkoutTemplate`, `ActiveWorkoutState`, `WorkoutSession`, `HealthMetric`), `lib/models/sync_models.dart` (`SyncQueueItem`, `SyncStatus`, `SyncOperation`).
- **Storage & Repositories**: `lib/data/local_store.dart` (version 2, namespace `fittrack_u_<accountId>_*`), `lib/repositories/exercise_repository.dart` (48 bài tập seed trong `exercise_seed.dart`), `workout_repository.dart`, `health_metric_repository.dart`, `user_preferences_repository.dart`, `sync_repository.dart`.
- **State Management**: `lib/providers/fittrack_provider.dart` (`ChangeNotifier`, quản lý `sessions`, `metrics`, `templates`, `activeWorkout`, `weeklyGoal`, `plannedWeekdays`).
- **Navigation**: `lib/screens/app_shell.dart` với 5 tab: Trang chủ (`HomeScreen`), Tập luyện (`WorkoutScreen`), Lịch tập (`CalendarScreen`), Tiến bộ (`ProgressScreen`), Cá nhân (`ProfileScreen`).
- **Backend**: Laravel 13 tại `backend/fittrack-api`, `SyncController` hỗ trợ `workout` và `metric`, `auth:sanctum`, `SoftDeletes`, `version` conflict, `client_id` idempotency.

---

## 2. Phương án Tích hợp GĐ3 (Không phá vỡ GĐ1 & GĐ2)
1. **Giữ nguyên 5 tab** trong `AppShell`; tích hợp Smart Plan vào `HomeScreen` (thẻ "Kế hoạch hôm nay") và `CalendarScreen` (nút mở "Kế hoạch tập thông minh"), cùng các màn hình chuyên biệt (`TrainingProfileScreen`, `TrainingPlanScreen`, `PlannedWorkoutDetailScreen`).
2. **Tận dụng 100% Exercise Library & Workout Engine GĐ2**: `PlannedWorkout` dùng trực tiếp `WorkoutExerciseLog` để khi bấm "Bắt đầu tập" có thể khởi chạy `FitTrackProvider.startWorkout(...)` -> `ActiveWorkoutScreen` mà không tạo Workout Engine thứ hai.
3. **Offline-first & Sync**: Lưu `TrainingProfile`, `TrainingPlan`, `PlanRecommendation` theo `accountId` trong `LocalStore`; mở rộng `SyncRepository` + `SyncController` thêm `training_profile` và `training_plan` giữ tương thích ngược hoàn toàn.
