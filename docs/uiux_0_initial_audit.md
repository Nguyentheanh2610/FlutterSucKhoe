# UI/UX Initial Audit – FitTrack VN

Ngày khảo sát: 2026-12-01  
Mục tiêu: Tái thiết kế giao diện theo phong cách **Sport Performance**, giữ nguyên 100% logic nghiệp vụ GĐ1–GĐ4 và cấu trúc 5 tab.

## 1. Các vấn đề UX phát hiện trên source hiện tại
1. **Design System phân tán**: Mã màu (`0xFF133F32`, `0xFF16A36A`, `0xFFE4F4EC`, `Colors.black54`) được hardcode rải rác trong từng file màn hình; chưa có `AppColors`, `AppSpacing`, `AppRadius` và component dùng chung.
2. **ProfileScreen (`lib/screens/profile_screen.dart`)**:
   - Đang hiển thị 5 form nhập chỉ số riêng biệt (`Cân nặng`, `Chiều cao`, `Nhịp tim nghỉ`, `Huyết áp tâm thu`, `Huyết áp tâm trương`) kèm danh sách lịch sử dài ngay trên trang Cá nhân.
   - Chiều cao chưa được thể hiện như thông tin hồ sơ cơ thể hiện tại; huyết áp chưa được gộp thành một chỉ số tổng hợp (Tâm thu / Tâm trương).
   - Nút "Chi tiết" ở thẻ Phục hồi chưa giải thích rõ chức năng.
3. **HomeScreen (`lib/screens/home_screen.dart`)**:
   - Header chào hỏi và thẻ mục tiêu tuần chiếm phần đầu khá cao; phần "Hôm nay trong kế hoạch" cần được ưu tiên nổi bật hơn để người dùng biết ngay hôm nay cần làm gì.
4. **WorkoutScreen & ExerciseLibraryScreen**:
   - `WorkoutScreen` hiện dồn cả banner, nút tạo, danh sách template và form ghi nhanh theo chiều dọc dài.
   - `ExerciseLibraryScreen` dùng nhiều chip dropdown trên một hàng, cần gọn hơn và có bộ lọc trực quan hơn.
5. **CalendarScreen (`lib/screens/calendar_screen.dart`)**:
   - Chưa có thanh 7 ngày trong tuần trực quan để chọn ngày và xem kế hoạch/buổi tập thực tế của ngày đó ngay trên tab Lịch tập.
6. **ProgressScreen (`lib/screens/progress_screen.dart`)**:
   - Dồn nhiều biểu đồ dài trên một trang cuộn; cần phân nhóm rõ ràng (Tổng quan, Tập luyện, Cơ thể, Phục hồi, Insights) để không bị ngợp.
7. **Responsive**: Một số lưới và bố cục chưa thích ứng linh hoạt giữa màn hình điện thoại hẹp và màn hình rộng (Chrome/Desktop).
