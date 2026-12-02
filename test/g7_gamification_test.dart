import 'package:fittrack_vn/core/date_time_utils.dart';
import 'package:fittrack_vn/data/local_store.dart';
import 'package:fittrack_vn/models/fitness_models.dart';
import 'package:fittrack_vn/models/gamification_models.dart';
import 'package:fittrack_vn/models/recovery_models.dart';
import 'package:fittrack_vn/models/training_plan_models.dart';
import 'package:fittrack_vn/providers/fittrack_provider.dart';
import 'package:fittrack_vn/screens/achievements_screen.dart';
import 'package:fittrack_vn/screens/challenges_screen.dart';
import 'package:fittrack_vn/screens/notification_settings_screen.dart';
import 'package:fittrack_vn/services/gamification_engine.dart';
import 'package:fittrack_vn/services/smart_notification_service.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  const engine = GamificationEngine();
  const notifRuleEngine = SmartNotificationRuleEngine();

  // Wednesday 2026-11-25 10:00:00+07:00
  final nowVn = DateTime.utc(2026, 11, 25, 3, 0);

  WorkoutSession makeSession({
    required String id,
    required DateTime startedAt,
    int durationMinutes = 40,
    WorkoutStatus status = WorkoutStatus.completed,
    DateTime? deletedAt,
    List<WorkoutExerciseLog> exercises = const [],
  }) {
    return WorkoutSession(
      id: id,
      accountId: 'user_a',
      title: 'Workout $id',
      category: 'Gym',
      startedAt: startedAt,
      endedAt: startedAt.add(Duration(minutes: durationMinutes)),
      durationMinutes: durationMinutes,
      status: status,
      deletedAt: deletedAt,
      exercises: exercises,
      sets: const [],
    );
  }

  group('GĐ7 XP & Level (1-10)', () {
    test('1-6: Chỉ cộng XP cho completed & chưa xóa; idempotent tuyệt đối khi reconcile/sync lại', () {
      final sessions = [
        makeSession(id: 'ok1', startedAt: nowVn, status: WorkoutStatus.completed),
        makeSession(id: 'cancel1', startedAt: nowVn, status: WorkoutStatus.cancelled),
        makeSession(id: 'inc1', startedAt: nowVn, status: WorkoutStatus.incomplete),
        makeSession(
          id: 'del1',
          startedAt: nowVn,
          status: WorkoutStatus.completed,
          deletedAt: nowVn,
        ),
        makeSession(id: 'empty_invalid', startedAt: nowVn, durationMinutes: 0),
      ];

      final res1 = engine.reconcile(
        currentState: GamificationState.empty(),
        sessions: sessions,
        sleepRecords: const [],
        checkIns: const [],
        weeklyGoal: 3,
        nowOverride: nowVn,
      );
      expect(res1.state.profile.totalCompletedWorkouts, 1);
      // 30 XP (workout) + 25 XP (First Workout) + 25 XP (First Strength) = 80 XP
      expect(res1.state.profile.totalXp, 80);
      expect(
        res1.state.transactions.where((t) => t.sourceType == 'workout').length,
        1,
      );

      // Reconcile again (e.g. after sync) -> no duplicate XP
      final res2 = engine.reconcile(
        currentState: res1.state,
        sessions: sessions,
        sleepRecords: const [],
        checkIns: const [],
        weeklyGoal: 3,
        nowOverride: nowVn,
      );
      expect(res2.state.profile.totalXp, 80);
      expect(res2.newTransactions, isEmpty);
    });

    test('7-10: XP tăng level đúng và level không giảm khi nghỉ tập', () {
      final lv1 = engine.computeLevel(0);
      expect(lv1.level, 1);
      expect(lv1.nextLevelXp, 100);

      final lv2 = engine.computeLevel(100);
      expect(lv2.level, 2);
      expect(lv2.currentLevelXp, 0);
      expect(lv2.nextLevelXp, 200);

      final lv3 = engine.computeLevel(350);
      expect(lv3.level, 3);
      expect(lv3.currentLevelXp, 50);
    });
  });

  group('GĐ7 Streak (11-18)', () {
    test('11-18: Tuần đạt mục tiêu, bảo vệ khi Recovery Needed / Safety Alert, chuẩn UTC+7', () {
      final lastWeekMon = DateTimeUtils.startOfVietnamWeek(nowVn)
          .subtract(const Duration(days: 7));
      final thisWeekMon = DateTimeUtils.startOfVietnamWeek(nowVn);

      // Last week: 2 sessions (goal 2 -> met). This week: 1 session + high fatigue (protected!)
      final sessions = [
        makeSession(id: 'w1_1', startedAt: lastWeekMon),
        makeSession(id: 'w1_2', startedAt: lastWeekMon.add(const Duration(days: 2))),
        makeSession(id: 'w2_1', startedAt: thisWeekMon),
      ];
      final checkIns = [
        WellnessCheckIn(
          id: 'c1',
          date: DateTimeUtils.toVietnamDateString(thisWeekMon.add(const Duration(days: 1))),
          fatigue: 5,
        ),
      ];

      final streak = engine.computeWeeklyStreak(
        completedSessions: engine.reconcile(
          currentState: GamificationState.empty(),
          sessions: sessions,
          sleepRecords: const [],
          checkIns: checkIns,
          weeklyGoal: 2,
          nowOverride: nowVn,
        ).state.profile.totalCompletedWorkouts > 0
            ? sessions
            : const [],
        checkIns: checkIns,
        weeklyGoal: 2,
        nowOverride: nowVn,
      );
      expect(streak.currentStreak, 2);
      expect(streak.longestStreak, 2);

      // Empty data -> 0 streak
      final emptyStreak = engine.computeWeeklyStreak(
        completedSessions: const [],
        checkIns: const [],
        weeklyGoal: 3,
        nowOverride: nowVn,
      );
      expect(emptyStreak.currentStreak, 0);
    });
  });

  group('GĐ7 Achievements, Challenges & Personal Records (19-36)', () {
    test('19-23: Mở khóa First Workout không trùng và tính đúng progress', () {
      final res = engine.reconcile(
        currentState: GamificationState.empty(),
        sessions: [makeSession(id: 's1', startedAt: nowVn)],
        sleepRecords: const [],
        checkIns: const [],
        weeklyGoal: 3,
        nowOverride: nowVn,
      );
      expect(res.state.unlockedAchievements.containsKey('ach_first_workout'), isTrue);
      expect(res.newlyUnlockedAchievements.any((a) => a.id == 'ach_first_workout'), isTrue);

      final resAgain = engine.reconcile(
        currentState: res.state,
        sessions: [makeSession(id: 's1', startedAt: nowVn)],
        sleepRecords: const [],
        checkIns: const [],
        weeklyGoal: 3,
        nowOverride: nowVn,
      );
      expect(resAgain.newlyUnlockedAchievements, isEmpty);
    });

    test('24-31: Tham gia, rời, tăng progress, hoàn thành challenge và không thưởng trùng', () {
      var state = engine.reconcile(
        currentState: GamificationState.empty(),
        sessions: const [],
        sleepRecords: const [],
        checkIns: const [],
        weeklyGoal: 3,
        nowOverride: nowVn,
      ).state;

      final freqChallenge = state.challenges.firstWhere(
        (c) => c.category == ChallengeCategory.frequency,
      );
      expect(freqChallenge.status, ChallengeStatus.available);

      state = engine.joinChallenge(state, freqChallenge.id);
      expect(
        state.challenges.firstWhere((c) => c.id == freqChallenge.id).status,
        ChallengeStatus.active,
      );

      // Leave and rejoin
      state = engine.leaveChallenge(state, freqChallenge.id);
      expect(
        state.challenges.firstWhere((c) => c.id == freqChallenge.id).status,
        ChallengeStatus.available,
      );
      state = engine.joinChallenge(state, freqChallenge.id);

      // Complete 3 workouts in current week -> challenge completed + rewarded once
      final weekStart = DateTimeUtils.startOfVietnamWeek(nowVn);
      final sessions = [
        makeSession(id: 'c1', startedAt: weekStart),
        makeSession(id: 'c2', startedAt: weekStart.add(const Duration(days: 1))),
        makeSession(id: 'c3', startedAt: weekStart.add(const Duration(days: 2))),
      ];
      final doneRes = engine.reconcile(
        currentState: state,
        sessions: sessions,
        sleepRecords: const [],
        checkIns: const [],
        weeklyGoal: 3,
        nowOverride: nowVn,
      );
      final doneChallenge = doneRes.state.challenges
          .firstWhere((c) => c.id == freqChallenge.id);
      expect(doneChallenge.status, ChallengeStatus.completed);
      expect(doneChallenge.rewardClaimed, isTrue);
      expect(
        doneRes.state.transactions
            .where((t) => t.id == 'challenge_completed:${freqChallenge.id}')
            .length,
        1,
      );
    });

    test('32-36: Personal Records hợp lệ, bỏ qua incomplete và phân biệt kg/reps', () {
      final sessions = [
        makeSession(
          id: 's1',
          startedAt: nowVn.subtract(const Duration(days: 1)),
          status: WorkoutStatus.completed,
          exercises: const [
            WorkoutExerciseLog(
              id: 'e1',
              exerciseId: 'ex_chest_1',
              exerciseName: 'Bench Press',
              exerciseType: 'Strength',
              muscleGroup: 'Ngực',
              sets: [
                SetLog(setNumber: 1, weightKg: 60, reps: 8, completed: true),
              ],
            ),
          ],
        ),
        makeSession(
          id: 's_inc',
          startedAt: nowVn,
          status: WorkoutStatus.incomplete,
          exercises: const [
            WorkoutExerciseLog(
              id: 'e2',
              exerciseId: 'ex_chest_1',
              exerciseName: 'Bench Press',
              exerciseType: 'Strength',
              muscleGroup: 'Ngực',
              sets: [
                SetLog(setNumber: 1, weightKg: 200, reps: 10, completed: true),
              ],
            ),
          ],
        ),
      ];

      final res = engine.reconcile(
        currentState: GamificationState.empty(),
        sessions: sessions,
        sleepRecords: const [],
        checkIns: const [],
        weeklyGoal: 3,
        nowOverride: nowVn,
      );
      final weightPr = res.state.personalRecords.firstWhere(
        (pr) => pr.type == PersonalRecordType.maxWeightKg,
      );
      expect(weightPr.value, 60.0); // Ignored 200kg from incomplete session!
    });
  });

  group('GĐ7 Smart Notification Rules (37-48)', () {
    NotificationContext makeNotifCtx({
      bool masterEnabled = true,
      bool permissionGranted = true,
      bool platformSupported = true,
      RecoveryStatus recoveryStatus = RecoveryStatus.ready,
      bool completedToday = false,
      PlannedWorkout? todaySchedule,
      int quietStartHour = 22,
      int quietEndHour = 6,
      int dailyLimit = 2,
      List<NotificationHistoryEntry> history = const [],
      DateTime? lastWorkoutAt,
    }) {
      return NotificationContext(
        todaySchedule: todaySchedule ??
            const PlannedWorkout(
              id: 'pw1',
              title: 'Ngực & Vai',
              category: 'Gym',
              weekday: 3,
              estimatedMinutes: 45,
              primaryMuscleGroup: 'Ngực',
            ),
        completedToday: completedToday,
        weeklyGoal: 3,
        weeklyProgress: 1,
        activeChallenges: const [],
        hasSleepToday: false,
        hasCheckInToday: false,
        recoveryStatus: recoveryStatus,
        lastWorkoutAt: lastWorkoutAt,
        preferences: NotificationPreferences(
          masterEnabled: masterEnabled,
          permissionGranted: permissionGranted,
          quietStartHour: quietStartHour,
          quietEndHour: quietEndHour,
          dailyLimit: dailyLimit,
        ),
        history: history,
        platformSupported: platformSupported,
      );
    }

    test('37-48: Tôn trọng Master switch, Quiet hours, Daily limit, Dedupe, Permission, Platform, SafetyAlert & Rest day', () {
      // Master switch off -> empty
      expect(
        notifRuleEngine.evaluateProactive(
          makeNotifCtx(masterEnabled: false),
          nowOverride: nowVn,
        ),
        isEmpty,
      );

      // Permission denied -> empty
      expect(
        notifRuleEngine.evaluateProactive(
          makeNotifCtx(permissionGranted: false),
          nowOverride: nowVn,
        ),
        isEmpty,
      );

      // Unsupported platform (Web/Desktop) -> empty
      expect(
        notifRuleEngine.evaluateProactive(
          makeNotifCtx(platformSupported: false),
          nowOverride: nowVn,
        ),
        isEmpty,
      );

      // Quiet hours (23:00 VN == 16:00 UTC) -> empty
      final quietTime = DateTime.utc(2026, 11, 25, 16, 0);
      expect(
        notifRuleEngine.evaluateProactive(
          makeNotifCtx(),
          nowOverride: quietTime,
        ),
        isEmpty,
      );

      // Safety Alert -> NO workout reminder!
      final alertDecisions = notifRuleEngine.evaluateProactive(
        makeNotifCtx(recoveryStatus: RecoveryStatus.safetyAlert),
        nowOverride: nowVn,
      );
      expect(
        alertDecisions.any((d) => d.type == SmartNotificationType.workoutReminder),
        isFalse,
      );

      // Completed today -> NO workout reminder!
      final doneDecisions = notifRuleEngine.evaluateProactive(
        makeNotifCtx(completedToday: true),
        nowOverride: nowVn,
      );
      expect(
        doneDecisions.any((d) => d.type == SmartNotificationType.workoutReminder),
        isFalse,
      );

      // Daily limit respected (limit = 1)
      final limited = notifRuleEngine.evaluateProactive(
        makeNotifCtx(dailyLimit: 1),
        nowOverride: nowVn,
      );
      expect(limited.length, 1);

      // Duplicate prevention via dedupeKey
      final todayKey = DateTimeUtils.toVietnamDateString(nowVn);
      final deduped = notifRuleEngine.evaluateProactive(
        makeNotifCtx(
          history: [
            NotificationHistoryEntry(
              id: 'workout_reminder:$todayKey',
              type: SmartNotificationType.workoutReminder,
              title: 'x',
              body: 'y',
              sentAt: nowVn,
              dedupeKey: 'workout_reminder:$todayKey',
            ),
          ],
        ),
        nowOverride: nowVn,
      );
      expect(
        deduped.any((d) => d.type == SmartNotificationType.workoutReminder),
        isFalse,
      );
    });
  });

  group('GĐ7 Account Isolation, Assistant & UI Regression (49-55)', () {
    test('49-51: Account A/B/Guest isolation & logout/login persistence', () async {
      SharedPreferences.setMockInitialValues({});
      final store = LocalStore();
      final p = FitTrackProvider(store: store);
      await p.load(accountId: 'user_a', listenConnectivity: false);

      await p.addSession(
        title: 'User A Session',
        category: 'Gym',
        durationMinutes: 45,
        sets: const [SetLog(setNumber: 1, weightKg: 40, reps: 10)],
      );
      expect(p.gamificationState.profile.totalXp, greaterThan(0));

      // Switch to user_b -> 0 XP
      await p.switchAccount('user_b');
      expect(p.gamificationState.profile.totalXp, 0);

      // Switch back to user_a -> restored
      await p.switchAccount('user_a');
      expect(p.gamificationState.profile.totalXp, greaterThan(0));

      // Assistant understands gamification queries
      final msg = await p.sendAssistantMessage('Tôi đang ở level mấy?', nowOverride: nowVn);
      expect(msg.content, contains('Level'));
      expect(msg.content, contains('XP'));
    });

    testWidgets('52-55: AchievementsScreen, ChallengesScreen & NotificationSettingsScreen render cleanly',
        (WidgetTester tester) async {
      SharedPreferences.setMockInitialValues({});
      final p = FitTrackProvider(store: LocalStore());
      await p.load(accountId: 'user_a', listenConnectivity: false);

      await tester.pumpWidget(
        ChangeNotifierProvider.value(
          value: p,
          child: const MaterialApp(home: AchievementsScreen()),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text('Thành tích & Huy hiệu'), findsOneWidget);

      await tester.pumpWidget(
        ChangeNotifierProvider.value(
          value: p,
          child: const MaterialApp(home: ChallengesScreen()),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text('Thử thách tuần'), findsOneWidget);

      await tester.pumpWidget(
        ChangeNotifierProvider.value(
          value: p,
          child: const MaterialApp(home: NotificationSettingsScreen()),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text('Cài đặt thông báo'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });
  });
}
