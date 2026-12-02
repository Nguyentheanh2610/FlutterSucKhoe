import 'package:fittrack_vn/data/local_store.dart';
import 'package:fittrack_vn/models/fitness_models.dart';
import 'package:fittrack_vn/providers/fittrack_provider.dart';
import 'package:fittrack_vn/repositories/workout_repository.dart';
import 'package:fittrack_vn/screens/progress_screen.dart';
import 'package:fittrack_vn/services/progress_analytics_service.dart';
import 'package:fittrack_vn/services/progress_insight_engine.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  const analytics = ProgressAnalyticsService();
  const insightEngine = ProgressInsightEngine();

  // Fixed Wednesday in Vietnam time: 2026-11-25 10:00:00+07:00
  final nowVn = DateTime.utc(2026, 11, 25, 3, 0);

  WorkoutSession makeSession({
    required String id,
    required DateTime startedAt,
    int durationMinutes = 45,
    String category = 'Gym',
    WorkoutStatus status = WorkoutStatus.completed,
    DateTime? deletedAt,
    List<WorkoutExerciseLog> exercises = const [],
    List<SetLog> sets = const [],
  }) {
    return WorkoutSession(
      id: id,
      accountId: 'acc_a',
      title: 'Session $id',
      category: category,
      startedAt: startedAt,
      endedAt: startedAt.add(Duration(minutes: durationMinutes)),
      durationMinutes: durationMinutes,
      status: status,
      deletedAt: deletedAt,
      exercises: exercises,
      sets: sets,
    );
  }

  group('GĐ5 ProgressAnalyticsService', () {
    test(
      '1-4: Chỉ tính buổi tập completed & chưa xóa; loại trừ cancelled, incomplete và deleted',
      () {
        final sessions = [
          makeSession(id: '1', startedAt: nowVn, status: WorkoutStatus.completed),
          makeSession(id: '2', startedAt: nowVn, status: WorkoutStatus.cancelled),
          makeSession(id: '3', startedAt: nowVn, status: WorkoutStatus.incomplete),
          makeSession(
            id: '4',
            startedAt: nowVn,
            status: WorkoutStatus.completed,
            deletedAt: nowVn,
          ),
        ];

        final completed = analytics.completedSessions(sessions);
        expect(completed.map((s) => s.id).toList(), ['1']);
      },
    );

    test('5 & 17: Tính tần suất tập 7 ngày (T2..CN) chuẩn timezone Việt Nam UTC+7', () {
      // Monday 2026-11-23 00:30+07:00 == 2026-11-22 17:30:00Z (Sunday in UTC, Monday in VN!)
      final mondayEarlyVn = DateTime.utc(2026, 11, 22, 17, 30);
      final wedVn = nowVn;

      final sessions = [
        makeSession(id: 'mon', startedAt: mondayEarlyVn, durationMinutes: 30),
        makeSession(id: 'wed1', startedAt: wedVn, durationMinutes: 40),
        makeSession(id: 'wed2', startedAt: wedVn, durationMinutes: 20),
        makeSession(
          id: 'wed_cancel',
          startedAt: wedVn,
          durationMinutes: 60,
          status: WorkoutStatus.cancelled,
        ),
      ];

      final freq = analytics.currentWeekFrequency(sessions, nowOverride: nowVn);
      expect(freq.length, 7);
      expect(freq[0].weekdayLabel, 'T2');
      expect(freq[0].completedCount, 1);
      expect(freq[0].durationMinutes, 30);
      expect(freq[2].weekdayLabel, 'T4');
      expect(freq[2].isToday, isTrue);
      expect(freq[2].completedCount, 2);
      expect(freq[2].durationMinutes, 60);
      expect(freq[6].weekdayLabel, 'CN');
      expect(freq[6].completedCount, 0);
    });

    test('6-7: Tính thời lượng tập theo tuần và so sánh tuần này vs tuần trước', () {
      final lastWeek = nowVn.subtract(const Duration(days: 7));
      final sessions = [
        makeSession(id: 'lw', startedAt: lastWeek, durationMinutes: 50),
        makeSession(id: 'cw', startedAt: nowVn, durationMinutes: 75),
        makeSession(
          id: 'cw_cancel',
          startedAt: nowVn,
          durationMinutes: 100,
          status: WorkoutStatus.cancelled,
        ),
      ];

      final trend = analytics.durationTrend(
        sessions,
        range: ProgressTimeRange.weeks4,
        nowOverride: nowVn,
      );
      expect(trend.length, 4);
      expect(trend[2].value, 50);
      expect(trend[3].value, 75);

      final insights = insightEngine.generate(
        sessions: sessions,
        metrics: const [],
        sleepRecords: const [],
        checkIns: const [],
        weeklyGoal: 3,
        nowOverride: nowVn,
      );
      final durInsight = insights.firstWhere(
        (i) => i.category == InsightCategory.trainingDuration,
      );
      expect(durInsight.title, contains('tăng 50%'));
      expect(durInsight.isInsufficientData, isFalse);

      // Equal duration case must not claim increase/decrease
      final equalInsights = insightEngine.generate(
        sessions: [
          makeSession(id: 'lw', startedAt: lastWeek, durationMinutes: 50),
          makeSession(id: 'cw', startedAt: nowVn, durationMinutes: 50),
        ],
        metrics: const [],
        sleepRecords: const [],
        checkIns: const [],
        weeklyGoal: 3,
        nowOverride: nowVn,
      );
      final equalDur = equalInsights.firstWhere(
        (i) => i.category == InsightCategory.trainingDuration,
      );
      expect(equalDur.id, 'dur_equal');
    });

    test('8: Tính workout type distribution chính xác, không hiển thị nhóm 0%', () {
      final sessions = [
        makeSession(
          id: 's1',
          startedAt: nowVn,
          category: 'Gym',
          exercises: const [
            WorkoutExerciseLog(
              id: 'e1',
              exerciseId: 'bench',
              exerciseName: 'Bench Press',
              exerciseType: 'Strength',
              muscleGroup: 'Ngực',
            ),
          ],
        ),
        makeSession(id: 's2', startedAt: nowVn, category: 'Chạy bộ'),
        makeSession(id: 's3', startedAt: nowVn, category: 'Không xác định'),
      ];

      final slices = analytics.workoutTypeDistribution(
        sessions,
        range: ProgressTimeRange.all,
        nowOverride: nowVn,
      );
      expect(slices.length, 3);
      expect(slices.map((s) => s.type), containsAll(['Gym / Strength', 'Cardio', 'Khác']));
      expect(slices.any((s) => s.type == 'Flexibility'), isFalse);
    });

    test(
      '9-13: Volume loại trừ Cardio & Bodyweight không tạ; tính Sets/Reps & Muscle Group Frequency',
      () {
        final sessions = [
          makeSession(
            id: 'w1',
            startedAt: nowVn,
            exercises: const [
              WorkoutExerciseLog(
                id: 'e1',
                exerciseId: 'squat',
                exerciseName: 'Squat',
                exerciseType: 'Strength',
                muscleGroup: 'Đùi trước',
                sets: [
                  SetLog(setNumber: 1, weightKg: 80, reps: 5, completed: true),
                  SetLog(setNumber: 2, weightKg: 80, reps: 5, completed: false),
                ],
              ),
              WorkoutExerciseLog(
                id: 'e2',
                exerciseId: 'pushup',
                exerciseName: 'Push-up',
                exerciseType: 'Bodyweight',
                muscleGroup: 'Ngực',
                sets: [
                  SetLog(setNumber: 1, weightKg: 0, reps: 15, completed: true),
                ],
              ),
              WorkoutExerciseLog(
                id: 'e3',
                exerciseId: 'run',
                exerciseName: 'Run',
                exerciseType: 'Cardio',
                muscleGroup: 'Toàn thân',
                sets: [
                  SetLog(setNumber: 1, weightKg: 100, reps: 10, completed: true),
                ],
              ),
            ],
            sets: const [],
          ),
        ];

        final summary = analytics.summarizeWorkouts(
          sessions,
          range: ProgressTimeRange.all,
          nowOverride: nowVn,
        );
        // Only Squat set 1 (80 * 5 = 400) counts toward weight volume
        expect(summary.totalVolume, 400.0);
        // 1 completed squat set + 1 completed pushup set + 1 completed run set = 3
        expect(summary.totalSets, 3);
        expect(summary.totalReps, 30);
        expect(summary.uniqueExercisesCount, 3);

        final muscles = analytics.muscleGroupFrequency(
          sessions,
          range: ProgressTimeRange.all,
          nowOverride: nowVn,
        );
        expect(muscles['Đùi trước'], 1);
        expect(muscles['Ngực'], 1);
        expect(muscles['Toàn thân'], 1);
      },
    );

    test('14-16: Weight trend, không tạo xu hướng từ 1 điểm, xử lý dữ liệu thiếu', () {
      final single = [
        HealthMetric(
          id: 'm1',
          type: 'Cân nặng',
          value: 68.5,
          unit: 'kg',
          recordedAt: nowVn,
        ),
      ];
      final singleTrend = analytics.weightTrend(
        single,
        range: BodyTimeRange.days30,
        nowOverride: nowVn,
      );
      expect(singleTrend.hasEnoughData, isFalse);
      expect(singleTrend.direction, TrendDirection.insufficient);
      expect(singleTrend.deltaKg, isNull);

      final twoPoints = [
        HealthMetric(
          id: 'm1',
          type: 'Cân nặng',
          value: 70.0,
          unit: 'kg',
          recordedAt: nowVn.subtract(const Duration(days: 10)),
        ),
        HealthMetric(
          id: 'm2',
          type: 'Cân nặng',
          value: 68.5,
          unit: 'kg',
          recordedAt: nowVn,
        ),
      ];
      final validTrend = analytics.weightTrend(
        twoPoints,
        range: BodyTimeRange.days30,
        nowOverride: nowVn,
      );
      expect(validTrend.hasEnoughData, isTrue);
      expect(validTrend.direction, TrendDirection.down);
      expect(validTrend.deltaKg, closeTo(-1.5, 0.001));
    });

    test('18: Không trộn dữ liệu giữa các tài khoản trong LocalStore & Repository', () async {
      SharedPreferences.setMockInitialValues({});
      final store = LocalStore();
      final repo = WorkoutRepository(store: store);

      await repo.createSession(
        accountId: 'user_a',
        title: 'A Workout',
        category: 'Gym',
        durationMinutes: 45,
        sets: const [SetLog(setNumber: 1, weightKg: 60, reps: 10)],
        nowOverride: nowVn,
      );
      await repo.createSession(
        accountId: 'user_b',
        title: 'B Workout',
        category: 'Chạy bộ',
        durationMinutes: 30,
        sets: const [],
        nowOverride: nowVn,
      );

      final aSessions = await repo.getActiveSessions(accountId: 'user_a');
      final bSessions = await repo.getActiveSessions(accountId: 'user_b');
      expect(analytics.summarizeWorkouts(aSessions, nowOverride: nowVn).completedSessions, 1);
      expect(analytics.summarizeWorkouts(aSessions, nowOverride: nowVn).totalVolume, 600);
      expect(analytics.summarizeWorkouts(bSessions, nowOverride: nowVn).completedSessions, 1);
      expect(analytics.summarizeWorkouts(bSessions, nowOverride: nowVn).totalVolume, 0);
    });

    test('19: Bộ lọc thời gian lọc chính xác theo 7 ngày, 4 tuần, 3 tháng, Tất cả', () {
      final d2 = nowVn.subtract(const Duration(days: 2));
      final d20 = nowVn.subtract(const Duration(days: 20));
      final d60 = nowVn.subtract(const Duration(days: 60));
      final d150 = nowVn.subtract(const Duration(days: 150));

      final sessions = [
        makeSession(id: 'd2', startedAt: d2),
        makeSession(id: 'd20', startedAt: d20),
        makeSession(id: 'd60', startedAt: d60),
        makeSession(id: 'd150', startedAt: d150),
      ];

      expect(
        analytics.filterSessionsByRange(sessions, ProgressTimeRange.days7, nowOverride: nowVn).length,
        1,
      );
      expect(
        analytics.filterSessionsByRange(sessions, ProgressTimeRange.weeks4, nowOverride: nowVn).length,
        2,
      );
      expect(
        analytics.filterSessionsByRange(sessions, ProgressTimeRange.months3, nowOverride: nowVn).length,
        3,
      );
      expect(
        analytics.filterSessionsByRange(sessions, ProgressTimeRange.all, nowOverride: nowVn).length,
        4,
      );
    });
  });

  group('GĐ5 ProgressScreen UI & Regression', () {
    testWidgets(
      '20: ProgressScreen hiển thị 4 section, bộ lọc thời gian và responsive ở 360px',
      (WidgetTester tester) async {
        tester.view.physicalSize = const Size(360, 800);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(tester.view.resetPhysicalSize);

        SharedPreferences.setMockInitialValues({});
        final provider = FitTrackProvider(store: LocalStore());
        await provider.load(listenConnectivity: false);

        await tester.pumpWidget(
          ChangeNotifierProvider.value(
            value: provider,
            child: const MaterialApp(
              home: Scaffold(body: ProgressScreen()),
            ),
          ),
        );
        await tester.pumpAndSettle();

        expect(find.text('Tiến độ'), findsOneWidget);
        expect(find.text('Tần suất tập trong tuần'), findsOneWidget);
        expect(find.text('Xu hướng thời lượng tập'), findsOneWidget);
        expect(find.text('Phân bổ loại hình tập luyện'), findsOneWidget);
        expect(find.text('Nhận xét từ dữ liệu của bạn'), findsOneWidget);

        // Switch to Tập luyện
        await tester.ensureVisible(find.text('Tập luyện'));
        await tester.tap(find.text('Tập luyện'));
        await tester.pumpAndSettle();
        expect(find.text('Xu hướng khối lượng tạ (Volume)'), findsOneWidget);
        expect(find.text('Tần suất nhóm cơ chính'), findsOneWidget);

        // Switch to Cơ thể
        await tester.ensureVisible(find.text('Cơ thể'));
        await tester.tap(find.text('Cơ thể'));
        await tester.pumpAndSettle();
        expect(find.text('Biến động cân nặng'), findsOneWidget);

        // Switch to Phục hồi
        await tester.ensureVisible(find.text('Phục hồi'));
        await tester.tap(find.text('Phục hồi'));
        await tester.pumpAndSettle();
        expect(find.text('Biểu đồ giấc ngủ'), findsOneWidget);
        expect(find.text('Lịch sử trạng thái Phục hồi'), findsOneWidget);

        expect(tester.takeException(), isNull);
      },
    );
  });
}
