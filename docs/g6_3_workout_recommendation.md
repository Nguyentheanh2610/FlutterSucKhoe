# GĐ6 – Workout Recommendation (`g6_3_workout_recommendation.md`)

## 1. Quy tắc đề xuất buổi tập (`FitTrackAssistantEngine._handleWorkoutRecommendation`)
1. **Kiểm tra an toàn trước tiên**:
   - `RecoveryStatus.safetyAlert` hoặc người dùng nhắc triệu chứng nguy hiểm → chặn đề xuất tập luyện, hiển thị cảnh báo an toàn.
   - `RecoveryStatus.recoveryNeeded` → ưu tiên nghỉ ngơi hoặc giãn cơ nhẹ.
2. **Buổi đang thực hiện (`activeWorkout != null`)**: Nhắc người dùng có thể tiếp tục buổi tập đang dở.
3. **Ưu tiên kế hoạch hôm nay (`todaysPlannedWorkout != null`)**: Trả về đúng buổi tập trong `TrainingPlan` đang active và danh sách bài tập thật; nếu `RecoveryStatus.moderate` thì nhắc cân nhắc giảm cường độ/hiệp.
4. **Không có lịch hôm nay**:
   - Nếu đang có kế hoạch active nhưng hôm nay không có lịch (và người dùng không hỏi lọc nhóm cơ/thiết bị cụ thể) → thông báo hôm nay là ngày nghỉ theo lịch.
   - Nếu chưa có kế hoạch hoặc hỏi gợi ý bài tập cụ thể → lọc `ExerciseSeedData.exercises` theo `muscleGroup`, `level` (`TrainingProfile.level`), `equipment` (`TrainingProfile.availableEquipment`), không bao giờ tự tạo tên bài tập giả.
