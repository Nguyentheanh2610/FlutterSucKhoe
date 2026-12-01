# UI/UX – Navigation & Trang chủ (`AppShell`, `HomeScreen`, `AuthScreen`)

- **5 Tab (`AppShell`)**: Trang chủ, Tập luyện, Lịch tập, Tiến độ, Cá nhân — dùng `NavigationBar` Material 3 với `selectedIcon` rõ ràng và `ConstrainedBox(maxWidth: 1040)` cho màn hình lớn.
- **HomeScreen**: Ưu tiên **Active Workout Resume** (nếu đang tập) và **Buổi tập hôm nay** (nếu có kế hoạch), tiếp theo là **Mục tiêu tuần này**, **Thao tác nhanh** (2 cột mobile / 4 cột màn hình rộng), **Bắt đầu nhanh theo bộ môn** và **Hoạt động gần đây** (tối đa 3 buổi).
- **AuthScreen**: Header Sport Navy (`AppColors.secondary`) + card đăng nhập/đăng ký gọn gàng, giữ nguyên `AuthService`.
