# UI/UX – Responsive & Accessibility

- **Responsive**: `AppShell` giới hạn chiều rộng tối đa `1040px` căn giữa trên desktop/web; `HomeScreen` dùng `LayoutBuilder` chuyển lưới Quick Actions từ 2 cột (mobile) sang 4 cột (màn hình rộng `>= 600px`) và lưới bộ môn từ 2 sang 3 cột (`>= 640px`).
- **Accessibility & Trạng thái**: Mọi `StatusBadge` đều kết hợp cả màu sắc lẫn icon/nhãn chữ; các dialog nhập liệu đều dùng `StatefulWidget` riêng để quản lý vòng đời `TextEditingController` an toàn; mọi màn hình đều có `EmptyStateCard` hướng dẫn hành động.
