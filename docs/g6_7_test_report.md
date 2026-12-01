# GĐ6 – Báo cáo Kiểm thử (`g6_7_test_report.md`)

## 1. Kết quả kiểm thử sau lần chỉnh sửa cuối cùng
- **`flutter analyze`**: **PASS** (`Command exited with code 0`, `No issues found! (ran in 11.1s)`).
- **`flutter test`**: **PASS** (`Command exited with code 0`, **52/52 tests passed**).

## 2. Phạm vi kiểm thử GĐ6 (`test/g6_fittrack_assistant_test.dart`)
- **Intent Detection (1–10)**: Tiếng Việt có dấu/không dấu, greeting, workout recommendation/today, progress, recovery, app help, unknown/low confidence, nhiều từ khóa + trích xuất tham số.
- **Context Builder (11–18)**: TrainingProfile, active plan, lịch hôm nay, workout history (loại trừ cancelled), Progress Analytics, Recovery Status, thiếu dữ liệu, account isolation.
- **Recommendation & Recovery Integration (19–27)**: Có kế hoạch hôm nay, không có kế hoạch, lọc thiết bị/trình độ, không bịa bài tập, Recovery Moderate / Recovery Needed / Insufficient Data / Safety Alert.
- **Progress & Safety (28–32, 41–43)**: Loại trừ cancelled/incomplete, không kết luận khi thiếu dữ liệu (`< 2` buổi), chặn chẩn đoán bệnh & triệu chứng nguy hiểm.
- **History & UI Actions (33–40)**: Lưu, khôi phục, tách account namespace, xóa lịch sử không xóa buổi tập, widget test `FitTrackAssistantScreen` gửi tin nhắn và không tự tạo `ActiveWorkout`.
