# GĐ5 – Recovery Analytics (`g5_4_recovery_analytics.md`)

## 1. Dữ liệu nguồn
- `SleepRecord` (`SleepRepository`), `WellnessCheckIn` (`WellnessRepository`), và `RecoveryEngine` (giữ nguyên thuật toán GĐ4).
- Bộ lọc khoảng ngày: `7 ngày` (mặc định), `14 ngày`, `30 ngày` cho Giấc ngủ & Wellness; `14 ngày` cho Lịch sử Phục hồi.

## 2. Thành phần hiển thị
- **Sleep Trend (`SleepDurationBarChart`)**: Thời lượng ngủ trung bình, chất lượng trung bình trên các đêm có ghi nhận thực tế, kèm ghi chú rõ dữ liệu do người dùng tự ghi nhận (không đo tự động).
- **Wellness Trend (`_WellnessBreakdown`)**: Hiển thị tách biệt từng chỉ số với đúng thang đo gốc:
  - Mệt mỏi (`1–5`)
  - Căng thẳng (`1–5`)
  - Cảm nhận phục hồi (`1–5`)
  - Đau nhức cơ tối đa (`0–10`)
- **Recovery History (`_RecoveryHistoryList`)**: Tổng hợp số ngày theo 5 trạng thái của `RecoveryEngine` (`Sẵn sàng`, `Trung bình`, `Cần phục hồi`, `Cảnh báo an toàn`, `Chưa đủ dữ liệu`) và danh sách chi tiết gần nhất.
