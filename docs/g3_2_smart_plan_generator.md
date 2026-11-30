# GĐ3 – Smart Plan Generator (`lib/services/smart_plan_generator.dart`)

## 1. Đầu vào
Thuật toán nội bộ (100% deterministic, không gọi AI API) nhận `TrainingProfile` và danh sách bài tập từ `ExerciseRepository` (48 bài tập).

## 2. Quy trình Tạo Kế hoạch
1. **Lọc theo thiết bị**: Chỉ giữ bài tập thuộc `availableEquipment` hoặc `Không cần dụng cụ`. Nếu chọn `Thiết bị tại phòng gym`, mở toàn bộ thiết bị gym.
2. **Lọc theo trình độ**: `Beginner` ưu tiên bài `Beginner` + `Intermediate`, tránh `Advanced`; `Advanced` mở toàn bộ.
3. **Phân bổ ngày tập (`_resolveWeekdays`)**: Ưu tiên `availableWeekdays` của người dùng; tự trải đều nếu số ngày chọn dư hoặc thiếu so với `daysPerWeek`.
4. **Chia nhóm cơ theo mục tiêu (`_buildDayBlueprints`)**:
   - `muscleGain` / `strength`: 2–3 ngày chia `Full Body A/B/C`; 4 ngày chia `Thân trên / Thân dưới` xen kẽ để không xếp 2 buổi nặng cùng nhóm cơ sát nhau; 5–6 ngày chia `Đẩy / Kéo / Chân / Thân trên / Phục hồi`.
   - `fatLoss`: Xen kẽ buổi sức mạnh toàn thân với Cardio/HIIT & Core (không tạo toàn bộ lịch Cardio).
   - `endurance`: Ưu tiên Cardio nhịp ổn định, sức bền toàn thân & Mobility.
   - `generalFitness` / `maintenance`: Cân bằng sức mạnh, tim mạch và giãn cơ.
5. **Chọn bài & Giới hạn thời lượng**: Chọn 1 bài cho mỗi nhóm cơ mục tiêu (hạn chế lặp lại bài của buổi liền trước), giới hạn 2–6 bài tùy `sessionDurationMinutes`, ước tính thời lượng `5p khởi động + sum(sets * (45s + restSeconds))`.
