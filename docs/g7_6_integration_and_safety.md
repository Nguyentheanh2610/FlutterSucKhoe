# GĐ7 – Tích hợp & An toàn Dữ liệu (`g7_6_integration_and_safety.md`)

## 1. Tích hợp với GĐ1–GĐ6
- **Workout Engine & Sleep/Check-in**: `FitTrackProvider` tự động reconcile gamification sau khi hoàn thành/xóa buổi tập, cập nhật mục tiêu tuần, ghi giấc ngủ hoặc check-in.
- **FitTrack Assistant**: Nhận diện intent `gamificationStatus` để trả lời về Level, XP, Streak, Huy hiệu và Thử thách.
- **UI**: Tích hợp gọn tại `HomeScreen` (`_MotivationStrip`), `ProgressScreen` và `ProfileScreen` (giữ nguyên 5 tab).

## 2. Cô lập tài khoản
- Toàn bộ `gamification_state`, `notification_prefs`, `notification_history` được lưu theo namespace `fittrack_u_${accountId}_*` (tách biệt tài khoản A, B và `guest`).
- Xóa lịch sử chat GĐ6 không ảnh hưởng dữ liệu GĐ7.
