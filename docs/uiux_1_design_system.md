# FitTrack VN – Sport Performance Design System

## 1. Bảng màu (`lib/theme/app_theme.dart`)
- **Primary**: `#16A36A` (xanh lá thể thao) & **Primary Dark**: `#0F2D25`
- **Secondary**: `#0F172A` (xanh navy/than đậm)
- **Background**: `#F4F6F8` | **Surface**: `#FFFFFF` | **Border**: `#E2E8F0`
- **Text**: `#0F172A` (chính), `#475569` (phụ), `#64748B` (mờ)
- **Semantic**: Success `#16A36A`, Warning `#D97706`, Error `#DC2626`, Info `#2563EB`

## 2. Spacing & Radius
- Spacing: `4 / 8 / 12 / 16 / 20 / 24`
- Radius: `10 / 14 / 18 / 22`
- Card dùng viền mảnh `#E2E8F0` (`elevation: 0`) thay cho shadow/gradient dày.

## 3. Shared Components (`lib/widgets/app_widgets.dart`)
- `AppSectionHeader`: tiêu đề khu vực kèm hành động phụ.
- `StatCard`: thẻ số liệu thể thao với icon, số lớn nổi bật, nhãn rõ ràng.
- `StatusBadge`: badge trạng thái luôn đi kèm màu + icon/text mô tả.
- `EmptyStateCard`: empty state có icon minh họa, hướng dẫn và CTA.
- `SectionContainer`: container chuẩn hóa padding và viền.
