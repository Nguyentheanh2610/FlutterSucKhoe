# GĐ5 – Progress Overview (`g5_1_progress_overview.md`)

## 1. Dữ liệu nguồn & Điều kiện lọc
- Nguồn: `WorkoutSession` từ `FitTrackProvider` (`LocalStore` phân tách theo `accountId`), `HealthMetric` cho cân nặng mới nhất.
- Điều kiện lọc buổi tập hợp lệ: `!session.isDeleted && session.status == WorkoutStatus.completed`.
- Loại trừ hoàn toàn `WorkoutStatus.cancelled`, `WorkoutStatus.incomplete`, `ActiveWorkoutState` (đang tập), và không lấy buổi dự kiến từ `TrainingPlan`.
- Bộ lọc thời gian (`ProgressTimeRange`): `7 ngày`, `4 tuần` (mặc định), `3 tháng`, `Tất cả`, tính theo ranh giới ngày/tuần `Asia/Ho_Chi_Minh` (`DateTimeUtils`).

## 2. Các thành phần hiển thị
1. **Quick Statistics**: Buổi tập hoàn thành, Tổng thời gian tập (phút/giờ), Ngày tập tuần này (kèm tỷ lệ đạt mục tiêu tuần), Cân nặng mới nhất.
2. **Weekly Workout Frequency (`WeeklyFrequencyBarChart`)**: Biểu đồ cột T2→CN tuần hiện tại, ngày không tập = 0, đánh dấu ngày hôm nay (`*` + màu nhấn), tooltip hiển thị số buổi và tổng phút.
3. **Training Duration Trend (`DurationLineChart`)**: Biểu đồ đường tổng thời lượng tập theo tuần (hoặc theo ngày khi chọn `7 ngày`), hiển thị empty state khi chưa có dữ liệu.
4. **Workout Type Distribution (`WorkoutTypeDonutChart`)**: Donut chart phân bổ theo số buổi hoàn thành (`Gym / Strength`, `Cardio`, `Bodyweight`, `Flexibility`, `Khác`), chỉ hiển thị nhóm có số buổi `> 0`.
5. **Personal Insights**: Danh sách nhận xét có căn cứ từ `ProgressInsightEngine`.
