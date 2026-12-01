# GĐ8.4 – UI/UX Polish (`g8_4_ui_ux_polish.md`)

## 1. Responsive & Consistency
- Giữ thống nhất `AppColors`, `AppSpacing`, `AppRadius`, `AppTheme.lightTheme` (`lib/theme/app_theme.dart`) và `lib/widgets/app_widgets.dart`.
- Đã kiểm thử responsive ở chiều rộng hẹp `360px` cho `HomeScreen`, `ProgressScreen`, `ProfileScreen`, `CalendarScreen`, `FitTrackAssistantScreen`, `AchievementsScreen`, `ChallengesScreen`, `NotificationSettingsScreen`.

## 2. Cải tiến đã thực hiện trong GĐ8
- Chuyển dialog sửa buổi tập trong `CalendarScreen` (`_editWorkout`) sang `StatefulWidget` (`_EditSessionDialog`) để `TextEditingController` được `dispose()` đúng lifecycle sau khi route đóng, tránh lỗi `_dependents.isEmpty` trên Flutter Web.
