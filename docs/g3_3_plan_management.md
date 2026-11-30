# GĐ3 – Quản lý Kế hoạch & Lịch tập Tuần

## 1. Trạng thái Kế hoạch (`TrainingPlanStatus`)
- `draft` -> `active` -> `paused` / `completed` / `archived`.
- Chỉ có 1 kế hoạch `active` tại một thời điểm; tạo kế hoạch mới sẽ lưu trữ (`archived`) kế hoạch cũ.
- Thay đổi kế hoạch không ảnh hưởng tới các `WorkoutSession` đã hoàn thành trong lịch sử.

## 2. Lịch tập Tuần (`TrainingPlanScreen` & `PlannedWorkoutDetailScreen`)
- Hiển thị đủ 7 ngày (`Thứ 2` – `Chủ nhật`) theo múi giờ `Asia/Ho_Chi_Minh`.
- Trạng thái từng ngày: `Today`, `Upcoming`, `Completed`, `Missed`, `Skipped`, `Rest Day`.
- Hỗ trợ: xem chi tiết buổi tập, thay thế bài tập từ `ExerciseLibraryScreen`, chỉnh số set/reps/nghỉ, đổi ngày tập (`reschedulePlannedWorkout`), tạm dừng/tiếp tục/kết thúc kế hoạch, và xem lịch sử kế hoạch cũ.
- **Missed Workout**: Không tự xóa và không dồn buổi cũ sang ngày hôm sau; người dùng chọn **Bỏ qua buổi này**, **Chuyển sang ngày nghỉ phù hợp**, hoặc **Giữ nguyên lịch**.
- **Bắt đầu tập**: Bấm "Tập" hoặc "Bắt đầu tập hôm nay" gọi `FitTrackProvider.startPlannedWorkout` -> mở `ActiveWorkoutScreen` (Workout Engine GĐ2) và tự động liên kết `completedSessionId` khi hoàn thành.
