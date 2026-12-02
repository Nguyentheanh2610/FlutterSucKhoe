import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';
import '../models/gamification_models.dart';
import '../providers/fittrack_provider.dart';
import '../theme/app_theme.dart';
import '../widgets/app_widgets.dart';

class NotificationSettingsScreen extends StatelessWidget {
  const NotificationSettingsScreen({super.key});

  Future<void> _pickTime(
    BuildContext context,
    FitTrackProvider p, {
    required bool isWorkout,
  }) async {
    final prefs = p.notificationPrefs;
    final initial = TimeOfDay(
      hour: isWorkout ? prefs.workoutReminderHour : prefs.sleepReminderHour,
      minute:
          isWorkout ? prefs.workoutReminderMinute : prefs.sleepReminderMinute,
    );
    final picked = await showTimePicker(context: context, initialTime: initial);
    if (picked == null) return;
    final next = isWorkout
        ? prefs.copyWith(
            workoutReminderHour: picked.hour,
            workoutReminderMinute: picked.minute,
          )
        : prefs.copyWith(
            sleepReminderHour: picked.hour,
            sleepReminderMinute: picked.minute,
          );
    await p.updateNotificationPreferences(next);
  }

  @override
  Widget build(BuildContext context) {
    final p = context.watch<FitTrackProvider>();
    final prefs = p.notificationPrefs;
    final supported = p.smartNotifications.isSupportedPlatform;

    return Scaffold(
      appBar: AppBar(title: const Text('Cài đặt thông báo')),
      body: ListView(
        padding: const EdgeInsets.all(AppSpacing.lg),
        children: [
          Card(
            color: supported ? AppColors.successSoft : AppColors.warningSoft,
            child: Padding(
              padding: const EdgeInsets.all(AppSpacing.md),
              child: Row(
                children: [
                  Icon(
                    supported ? Icons.notifications_active_outlined : Icons.info_outline,
                    color: supported ? AppColors.primary : AppColors.warning,
                  ),
                  const SizedBox(width: AppSpacing.md),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          supported
                              ? (prefs.permissionGranted
                                  ? 'Quyền thông báo: Đã cấp'
                                  : 'Quyền thông báo: Chưa cấp (sẽ hỏi khi bạn bật)')
                              : 'Giới hạn nền tảng',
                          style: const TextStyle(fontWeight: FontWeight.w700),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          p.smartNotifications.platformSupportMessage,
                          style: const TextStyle(fontSize: 12),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: AppSpacing.md),

          Card(
            child: SwitchListTile(
              title: const Text(
                'Bật thông báo thông minh',
                style: TextStyle(fontWeight: FontWeight.w700),
              ),
              subtitle: const Text(
                'Tự động tôn trọng giờ yên tĩnh và không nhắc vào ngày nghỉ.',
              ),
              value: prefs.masterEnabled,
              onChanged: (val) => p.updateNotificationPreferences(
                prefs.copyWith(masterEnabled: val),
                requestNativePermission: val,
              ),
            ),
          ),
          const SizedBox(height: AppSpacing.lg),

          const AppSectionHeader(title: 'Loại thông báo'),
          Card(
            child: Column(
              children: SmartNotificationType.values.map((type) {
                return SwitchListTile(
                  title: Text(type.label),
                  subtitle: Text(
                    type.description,
                    style: const TextStyle(fontSize: 12),
                  ),
                  value: prefs.enabledTypes[type] ?? false,
                  onChanged: prefs.masterEnabled
                      ? (val) {
                          final nextMap = Map<SmartNotificationType, bool>.from(
                            prefs.enabledTypes,
                          )..[type] = val;
                          p.updateNotificationPreferences(
                            prefs.copyWith(enabledTypes: nextMap),
                          );
                        }
                      : null,
                );
              }).toList(),
            ),
          ),
          const SizedBox(height: AppSpacing.lg),

          const AppSectionHeader(title: 'Lịch & Giờ yên tĩnh (Quiet Hours)'),
          Card(
            child: Column(
              children: [
                ListTile(
                  title: const Text('Giờ nhắc tập'),
                  trailing: Text(
                    '${prefs.workoutReminderHour.toString().padLeft(2, '0')}:${prefs.workoutReminderMinute.toString().padLeft(2, '0')}',
                    style: const TextStyle(fontWeight: FontWeight.w700),
                  ),
                  onTap: () => _pickTime(context, p, isWorkout: true),
                ),
                const Divider(height: 1),
                ListTile(
                  title: const Text('Giờ nhắc nghỉ ngơi'),
                  trailing: Text(
                    '${prefs.sleepReminderHour.toString().padLeft(2, '0')}:${prefs.sleepReminderMinute.toString().padLeft(2, '0')}',
                    style: const TextStyle(fontWeight: FontWeight.w700),
                  ),
                  onTap: () => _pickTime(context, p, isWorkout: false),
                ),
                const Divider(height: 1),
                ListTile(
                  title: const Text('Giờ yên tĩnh (Không gửi thông báo)'),
                  subtitle: Text(
                    'Từ ${prefs.quietStartHour}:00 đến ${prefs.quietEndHour}:00',
                  ),
                  trailing: DropdownButton<int>(
                    value: prefs.dailyLimit,
                    underline: const SizedBox.shrink(),
                    items: const [1, 2, 3]
                        .map(
                          (v) => DropdownMenuItem(
                            value: v,
                            child: Text('Tối đa $v/ngày'),
                          ),
                        )
                        .toList(),
                    onChanged: (v) {
                      if (v == null) return;
                      p.updateNotificationPreferences(
                        prefs.copyWith(dailyLimit: v),
                      );
                    },
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: AppSpacing.lg),

          if (supported)
            OutlinedButton.icon(
              onPressed: prefs.masterEnabled
                  ? () async {
                      final ok = await p.sendTestNotification();
                      if (!context.mounted) return;
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(
                          content: Text(
                            ok
                                ? 'Đã gửi thông báo thử nghiệm!'
                                : 'Chưa có quyền gửi thông báo.',
                          ),
                        ),
                      );
                    }
                  : null,
              icon: const Icon(Icons.notifications_outlined),
              label: const Text('Gửi thử thông báo'),
            ),
        ],
      ),
    );
  }
}
