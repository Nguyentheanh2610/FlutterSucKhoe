import 'package:uuid/uuid.dart';
import '../core/date_time_utils.dart';
import '../models/fitness_models.dart';
import '../models/training_plan_models.dart';

class AdaptivePlanEngine {
  final Uuid _uuid;

  const AdaptivePlanEngine({Uuid uuid = const Uuid()}) : _uuid = uuid;

  /// Resolves the current week status of each [PlannedWorkout] based on
  /// real completed [WorkoutSession] records in Vietnam timezone (UTC+7).
  Map<String, PlannedSessionStatus> resolveWeeklyStatuses({
    required TrainingPlan plan,
    required List<WorkoutSession> sessions,
    DateTime? nowOverride,
  }) {
    final now = nowOverride ?? DateTime.now();
    final weekStart = DateTimeUtils.startOfVietnamWeek(now);
    final currentVnWeekday = DateTimeUtils.toVietnamWallClock(now).weekday;

    final completedThisWeek = sessions.where((s) =>
        !s.isDeleted &&
        s.status == WorkoutStatus.completed &&
        !s.startedAt.isBefore(weekStart)).toList();

    final result = <String, PlannedSessionStatus>{};

    for (final pw in plan.workouts) {
      if (pw.isSkipped) {
        result[pw.id] = PlannedSessionStatus.skipped;
        continue;
      }

      final isDone = _isPlannedWorkoutCompleted(pw, completedThisWeek);
      if (isDone) {
        result[pw.id] = PlannedSessionStatus.completed;
      } else if (pw.weekday < currentVnWeekday) {
        result[pw.id] = PlannedSessionStatus.missed;
      } else if (pw.weekday == currentVnWeekday) {
        result[pw.id] = PlannedSessionStatus.today;
      } else {
        result[pw.id] = PlannedSessionStatus.upcoming;
      }
    }

    return result;
  }

  bool _isPlannedWorkoutCompleted(
    PlannedWorkout pw,
    List<WorkoutSession> completedSessions,
  ) {
    for (final s in completedSessions) {
      if (pw.completedSessionId != null && s.id == pw.completedSessionId) {
        return true;
      }
      final sWeekday = DateTimeUtils.toVietnamWallClock(s.startedAt).weekday;
      if (sWeekday == pw.weekday &&
          (s.title == pw.title || s.category == pw.category)) {
        return true;
      }
    }
    return false;
  }

  PlanProgressSummary calculateProgress({
    required TrainingPlan plan,
    required List<WorkoutSession> sessions,
    DateTime? nowOverride,
  }) {
    final now = nowOverride ?? DateTime.now();
    final statuses = resolveWeeklyStatuses(
      plan: plan,
      sessions: sessions,
      nowOverride: now,
    );

    final scheduled = plan.workouts.length;
    var completedThisWeek = 0;
    var missedThisWeek = 0;
    for (final status in statuses.values) {
      if (status == PlannedSessionStatus.completed) completedThisWeek++;
      if (status == PlannedSessionStatus.missed) missedThisWeek++;
    }
    final restDays = (7 - scheduled).clamp(0, 7);
    final rate = scheduled == 0 ? 0.0 : (completedThisWeek / scheduled).clamp(0.0, 1.0);

    final planSessions = sessions.where((s) =>
        !s.isDeleted &&
        s.status == WorkoutStatus.completed &&
        !s.startedAt.isBefore(plan.startDate)).toList();

    final totalMinutes =
        planSessions.fold<int>(0, (sum, s) => sum + s.durationMinutes);
    final totalSets =
        planSessions.fold<int>(0, (sum, s) => sum + s.totalCompletedSets);
    final totalVolume =
        planSessions.fold<double>(0.0, (sum, s) => sum + s.totalVolume);

    final streakWeeks = _calculateStreakWeeks(plan, planSessions, now);

    String evaluation;
    if (completedThisWeek == 0 && missedThisWeek == 0) {
      evaluation = 'Kế hoạch đã sẵn sàng. Hãy bắt đầu buổi tập đầu tiên trong tuần!';
    } else if (missedThisWeek >= 2) {
      evaluation =
          'Bạn đã bỏ lỡ $missedThisWeek buổi trong tuần này. Có thể điều chỉnh lịch nhẹ nhàng hơn để dễ duy trì.';
    } else if (completedThisWeek >= scheduled && scheduled > 0) {
      evaluation =
          'Tuyệt vời! Bạn đã hoàn thành $completedThisWeek/$scheduled buổi tập tuần này.';
    } else {
      evaluation =
          'Bạn đã hoàn thành $completedThisWeek/$scheduled buổi tập tuần này. Hãy tiếp tục duy trì nhé!';
    }

    return PlanProgressSummary(
      scheduledThisWeek: scheduled,
      completedThisWeek: completedThisWeek,
      missedThisWeek: missedThisWeek,
      restDaysThisWeek: restDays,
      weeklyCompletionRate: rate,
      totalCompletedInPlan: planSessions.length,
      totalMinutesInPlan: totalMinutes,
      totalSetsInPlan: totalSets,
      totalVolumeInPlan: totalVolume,
      streakWeeks: streakWeeks,
      evaluationMessage: evaluation,
    );
  }

  int _calculateStreakWeeks(
    TrainingPlan plan,
    List<WorkoutSession> completedSessions,
    DateTime now,
  ) {
    if (completedSessions.isEmpty || plan.daysPerWeek <= 0) return 0;
    var streak = 0;
    var cursorWeekStart = DateTimeUtils.startOfVietnamWeek(now);
    for (var i = 0; i < 12; i++) {
      final weekEnd = cursorWeekStart.add(const Duration(days: 7));
      final count = completedSessions
          .where((s) =>
              !s.startedAt.isBefore(cursorWeekStart) &&
              s.startedAt.isBefore(weekEnd))
          .length;
      if (count >= (plan.daysPerWeek * 0.6).ceil()) {
        streak++;
        cursorWeekStart = cursorWeekStart.subtract(const Duration(days: 7));
      } else {
        if (i == 0) {
          // Current week may still be in progress; check previous week before breaking.
          cursorWeekStart = cursorWeekStart.subtract(const Duration(days: 7));
          continue;
        }
        break;
      }
    }
    return streak;
  }

  List<PlanRecommendation> evaluateRecommendations({
    required TrainingPlan plan,
    required TrainingProfile? profile,
    required List<WorkoutSession> sessions,
    required List<PlanRecommendation> existing,
    DateTime? nowOverride,
  }) {
    if (plan.status != TrainingPlanStatus.active) return existing;

    final now = (nowOverride ?? DateTime.now()).toUtc();
    final progress = calculateProgress(
      plan: plan,
      sessions: sessions,
      nowOverride: now,
    );

    final updated = [...existing];

    bool hasRecentOrUnread(RecommendationActionType type) {
      return updated.any((r) =>
          r.planId == plan.id &&
          r.actionType == type &&
          (r.status == RecommendationStatus.unread ||
              now.difference(r.createdAt).inDays < 7));
    }

    // 1. Missed workouts >= 2 in current week -> suggest reducing days or duration.
    if (progress.missedThisWeek >= 2 &&
        !hasRecentOrUnread(RecommendationActionType.reduceDays) &&
        plan.daysPerWeek > 2) {
      updated.insert(
        0,
        PlanRecommendation(
          id: _uuid.v4(),
          planId: plan.id,
          title: 'Giảm tần suất xuống ${plan.daysPerWeek - 1} buổi/tuần?',
          content:
              'Hệ thống nhận thấy bạn đang bỏ lỡ ${progress.missedThisWeek} buổi tuần này. Giảm bớt 1 buổi giúp lịch dễ theo hơn.',
          reason: 'Bỏ lỡ ${progress.missedThisWeek} buổi trong tuần hiện tại.',
          priority: RecommendationPriority.high,
          actionType: RecommendationActionType.reduceDays,
          createdAt: now,
        ),
      );
    }

    // 2. Long inactivity (>= 10 days since last completed session or plan start).
    final completed = sessions
        .where((s) => !s.isDeleted && s.status == WorkoutStatus.completed)
        .toList()
      ..sort((a, b) => b.startedAt.compareTo(a.startedAt));
    final lastActivity =
        completed.isNotEmpty ? completed.first.startedAt : plan.startDate;
    final daysSinceLast = now.difference(lastActivity).inDays;
    if (daysSinceLast >= 10 &&
        !hasRecentOrUnread(RecommendationActionType.resumeLight)) {
      updated.insert(
        0,
        PlanRecommendation(
          id: _uuid.v4(),
          planId: plan.id,
          title: 'Quay lại nhẹ nhàng sau $daysSinceLast ngày nghỉ',
          content:
              'Bạn đã tạm nghỉ $daysSinceLast ngày. Hãy bắt đầu lại với thời lượng ngắn hơn để cơ thể làm quen dần, không cần tập bù các buổi cũ.',
          reason: 'Không có buổi tập hoàn thành trong $daysSinceLast ngày qua.',
          priority: RecommendationPriority.medium,
          actionType: RecommendationActionType.resumeLight,
          createdAt: now,
        ),
      );
    }

    // 3. Consistent completion -> suggest increasing difficulty gently.
    if (progress.streakWeeks >= 2 &&
        progress.totalCompletedInPlan >= 4 &&
        !hasRecentOrUnread(RecommendationActionType.increaseDifficulty)) {
      updated.insert(
        0,
        PlanRecommendation(
          id: _uuid.v4(),
          planId: plan.id,
          title: 'Sẵn sàng nâng nhẹ độ khó?',
          content:
              'Bạn đã duy trì đều đặn ${progress.streakWeeks} tuần liên tiếp. Có thể tăng thêm 1 hiệp ở các bài chính để tiếp tục tiến bộ.',
          reason: 'Duy trì kế hoạch đều đặn ${progress.streakWeeks} tuần.',
          priority: RecommendationPriority.low,
          actionType: RecommendationActionType.increaseDifficulty,
          createdAt: now,
        ),
      );
    }

    // 4. Schedule changed in TrainingProfile -> suggest shifting weekdays.
    if (profile != null &&
        profile.availableWeekdays.isNotEmpty &&
        !hasRecentOrUnread(RecommendationActionType.shiftWeekdays)) {
      final planDays = plan.workouts.map((w) => w.weekday).toSet();
      final profileDays = profile.availableWeekdays.toSet();
      if (!profileDays.containsAll(planDays)) {
        updated.insert(
          0,
          PlanRecommendation(
            id: _uuid.v4(),
            planId: plan.id,
            title: 'Cập nhật ngày tập theo lịch rảnh mới',
            content:
                'Ngày rảnh trong hồ sơ đã thay đổi. Bạn có thể sắp xếp lại các buổi tập vào những ngày mới.',
            reason: 'Ngày tập hiện tại chưa khớp với ngày rảnh trong hồ sơ.',
            priority: RecommendationPriority.medium,
            actionType: RecommendationActionType.shiftWeekdays,
            createdAt: now,
          ),
        );
      }
    }

    return updated;
  }
}
