# GĐ6 – Safety & Privacy (`g6_6_safety_and_privacy.md`)

## 1. Nguyên tắc bắt buộc đã triển khai
- **Không dùng AI API ngoài / Internet**: 100% rule-based nội bộ, chạy hoàn toàn offline.
- **Không chẩn đoán y khoa / kê đơn**: Từ chối rõ ràng các câu hỏi chẩn đoán bệnh hoặc kê đơn thuốc (`AssistantIntent.unsupported`).
- **Safety Alert Override**: Khi `RecoveryStatus.safetyAlert` hoặc câu hỏi chứa triệu chứng nguy hiểm (`đau ngực`, `ngất`, `khó thở nghiêm trọng`, `chóng mặt nghiêm trọng`, `đau dữ dội đột ngột`), chặn đề xuất bài tập và khuyến nghị dừng tập ngay.
- **Cô lập tài khoản & Bảo mật**: Dữ liệu và lịch sử chat tách biệt hoàn toàn theo `accountId`; không ghi log thông tin sức khỏe nhạy cảm; không tự động sửa đổi dữ liệu tập luyện.
