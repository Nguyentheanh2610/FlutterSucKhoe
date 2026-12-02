import 'package:fittrack_vn/data/local_store.dart';
import 'package:fittrack_vn/models/fitness_models.dart';
import 'package:fittrack_vn/models/recovery_models.dart';
import 'package:fittrack_vn/providers/fittrack_provider.dart';
import 'package:fittrack_vn/screens/calendar_screen.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  group('GĐ8 Integration & Regression QA', () {
    test('Đăng xuất / đổi tài khoản giữ nguyên pending queue và cô lập dữ liệu hoàn toàn', () async {
      SharedPreferences.setMockInitialValues({});
      final store = LocalStore();
      final p = FitTrackProvider(store: store);
      await p.load(accountId: 'acc_1', listenConnectivity: false);

      await p.addSession(
        title: 'Offline Session 1',
        category: 'Gym',
        durationMinutes: 40,
        sets: const [SetLog(setNumber: 1, weightKg: 50, reps: 10)],
      );
      expect((await store.getSyncQueue(accountId: 'acc_1')).length, 1);

      await p.switchAccount('acc_2');
      expect(p.sessions, isEmpty);
      expect(p.gamificationState.profile.totalXp, 0);
      expect(await store.getSyncQueue(accountId: 'acc_2'), isEmpty);

      await p.switchAccount('acc_1');
      expect(p.sessions.length, 1);
      expect((await store.getSyncQueue(accountId: 'acc_1')).length, 1);
    });

    test('Hoàn thành active workout, hủy hoặc xóa buổi tập cập nhật nhất quán Analytics & Gamification', () async {
      SharedPreferences.setMockInitialValues({});
      final store = LocalStore();
      final p = FitTrackProvider(store: store);
      await p.load(accountId: 'acc_1', listenConnectivity: false);

      // Start & complete active workout
      await p.startWorkout(
        title: 'Active Test',
        category: 'Gym',
        exercises: const [],
      );
      expect(p.activeWorkout, isNotNull);
      final saved = await p.finishActiveWorkout(
        status: WorkoutStatus.completed,
      );
      expect(saved, isNotNull);
      expect(p.activeWorkout, isNull);
      expect(p.completedSessionsCount, 1);
      expect(p.gamificationState.profile.totalCompletedWorkouts, 1);

      // Cancelled workout must NOT count in Analytics or Gamification
      await p.startWorkout(
        title: 'Cancelled Test',
        category: 'Gym',
        exercises: const [],
      );
      await p.finishActiveWorkout(
        status: WorkoutStatus.cancelled,
      );
      expect(p.completedSessionsCount, 1);
      expect(p.gamificationState.profile.totalCompletedWorkouts, 1);

      // Delete completed session -> Gamification reconciles totalCompletedWorkouts back to 0
      await p.deleteSession(saved!.id);
      expect(p.completedSessionsCount, 0);
      expect(p.gamificationState.profile.totalCompletedWorkouts, 0);
    });

    test('Safety Alert ưu tiên chặn đề xuất tập luyện từ Assistant', () async {
      SharedPreferences.setMockInitialValues({});
      final store = LocalStore();
      final p = FitTrackProvider(store: store);
      await p.load(accountId: 'acc_1', listenConnectivity: false);

      await p.saveDailyCheckIn(
        WellnessCheckIn(
          id: 'chk_1',
          date: '2026-12-01',
          redFlags: const [RedFlagSymptom.chestPain],
        ),
      );
      final msg = await p.sendAssistantMessage(
        'Hôm nay tôi nên tập gì?',
        nowOverride: DateTime.utc(2026, 12, 1, 3, 0),
      );
      expect(msg.isSafetyBlocked, isTrue);
      expect(msg.content, contains('Cảnh báo an toàn'));
    });

    testWidgets('CalendarScreen mở và lưu dialog sửa buổi tập không gây lỗi _dependents.isEmpty',
        (WidgetTester tester) async {
      SharedPreferences.setMockInitialValues({});
      final store = LocalStore();
      final p = FitTrackProvider(store: store);
      await p.load(accountId: 'acc_1', listenConnectivity: false);
      await p.addSession(
        title: 'Buổi sáng',
        category: 'Gym',
        durationMinutes: 45,
        sets: const [SetLog(setNumber: 1, weightKg: 40, reps: 10)],
      );

      await tester.pumpWidget(
        ChangeNotifierProvider.value(
          value: p,
          child: const MaterialApp(home: Scaffold(body: CalendarScreen())),
        ),
      );
      await tester.pumpAndSettle();

      await tester.scrollUntilVisible(find.byIcon(Icons.edit_outlined), 200);
      await tester.tap(find.byIcon(Icons.edit_outlined).first);
      await tester.pumpAndSettle();

      expect(find.text('Sửa buổi tập'), findsOneWidget);
      await tester.enterText(find.byType(TextFormField).first, 'Buổi sáng (Đã sửa)');
      await tester.tap(find.text('Lưu'));
      await tester.pumpAndSettle();

      expect(find.text('Buổi sáng (Đã sửa)'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });
  });
}
