import 'package:flutter/foundation.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:timezone/data/latest.dart' as tzdata;
import 'package:timezone/timezone.dart' as tz;

class NotificationService {
  final FlutterLocalNotificationsPlugin _plugin =
      FlutterLocalNotificationsPlugin();

  Future<void> initialize() async {
    tzdata.initializeTimeZones();
    tz.setLocalLocation(tz.getLocation('Asia/Ho_Chi_Minh'));
    const android = AndroidInitializationSettings('@mipmap/ic_launcher');
    const ios = DarwinInitializationSettings();
    await _plugin
        .initialize(const InitializationSettings(android: android, iOS: ios));
    await _plugin
        .resolvePlatformSpecificImplementation<
            AndroidFlutterLocalNotificationsPlugin>()
        ?.requestNotificationsPermission();
  }

  Future<void> scheduleDailyReminder({int hour = 18, int minute = 0}) async {
    await _plugin.cancel(1001);
    final now = tz.TZDateTime.now(tz.local);
    var next =
        tz.TZDateTime(tz.local, now.year, now.month, now.day, hour, minute);
    if (!next.isAfter(now)) next = next.add(const Duration(days: 1));
    await _plugin.zonedSchedule(
      1001,
      'Đến giờ vận động rồi!',
      'Dành một chút thời gian cho buổi tập hôm nay nhé.',
      next,
      const NotificationDetails(
          android: AndroidNotificationDetails(
              'fittrack_reminders', 'Nhắc lịch tập',
              channelDescription: 'Nhắc nhở vận động hằng ngày',
              importance: Importance.defaultImportance,
              priority: Priority.defaultPriority),
          iOS: DarwinNotificationDetails()),
      androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
      uiLocalNotificationDateInterpretation:
          UILocalNotificationDateInterpretation.absoluteTime,
      matchDateTimeComponents: DateTimeComponents.time,
    );
  }

  Future<void> cancelReminder() => _plugin.cancel(1001);
  Future<void> showSyncDone() async {
    if (kIsWeb) return;
    await initialize();
    await _plugin.show(
        1002,
        'FitTrack VN',
        'Dữ liệu của bạn đã được đồng bộ.',
        const NotificationDetails(
            android: AndroidNotificationDetails(
                'fittrack_sync', 'Đồng bộ dữ liệu')));
  }
}
