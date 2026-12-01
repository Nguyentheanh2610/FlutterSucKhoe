# GĐ8.1 – User Journey & Navigation QA (`g8_1_user_journey_qa.md`)

## 1. Cấu trúc điều hướng 5 tab (`AppShell`)
- Giữ nguyên 5 tab: Trang chủ, Tập luyện, Lịch tập, Tiến độ, Cá nhân. Không có tab thứ 6.

## 2. Kết quả rà soát 8 luồng người dùng chính
1. **Luồng người dùng mới**: Đăng ký / Đăng nhập / Guest mode hoạt động độc lập; không bắt buộc hoàn thiện Training Profile mới được dùng app; thiếu dữ liệu hiển thị hướng dẫn rõ ràng.
2. **Luồng tập luyện**: Hỗ trợ nhiều bài tập, thêm/sửa/xóa set, timer & rest timer (pause/resume/skip), khôi phục `ActiveWorkoutState` khi mở lại app; `cancelled`/`incomplete` không tính vào analytics hoặc gamification; xóa buổi tập cập nhật lại XP/achievement nhất quán.
3. **Luồng kế hoạch**: Chỉ cho phép 1 kế hoạch `active`; `missed` workout không bị coi là `completed`; Adaptive suggestions chỉ đề xuất, không tự sửa lịch.
4. **Luồng sức khỏe & phục hồi**: Chiều cao/cân nặng/huyết áp/nhịp tim nghỉ, Sleep Tracking, Wellness Check-in, Recovery Dashboard; `SafetyAlert` luôn ưu tiên chặn gợi ý tập.
5. **Luồng tiến độ**: 4 section (`Tổng quan`, `Tập luyện`, `Cơ thể`, `Phục hồi`) dùng dữ liệu thật, không tạo dữ liệu giả khi thiếu bản ghi.
6. **Luồng FitTrack Assistant**: Hoạt động offline trên dữ liệu thật, nói rõ khi thiếu dữ liệu, không chẩn đoán y khoa.
7. **Luồng Gamification**: XP, Level, Weekly Consistency Streak, Huy hiệu, Thử thách, PR idempotent tuyệt đối.
8. **Luồng thông báo**: Master switch mặc định tắt, xin quyền chỉ khi bật, tôn trọng quiet hours, giới hạn ngày, ngày nghỉ và `SafetyAlert`.
