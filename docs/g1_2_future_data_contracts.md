# Hợp đồng Dữ liệu Tương lai (Future Data Contracts: GĐ2 – GĐ8)

Tài liệu này định nghĩa hợp đồng dữ liệu dự kiến cho các giai đoạn sau GĐ1. **Không triển khai các bảng/model chưa cần thiết trong GĐ1**, mà dùng làm chuẩn mở rộng thống nhất trên nền tảng Repository + Sync Queue của GĐ1.

---

## 1. Exercise Library (GĐ2)
| Entity | Mục đích | Field chính | Quan hệ | Lưu trữ | Đồng bộ | Migration |
|---|---|---|---|---|---|---|
| `Exercise` | Thư viện bài tập chuẩn & tùy biến | `id`, `name`, `category`, `muscleGroupId`, `equipmentId`, `difficulty`, `instructions`, `mediaUrl`, `isCustom`, `accountId` | Thuộc `MuscleGroup`, `Equipment` | Server seed + Local cache | Tải từ server; bài tập custom sync 2 chiều | Bảng `exercises` trên server, cache key theo version |
| `MuscleGroup` | Nhóm cơ | `id`, `name`, `code` | 1-N `Exercise` | Local seed / Server | Read-only sync | Không cần ở GĐ1 |
| `Equipment` | Dụng cụ tập | `id`, `name`, `code` | 1-N `Exercise` | Local seed / Server | Read-only sync | Không cần ở GĐ1 |

## 2. Workout Engine (GĐ2)
| Entity | Mục đích | Field chính | Quan hệ | Lưu trữ | Đồng bộ | Migration |
|---|---|---|---|---|---|---|
| `WorkoutSession` | Buổi tập hoàn chỉnh | `id`, `accountId`, `title`, `category`, `startedAt`, `endedAt`, `durationMinutes`, `notes`, `sets`, `version`, `updatedAt`, `deletedAt` | 1-N `ExerciseSet` / `SetLog` | Local-first + Server | Sync 2 chiều qua `/sync` | Đã có bảng `workouts`, bổ sung metadata GĐ1 |
| `ExerciseSet` | Nhóm các set theo từng bài tập trong buổi | `id`, `sessionId`, `exerciseId`, `orderIndex`, `sets` | Thuộc `WorkoutSession` & `Exercise` | Nhúng JSON trong `WorkoutSession` hoặc bảng con | Sync cùng `WorkoutSession` | Mở rộng JSON `sets` |
| `ActiveWorkout` | Trạng thái buổi tập đang diễn ra (tạm dừng/khôi phục khi tắt app) | `id`, `startedAt`, `elapsedSeconds`, `isPaused`, `exercises` | Tạm thời trên máy | Local-only | Không đồng bộ | Key `active_workout` theo `accountId` |
| `WorkoutRecord` | Kỷ lục cá nhân (PR: max weight, max reps, max volume) | `id`, `exerciseId`, `metricType`, `value`, `achievedAt` | Liên kết `Exercise`, `WorkoutSession` | Local tính toán + Server lưu snapshot | Sync 2 chiều | Bảng `workout_records` ở GĐ2/GĐ5 |

## 3. Training Plan (GĐ3)
| Entity | Mục đích | Field chính | Quan hệ | Lưu trữ | Đồng bộ | Migration |
|---|---|---|---|---|---|---|
| `FitnessGoal` | Mục tiêu tập luyện cá nhân | `id`, `accountId`, `goalType`, `weeklySessionsTarget`, `targetWeightKg`, `level`, `updatedAt` | 1-1 / 1-N với `User` | Local-first + Server | Sync 2 chiều | Bảng `fitness_goals` ở GĐ3 |
| `WorkoutPlan` | Chương trình tập theo tuần/tháng | `id`, `accountId`, `title`, `level`, `weeksCount`, `isActive`, `updatedAt`, `deletedAt` | 1-N `PlannedWorkout` | Local-first + Server | Sync 2 chiều | Bảng `workout_plans` ở GĐ3 |
| `PlannedWorkout` | Buổi tập dự kiến theo ngày/thứ | `id`, `planId`, `weekday`, `scheduledDate`, `title`, `category`, `completedSessionId` | Thuộc `WorkoutPlan` | Local-first + Server | Sync 2 chiều | Bảng `planned_workouts` ở GĐ3 |

## 4. Health & Recovery (GĐ4)
| Entity | Mục đích | Field chính | Quan hệ | Lưu trữ | Đồng bộ | Migration |
|---|---|---|---|---|---|---|
| `HealthMetric` | Chỉ số cơ thể (cân nặng, chiều cao, nhịp tim...) | `id`, `accountId`, `type`, `value`, `unit`, `recordedAt`, `version`, `updatedAt`, `deletedAt` | Thuộc `User` | Local-first + Server | Sync 2 chiều | Đã có bảng `health_metrics` |
| `WaterLog` | Lượng nước uống trong ngày | `id`, `accountId`, `amountMl`, `recordedAt`, `updatedAt`, `deletedAt` | Thuộc `User` | Local-first + Server | Sync 2 chiều | Có thể gộp vào `health_metrics` hoặc bảng riêng ở GĐ4 |
| `SleepLog` | Thời lượng & chất lượng giấc ngủ | `id`, `accountId`, `sleepStart`, `sleepEnd`, `durationMinutes`, `qualityScore` | Thuộc `User` | Local-first + Server | Sync 2 chiều | Bảng `sleep_logs` ở GĐ4 |
| `RecoveryLog` | Mức độ hồi phục / đau mỏi / năng lượng | `id`, `accountId`, `sorenessLevel`, `energyLevel`, `notes`, `recordedAt` | Thuộc `User` | Local-first + Server | Sync 2 chiều | Bảng `recovery_logs` ở GĐ4 |

## 5. Progress Intelligence & Gamification (GĐ5 & GĐ7)
| Entity | Mục đích | Field chính | Quan hệ | Lưu trữ | Đồng bộ | Migration |
|---|---|---|---|---|---|---|
| `ProgressSnapshot` | Tổng hợp thống kê theo tuần/tháng (cache) | `periodKey`, `totalSessions`, `totalMinutes`, `totalVolume`, `streakDays` | Tính từ `WorkoutSession` | Local cache | Không cần hoặc sync nhẹ | Không cần bảng server |
| `Achievement` | Định nghĩa huy hiệu thành tích | `id`, `code`, `title`, `description`, `criteriaJson` | 1-N `UserAchievement` | Seed local + Server | Read-only | Bảng `achievements` ở GĐ7 |
| `UserAchievement` | Thành tích người dùng đã đạt | `id`, `accountId`, `achievementId`, `unlockedAt` | Thuộc `User` & `Achievement` | Local-first + Server | Sync 2 chiều | Bảng `user_achievements` ở GĐ7 |
| `Challenge` | Thử thách cá nhân theo tuần | `id`, `title`, `targetValue`, `startDate`, `endDate`, `status` | Thuộc `User` | Local-first + Server | Sync 2 chiều | Bảng `challenges` ở GĐ7 |

## 6. FitTrack Assistant (GĐ6)
| Entity | Mục đích | Field chính | Quan hệ | Lưu trữ | Đồng bộ | Migration |
|---|---|---|---|---|---|---|
| `UserPreference` | Sở thích tập luyện, dụng cụ sẵn có, giờ tập ưa thích | `accountId`, `preferredCategories`, `availableEquipment`, `reminderHour`, `reminderMinute`, `unitSystem` | 1-1 `User` | Local-first + Server | Sync khi thay đổi | Bảng `user_preferences` ở GĐ6 |
| `Recommendation` | Đề xuất buổi tập / nghỉ ngơi bằng thuật toán nội bộ | `id`, `title`, `category`, `suggestedMinutes`, `generatedAt`, `isDismissed` | Sinh từ `WorkoutSession` + `RecoveryLog` | Local-only | Không cần đồng bộ | Không cần |
| `RecommendationReason` | Lý do giải thích cho đề xuất | `recommendationId`, `factor`, `explanationText` | Thuộc `Recommendation` | Local-only | Không cần đồng bộ | Không cần |
