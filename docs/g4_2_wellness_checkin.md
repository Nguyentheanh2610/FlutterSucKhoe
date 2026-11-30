# GĐ4 – Sleep Tracking & Daily Wellness Check-in

## 1. Sleep Tracking (`SleepTrackingScreen`)
- Nhập giờ đi ngủ, giờ thức dậy (hỗ trợ qua đêm), chất lượng 1–5, ghi chú tùy chọn.
- Validation: thời lượng hợp lệ `1..1440` phút, chất lượng `1..5`.
- Hiển thị thời lượng gần nhất, trung bình 7 ngày, biểu đồ 7 ngày (`fl_chart`), lịch sử và xóa có xác nhận.

## 2. Daily Wellness Check-in (`WellnessCheckInScreen`)
- Tự động lấy thời lượng/chất lượng giấc ngủ từ `SleepRecord` cùng ngày nếu có.
- Các trường đánh giá: Mệt mỏi (`1–5` có mô tả), Đau nhức cơ (chọn nhóm cơ và mức độ `0–10`), Căng thẳng (`1–5`, tùy chọn), Tâm trạng (tùy chọn), Cảm nhận phục hồi (tùy chọn), Dấu hiệu cảnh báo an toàn (`RedFlagSymptom`).
- Mỗi tài khoản chỉ lưu 1 check-in/ngày (`upsertDailyCheckIn`); cho phép chỉnh sửa lại trong ngày.
