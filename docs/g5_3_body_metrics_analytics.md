# GĐ5 – Body Metrics Analytics (`g5_3_body_metrics_analytics.md`)

## 1. Dữ liệu nguồn & Bộ lọc
- Nguồn: `HealthMetric` từ `HealthMetricRepository` (`!isDeleted`).
- Bộ lọc thời gian (`BodyTimeRange`): `7 ngày`, `30 ngày` (mặc định), `90 ngày`, `Tất cả` theo `Asia/Ho_Chi_Minh`.

## 2. Quy tắc phân tích & Trực quan hóa
- **Weight Trend**:
  - Lọc `type == 'Cân nặng'`, sắp xếp tăng dần theo `recordedAt`.
  - Hiển thị cân nặng gần nhất, giá trị đầu kỳ và chênh lệch (`deltaKg`).
  - **Xử lý dữ liệu thiếu (Data Quality)**: Nếu `< 2` điểm dữ liệu, `TrendDirection.insufficient` được trả về và UI chỉ hiển thị thông báo số bản ghi hiện có (không vẽ đường xu hướng từ 1 điểm, không tự nội suy).
  - Không đánh giá tốt/xấu chỉ dựa trên chiều tăng/giảm cân nặng.
- **Other Health Metrics**:
  - Tách riêng từng loại (`Chiều cao`, `Nhịp tim nghỉ`, `Huyết áp tâm thu`, `Huyết áp tâm trương`) kèm đúng đơn vị (`cm`, `bpm`, `mmHg`), không ghép các đơn vị khác nhau vào cùng một trục và không đưa ra chẩn đoán y khoa.
