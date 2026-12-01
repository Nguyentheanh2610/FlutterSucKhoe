import '../models/fitness_models.dart';
import '../models/recovery_models.dart';
import 'progress_analytics_service.dart';
import 'recovery_engine.dart';

enum InsightCategory {
  workoutFrequency('Tần suất tập'),
  trainingDuration('Thời lượng tập'),
  trainingVolume('Khối lượng tạ'),
  workoutConsistency('Tính đều đặn'),
  bodyMetrics('Chỉ số cơ thể'),
  sleep('Giấc ngủ'),
  recovery('Phục hồi');

  final String label;
  const InsightCategory(this.label);
}

enum InsightPriority { high, medium, low }

class ProgressInsight {
  final String id;
  final InsightCategory category;
  final String title;
  final String description;
  final String evidence;
  final InsightPriority priority;
  final bool isInsufficientData;
  final String periodLabel;

  const ProgressInsight({
    required this.id,
    required this.category,
    required this.title,
    required this.description,
    required this.evidence,
    required this.priority,
    this.isInsufficientData = false,
    this.periodLabel = '',
  });
}

class ProgressInsightEngine {
  final ProgressAnalyticsService _analytics;
  final RecoveryEngine _recoveryEngine;

  const ProgressInsightEngine({
    ProgressAnalyticsService analytics = const ProgressAnalyticsService(),
    RecoveryEngine recoveryEngine = const RecoveryEngine(),
  })  : _analytics = analytics,
        _recoveryEngine = recoveryEngine;

  List<ProgressInsight> generate({
    required List<WorkoutSession> sessions,
    required List<HealthMetric> metrics,
    required List<SleepRecord> sleepRecords,
    required List<WellnessCheckIn> checkIns,
    required int weeklyGoal,
    DateTime? nowOverride,
  }) {
    final now = nowOverride ?? DateTime.now();
    final insights = <ProgressInsight>[
      _buildFrequencyInsight(sessions, weeklyGoal, now),
      _buildDurationInsight(sessions, now),
      _buildVolumeInsight(sessions, now),
      _buildConsistencyInsight(sessions, weeklyGoal, now),
      _buildBodyMetricsInsight(metrics, now),
      _buildSleepInsight(sleepRecords, now),
      _buildRecoveryInsight(checkIns, sleepRecords, now),
    ];

    insights.sort((a, b) {
      if (a.isInsufficientData != b.isInsufficientData) {
        return a.isInsufficientData ? 1 : -1;
      }
      return a.priority.index.compareTo(b.priority.index);
    });
    return insights;
  }

  ProgressInsight _buildFrequencyInsight(
    List<WorkoutSession> sessions,
    int weeklyGoal,
    DateTime now,
  ) {
    final completed = _analytics.completedSessions(sessions);
    if (completed.isEmpty) {
      return const ProgressInsight(
        id: 'freq_insufficient',
        category: InsightCategory.workoutFrequency,
        title: 'Chưa có buổi tập hoàn thành',
        description:
            'Hoàn thành buổi tập đầu tiên để hệ thống thống kê tần suất theo tuần.',
        evidence: '0 buổi tập hợp lệ (trạng thái hoàn thành).',
        priority: InsightPriority.medium,
        isInsufficientData: true,
        periodLabel: 'Tuần này',
      );
    }

    final consistency = _analytics.consistencySummary(
      completed,
      weeklyGoal: weeklyGoal,
      nowOverride: now,
    );
    final goal = weeklyGoal <= 0 ? 1 : weeklyGoal;
    final done = consistency.sessionsThisWeek;
    final activeDays = consistency.activeDaysThisWeek;

    if (done >= goal) {
      return ProgressInsight(
        id: 'freq_goal_met',
        category: InsightCategory.workoutFrequency,
        title: 'Đã hoàn thành mục tiêu tuần ($done/$goal buổi)',
        description:
            'Bạn đã duy trì tập luyện trong $activeDays ngày ở tuần hiện tại.',
        evidence: '$done buổi hoàn thành / mục tiêu $goal buổi tuần này.',
        priority: InsightPriority.low,
        periodLabel: 'Tuần này',
      );
    }

    final remaining = goal - done;
    return ProgressInsight(
      id: 'freq_progress',
      category: InsightCategory.workoutFrequency,
      title: 'Bạn hoàn thành $done/$goal buổi trong tuần',
      description:
          'Còn $remaining buổi nữa để đạt mục tiêu tuần. Hãy ưu tiên phân bổ thời gian phù hợp.',
      evidence: '$done buổi hoàn thành trong $activeDays ngày tuần này.',
      priority: done == 0 ? InsightPriority.high : InsightPriority.medium,
      periodLabel: 'Tuần này',
    );
  }

  ProgressInsight _buildDurationInsight(
    List<WorkoutSession> sessions,
    DateTime now,
  ) {
    final trend = _analytics.durationTrend(
      sessions,
      range: ProgressTimeRange.weeks4,
      nowOverride: now,
    );
    final prev = trend[trend.length - 2];
    final curr = trend.last;

    if (prev.sessionCount == 0 && curr.sessionCount == 0) {
      return const ProgressInsight(
        id: 'dur_insufficient',
        category: InsightCategory.trainingDuration,
        title: 'Chưa đủ dữ liệu thời lượng 2 tuần gần đây',
        description:
            'Cần dữ liệu buổi tập hoàn thành ở tuần trước và tuần này để so sánh xu hướng.',
        evidence: 'Tuần trước: 0 phút, Tuần này: 0 phút.',
        priority: InsightPriority.low,
        isInsufficientData: true,
        periodLabel: '2 tuần gần nhất',
      );
    }

    if (prev.sessionCount == 0) {
      return ProgressInsight(
        id: 'dur_curr_only',
        category: InsightCategory.trainingDuration,
        title: 'Tuần này đã tập ${curr.value.round()} phút',
        description:
            'Tuần trước chưa ghi nhận buổi tập hoàn thành nên chưa thể so sánh tăng/giảm.',
        evidence:
            'Tuần này: ${curr.value.round()} phút (${curr.sessionCount} buổi).',
        priority: InsightPriority.low,
        isInsufficientData: true,
        periodLabel: 'Tuần này',
      );
    }

    final currMin = curr.value.round();
    final prevMin = prev.value.round();
    final diff = currMin - prevMin;

    if (diff == 0) {
      return ProgressInsight(
        id: 'dur_equal',
        category: InsightCategory.trainingDuration,
        title: 'Thời lượng tập ổn định ở mức $currMin phút',
        description:
            'Tổng thời gian tập tuần này bằng với tuần trước.',
        evidence: 'Tuần này: $currMin phút | Tuần trước: $prevMin phút.',
        priority: InsightPriority.low,
        periodLabel: 'Tuần này vs Tuần trước',
      );
    }

    final pct = ((diff.abs() / prevMin) * 100).round();
    if (diff > 0) {
      return ProgressInsight(
        id: 'dur_up',
        category: InsightCategory.trainingDuration,
        title: 'Thời lượng tập tăng $pct% so với tuần trước',
        description:
            'Tổng thời gian vận động tuần này tăng thêm $diff phút.',
        evidence: 'Tuần này: $currMin phút | Tuần trước: $prevMin phút.',
        priority: InsightPriority.medium,
        periodLabel: 'Tuần này vs Tuần trước',
      );
    }

    return ProgressInsight(
      id: 'dur_down',
      category: InsightCategory.trainingDuration,
      title: 'Thời lượng tập giảm $diff phút so với tuần trước'.replaceAll('-', ''),
      description:
          'Tổng thời gian tập tuần này ít hơn tuần trước $pct%. Có thể bạn đang giảm tải hoặc sắp xếp lại lịch.',
      evidence: 'Tuần này: $currMin phút | Tuần trước: $prevMin phút.',
      priority: InsightPriority.low,
      periodLabel: 'Tuần này vs Tuần trước',
    );
  }

  ProgressInsight _buildVolumeInsight(
    List<WorkoutSession> sessions,
    DateTime now,
  ) {
    final trend = _analytics.volumeTrend(
      sessions,
      range: ProgressTimeRange.weeks4,
      nowOverride: now,
    );
    final prev = trend[trend.length - 2];
    final curr = trend.last;

    if (prev.value <= 0 && curr.value <= 0) {
      return const ProgressInsight(
        id: 'vol_insufficient',
        category: InsightCategory.trainingVolume,
        title: 'Chưa đủ dữ liệu khối lượng tạ',
        description:
            'Ghi nhận các hiệp tập có mức tạ (Strength) để theo dõi xu hướng khối lượng tạ.',
        evidence: 'Volume tuần trước: 0 kg, tuần này: 0 kg.',
        priority: InsightPriority.low,
        isInsufficientData: true,
        periodLabel: '2 tuần gần nhất',
      );
    }

    if (prev.value <= 0) {
      return ProgressInsight(
        id: 'vol_curr_only',
        category: InsightCategory.trainingVolume,
        title: 'Khối lượng tạ tuần này đạt ${curr.value.toStringAsFixed(0)} kg',
        description:
            'Tuần trước chưa có dữ liệu tạ để đối chiếu mức thay đổi.',
        evidence: 'Tuần này: ${curr.value.toStringAsFixed(0)} kg.',
        priority: InsightPriority.low,
        isInsufficientData: true,
        periodLabel: 'Tuần này',
      );
    }

    final diff = curr.value - prev.value;
    if (diff.abs() < 1) {
      return ProgressInsight(
        id: 'vol_equal',
        category: InsightCategory.trainingVolume,
        title: 'Khối lượng tạ giữ ổn định (${curr.value.toStringAsFixed(0)} kg)',
        description: 'Tổng volume tạ tuần này tương đương tuần trước.',
        evidence:
            'Tuần này: ${curr.value.toStringAsFixed(0)} kg | Tuần trước: ${prev.value.toStringAsFixed(0)} kg.',
        priority: InsightPriority.low,
        periodLabel: 'Tuần này vs Tuần trước',
      );
    }

    final pct = ((diff.abs() / prev.value) * 100).round();
    final dirText = diff > 0 ? 'tăng $pct%' : 'giảm $pct%';
    return ProgressInsight(
      id: diff > 0 ? 'vol_up' : 'vol_down',
      category: InsightCategory.trainingVolume,
      title: 'Volume tạ tuần này $dirText so với tuần trước',
      description: diff > 0
          ? 'Tổng khối lượng tạ tăng ${diff.toStringAsFixed(0)} kg. Chú ý theo dõi cảm nhận phục hồi.'
          : 'Tổng khối lượng tạ giảm ${diff.abs().toStringAsFixed(0)} kg so với tuần trước.',
      evidence:
          'Tuần này: ${curr.value.toStringAsFixed(0)} kg | Tuần trước: ${prev.value.toStringAsFixed(0)} kg.',
      priority: InsightPriority.medium,
      periodLabel: 'Tuần này vs Tuần trước',
    );
  }

  ProgressInsight _buildConsistencyInsight(
    List<WorkoutSession> sessions,
    int weeklyGoal,
    DateTime now,
  ) {
    final completed = _analytics.completedSessions(sessions);
    if (completed.length < 2) {
      return const ProgressInsight(
        id: 'cons_insufficient',
        category: InsightCategory.workoutConsistency,
        title: 'Chưa đủ dữ liệu đánh giá độ đều đặn',
        description:
            'Cần ít nhất 2 buổi tập hoàn thành để nhận diện nhịp độ duy trì.',
        evidence: 'Số buổi hợp lệ hiện có ít hơn 2.',
        priority: InsightPriority.low,
        isInsufficientData: true,
        periodLabel: 'Toàn thời gian',
      );
    }

    final c = _analytics.consistencySummary(
      completed,
      weeklyGoal: weeklyGoal,
      nowOverride: now,
    );

    if (c.weeklyStreak >= 2) {
      return ProgressInsight(
        id: 'cons_streak',
        category: InsightCategory.workoutConsistency,
        title: 'Duy trì tập luyện ${c.weeklyStreak} tuần liên tiếp',
        description:
            'Bạn đã có ít nhất 1 buổi tập hoàn thành mỗi tuần trong ${c.weeklyStreak} tuần liền.',
        evidence:
            'Chuỗi hiện tại: ${c.weeklyStreak} tuần | Tổng tuần hoạt động: ${c.activeWeeksCount}.',
        priority: InsightPriority.medium,
        periodLabel: 'Theo tuần',
      );
    }

    return ProgressInsight(
      id: 'cons_active_weeks',
      category: InsightCategory.workoutConsistency,
      title: 'Đã tập trong ${c.activeWeeksCount} tuần khác nhau',
      description:
          'Đặt lịch tập cố định các ngày trong tuần giúp duy trì thói quen dễ dàng hơn.',
      evidence:
          'Tuần này: ${c.activeDaysThisWeek} ngày tập | Tổng tuần có tập: ${c.activeWeeksCount}.',
      priority: InsightPriority.low,
      periodLabel: 'Theo tuần',
    );
  }

  ProgressInsight _buildBodyMetricsInsight(
    List<HealthMetric> metrics,
    DateTime now,
  ) {
    final wt = _analytics.weightTrend(
      metrics,
      range: BodyTimeRange.days30,
      nowOverride: now,
    );

    if (wt.points.isEmpty) {
      return const ProgressInsight(
        id: 'body_none',
        category: InsightCategory.bodyMetrics,
        title: 'Bạn chưa ghi nhận cân nặng gần đây',
        description:
            'Cập nhật cân nặng định kỳ tại tab Cá nhân để theo dõi biến động theo thời gian.',
        evidence: '0 bản ghi cân nặng trong 30 ngày qua.',
        priority: InsightPriority.low,
        isInsufficientData: true,
        periodLabel: '30 ngày',
      );
    }

    if (!wt.hasEnoughData) {
      return ProgressInsight(
        id: 'body_single',
        category: InsightCategory.bodyMetrics,
        title: 'Cần thêm dữ liệu để xem xu hướng cân nặng',
        description:
            'Hiện chỉ có 1 bản ghi (${wt.latestWeight} kg). Cần tối thiểu 2 lần đo để xác định chênh lệch.',
        evidence: '1 bản ghi trong 30 ngày qua.',
        priority: InsightPriority.low,
        isInsufficientData: true,
        periodLabel: '30 ngày',
      );
    }

    final delta = wt.deltaKg ?? 0.0;
    if (delta.abs() < 0.05) {
      return ProgressInsight(
        id: 'body_stable',
        category: InsightCategory.bodyMetrics,
        title: 'Cân nặng ổn định ở mức ${wt.latestWeight!.toStringAsFixed(1)} kg',
        description:
            'Không có thay đổi đáng kể giữa lần đo đầu và gần nhất trong 30 ngày qua.',
        evidence:
            'Đầu kỳ: ${wt.startWeight!.toStringAsFixed(1)} kg → Gần nhất: ${wt.latestWeight!.toStringAsFixed(1)} kg.',
        priority: InsightPriority.low,
        periodLabel: '30 ngày',
      );
    }

    final sign = delta > 0 ? '+' : '';
    return ProgressInsight(
      id: 'body_delta',
      category: InsightCategory.bodyMetrics,
      title: 'Cân nặng thay đổi $sign${delta.toStringAsFixed(1)} kg trong 30 ngày',
      description:
          'Từ ${wt.startWeight!.toStringAsFixed(1)} kg đến ${wt.latestWeight!.toStringAsFixed(1)} kg qua ${wt.points.length} lần ghi nhận.',
      evidence: '${wt.points.length} lần đo trong 30 ngày gần nhất.',
      priority: InsightPriority.medium,
      periodLabel: '30 ngày',
    );
  }

  ProgressInsight _buildSleepInsight(
    List<SleepRecord> sleepRecords,
    DateTime now,
  ) {
    final recent = _analytics.sleepInDays(sleepRecords, days: 7, nowOverride: now);
    if (recent.length < 2) {
      return ProgressInsight(
        id: 'sleep_insufficient',
        category: InsightCategory.sleep,
        title: 'Chưa đủ dữ liệu giấc ngủ 7 ngày',
        description:
            'Ghi nhận giấc ngủ ít nhất 2 ngày để tính trung bình và độ ổn định.',
        evidence: '${recent.length} bản ghi giấc ngủ trong 7 ngày qua.',
        priority: InsightPriority.low,
        isInsufficientData: true,
        periodLabel: '7 ngày',
      );
    }

    final avgMin = recent.fold<int>(0, (s, r) => s + r.durationMinutes) /
        recent.length;
    final avgHours = avgMin / 60;
    final avgQuality =
        recent.fold<int>(0, (s, r) => s + r.quality) / recent.length;

    return ProgressInsight(
      id: 'sleep_summary',
      category: InsightCategory.sleep,
      title: 'Ngủ trung bình ${avgHours.toStringAsFixed(1)} giờ/đêm (7 ngày)',
      description: avgHours < 6.5
          ? 'Thời lượng ngủ trung bình đang dưới 6.5 giờ. Ngủ đủ giúp phục hồi tốt hơn sau buổi tập.'
          : 'Bạn đang duy trì thời lượng ngủ khá tốt qua ${recent.length} đêm ghi nhận.',
      evidence:
          '${recent.length} đêm | Chất lượng TB: ${avgQuality.toStringAsFixed(1)}/5.',
      priority: avgHours < 6.5 ? InsightPriority.high : InsightPriority.low,
      periodLabel: '7 ngày',
    );
  }

  ProgressInsight _buildRecoveryInsight(
    List<WellnessCheckIn> checkIns,
    List<SleepRecord> sleepRecords,
    DateTime now,
  ) {
    final history = _analytics.recoveryHistory(
      checkIns,
      sleepRecords,
      _recoveryEngine,
      days: 7,
      nowOverride: now,
    );

    if (history.length < 2) {
      return ProgressInsight(
        id: 'rec_insufficient',
        category: InsightCategory.recovery,
        title: 'Chưa đủ dữ liệu đánh giá phục hồi 7 ngày',
        description:
            'Thực hiện Wellness Check-in hoặc ghi nhận giấc ngủ nhiều ngày để theo dõi trạng thái phục hồi.',
        evidence: '${history.length} ngày có dữ liệu trong 7 ngày qua.',
        priority: InsightPriority.low,
        isInsufficientData: true,
        periodLabel: '7 ngày',
      );
    }

    final alertCount = history
        .where((e) => e.assessment.status == RecoveryStatus.safetyAlert)
        .length;
    final needRestCount = history
        .where((e) => e.assessment.status == RecoveryStatus.recoveryNeeded)
        .length;
    final readyCount = history
        .where((e) => e.assessment.status == RecoveryStatus.ready)
        .length;

    if (alertCount > 0) {
      return ProgressInsight(
        id: 'rec_alert',
        category: InsightCategory.recovery,
        title: 'Có $alertCount ngày xuất hiện dấu hiệu cảnh báo an toàn',
        description:
            'Ưu tiên nghỉ ngơi và kiểm tra lại tình trạng thể chất trước khi tập nặng.',
        evidence: '$alertCount/${history.length} ngày Safety Alert trong 7 ngày.',
        priority: InsightPriority.high,
        periodLabel: '7 ngày',
      );
    }

    if (needRestCount >= 2) {
      return ProgressInsight(
        id: 'rec_tired',
        category: InsightCategory.recovery,
        title: 'Có $needRestCount ngày cần phục hồi trong 7 ngày qua',
        description:
            'Cân nhắc giảm nhẹ cường độ hoặc thêm ngày nghỉ để cơ thể hồi phục tốt hơn.',
        evidence:
            '$readyCount ngày Sẵn sàng | $needRestCount ngày Cần phục hồi.',
        priority: InsightPriority.high,
        periodLabel: '7 ngày',
      );
    }

    return ProgressInsight(
      id: 'rec_good',
      category: InsightCategory.recovery,
      title: 'Trạng thái phục hồi ổn định ($readyCount/${history.length} ngày Sẵn sàng)',
      description:
          'Mức độ phục hồi qua các ngày ghi nhận nhìn chung tích cực.',
      evidence: '${history.length} ngày đánh giá trong 7 ngày qua.',
      priority: InsightPriority.low,
      periodLabel: '7 ngày',
    );
  }
}
