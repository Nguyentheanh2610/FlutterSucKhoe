import '../core/date_time_utils.dart';
import '../models/fitness_models.dart';
import '../models/recovery_models.dart';
import 'recovery_engine.dart';

enum ProgressTimeRange {
  days7('7 ngày'),
  weeks4('4 tuần'),
  months3('3 tháng'),
  all('Tất cả');

  final String label;
  const ProgressTimeRange(this.label);
}

enum BodyTimeRange {
  days7('7 ngày'),
  days30('30 ngày'),
  days90('90 ngày'),
  all('Tất cả');

  final String label;
  const BodyTimeRange(this.label);
}

class DailyFrequencyPoint {
  final DateTime date;
  final String weekdayLabel;
  final int completedCount;
  final int durationMinutes;
  final bool isToday;

  const DailyFrequencyPoint({
    required this.date,
    required this.weekdayLabel,
    required this.completedCount,
    required this.durationMinutes,
    required this.isToday,
  });
}

class TimeBucketValue {
  final DateTime startDate;
  final String label;
  final double value;
  final int sessionCount;

  const TimeBucketValue({
    required this.startDate,
    required this.label,
    required this.value,
    required this.sessionCount,
  });
}

class WorkoutTypeSlice {
  final String type;
  final int count;
  final double percentage;

  const WorkoutTypeSlice({
    required this.type,
    required this.count,
    required this.percentage,
  });
}

class WorkoutSummaryMetrics {
  final int completedSessions;
  final int totalMinutes;
  final double totalVolume;
  final int totalSets;
  final int totalReps;
  final int uniqueExercisesCount;
  final int activeDaysCount;

  const WorkoutSummaryMetrics({
    required this.completedSessions,
    required this.totalMinutes,
    required this.totalVolume,
    required this.totalSets,
    required this.totalReps,
    required this.uniqueExercisesCount,
    required this.activeDaysCount,
  });
}

class ConsistencySummary {
  final int sessionsThisWeek;
  final int activeDaysThisWeek;
  final int weeklyGoal;
  final double goalCompletionRate;
  final int activeWeeksCount;
  final int weeklyStreak;

  const ConsistencySummary({
    required this.sessionsThisWeek,
    required this.activeDaysThisWeek,
    required this.weeklyGoal,
    required this.goalCompletionRate,
    required this.activeWeeksCount,
    required this.weeklyStreak,
  });
}

enum TrendDirection { up, down, stable, insufficient }

class WeightTrendSummary {
  final List<HealthMetric> points;
  final double? latestWeight;
  final double? startWeight;
  final double? deltaKg;
  final TrendDirection direction;

  const WeightTrendSummary({
    required this.points,
    required this.latestWeight,
    required this.startWeight,
    required this.deltaKg,
    required this.direction,
  });

  bool get hasEnoughData => points.length >= 2;
}

class RecoveryHistoryEntry {
  final String date;
  final RecoveryAssessment assessment;
  final SleepRecord? sleep;
  final WellnessCheckIn? checkIn;

  const RecoveryHistoryEntry({
    required this.date,
    required this.assessment,
    this.sleep,
    this.checkIn,
  });
}

class ProgressAnalyticsService {
  const ProgressAnalyticsService();

  static const List<String> _weekdayLabels = [
    'T2',
    'T3',
    'T4',
    'T5',
    'T6',
    'T7',
    'CN',
  ];

  /// Returns only non-deleted, completed sessions.
  /// Excludes cancelled, incomplete, and in-progress workouts.
  List<WorkoutSession> completedSessions(List<WorkoutSession> sessions) {
    return sessions
        .where((s) => !s.isDeleted && s.status == WorkoutStatus.completed)
        .toList()
      ..sort((a, b) => b.startedAt.compareTo(a.startedAt));
  }

  DateTime? rangeStartUtc(ProgressTimeRange range, {DateTime? nowOverride}) {
    final now = nowOverride ?? DateTime.now();
    final todayStart = DateTimeUtils.startOfVietnamDay(now);
    switch (range) {
      case ProgressTimeRange.days7:
        return todayStart.subtract(const Duration(days: 6));
      case ProgressTimeRange.weeks4:
        return DateTimeUtils.startOfVietnamWeek(now)
            .subtract(const Duration(days: 21));
      case ProgressTimeRange.months3:
        return DateTimeUtils.startOfVietnamWeek(now)
            .subtract(const Duration(days: 7 * 11));
      case ProgressTimeRange.all:
        return null;
    }
  }

  DateTime? bodyRangeStartUtc(BodyTimeRange range, {DateTime? nowOverride}) {
    final now = nowOverride ?? DateTime.now();
    final todayStart = DateTimeUtils.startOfVietnamDay(now);
    switch (range) {
      case BodyTimeRange.days7:
        return todayStart.subtract(const Duration(days: 6));
      case BodyTimeRange.days30:
        return todayStart.subtract(const Duration(days: 29));
      case BodyTimeRange.days90:
        return todayStart.subtract(const Duration(days: 89));
      case BodyTimeRange.all:
        return null;
    }
  }

  List<WorkoutSession> filterSessionsByRange(
    List<WorkoutSession> sessions,
    ProgressTimeRange range, {
    DateTime? nowOverride,
  }) {
    final valid = completedSessions(sessions);
    final start = rangeStartUtc(range, nowOverride: nowOverride);
    if (start == null) return valid;
    return valid.where((s) => !s.startedAt.isBefore(start)).toList();
  }

  /// 7-day frequency for the current Vietnam week (Monday -> Sunday).
  List<DailyFrequencyPoint> currentWeekFrequency(
    List<WorkoutSession> sessions, {
    DateTime? nowOverride,
  }) {
    final now = nowOverride ?? DateTime.now();
    final weekStart = DateTimeUtils.startOfVietnamWeek(now);
    final todayVn = DateTimeUtils.startOfVietnamDay(now);
    final valid = completedSessions(sessions);

    return List<DailyFrequencyPoint>.generate(7, (i) {
      final day = weekStart.add(Duration(days: i));
      final daySessions = valid
          .where((s) => DateTimeUtils.isSameVietnamDay(s.startedAt, day))
          .toList();
      final totalMinutes =
          daySessions.fold<int>(0, (sum, s) => sum + s.durationMinutes);
      return DailyFrequencyPoint(
        date: day,
        weekdayLabel: _weekdayLabels[i],
        completedCount: daySessions.length,
        durationMinutes: totalMinutes,
        isToday: DateTimeUtils.isSameVietnamDay(day, todayVn),
      );
    });
  }

  /// Duration trend by week (or by day when range == days7).
  List<TimeBucketValue> durationTrend(
    List<WorkoutSession> sessions, {
    ProgressTimeRange range = ProgressTimeRange.weeks4,
    DateTime? nowOverride,
  }) {
    return _buildTimeSeries(
      sessions,
      range: range,
      nowOverride: nowOverride,
      valueOf: (s) => s.durationMinutes.toDouble(),
    );
  }

  /// Volume trend by week (or by day when range == days7).
  List<TimeBucketValue> volumeTrend(
    List<WorkoutSession> sessions, {
    ProgressTimeRange range = ProgressTimeRange.weeks4,
    DateTime? nowOverride,
  }) {
    return _buildTimeSeries(
      sessions,
      range: range,
      nowOverride: nowOverride,
      valueOf: (s) => s.totalVolume,
    );
  }

  List<TimeBucketValue> _buildTimeSeries(
    List<WorkoutSession> sessions, {
    required ProgressTimeRange range,
    required double Function(WorkoutSession) valueOf,
    DateTime? nowOverride,
  }) {
    final now = nowOverride ?? DateTime.now();
    final valid = completedSessions(sessions);

    if (range == ProgressTimeRange.days7) {
      final todayStart = DateTimeUtils.startOfVietnamDay(now);
      return List<TimeBucketValue>.generate(7, (i) {
        final day = todayStart.subtract(Duration(days: 6 - i));
        final vn = DateTimeUtils.toVietnamWallClock(day);
        final daySessions = valid
            .where((s) => DateTimeUtils.isSameVietnamDay(s.startedAt, day))
            .toList();
        return TimeBucketValue(
          startDate: day,
          label: '${vn.day}/${vn.month}',
          value: daySessions.fold<double>(0.0, (sum, s) => sum + valueOf(s)),
          sessionCount: daySessions.length,
        );
      });
    }

    final currentWeekStart = DateTimeUtils.startOfVietnamWeek(now);
    int weekCount;
    switch (range) {
      case ProgressTimeRange.weeks4:
        weekCount = 4;
        break;
      case ProgressTimeRange.months3:
        weekCount = 12;
        break;
      case ProgressTimeRange.all:
        if (valid.isEmpty) {
          weekCount = 4;
        } else {
          final earliestWeek =
              DateTimeUtils.startOfVietnamWeek(valid.last.startedAt);
          final diffWeeks =
              currentWeekStart.difference(earliestWeek).inDays ~/ 7 + 1;
          weekCount = diffWeeks.clamp(1, 52);
        }
        break;
      case ProgressTimeRange.days7:
        weekCount = 1;
        break;
    }

    return List<TimeBucketValue>.generate(weekCount, (i) {
      final ws =
          currentWeekStart.subtract(Duration(days: (weekCount - 1 - i) * 7));
      final we = ws.add(const Duration(days: 7));
      final vn = DateTimeUtils.toVietnamWallClock(ws);
      final weekSessions = valid
          .where((s) => !s.startedAt.isBefore(ws) && s.startedAt.isBefore(we))
          .toList();
      final label = i == weekCount - 1
          ? 'Tuần này'
          : '${vn.day}/${vn.month}';
      return TimeBucketValue(
        startDate: ws,
        label: label,
        value: weekSessions.fold<double>(0.0, (sum, s) => sum + valueOf(s)),
        sessionCount: weekSessions.length,
      );
    });
  }

  /// Classifies a completed session into Gym / Strength, Cardio, Bodyweight, Flexibility, or Khác.
  String classifyWorkoutType(WorkoutSession session) {
    if (session.exercises.isNotEmpty) {
      final counts = <String, int>{};
      for (final ex in session.exercises) {
        final mapped = _mapExerciseType(ex.exerciseType);
        counts[mapped] = (counts[mapped] ?? 0) + 1;
      }
      if (counts.isNotEmpty) {
        final sorted = counts.entries.toList()
          ..sort((a, b) => b.value.compareTo(a.value));
        return sorted.first.key;
      }
    }

    final cat = session.category.trim().toLowerCase();
    if (cat == 'gym' || cat == 'strength' || cat == 'tập tạ') {
      return 'Gym / Strength';
    }
    if (cat == 'chạy bộ' ||
        cat == 'đạp xe' ||
        cat == 'cardio' ||
        cat == 'hiit' ||
        cat == 'bơi lội') {
      return 'Cardio';
    }
    if (cat == 'tập tại nhà' || cat == 'bodyweight' || cat == 'calisthenics') {
      return 'Bodyweight';
    }
    if (cat == 'mobility' || cat == 'yoga' || cat == 'flexibility' || cat == 'giãn cơ') {
      return 'Flexibility';
    }
    return 'Khác';
  }

  String _mapExerciseType(String raw) {
    switch (raw.trim()) {
      case 'Strength':
        return 'Gym / Strength';
      case 'Cardio':
        return 'Cardio';
      case 'Bodyweight':
        return 'Bodyweight';
      case 'Flexibility':
        return 'Flexibility';
      default:
        return 'Khác';
    }
  }

  List<WorkoutTypeSlice> workoutTypeDistribution(
    List<WorkoutSession> sessions, {
    ProgressTimeRange range = ProgressTimeRange.all,
    DateTime? nowOverride,
  }) {
    final filtered =
        filterSessionsByRange(sessions, range, nowOverride: nowOverride);
    if (filtered.isEmpty) return const [];

    final counts = <String, int>{};
    for (final s in filtered) {
      final type = classifyWorkoutType(s);
      counts[type] = (counts[type] ?? 0) + 1;
    }

    final total = filtered.length;
    final slices = counts.entries
        .map(
          (e) => WorkoutTypeSlice(
            type: e.key,
            count: e.value,
            percentage: (e.value / total) * 100,
          ),
        )
        .toList()
      ..sort((a, b) => b.count.compareTo(a.count));
    return slices;
  }

  WorkoutSummaryMetrics summarizeWorkouts(
    List<WorkoutSession> sessions, {
    ProgressTimeRange range = ProgressTimeRange.all,
    DateTime? nowOverride,
  }) {
    final filtered =
        filterSessionsByRange(sessions, range, nowOverride: nowOverride);
    var totalMinutes = 0;
    var totalVolume = 0.0;
    var totalSets = 0;
    var totalReps = 0;
    final exerciseKeys = <String>{};
    final activeDays = <String>{};

    for (final s in filtered) {
      totalMinutes += s.durationMinutes;
      totalVolume += s.totalVolume;
      totalSets += s.totalCompletedSets;
      totalReps += s.totalReps;
      activeDays.add(DateTimeUtils.toVietnamDateString(s.startedAt));
      for (final ex in s.exercises) {
        if (ex.completedSetsCount > 0 || s.status == WorkoutStatus.completed) {
          final key = ex.exerciseId.isNotEmpty ? ex.exerciseId : ex.exerciseName;
          if (key.isNotEmpty) exerciseKeys.add(key);
        }
      }
    }

    return WorkoutSummaryMetrics(
      completedSessions: filtered.length,
      totalMinutes: totalMinutes,
      totalVolume: totalVolume,
      totalSets: totalSets,
      totalReps: totalReps,
      uniqueExercisesCount: exerciseKeys.length,
      activeDaysCount: activeDays.length,
    );
  }

  /// Counts primary muscle groups from completed sessions' exercises.
  /// Does not infer secondary muscles or invent muscle groups when exercises are empty.
  Map<String, int> muscleGroupFrequency(
    List<WorkoutSession> sessions, {
    ProgressTimeRange range = ProgressTimeRange.all,
    DateTime? nowOverride,
  }) {
    final filtered =
        filterSessionsByRange(sessions, range, nowOverride: nowOverride);
    final counts = <String, int>{};

    for (final s in filtered) {
      if (s.exercises.isEmpty) continue;
      final seenInSession = <String>{};
      for (final ex in s.exercises) {
        if (ex.muscleGroup.trim().isNotEmpty &&
            (ex.completedSetsCount > 0 || s.status == WorkoutStatus.completed)) {
          seenInSession.add(ex.muscleGroup.trim());
        }
      }
      for (final mg in seenInSession) {
        counts[mg] = (counts[mg] ?? 0) + 1;
      }
    }

    final sortedEntries = counts.entries.toList()
      ..sort((a, b) => b.value.compareTo(a.value));
    return Map<String, int>.fromEntries(sortedEntries);
  }

  ConsistencySummary consistencySummary(
    List<WorkoutSession> sessions, {
    required int weeklyGoal,
    DateTime? nowOverride,
  }) {
    final now = nowOverride ?? DateTime.now();
    final currentWeekStart = DateTimeUtils.startOfVietnamWeek(now);
    final valid = completedSessions(sessions);

    final thisWeekSessions =
        valid.where((s) => !s.startedAt.isBefore(currentWeekStart)).toList();
    final activeDaysThisWeek = thisWeekSessions
        .map((s) => DateTimeUtils.toVietnamDateString(s.startedAt))
        .toSet()
        .length;

    final activeWeekKeys = valid
        .map((s) => DateTimeUtils.toVietnamDateString(
            DateTimeUtils.startOfVietnamWeek(s.startedAt)))
        .toSet();

    // Weekly streak: consecutive Vietnam weeks with >= 1 completed session,
    // starting from current week if active, otherwise from last week.
    var streak = 0;
    var cursor = currentWeekStart;
    final currentKey = DateTimeUtils.toVietnamDateString(cursor);
    if (!activeWeekKeys.contains(currentKey)) {
      cursor = cursor.subtract(const Duration(days: 7));
    }
    while (activeWeekKeys.contains(DateTimeUtils.toVietnamDateString(cursor))) {
      streak++;
      cursor = cursor.subtract(const Duration(days: 7));
    }

    final safeGoal = weeklyGoal <= 0 ? 1 : weeklyGoal;
    return ConsistencySummary(
      sessionsThisWeek: thisWeekSessions.length,
      activeDaysThisWeek: activeDaysThisWeek,
      weeklyGoal: weeklyGoal,
      goalCompletionRate: (thisWeekSessions.length / safeGoal).clamp(0.0, 2.0),
      activeWeeksCount: activeWeekKeys.length,
      weeklyStreak: streak,
    );
  }

  WeightTrendSummary weightTrend(
    List<HealthMetric> metrics, {
    BodyTimeRange range = BodyTimeRange.days30,
    DateTime? nowOverride,
  }) {
    final start = bodyRangeStartUtc(range, nowOverride: nowOverride);
    final points = metrics
        .where((m) =>
            !m.isDeleted &&
            m.type == 'Cân nặng' &&
            (start == null || !m.recordedAt.isBefore(start)))
        .toList()
      ..sort((a, b) => a.recordedAt.compareTo(b.recordedAt));

    if (points.isEmpty) {
      return const WeightTrendSummary(
        points: [],
        latestWeight: null,
        startWeight: null,
        deltaKg: null,
        direction: TrendDirection.insufficient,
      );
    }

    if (points.length < 2) {
      return WeightTrendSummary(
        points: points,
        latestWeight: points.last.value,
        startWeight: points.first.value,
        deltaKg: null,
        direction: TrendDirection.insufficient,
      );
    }

    final startVal = points.first.value;
    final latestVal = points.last.value;
    final delta = latestVal - startVal;
    TrendDirection dir;
    if (delta.abs() < 0.05) {
      dir = TrendDirection.stable;
    } else if (delta > 0) {
      dir = TrendDirection.up;
    } else {
      dir = TrendDirection.down;
    }

    return WeightTrendSummary(
      points: points,
      latestWeight: latestVal,
      startWeight: startVal,
      deltaKg: delta,
      direction: dir,
    );
  }

  Map<String, List<HealthMetric>> otherHealthMetrics(
    List<HealthMetric> metrics, {
    BodyTimeRange range = BodyTimeRange.days30,
    DateTime? nowOverride,
  }) {
    final start = bodyRangeStartUtc(range, nowOverride: nowOverride);
    const trackedTypes = [
      'Chiều cao',
      'Nhịp tim nghỉ',
      'Huyết áp tâm thu',
      'Huyết áp tâm trương',
    ];
    final grouped = <String, List<HealthMetric>>{};
    for (final type in trackedTypes) {
      final list = metrics
          .where((m) =>
              !m.isDeleted &&
              m.type == type &&
              (start == null || !m.recordedAt.isBefore(start)))
          .toList()
        ..sort((a, b) => a.recordedAt.compareTo(b.recordedAt));
      if (list.isNotEmpty) {
        grouped[type] = list;
      }
    }
    return grouped;
  }

  List<SleepRecord> sleepInDays(
    List<SleepRecord> records, {
    int days = 7,
    DateTime? nowOverride,
  }) {
    final now = nowOverride ?? DateTime.now();
    final cutoff = DateTimeUtils.toVietnamDateString(
      DateTimeUtils.startOfVietnamDay(now).subtract(Duration(days: days - 1)),
    );
    return records
        .where((r) => !r.isDeleted && r.date.compareTo(cutoff) >= 0)
        .toList()
      ..sort((a, b) => a.date.compareTo(b.date));
  }

  List<WellnessCheckIn> checkInsInDays(
    List<WellnessCheckIn> checkIns, {
    int days = 7,
    DateTime? nowOverride,
  }) {
    final now = nowOverride ?? DateTime.now();
    final cutoff = DateTimeUtils.toVietnamDateString(
      DateTimeUtils.startOfVietnamDay(now).subtract(Duration(days: days - 1)),
    );
    return checkIns
        .where((c) => !c.isDeleted && c.date.compareTo(cutoff) >= 0)
        .toList()
      ..sort((a, b) => a.date.compareTo(b.date));
  }

  List<RecoveryHistoryEntry> recoveryHistory(
    List<WellnessCheckIn> checkIns,
    List<SleepRecord> sleepRecords,
    RecoveryEngine engine, {
    int days = 14,
    DateTime? nowOverride,
  }) {
    final now = nowOverride ?? DateTime.now();
    final todayVn = DateTimeUtils.startOfVietnamDay(now);
    final sleepByDate = <String, SleepRecord>{};
    for (final s in sleepRecords.where((r) => !r.isDeleted)) {
      sleepByDate[s.date] = s;
    }
    final checkInByDate = <String, WellnessCheckIn>{};
    for (final c in checkIns.where((r) => !r.isDeleted)) {
      checkInByDate[c.date] = c;
    }

    final entries = <RecoveryHistoryEntry>[];
    for (var i = 0; i < days; i++) {
      final day = todayVn.subtract(Duration(days: i));
      final dateStr = DateTimeUtils.toVietnamDateString(day);
      final sleep = sleepByDate[dateStr];
      final checkIn = checkInByDate[dateStr];
      if (sleep == null && checkIn == null) continue;
      final assessment = engine.assess(
        date: dateStr,
        checkIn: checkIn,
        sleepRecord: sleep,
      );
      entries.add(
        RecoveryHistoryEntry(
          date: dateStr,
          assessment: assessment,
          sleep: sleep,
          checkIn: checkIn,
        ),
      );
    }
    return entries;
  }
}
