import '../core/date_time_utils.dart';
import '../models/gamification_models.dart';
import '../models/recovery_models.dart';
import '../models/training_plan_models.dart';
import 'notification_service.dart';

class NotificationContext {
  final PlannedWorkout? todaySchedule;
  final bool completedToday;
  final int weeklyGoal;
  final int weeklyProgress;
  final List<Challenge> activeChallenges;
  final bool hasSleepToday;
  final bool hasCheckInToday;
  final RecoveryStatus recoveryStatus;
  final DateTime? lastWorkoutAt;
  final NotificationPreferences preferences;
  final List<NotificationHistoryEntry> history;
  final bool platformSupported;

  const NotificationContext({
    required this.todaySchedule,
    required this.completedToday,
    required this.weeklyGoal,
    required this.weeklyProgress,
    required this.activeChallenges,
    required this.hasSleepToday,
    required this.hasCheckInToday,
    required this.recoveryStatus,
    required this.lastWorkoutAt,
    required this.preferences,
    required this.history,
    required this.platformSupported,
  });
}

class SmartNotificationDecision {
  final SmartNotificationType type;
  final int notificationId;
  final String title;
  final String body;
  final String dedupeKey;
  final bool isProactive;

  const SmartNotificationDecision({
    required this.type,
    required this.notificationId,
    required this.title,
    required this.body,
    required this.dedupeKey,
    this.isProactive = true,
  });
}

class SmartNotificationRuleEngine {
  const SmartNotificationRuleEngine();

  bool isInQuietHours(NotificationPreferences prefs, DateTime now) {
    final vn = DateTimeUtils.toVietnamWallClock(now);
    final hour = vn.hour;
    final start = prefs.quietStartHour;
    final end = prefs.quietEndHour;
    if (start == end) return false;
    if (start < end) {
      return hour >= start && hour < end;
    }
    // Overnight quiet hours (e.g. 22 -> 6)
    return hour >= start || hour < end;
  }

  int proactiveCountToday(
    List<NotificationHistoryEntry> history,
    DateTime now,
  ) {
    final todayKey = DateTimeUtils.toVietnamDateString(now);
    return history
        .where((h) =>
            h.type != SmartNotificationType.workoutCompletion &&
            DateTimeUtils.toVietnamDateString(h.sentAt) == todayKey)
        .length;
  }

  bool hasDedupeKey(List<NotificationHistoryEntry> history, String key) =>
      history.any((h) => h.dedupeKey == key);

  bool _canSendCommon(
    NotificationContext ctx,
    SmartNotificationType type,
    DateTime now, {
    bool isProactive = true,
  }) {
    final prefs = ctx.preferences;
    if (!ctx.platformSupported) return false;
    if (!prefs.masterEnabled || !prefs.permissionGranted) return false;
    if (!prefs.isTypeEnabled(type)) return false;
    if (isInQuietHours(prefs, now)) return false;

    final weekday = DateTimeUtils.toVietnamWallClock(now).weekday;
    if (!prefs.allowedWeekdays.contains(weekday)) return false;

    if (isProactive && proactiveCountToday(ctx.history, now) >= prefs.dailyLimit) {
      return false;
    }
    return true;
  }

  List<SmartNotificationDecision> evaluateProactive(
    NotificationContext ctx, {
    DateTime? nowOverride,
  }) {
    final now = nowOverride ?? DateTime.now();
    final todayKey = DateTimeUtils.toVietnamDateString(now);
    final decisions = <SmartNotificationDecision>[];
    var remainingDailyQuota =
        ctx.preferences.dailyLimit - proactiveCountToday(ctx.history, now);
    if (remainingDailyQuota <= 0) return const [];

    void tryAdd(SmartNotificationDecision d) {
      if (remainingDailyQuota <= 0) return;
      if (hasDedupeKey(ctx.history, d.dedupeKey)) return;
      decisions.add(d);
      remainingDailyQuota--;
    }

    // 1. Workout Reminder: only if scheduled today, not completed, not SafetyAlert/RecoveryNeeded
    if (_canSendCommon(ctx, SmartNotificationType.workoutReminder, now) &&
        ctx.todaySchedule != null &&
        !ctx.completedToday &&
        ctx.recoveryStatus != RecoveryStatus.safetyAlert &&
        ctx.recoveryStatus != RecoveryStatus.recoveryNeeded) {
      final hh = ctx.preferences.workoutReminderHour.toString().padLeft(2, '0');
      final mm =
          ctx.preferences.workoutReminderMinute.toString().padLeft(2, '0');
      tryAdd(
        SmartNotificationDecision(
          type: SmartNotificationType.workoutReminder,
          notificationId: 2001,
          title: 'Lịch tập hôm nay: ${ctx.todaySchedule!.title}',
          body:
              'Bạn có lịch tập hôm nay lúc $hh:$mm. Chuẩn bị cho buổi tập của mình nhé!',
          dedupeKey: 'workout_reminder:$todayKey',
        ),
      );
    }

    // 2. Recovery Reminder: only if not checked in today
    if (_canSendCommon(ctx, SmartNotificationType.recoveryReminder, now) &&
        !ctx.hasCheckInToday) {
      tryAdd(
        SmartNotificationDecision(
          type: SmartNotificationType.recoveryReminder,
          notificationId: 2002,
          title: 'Theo dõi phục hồi hôm nay',
          body:
              'Đừng quên ghi nhận giấc ngủ và cảm nhận phục hồi hôm nay.',
          dedupeKey: 'recovery_reminder:$todayKey',
        ),
      );
    }

    // 3. Challenge Reminder: only if active challenge exists
    if (_canSendCommon(ctx, SmartNotificationType.challengeReminder, now) &&
        ctx.activeChallenges.isNotEmpty) {
      final ch = ctx.activeChallenges.first;
      final daysLeft = ch.endDate.difference(now).inDays.clamp(0, 7);
      if (daysLeft <= 2) {
        tryAdd(
          SmartNotificationDecision(
            type: SmartNotificationType.challengeReminder,
            notificationId: 2003,
            title: 'Thử thách "${ch.title}"',
            body:
                'Thử thách tuần này còn $daysLeft ngày. Bạn đã đạt ${ch.currentProgress}/${ch.target}.',
            dedupeKey: 'challenge_reminder:${ch.id}:$todayKey',
          ),
        );
      }
    }

    // 4. Comeback Reminder: only if inactive >= 5 days and not sent in last 5 days
    if (_canSendCommon(ctx, SmartNotificationType.comebackReminder, now) &&
        ctx.lastWorkoutAt != null &&
        ctx.recoveryStatus != RecoveryStatus.safetyAlert) {
      final inactiveDays = now.difference(ctx.lastWorkoutAt!).inDays;
      final recentlySent = ctx.history.any((h) =>
          h.type == SmartNotificationType.comebackReminder &&
          now.difference(h.sentAt).inDays < 5);
      if (inactiveDays >= 5 && !recentlySent) {
        tryAdd(
          SmartNotificationDecision(
            type: SmartNotificationType.comebackReminder,
            notificationId: 2004,
            title: 'Bắt đầu lại nhẹ nhàng',
            body:
                'Đã một thời gian bạn chưa ghi nhận buổi tập. Khi sẵn sàng, hãy bắt đầu lại với mục tiêu vừa sức.',
            dedupeKey: 'comeback_reminder:$todayKey',
          ),
        );
      }
    }

    return decisions;
  }

  SmartNotificationDecision? evaluateWorkoutCompletion(
    NotificationContext ctx, {
    required String sessionId,
    required String sessionTitle,
    DateTime? nowOverride,
  }) {
    final now = nowOverride ?? DateTime.now();
    if (!_canSendCommon(
      ctx,
      SmartNotificationType.workoutCompletion,
      now,
      isProactive: false,
    )) {
      return null;
    }
    final key = 'workout_completion:$sessionId';
    if (hasDedupeKey(ctx.history, key)) return null;
    return SmartNotificationDecision(
      type: SmartNotificationType.workoutCompletion,
      notificationId: 2010,
      title: 'Hoàn thành "$sessionTitle"',
      body:
          'Bạn vừa hoàn thành buổi tập. Một bước tiến nữa đã được ghi nhận!',
      dedupeKey: key,
      isProactive: false,
    );
  }
}

class SmartNotificationService {
  final NotificationService _native;
  final SmartNotificationRuleEngine _ruleEngine;

  const SmartNotificationService({
    required NotificationService native,
    SmartNotificationRuleEngine ruleEngine =
        const SmartNotificationRuleEngine(),
  })  : _native = native,
        _ruleEngine = ruleEngine;

  bool get isSupportedPlatform => _native.isSupportedPlatform;
  String get platformSupportMessage => _native.platformSupportMessage;

  Future<bool> requestPermission() => _native.requestPermission();

  Future<List<NotificationHistoryEntry>> evaluateAndDispatch(
    NotificationContext ctx, {
    DateTime? nowOverride,
  }) async {
    final decisions = _ruleEngine.evaluateProactive(
      ctx,
      nowOverride: nowOverride,
    );
    return dispatchDecisions(
      decisions,
      ctx.history,
      nowOverride: nowOverride,
    );
  }

  Future<void> syncSchedules(NotificationContext ctx) async {
    if (!ctx.platformSupported ||
        !ctx.preferences.masterEnabled ||
        !ctx.preferences.permissionGranted) {
      await _native.cancelNotification(1001);
      await _native.cancelNotification(1003);
      return;
    }

    // Schedule workout reminder only when enabled, not a rest day, not SafetyAlert
    if (ctx.preferences.isTypeEnabled(SmartNotificationType.workoutReminder) &&
        ctx.todaySchedule != null &&
        !ctx.completedToday &&
        ctx.recoveryStatus != RecoveryStatus.safetyAlert &&
        ctx.recoveryStatus != RecoveryStatus.recoveryNeeded) {
      await _native.scheduleDailyAt(
        id: 1001,
        title: 'Lịch tập hôm nay: ${ctx.todaySchedule!.title}',
        body: 'Hãy chuẩn bị cho buổi tập của mình nhé!',
        hour: ctx.preferences.workoutReminderHour,
        minute: ctx.preferences.workoutReminderMinute,
      );
    } else {
      await _native.cancelNotification(1001);
    }

    if (ctx.preferences.isTypeEnabled(SmartNotificationType.sleepReminder)) {
      await _native.scheduleDailyAt(
        id: 1003,
        title: 'Giờ nghỉ ngơi',
        body: 'Đã đến giờ nghỉ ngơi theo lịch bạn đã chọn.',
        hour: ctx.preferences.sleepReminderHour,
        minute: ctx.preferences.sleepReminderMinute,
        channelId: 'fittrack_sleep',
        channelName: 'Nhắc giờ nghỉ ngơi',
      );
    } else {
      await _native.cancelNotification(1003);
    }
  }

  Future<List<NotificationHistoryEntry>> dispatchDecisions(
    List<SmartNotificationDecision> decisions,
    List<NotificationHistoryEntry> currentHistory, {
    DateTime? nowOverride,
  }) async {
    if (decisions.isEmpty || !_native.isSupportedPlatform) {
      return currentHistory;
    }
    final now = (nowOverride ?? DateTime.now()).toUtc();
    final nextHistory = List<NotificationHistoryEntry>.from(currentHistory);
    for (final d in decisions) {
      await _native.showNotification(
        id: d.notificationId,
        title: d.title,
        body: d.body,
      );
      nextHistory.add(
        NotificationHistoryEntry(
          id: d.dedupeKey,
          type: d.type,
          title: d.title,
          body: d.body,
          sentAt: now,
          dedupeKey: d.dedupeKey,
        ),
      );
    }
    return nextHistory;
  }

  Future<bool> sendTestNotification(NotificationPreferences prefs) async {
    if (!_native.isSupportedPlatform || !prefs.masterEnabled) return false;
    final granted = prefs.permissionGranted || await _native.requestPermission();
    if (!granted) return false;
    await _native.showNotification(
      id: 2999,
      title: 'FitTrack VN (Thử nghiệm)',
      body: 'Thông báo thông minh đang hoạt động trên thiết bị của bạn.',
    );
    return true;
  }
}
