# GĐ5 – Personal Insight Engine (`g5_5_insight_engine.md`)

## 1. Kiến trúc (`lib/services/progress_insight_engine.dart`)
- Hoạt động hoàn toàn offline trên dữ liệu local hiện có, không gọi AI API hay dịch vụ ngoài.
- Kết quả được memoize nhẹ trong `FitTrackProvider.progressInsights` và tự động làm mới khi `notifyListeners()` được gọi.
- Mô hình `ProgressInsight`: `id`, `category`, `title`, `description`, `evidence`, `priority`, `isInsufficientData`, `periodLabel`.

## 2. 7 nhóm phân tích & Quy tắc an toàn
1. **Workout Frequency**: Đối chiếu số buổi hoàn thành trong tuần hiện tại với `weeklyGoal`.
2. **Training Duration**: So sánh tổng phút tập tuần này với tuần trước; nếu bằng nhau (`diff == 0`) kết luận ổn định; nếu thiếu dữ liệu tuần trước trả `isInsufficientData = true`.
3. **Training Volume**: So sánh volume tạ (Strength) tuần này với tuần trước, không gộp Cardio.
4. **Workout Consistency**: Thống kê số tuần hoạt động và chuỗi tuần liên tiếp có buổi hoàn thành.
5. **Body Metrics**: Đánh giá biến động cân nặng 30 ngày khi có `>= 2` lần đo; 0 hoặc 1 bản ghi trả `Insufficient Data`.
6. **Sleep**: Tính trung bình thời lượng & chất lượng giấc ngủ 7 ngày khi có `>= 2` bản ghi.
7. **Recovery**: Tổng hợp trạng thái từ `RecoveryEngine` trong 7 ngày gần nhất, ưu tiên cảnh báo khi có `Safety Alert` hoặc nhiều ngày `Recovery Needed`.
