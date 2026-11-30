# GĐ4 – Recovery Intelligence (`lib/services/recovery_engine.dart`)

## 1. Nguyên tắc An toàn & Minh bạch
- **Safety Override**: Nếu `redFlags` không rỗng -> trả ngay `RecoveryStatus.safetyAlert` (`score: null`), khuyên ngừng tập và tìm hỗ trợ y tế nếu có triệu chứng nghiêm trọng. Không bao giờ trả `Ready`.
- **Thiếu dữ liệu**: Nếu có `< 2` yếu tố thực sự được nhập -> trả `RecoveryStatus.insufficientData` (`score: null`) với thông báo `"Chưa đủ dữ liệu để đánh giá khả năng phục hồi."`. Không tự điền dữ liệu thiếu bằng giá trị tốt.

## 2. Công thức Tính Điểm (0–100)
Chỉ tính trung bình có trọng số trên các yếu tố **thực sự có mặt**:
- Mệt mỏi (`fatigue`, trọng số `30`)
- Thời lượng ngủ (`sleepDurationMinutes`, trọng số `25`)
- Chất lượng ngủ (`sleepQuality`, trọng số `15`)
- Đau nhức cơ (`muscleSoreness`, trọng số `15` khi có báo cáo)
- Căng thẳng (`stress`, trọng số `10`)
- Cảm nhận phục hồi (`perceivedRecovery`, trọng số `15`)

Phân loại: `>= 72` (`Ready`), `45..71` (`Moderate`), `< 45` (`Recovery Needed`). Mọi kết quả đều kèm danh sách lý do tiếng Việt cụ thể.
