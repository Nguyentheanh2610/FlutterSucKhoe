# GĐ7 – XP & Level System (`g7_1_xp_and_level_system.md`)

## 1. Quy tắc cộng XP (`GamificationEngine`)
- Hoàn thành buổi tập hợp lệ (`!isDeleted && status == WorkoutStatus.completed` và có thời lượng hoặc hiệp/bài tập): **+30 XP** (`workout_completed:{workoutId}`).
- Đạt mục tiêu tuần (tổng buổi hoàn thành trong tuần `>= weeklyGoal`): **+50 XP** (`weekly_goal:{weekKey}`).
- Đạt Personal Record hợp lệ: **+20 XP** (`pr:{exerciseId}:{type}:{sessionId}`).
- Mở khóa huy hiệu / hoàn thành thử thách / cột mốc streak (2, 4, 8, 12 tuần): cộng XP theo định nghĩa từng mục.
- **Idempotency**: Mọi giao dịch đều kiểm tra `XpTransaction.id` duy nhất, không cộng trùng khi reconcile hoặc đồng bộ lại.

## 2. Công thức Level
- Level `L` cần `100 * L` XP để lên Level `L + 1` (Lv1: 100, Lv2: 200, Lv3: 300...).
- Danh hiệu: Lv1 `Beginner`, Lv2 `Active`, Lv3 `Consistent`, Lv4 `Dedicated`, Lv5 `Athlete`, Lv6+ `Master Lv.X`.
- Level không bao giờ giảm khi người dùng nghỉ tập.
