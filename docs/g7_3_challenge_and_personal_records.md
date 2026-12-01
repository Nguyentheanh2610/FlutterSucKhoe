# GĐ7 – Challenges & Personal Records (`g7_3_challenge_and_personal_records.md`)

## 1. Thử thách tuần (`Challenge`)
- Tạo bộ 4 thử thách theo tuần hiện tại (`ch_freq`, `ch_dur`, `ch_exp`, `ch_rec`) với trạng thái ban đầu `available`.
- Người dùng chủ động chọn **Tham gia** (`joinChallenge`) hoặc **Rời** (`leaveChallenge`).
- Tự động chuyển `expired` khi quá `endDate` và chỉ thưởng XP 1 lần khi hoàn thành (`challenge_completed:{id}`).

## 2. Personal Records (`PersonalRecord`)
- Tính từ buổi tập `completed && !isDeleted` theo thứ tự thời gian.
- Phân tách rõ `maxWeightKg` (`kg`, chỉ set có `weightKg > 0` và không phải Cardio), `maxReps` (`reps`), `longestCardioMinutes` (`phút`).
- Không so sánh chéo giữa các bài tập khác nhau, không nhầm Bodyweight không tạ với tạ nặng.
