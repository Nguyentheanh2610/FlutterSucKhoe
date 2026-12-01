# GĐ7 – Streak & Achievements (`g7_2_streak_and_achievements.md`)

## 1. Weekly Consistency Streak (`computeWeeklyStreak`)
- Tính theo tuần `Asia/Ho_Chi_Minh` (Thứ 2 → Chủ nhật).
- Một tuần được tính duy trì khi số buổi hoàn thành `>= weeklyGoal` (tối thiểu 1).
- **Recovery-aware**: Tuần có `WellnessCheckIn` ghi nhận mệt mỏi cao (`fatigue >= 4`) hoặc `redFlags` vẫn được bảo vệ streak nếu có hoạt động phù hợp, không ép tập bù hay phạt ngày nghỉ.

## 2. Hệ thống 12 Huy hiệu (`achievementCatalog`)
- Tách biệt định nghĩa tĩnh khỏi tiến độ thực tế người dùng (`AchievementProgress`).
- Gồm 4 nhóm: Buổi tập (1, 5, 10, 25, 50 buổi), Đều đặn (1, 2, 4 tuần), Đa dạng (First Strength, First Cardio, 5 nhóm cơ chính), Tiến bộ (First PR).
- Không mở khóa trùng lặp (`unlockedAchievements` map).
