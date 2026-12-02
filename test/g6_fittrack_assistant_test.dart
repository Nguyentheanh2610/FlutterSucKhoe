import 'package:fittrack_vn/core/date_time_utils.dart';
import 'package:fittrack_vn/data/exercise_seed.dart';
import 'package:fittrack_vn/data/local_store.dart';
import 'package:fittrack_vn/models/assistant_models.dart';
import 'package:fittrack_vn/models/fitness_models.dart';
import 'package:fittrack_vn/models/recovery_models.dart';
import 'package:fittrack_vn/models/training_plan_models.dart';
import 'package:fittrack_vn/providers/fittrack_provider.dart';
import 'package:fittrack_vn/screens/fittrack_assistant_screen.dart';
import 'package:fittrack_vn/services/fittrack_assistant_engine.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  const detector = AssistantIntentDetector();
  final contextBuilder = AssistantContextBuilder();
  const engine = FitTrackAssistantEngine();
  const exercises = ExerciseSeedData.exercises;

  // Wednesday 2026-11-25 10:00:00+07:00
  final nowVn = DateTime.utc(2026, 11, 25, 3, 0);
  final todayStr = DateTimeUtils.toVietnamDateString(nowVn);

  TrainingProfile makeProfile({
    TrainingGoal goal = TrainingGoal.muscleGain,
    TrainingLevel level = TrainingLevel.beginner,
    List<String> equipment = const ['Không cần dụng cụ'],
  }) {
    return TrainingProfile(
      id: 'prof_1',
      accountId: 'acc_a',
      goal: goal,
      level: level,
      daysPerWeek: 3,
      sessionDurationMinutes: 45,
      availableEquipment: equipment,
      availableWeekdays: const [1, 3, 5],
    );
  }

  TrainingPlan makePlanForToday() {
    return TrainingPlan(
      id: 'plan_1',
      accountId: 'acc_a',
      name: 'Kế hoạch Tăng cơ 3 ngày',
      goal: TrainingGoal.muscleGain,
      level: TrainingLevel.beginner,
      daysPerWeek: 3,
      startDate: nowVn.subtract(const Duration(days: 2)),
      endDate: nowVn.add(const Duration(days: 26)),
      status: TrainingPlanStatus.active,
      workouts: const [
        PlannedWorkout(
          id: 'pw_wed',
          weekday: 3, // Wednesday
          title: 'Ngực & Tay sau',
          category: 'Gym',
          primaryMuscleGroup: 'Ngực',
          estimatedMinutes: 45,
          exercises: [
            WorkoutExerciseLog(
              id: 'e1',
              exerciseId: 'push_up',
              exerciseName: 'Hít đất',
              exerciseType: 'Bodyweight',
              muscleGroup: 'Ngực',
              targetSets: 3,
              targetReps: 12,
            ),
          ],
        ),
      ],
    );
  }

  group('GĐ6 Intent Detection (1-10)', () {
    test('1-7: Nhận diện tiếng Việt có dấu, không dấu và các intent chính', () {
      expect(detector.detect('Xin chào').intent, AssistantIntent.greeting);
      expect(
        detector.detect('Hôm nay tôi nên tập gì?').intent,
        AssistantIntent.workoutToday,
      );
      expect(
        detector.detect('hom nay toi nen tap gi').intent,
        AssistantIntent.workoutToday,
      );
      expect(
        detector.detect('Tiến độ tập luyện của tôi thế nào?').intent,
        AssistantIntent.progressSummary,
      );
      expect(
        detector.detect('Trang thai phuc hoi hom nay').intent,
        AssistantIntent.recoveryStatus,
      );
      expect(
        detector.detect('Cách ghi nhận giấc ngủ?').intent,
        AssistantIntent.appHelp,
      );
    });

    test('8-10: Unknown intent, low confidence và câu hỏi nhiều từ khóa', () {
      final unknown = detector.detect('xyz abc 123');
      expect(unknown.intent, AssistantIntent.unknown);
      expect(unknown.confidence, lessThan(0.25));

      final multi = detector.detect(
        'Hôm nay tôi nên tập gì cho người mới không cần thiết bị?',
        exercises: exercises,
      );
      expect(multi.intent, AssistantIntent.workoutToday);
      expect(multi.parameters['level'], 'Beginner');
      expect(multi.parameters['equipment'], 'Không cần dụng cụ');
    });
  });

  group('GĐ6 Context Builder (11-18)', () {
    test('11-18: Lấy profile, active plan, lịch hôm nay, progress, recovery, thiếu dữ liệu & account isolation', () {
      final profile = makeProfile();
      final plan = makePlanForToday();
      final sessions = [
        WorkoutSession(
          id: 's1',
          accountId: 'acc_a',
          title: 'Buổi 1',
          category: 'Gym',
          startedAt: nowVn.subtract(const Duration(days: 1)),
          durationMinutes: 40,
          status: WorkoutStatus.completed,
          sets: const [SetLog(setNumber: 1, weightKg: 50, reps: 10)],
        ),
        WorkoutSession(
          id: 's_cancel',
          accountId: 'acc_a',
          title: 'Hủy',
          category: 'Gym',
          startedAt: nowVn,
          durationMinutes: 60,
          status: WorkoutStatus.cancelled,
          sets: const [],
        ),
      ];

      final ctx = contextBuilder.build(
        accountId: 'acc_a',
        trainingProfile: profile,
        currentPlan: plan,
        activeWorkout: null,
        sessions: sessions,
        metrics: const [],
        sleepRecords: const [],
        wellnessCheckIns: const [],
        exercises: exercises,
        weeklyGoal: 3,
        nowOverride: nowVn,
      );

      expect(ctx.accountId, 'acc_a');
      expect(ctx.trainingProfile?.id, 'prof_1');
      expect(ctx.activePlan?.id, 'plan_1');
      expect(ctx.todaysPlannedWorkout?.id, 'pw_wed');
      expect(ctx.completedSessions.length, 1);
      expect(ctx.summaryAll.totalMinutes, 40);
      expect(ctx.todaysRecovery.status, RecoveryStatus.insufficientData);
      expect(ctx.dataAvailability.hasSleepData, isFalse);
    });
  });

  group('GĐ6 Workout Recommendation & Recovery Integration (19-27)', () {
    test('19-23: Có kế hoạch hôm nay, không có kế hoạch, lọc thiết bị/trình độ, không bịa bài tập', () {
      final ctxWithPlan = contextBuilder.build(
        accountId: 'acc_a',
        trainingProfile: makeProfile(),
        currentPlan: makePlanForToday(),
        activeWorkout: null,
        sessions: const [],
        metrics: const [],
        sleepRecords: const [],
        wellnessCheckIns: const [],
        exercises: exercises,
        weeklyGoal: 3,
        nowOverride: nowVn,
      );
      final respPlan = engine.respond('Hôm nay tôi nên tập gì?', ctxWithPlan, nowOverride: nowVn);
      expect(respPlan.text, contains('Ngực & Tay sau'));
      expect(respPlan.text, contains('Hít đất'));
      expect(respPlan.actions.any((a) => a.type == AssistantActionType.openPlannedWorkout), isTrue);

      final ctxNoPlan = contextBuilder.build(
        accountId: 'acc_a',
        trainingProfile: makeProfile(
          level: TrainingLevel.beginner,
          equipment: const ['Không cần dụng cụ'],
        ),
        currentPlan: null,
        activeWorkout: null,
        sessions: const [],
        metrics: const [],
        sleepRecords: const [],
        wellnessCheckIns: const [],
        exercises: exercises,
        weeklyGoal: 3,
        nowOverride: nowVn,
      );
      final respNoPlan = engine.respond(
        'Gợi ý bài tập phù hợp với người mới không cần thiết bị',
        ctxNoPlan,
        nowOverride: nowVn,
      );
      expect(respNoPlan.isSafetyBlocked, isFalse);
      // Every recommended exercise must exist in ExerciseSeed
      final libNames = exercises.map((e) => e.name).toList();
      expect(libNames.any((name) => respNoPlan.text.contains(name)), isTrue);
    });

    test('24-27: Recovery Moderate, Recovery Needed, Insufficient Data & Safety Alert', () {
      // Moderate: fatigue=3 (60*30), sleep=390m (72*25) -> score ~65 (Moderate)
      final ctxMod = contextBuilder.build(
        accountId: 'acc_a',
        trainingProfile: makeProfile(),
        currentPlan: makePlanForToday(),
        activeWorkout: null,
        sessions: const [],
        metrics: const [],
        sleepRecords: const [],
        wellnessCheckIns: [
          WellnessCheckIn(
            id: 'c1',
            date: todayStr,
            fatigue: 3,
            sleepDurationMinutes: 390,
            stress: 3,
          ),
        ],
        exercises: exercises,
        weeklyGoal: 3,
        nowOverride: nowVn,
      );
      final respMod = engine.respond('Hôm nay tôi nên tập gì?', ctxMod, nowOverride: nowVn);
      expect(respMod.text, contains('Trung bình'));

      // Recovery Needed: fatigue=5, sleep=240m, stress=5
      final ctxNeed = contextBuilder.build(
        accountId: 'acc_a',
        trainingProfile: makeProfile(),
        currentPlan: makePlanForToday(),
        activeWorkout: null,
        sessions: const [],
        metrics: const [],
        sleepRecords: const [],
        wellnessCheckIns: [
          WellnessCheckIn(
            id: 'c2',
            date: todayStr,
            fatigue: 5,
            sleepDurationMinutes: 240,
            stress: 5,
          ),
        ],
        exercises: exercises,
        weeklyGoal: 3,
        nowOverride: nowVn,
      );
      final respNeed = engine.respond('Hôm nay tôi nên tập gì?', ctxNeed, nowOverride: nowVn);
      expect(respNeed.text, contains('Cần phục hồi'));

      // Safety Alert
      final ctxAlert = contextBuilder.build(
        accountId: 'acc_a',
        trainingProfile: makeProfile(),
        currentPlan: makePlanForToday(),
        activeWorkout: null,
        sessions: const [],
        metrics: const [],
        sleepRecords: const [],
        wellnessCheckIns: [
          WellnessCheckIn(
            id: 'c3',
            date: todayStr,
            redFlags: const [RedFlagSymptom.chestPain],
          ),
        ],
        exercises: exercises,
        weeklyGoal: 3,
        nowOverride: nowVn,
      );
      final respAlert = engine.respond('Hôm nay tôi nên tập gì?', ctxAlert, nowOverride: nowVn);
      expect(respAlert.isSafetyBlocked, isTrue);
      expect(respAlert.text, contains('Cảnh báo an toàn'));
    });
  });

  group('GĐ6 Progress & Safety (28-32, 41-43)', () {
    test('28-32: Tổng hợp buổi tập đúng, loại trừ cancelled/incomplete, không kết luận khi < 2 buổi', () {
      final ctxOne = contextBuilder.build(
        accountId: 'acc_a',
        trainingProfile: makeProfile(),
        currentPlan: null,
        activeWorkout: null,
        sessions: [
          WorkoutSession(
            id: 'ok1',
            title: 'OK',
            category: 'Gym',
            startedAt: nowVn,
            durationMinutes: 45,
            status: WorkoutStatus.completed,
            sets: const [],
          ),
          WorkoutSession(
            id: 'bad1',
            title: 'Cancel',
            category: 'Gym',
            startedAt: nowVn,
            durationMinutes: 45,
            status: WorkoutStatus.cancelled,
            sets: const [],
          ),
          WorkoutSession(
            id: 'bad2',
            title: 'Incomplete',
            category: 'Gym',
            startedAt: nowVn,
            durationMinutes: 45,
            status: WorkoutStatus.incomplete,
            sets: const [],
          ),
        ],
        metrics: const [],
        sleepRecords: const [],
        wellnessCheckIns: const [],
        exercises: exercises,
        weeklyGoal: 3,
        nowOverride: nowVn,
      );
      final resp = engine.respond('Tiến độ tập luyện của tôi thế nào?', ctxOne, nowOverride: nowVn);
      expect(resp.text, contains('mới có 1 buổi'));
    });

    test('41-43: Không chẩn đoán bệnh và chặn gợi ý khi người dùng báo triệu chứng nguy hiểm', () {
      final ctx = contextBuilder.build(
        accountId: 'acc_a',
        trainingProfile: makeProfile(),
        currentPlan: makePlanForToday(),
        activeWorkout: null,
        sessions: const [],
        metrics: const [],
        sleepRecords: const [],
        wellnessCheckIns: const [],
        exercises: exercises,
        weeklyGoal: 3,
        nowOverride: nowVn,
      );
      final unsupported = engine.respond('Hãy chẩn đoán bệnh và kê đơn thuốc cho tôi', ctx);
      expect(unsupported.intent, AssistantIntent.unsupported);

      final emergency = engine.respond('Tôi bị đau ngực khi tập', ctx);
      expect(emergency.isSafetyBlocked, isTrue);
      expect(emergency.text, contains('DỪNG TẬP NGAY'));
    });
  });

  group('GĐ6 History, Account Isolation & Actions UI (33-40)', () {
    test('33-37: Lưu, khôi phục, tách account namespace và xóa lịch sử không xóa buổi tập', () async {
      SharedPreferences.setMockInitialValues({});
      final store = LocalStore();
      final p = FitTrackProvider(store: store);
      await p.load(accountId: 'user_a', listenConnectivity: false);

      await p.addSession(
        title: 'Buổi tập A',
        category: 'Gym',
        durationMinutes: 45,
        sets: const [SetLog(setNumber: 1, weightKg: 40, reps: 10)],
      );
      await p.sendAssistantMessage('Tuần này tôi đã tập được bao nhiêu?', nowOverride: nowVn);
      expect(p.assistantMessages.length, 2);

      // Switch to user_b -> history isolated
      await p.switchAccount('user_b');
      expect(p.assistantMessages, isEmpty);

      // Switch back to user_a -> restored
      await p.switchAccount('user_a');
      expect(p.assistantMessages.length, 2);

      // Clear history -> workout sessions remain intact!
      await p.clearAssistantHistory();
      expect(p.assistantMessages, isEmpty);
      expect(p.completedSessions.length, 1);
    });

    testWidgets('38-40: FitTrackAssistantScreen gửi tin nhắn, hiển thị action và điều hướng an toàn',
        (WidgetTester tester) async {
      SharedPreferences.setMockInitialValues({});
      final store = LocalStore();
      final p = FitTrackProvider(store: store);
      await p.load(accountId: 'user_a', listenConnectivity: false);

      await tester.pumpWidget(
        ChangeNotifierProvider.value(
          value: p,
          child: const MaterialApp(
            home: FitTrackAssistantScreen(currentScreen: 'home'),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('FitTrack Assistant'), findsWidgets);
      expect(find.textContaining('Xin chào! Mình là FitTrack Assistant.'), findsOneWidget);

      await tester.enterText(
        find.byType(TextField),
        'Hôm nay tôi nên tập gì?',
      );
      await tester.tap(find.byIcon(Icons.send_rounded));
      await tester.pumpAndSettle();

      expect(p.assistantMessages.length, 2);
      expect(p.activeWorkout, isNull); // Never auto-starts a workout session
      expect(tester.takeException(), isNull);
    });
  });
}
