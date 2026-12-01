import 'package:flutter/foundation.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:timezone/data/latest.dart' as tzdata;
import 'package:timezone/timezone.dart' as tz;

class NotificationService {
  final FlutterLocalNotificationsPlugin _plugin =
      FlutterLocalNotificationsPlugin();
  bool _initialized = false;

  /// Only Android and iOS have full local notification scheduling configured.
  bool get isSupportedPlatform =>
      !kIsWeb &&
      (defaultTargetPlatform == TargetPlatform.android ||
          defaultTargetPlatform == TargetPlatform.iOS);

  String get platformSupportMessage {
    if (kIsWeb) {
      return 'Trình duyệt Web chưa hỗ trợ thông báo cục bộ nền (chỉ hỗ trợ trên Android/iOS).';
    }
    if (!isSupportedPlatform) {
      return 'Nền tảng Desktop hiện chưa cấu hình thông báo cục bộ tự động.';
    }
    return 'Hỗ trợ thông báo cục bộ trên thiết bị này.';
  }

  Future<void> initialize({bool requestPermission = false}) async {
    if (!isSupportedPlatform) return;
    if (!_initialized) {
      tzdata.initializeTimeZones();
      tz.setLocalLocation(tz.getLocation('Asia/Ho_Chi_Minh'));
      const android = AndroidInitializationSettings('@mipmap/ic_launcher');
      const ios = DarwinInitializationSettings(
        requestAlertPermission: false,
        requestBadgePermission: false,
        requestSoundPermission: false,
      );
      await _plugin.initialize(
        const InitializationSettings(android: android, iOS: ios),
      );
      _initialized = true;
    }
    if (requestPermission) {
      await this.requestPermission();
    }
  }

  Future<bool> requestPermission() async {
    if (!isSupportedPlatform) return false;
    await initialize(requestPermission: false);
    if (defaultTargetPlatform == TargetPlatform.android) {
      final granted = await _plugin
          .resolvePlatformSpecificImplementation<
              AndroidFlutterLocalNotificationsPlugin>()
          ?.requestNotificationsPermission();
      return granted ?? true;
    }
    if (defaultTargetPlatform == TargetPlatform.iOS) {
      final granted = await _plugin
          .resolvePlatformSpecificImplementation<
              IOSFlutterLocalNotificationsPlugin>()
          ?.requestPermissions(alert: true, badge: true, sound: true);
      return granted ?? false;
    }
    return false;
  }

  Future<void> showNotification({
    required int id,
    required String title,
    required String body,
    String channelId = 'fittrack_smart',
    String channelName = 'Thông báo thông minh FitTrack',
  }) async {
    if (!isSupportedPlatform) return;
    await initialize(requestPermission: false);
    await _plugin.show(
      id,
      title,
      body,
      NotificationDetails(
        android: AndroidNotificationDetails(
          channelId,
          channelName,
          importance: Importance.defaultImportance,
          priority: Priority.defaultPriority,
        ),
        iOS: const DarwinNotificationDetails(),
      ),
    );
  }

  Future<void> scheduleDailyAt({
    required int id,
    required String title,
    required String body,
    required int hour,
    required int minute,
    String channelId = 'fittrack_reminders',
    String channelName = 'Nhắc lịch tập',
  }) async {
    if (!isSupportedPlatform) return;
    await initialize(requestPermission: false);
    await _plugin.cancel(id);
    final now = tz.TZDateTime.now(tz.local);
    var next =
        tz.TZDateTime(tz.local, now.year, now.month, now.day, hour, minute);
    if (!next.isAfter(now)) next = next.add(const Duration(days: 1));
    await _plugin.zonedSchedule(
      id,
      title,
      body,
      next,
      NotificationDetails(
        android: AndroidNotificationDetails(
          channelId,
          channelName,
          channelDescription: 'Nhắc nhở vận động & sức khỏe FitTrack VN',
          importance: Importance.defaultImportance,
          priority: Priority.defaultPriority,
        ),
        iOS: const DarwinNotificationDetails(),
      ),
      androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
      uiLocalNotificationDateInterpretation:
          UILocalNotificationDateInterpretation.absoluteTime,
      matchDateTimeComponents: DateTimeComponents.time,
    );
  }

  Future<void> cancelNotification(int id) async {
    if (!isSupportedPlatform || !_initialized) return;
    try {
      await _plugin.cancel(id);
    } catch (_) {}
  }

  Future<void> scheduleDailyReminder({int hour = 18, int minute = 0}) =>
      scheduleDailyAt(
        id: 1001,
        title: 'Đến giờ vận động rồi!',
        body: 'Dành một chút thời gian cho buổi tập hôm nay nhé.',
        hour: hour,
        minute: minute,
      );

  Future<void> cancelReminder() => cancelNotification(1001);

  Future<void> showSyncDone() async {
    if (!isSupportedPlatform) return;
    await showNotification(
      id: 1002,
      title: 'FitTrack VN',
      body: 'Dữ liệu của bạn đã được đồng bộ.',
      channelId: 'fittrack_sync',
      channelName: 'Đồng bộ dữ liệu',
    );
  }
}
