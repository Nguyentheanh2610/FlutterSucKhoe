import '../core/date_time_utils.dart';
import '../models/fitness_models.dart';
import '../models/gamification_models.dart';
import '../models/recovery_models.dart';
import 'progress_analytics_service.dart';

class GamificationReconcileResult {
  final GamificationState state;
  final List<XpTransaction> newTransactions;
  final List<AchievementDefinition> newlyUnlockedAchievements;
  final List<Challenge> newlyCompletedChallenges;
  final List<PersonalRecord> newPersonalRecords;

  const GamificationReconcileResult({
    required this.state,
    this.newTransactions = const [],
    this.newlyUnlockedAchievements = const [],
    this.newlyCompletedChallenges = const [],
    this.newPersonalRecords = const [],
  });

  bool get hasHighlights =>
      newTransactions.isNotEmpty ||
      newlyUnlockedAchievements.isNotEmpty ||
      newlyCompletedChallenges.isNotEmpty ||
      newPersonalRecords.isNotEmpty;
}

class GamificationEngine {
  final ProgressAnalyticsService _analytics;

  const GamificationEngine({
    ProgressAnalyticsService analytics = const ProgressAnalyticsService(),
  }) : _analytics = analytics;

  static const int xpPerWorkout = 30;
  static const int xpPerWeeklyGoal = 50;
  static const int xpPerPersonalRecord = 20;

  static const List<AchievementDefinition> achievementCatalog = [
    AchievementDefinition(
      id: 'ach_first_workout',
      title: 'Khởi đầu mới',
      description: 'Hoàn thành buổi tập hợp lệ đầu tiên.',
      category: AchievementCategory.workout,
      iconName: 'fitness_center',
      target: 1,
      rewardXp: 25,
    ),
    AchievementDefinition(
      id: 'ach_5_workouts',
      title: 'Nhịp điệu đầu tiên',
      description: 'Hoàn thành 5 buổi tập.',
      category: AchievementCategory.workout,
      iconName: 'looks_5',
      target: 5,
      rewardXp: 35,
    ),
    AchievementDefinition(
      id: 'ach_10_workouts',
      title: 'Kiên trì 10 buổi',
      description: 'Hoàn thành 10 buổi tập.',
      category: AchievementCategory.workout,
      iconName: 'military_tech',
      target: 10,
      rewardXp: 50,
    ),
    AchievementDefinition(
      id: 'ach_25_workouts',
      title: 'Bền bỉ 25 buổi',
      description: 'Hoàn thành 25 buổi tập.',
      category: AchievementCategory.workout,
      iconName: 'workspace_premium',
      target: 25,
      rewardXp: 75,
    ),
    AchievementDefinition(
      id: 'ach_50_workouts',
      title: 'Cột mốc 50 buổi',
      description: 'Hoàn thành 50 buổi tập.',
      category: AchievementCategory.workout,
      iconName: 'emoji_events',
      target: 50,
      rewardXp: 120,
    ),
    AchievementDefinition(
      id: 'ach_consistent_1w',
      title: 'Tuần đầu trọn vẹn',
      description: 'Đạt mục tiêu tuần lần đầu tiên.',
      category: AchievementCategory.consistency,
      iconName: 'event_available',
      target: 1,
      rewardXp: 30,
    ),
    AchievementDefinition(
      id: 'ach_consistent_2w',
      title: '2 tuần đều đặn',
      description: 'Duy trì mục tiêu tuần 2 tuần liên tiếp.',
      category: AchievementCategory.consistency,
      iconName: 'local_fire_department',
      target: 2,
      rewardXp: 50,
    ),
    AchievementDefinition(
      id: 'ach_consistent_4w',
      title: 'Thói quen 1 tháng',
      description: 'Duy trì mục tiêu tuần 4 tuần liên tiếp.',
      category: AchievementCategory.consistency,
      iconName: 'verified',
      target: 4,
      rewardXp: 100,
    ),
    AchievementDefinition(
      id: 'ach_first_strength',
      title: 'Sức mạnh nền tảng',
      description: 'Hoàn thành 1 buổi tập Gym / Strength.',
      category: AchievementCategory.training,
      iconName: 'sports_gymnastics',
      target: 1,
      rewardXp: 25,
    ),
    AchievementDefinition(
      id: 'ach_first_cardio',
      title: 'Nhịp tim khỏe mạnh',
      description: 'Hoàn thành 1 buổi tập Cardio.',
      category: AchievementCategory.training,
      iconName: 'directions_run',
      target: 1,
      rewardXp: 25,
    ),
    AchievementDefinition(
      id: 'ach_5_muscles',
      title: 'Phát triển cân đối',
      description: 'Tập luyện đủ 5 nhóm cơ chính khác nhau.',
      category: AchievementCategory.training,
      iconName: 'accessibility_new',
      target: 5,
      rewardXp: 45,
    ),
    AchievementDefinition(
      id: 'ach_first_pr',
      title: 'Vượt giới hạn bản thân',
      description: 'Ghi nhận Personal Record hợp lệ đầu tiên.',
      category: AchievementCategory.progress,
      iconName: 'trending_up',
      target: 1,
      rewardXp: 30,
    ),
  ];

  /// Computes level and remaining XP from totalXp (100 * level per level).
  /// Level never decreases when resting.
  ({int level, int currentLevelXp, int nextLevelXp}) computeLevel(int totalXp) {
    var remaining = totalXp < 0 ? 0 : totalXp;
    var level = 1;
    while (remaining >= level * 100) {
      remaining -= level * 100;
      level++;
    }
    return (level: level, currentLevelXp: remaining, nextLevelXp: level * 100);
  }

  /// Calculates Weekly Consistency Streak (weeks meeting weeklyGoal, or preserved
  /// when RecoveryEngine indicates RecoveryNeeded / SafetyAlert without penalty).
  ({int currentStreak, int longestStreak}) computeWeeklyStreak({
    required List<WorkoutSession> completedSessions,
    required List<WellnessCheckIn> checkIns,
    required int weeklyGoal,
    DateTime? nowOverride,
  }) {
    final now = nowOverride ?? DateTime.now();
    if (completedSessions.isEmpty) {
      return (currentStreak: 0, longestStreak: 0);
    }

    final safeGoal = weeklyGoal <= 0 ? 1 : weeklyGoal;
    final weekCounts = <String, int>{};
    for (final s in completedSessions) {
      final ws = DateTimeUtils.startOfVietnamWeek(s.startedAt);
      final key = DateTimeUtils.toVietnamDateString(ws);
      weekCounts[key] = (weekCounts[key] ?? 0) + 1;
    }

    // Weeks where user recorded high fatigue/red flags (recovery-aware protection)
    final recoveryProtectedWeeks = <String>{};
    for (final c in checkIns.where((x) => !x.isDeleted)) {
      if (c.hasRedFlags || (c.fatigue != null && c.fatigue! >= 4)) {
        final dt = DateTimeUtils.parseVietnamDateOrUtc(c.date);
        final ws = DateTimeUtils.startOfVietnamWeek(dt);
        recoveryProtectedWeeks.add(DateTimeUtils.toVietnamDateString(ws));
      }
    }

    final currentWeekStart = DateTimeUtils.startOfVietnamWeek(now);
    final earliestDate = completedSessions
        .map((s) => s.startedAt)
        .reduce((a, b) => a.isBefore(b) ? a : b);
    final earliestWeek = DateTimeUtils.startOfVietnamWeek(earliestDate);

    // Walk forward to compute longest streak
    var longest = 0;
    var running = 0;
    var cursor = earliestWeek;
    while (!cursor.isAfter(currentWeekStart)) {
      final key = DateTimeUtils.toVietnamDateString(cursor);
      final metGoal = (weekCounts[key] ?? 0) >= safeGoal;
      final protected = recoveryProtectedWeeks.contains(key) && (weekCounts[key] ?? 0) > 0;
      if (metGoal || protected) {
        running++;
        if (running > longest) longest = running;
      } else if (cursor != currentWeekStart) {
        running = 0;
      }
      cursor = cursor.add(const Duration(days: 7));
    }

    // Walk backward from current week (or last week if current week isn't finished yet)
    var current = 0;
    var backCursor = currentWeekStart;
    final currKey = DateTimeUtils.toVietnamDateString(backCursor);
    final currMet = (weekCounts[currKey] ?? 0) >= safeGoal ||
        (recoveryProtectedWeeks.contains(currKey) && (weekCounts[currKey] ?? 0) > 0);
    if (!currMet) {
      backCursor = backCursor.subtract(const Duration(days: 7));
    }
    while (!backCursor.isBefore(earliestWeek)) {
      final key = DateTimeUtils.toVietnamDateString(backCursor);
      final met = (weekCounts[key] ?? 0) >= safeGoal;
      final protected = recoveryProtectedWeeks.contains(key) && (weekCounts[key] ?? 0) > 0;
      if (met || protected) {
        current++;
        backCursor = backCursor.subtract(const Duration(days: 7));
      } else {
        break;
      }
    }

    return (currentStreak: current, longestStreak: longest > current ? longest : current);
  }

  /// Generates weekly challenge definitions for the current Vietnam week.
  List<Challenge> ensureWeeklyChallenges(
    List<Challenge> existing, {
    DateTime? nowOverride,
  }) {
    final now = nowOverride ?? DateTime.now();
    final weekStart = DateTimeUtils.startOfVietnamWeek(now);
    final weekEnd = weekStart
        .add(const Duration(days: 7))
        .subtract(const Duration(seconds: 1));
    final weekKey = DateTimeUtils.toVietnamDateString(weekStart);

    final updated = existing.map((c) {
      if (c.status == ChallengeStatus.active ||
          c.status == ChallengeStatus.available) {
        if (now.isAfter(c.endDate)) {
          return c.copyWith(status: ChallengeStatus.expired);
        }
      }
      return c;
    }).toList();

    final templates = [
      Challenge(
        id: 'ch_freq_$weekKey',
        title: 'Hoàn thành 3 buổi trong tuần',
        description: 'Duy trì nhịp độ với 3 buổi tập hoàn thành trong tuần này.',
        category: ChallengeCategory.frequency,
        startDate: weekStart,
        endDate: weekEnd,
        target: 3,
        rewardXp: 40,
      ),
      Challenge(
        id: 'ch_dur_$weekKey',
        title: 'Tích lũy 120 phút vận động',
        description: 'Tổng thời gian các buổi tập hoàn thành đạt 120 phút.',
        category: ChallengeCategory.duration,
        startDate: weekStart,
        endDate: weekEnd,
        target: 120,
        rewardXp: 45,
      ),
      Challenge(
        id: 'ch_exp_$weekKey',
        title: 'Khám phá 3 nhóm cơ chính',
        description: 'Thực hiện bài tập cho ít nhất 3 nhóm cơ khác nhau.',
        category: ChallengeCategory.exploration,
        startDate: weekStart,
        endDate: weekEnd,
        target: 3,
        rewardXp: 35,
      ),
      Challenge(
        id: 'ch_rec_$weekKey',
        title: 'Theo dõi giấc ngủ 3 ngày',
        description: 'Ghi nhận dữ liệu giấc ngủ ít nhất 3 ngày trong tuần.',
        category: ChallengeCategory.recovery,
        startDate: weekStart,
        endDate: weekEnd,
        target: 3,
        rewardXp: 30,
      ),
    ];

    final existingIds = updated.map((c) => c.id).toSet();
    for (final tpl in templates) {
      if (!existingIds.contains(tpl.id)) {
        updated.add(tpl);
      }
    }
    return updated;
  }

  GamificationState joinChallenge(GamificationState state, String challengeId) {
    final next = state.challenges.map((c) {
      if (c.id == challengeId && c.status == ChallengeStatus.available) {
        return c.copyWith(status: ChallengeStatus.active);
      }
      return c;
    }).toList();
    return state.copyWith(challenges: next);
  }

  GamificationState leaveChallenge(GamificationState state, String challengeId) {
    final next = state.challenges.map((c) {
      if (c.id == challengeId && c.status == ChallengeStatus.active) {
        return c.copyWith(status: ChallengeStatus.available, currentProgress: 0);
      }
      return c;
    }).toList();
    return state.copyWith(challenges: next);
  }

  /// Reconciles XP, Level, Streak, Achievements, Challenges, and Personal Records
  /// idempotently from real completed sessions, sleep records, and check-ins.
  GamificationReconcileResult reconcile({
    required GamificationState currentState,
    required List<WorkoutSession> sessions,
    required List<SleepRecord> sleepRecords,
    required List<WellnessCheckIn> checkIns,
    required int weeklyGoal,
    DateTime? nowOverride,
  }) {
    final now = (nowOverride ?? DateTime.now()).toUtc();
    final completed = _analytics
        .completedSessions(sessions)
        .where((s) =>
            s.durationMinutes > 0 ||
            s.sets.isNotEmpty ||
            s.exercises.isNotEmpty)
        .toList();
    final transactions = List<XpTransaction>.from(currentState.transactions);
    final existingTxIds = transactions.map((t) => t.id).toSet();
    final newTxs = <XpTransaction>[];

    void addTx(XpTransaction tx) {
      if (tx.xpAmount <= 0) return;
      if (existingTxIds.contains(tx.id)) return;
      existingTxIds.add(tx.id);
      transactions.add(tx);
      newTxs.add(tx);
    }

    // 1. XP for completed workouts (strictly idempotent per session.id)
    for (final s in completed) {
      if (s.durationMinutes <= 0 && s.sets.isEmpty && s.exercises.isEmpty) {
        continue;
      }
      addTx(
        XpTransaction(
          id: 'workout_completed:${s.id}',
          sourceType: 'workout',
          sourceId: s.id,
          xpAmount: xpPerWorkout,
          description: 'Hoàn thành buổi tập "${s.title}"',
          createdAt: s.endedAt ?? s.startedAt,
        ),
      );
    }

    // 2. XP for Weekly Goal (once per Vietnam week)
    final safeGoal = weeklyGoal <= 0 ? 1 : weeklyGoal;
    final weekGroups = <String, int>{};
    for (final s in completed) {
      final weekKey = DateTimeUtils.toVietnamDateString(
        DateTimeUtils.startOfVietnamWeek(s.startedAt),
      );
      weekGroups[weekKey] = (weekGroups[weekKey] ?? 0) + 1;
    }
    for (final entry in weekGroups.entries) {
      if (entry.value >= safeGoal) {
        addTx(
          XpTransaction(
            id: 'weekly_goal:${entry.key}',
            sourceType: 'weekly_goal',
            sourceId: entry.key,
            xpAmount: xpPerWeeklyGoal,
            description: 'Đạt mục tiêu tuần (${entry.value}/$safeGoal buổi)',
            createdAt: now,
          ),
        );
      }
    }

    // 3. Personal Records (strictly from valid completed sets/exercises)
    final prMap = <String, PersonalRecord>{
      for (final pr in currentState.personalRecords) pr.id: pr,
    };
    final newPrs = <PersonalRecord>[];
    // Process chronologically oldest -> newest so PR progression is accurate
    final chronological = [...completed]
      ..sort((a, b) => a.startedAt.compareTo(b.startedAt));

    for (final s in chronological) {
      for (final ex in s.exercises) {
        if (ex.exerciseId.isEmpty) continue;
        if (ex.isCardio) {
          if (s.durationMinutes > 0) {
            final key = '${ex.exerciseId}:${PersonalRecordType.longestCardioMinutes.name}';
            final prev = prMap[key];
            if (prev == null || s.durationMinutes > prev.value) {
              final nextPr = PersonalRecord(
                id: key,
                exerciseId: ex.exerciseId,
                exerciseName: ex.exerciseName,
                type: PersonalRecordType.longestCardioMinutes,
                value: s.durationMinutes.toDouble(),
                sessionId: s.id,
                achievedAt: s.startedAt,
              );
              prMap[key] = nextPr;
              if (prev != null) {
                newPrs.add(nextPr);
                addTx(
                  XpTransaction(
                    id: 'pr:${ex.exerciseId}:cardio:${s.id}',
                    sourceType: 'personal_record',
                    sourceId: s.id,
                    xpAmount: xpPerPersonalRecord,
                    description: 'Kỷ lục mới ${ex.exerciseName}: ${s.durationMinutes} phút',
                    createdAt: s.startedAt,
                  ),
                );
              }
            }
          }
          continue;
        }

        // Non-cardio: check max weight, max reps, max exercise volume
        var maxWeight = 0.0;
        var maxReps = 0;
        for (final setLog in ex.sets) {
          if (!setLog.completed) continue;
          if (setLog.weightKg > maxWeight) maxWeight = setLog.weightKg;
          if (setLog.reps > maxReps) maxReps = setLog.reps;
        }
        if (maxWeight > 0) {
          final key = '${ex.exerciseId}:${PersonalRecordType.maxWeightKg.name}';
          final prev = prMap[key];
          if (prev == null || maxWeight > prev.value) {
            final nextPr = PersonalRecord(
              id: key,
              exerciseId: ex.exerciseId,
              exerciseName: ex.exerciseName,
              type: PersonalRecordType.maxWeightKg,
              value: maxWeight,
              sessionId: s.id,
              achievedAt: s.startedAt,
            );
            prMap[key] = nextPr;
            newPrs.add(nextPr);
            addTx(
              XpTransaction(
                id: 'pr:${ex.exerciseId}:weight:${s.id}',
                sourceType: 'personal_record',
                sourceId: s.id,
                xpAmount: xpPerPersonalRecord,
                description:
                    'Kỷ lục tạ ${ex.exerciseName}: ${maxWeight.toStringAsFixed(1)} kg',
                createdAt: s.startedAt,
              ),
            );
          }
        }
        if (maxReps > 0) {
          final key = '${ex.exerciseId}:${PersonalRecordType.maxReps.name}';
          final prev = prMap[key];
          if (prev == null || maxReps > prev.value) {
            final nextPr = PersonalRecord(
              id: key,
              exerciseId: ex.exerciseId,
              exerciseName: ex.exerciseName,
              type: PersonalRecordType.maxReps,
              value: maxReps.toDouble(),
              sessionId: s.id,
              achievedAt: s.startedAt,
            );
            prMap[key] = nextPr;
            if (prev != null) {
              newPrs.add(nextPr);
            }
          }
        }
      }
    }

    // 4. Streak & Milestones
    final streak = computeWeeklyStreak(
      completedSessions: completed,
      checkIns: checkIns,
      weeklyGoal: weeklyGoal,
      nowOverride: now,
    );
    for (final milestone in const [2, 4, 8, 12]) {
      if (streak.longestStreak >= milestone) {
        addTx(
          XpTransaction(
            id: 'streak_milestone:$milestone',
            sourceType: 'streak',
            sourceId: '$milestone',
            xpAmount: milestone * 10,
            description: 'Đạt chuỗi $milestone tuần duy trì đều đặn',
            createdAt: now,
          ),
        );
      }
    }

    // 5. Challenges (only progress active challenges!)
    var challenges = ensureWeeklyChallenges(
      currentState.challenges,
      nowOverride: now,
    );
    final completedChallenges = <Challenge>[];
    challenges = challenges.map((c) {
      if (c.status != ChallengeStatus.active) return c;
      if (now.isAfter(c.endDate)) {
        return c.copyWith(status: ChallengeStatus.expired);
      }
      final progress = _computeChallengeProgress(
        c,
        completedSessions: completed,
        sleepRecords: sleepRecords,
      );
      if (progress >= c.target) {
        final done = c.copyWith(
          currentProgress: c.target,
          status: ChallengeStatus.completed,
          completedAt: now,
          rewardClaimed: true,
        );
        completedChallenges.add(done);
        addTx(
          XpTransaction(
            id: 'challenge_completed:${c.id}',
            sourceType: 'challenge',
            sourceId: c.id,
            xpAmount: c.rewardXp,
            description: 'Hoàn thành thử thách "${c.title}"',
            createdAt: now,
          ),
        );
        return done;
      }
      return c.copyWith(currentProgress: progress);
    }).toList();

    // 6. Achievements
    final unlocked = Map<String, DateTime>.from(currentState.unlockedAchievements);
    final newlyUnlocked = <AchievementDefinition>[];
    final prList = prMap.values.toList();
    final progressList = buildAchievementProgressList(
      unlockedMap: unlocked,
      completedSessions: completed,
      longestStreak: streak.longestStreak,
      personalRecordsCount: prList.length,
    );
    for (final item in progressList) {
      if (!item.isUnlocked && item.currentProgress >= item.definition.target) {
        unlocked[item.definition.id] = now;
        newlyUnlocked.add(item.definition);
        addTx(
          XpTransaction(
            id: 'achievement:${item.definition.id}',
            sourceType: 'achievement',
            sourceId: item.definition.id,
            xpAmount: item.definition.rewardXp,
            description: 'Mở khóa huy hiệu "${item.definition.title}"',
            createdAt: now,
          ),
        );
      }
    }

    // 7. Recompute total XP & Level
    final totalXp = transactions.fold<int>(0, (sum, t) => sum + t.xpAmount);
    final levelInfo = computeLevel(totalXp);
    final profile = UserGamificationProfile(
      totalXp: totalXp,
      currentLevel: levelInfo.level,
      currentLevelXp: levelInfo.currentLevelXp,
      nextLevelXp: levelInfo.nextLevelXp,
      currentStreak: streak.currentStreak,
      longestStreak: streak.longestStreak,
      totalCompletedWorkouts: completed.length,
      totalAchievements: unlocked.length,
      lastUpdatedAt: now,
    );

    return GamificationReconcileResult(
      state: GamificationState(
        profile: profile,
        transactions: transactions..sort((a, b) => b.createdAt.compareTo(a.createdAt)),
        unlockedAchievements: unlocked,
        challenges: challenges,
        personalRecords: prList,
      ),
      newTransactions: newTxs,
      newlyUnlockedAchievements: newlyUnlocked,
      newlyCompletedChallenges: completedChallenges,
      newPersonalRecords: newPrs,
    );
  }

  int _computeChallengeProgress(
    Challenge c, {
    required List<WorkoutSession> completedSessions,
    required List<SleepRecord> sleepRecords,
  }) {
    final inRangeSessions = completedSessions.where(
      (s) => !s.startedAt.isBefore(c.startDate) && !s.startedAt.isAfter(c.endDate),
    );

    switch (c.category) {
      case ChallengeCategory.frequency:
        return inRangeSessions.length;
      case ChallengeCategory.duration:
        return inRangeSessions.fold<int>(0, (sum, s) => sum + s.durationMinutes);
      case ChallengeCategory.exploration:
        final muscles = <String>{};
        for (final s in inRangeSessions) {
          for (final ex in s.exercises) {
            if (ex.muscleGroup.trim().isNotEmpty) {
              muscles.add(ex.muscleGroup.trim());
            }
          }
        }
        return muscles.length;
      case ChallengeCategory.recovery:
        final startKey = DateTimeUtils.toVietnamDateString(c.startDate);
        final endKey = DateTimeUtils.toVietnamDateString(c.endDate);
        return sleepRecords
            .where((r) =>
                !r.isDeleted &&
                r.date.compareTo(startKey) >= 0 &&
                r.date.compareTo(endKey) <= 0)
            .map((r) => r.date)
            .toSet()
            .length;
    }
  }

  List<AchievementProgress> buildAchievementProgressList({
    required Map<String, DateTime> unlockedMap,
    required List<WorkoutSession> completedSessions,
    required int longestStreak,
    required int personalRecordsCount,
  }) {
    final strengthCount = completedSessions
        .where((s) => _analytics.classifyWorkoutType(s) == 'Gym / Strength')
        .length;
    final cardioCount = completedSessions
        .where((s) => _analytics.classifyWorkoutType(s) == 'Cardio')
        .length;
    final muscleCount =
        _analytics.muscleGroupFrequency(completedSessions).length;

    return achievementCatalog.map((def) {
      int progress;
      switch (def.id) {
        case 'ach_first_workout':
        case 'ach_5_workouts':
        case 'ach_10_workouts':
        case 'ach_25_workouts':
        case 'ach_50_workouts':
          progress = completedSessions.length;
          break;
        case 'ach_consistent_1w':
        case 'ach_consistent_2w':
        case 'ach_consistent_4w':
          progress = longestStreak;
          break;
        case 'ach_first_strength':
          progress = strengthCount;
          break;
        case 'ach_first_cardio':
          progress = cardioCount;
          break;
        case 'ach_5_muscles':
          progress = muscleCount;
          break;
        case 'ach_first_pr':
          progress = personalRecordsCount;
          break;
        default:
          progress = 0;
      }
      return AchievementProgress(
        definition: def,
        currentProgress: progress.clamp(0, def.target),
        unlockedAt: unlockedMap[def.id],
      );
    }).toList();
  }
}
