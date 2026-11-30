import 'dart:convert';
import 'package:fittrack_vn/data/local_store.dart';
import 'package:fittrack_vn/models/fitness_models.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('LocalStore migration & account isolation', () {
    test('Migration v1 -> v2 bảo toàn dữ liệu cũ và không làm mất dữ liệu', () async {
      SharedPreferences.setMockInitialValues({
        'fittrack_sessions_v1': jsonEncode([
          {
            'id': 'old-w-1',
            'title': 'Buổi tập cũ',
            'category': 'Gym',
            'startedAt': '2026-11-01T08:00:00.000Z',
            'durationMinutes': 40,
            'sets': [],
          }
        ]),
        'fittrack_metrics_v1': jsonEncode([
          {
            'id': 'old-m-1',
            'type': 'Cân nặng',
            'value': 64.5,
            'unit': 'kg',
            'recordedAt': '2026-11-01T08:30:00.000Z',
          }
        ]),
        'fittrack_weekly_goal_v1': 5,
        'fittrack_user_name_v1': 'Minh',
      });

      final store = LocalStore();
      await store.ensureInitialized();

      final prefs = await SharedPreferences.getInstance();
      expect(prefs.getInt(LocalStore.storageVersionKey), LocalStore.currentStorageVersion);
      // Original v1 keys are preserved as backup.
      expect(prefs.containsKey('fittrack_sessions_v1'), isTrue);

      final legacySessions = await store.getSessions(accountId: LocalStore.legacyNamespace);
      expect(legacySessions.length, 1);
      expect(legacySessions.first.title, 'Buổi tập cũ');

      final legacyMetrics = await store.getMetrics(accountId: LocalStore.legacyNamespace);
      expect(legacyMetrics.length, 1);
      expect(legacyMetrics.first.value, 64.5);

      expect(await store.getWeeklyGoal(accountId: LocalStore.legacyNamespace), 5);
      expect(await store.getUserName(accountId: LocalStore.legacyNamespace), 'Minh');
    });

    test('Phân tách dữ liệu hoàn toàn giữa tài khoản A, B và guest', () async {
      SharedPreferences.setMockInitialValues({});
      final store = LocalStore();
      await store.ensureInitialized();

      final sessionA = WorkoutSession(
        id: 'w-a',
        accountId: 'user_a',
        title: 'Tập của A',
        category: 'Gym',
        startedAt: DateTime.utc(2026, 11, 10, 7),
        durationMinutes: 45,
        sets: const [],
      );
      final sessionB = WorkoutSession(
        id: 'w-b',
        accountId: 'user_b',
        title: 'Tập của B',
        category: 'HIIT',
        startedAt: DateTime.utc(2026, 11, 10, 8),
        durationMinutes: 20,
        sets: const [],
      );

      await store.saveSessions([sessionA], accountId: 'user_a');
      await store.saveSessions([sessionB], accountId: 'user_b');

      final listA = await store.getSessions(accountId: 'user_a');
      final listB = await store.getSessions(accountId: 'user_b');
      final listGuest = await store.getSessions(accountId: 'guest');

      expect(listA.map((e) => e.id).toList(), ['w-a']);
      expect(listB.map((e) => e.id).toList(), ['w-b']);
      expect(listGuest, isEmpty);
    });

    test('Xử lý JSON hỏng an toàn không làm crash ứng dụng', () async {
      SharedPreferences.setMockInitialValues({
        LocalStore.storageVersionKey: LocalStore.currentStorageVersion,
        'fittrack_u_user_1_sessions': '{broken-json',
        'fittrack_u_user_1_metrics': 'not-a-list',
      });

      final store = LocalStore();
      await store.ensureInitialized();

      expect(await store.getSessions(accountId: 'user_1'), isEmpty);
      expect(await store.getMetrics(accountId: 'user_1'), isEmpty);
    });
  });
}
