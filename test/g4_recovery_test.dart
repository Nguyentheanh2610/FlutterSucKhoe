import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:fittrack_vn/core/app_exceptions.dart';
import 'package:fittrack_vn/data/local_store.dart';
import 'package:fittrack_vn/models/recovery_models.dart';
import 'package:fittrack_vn/models/training_plan_models.dart';
import 'package:fittrack_vn/providers/fittrack_provider.dart';
import 'package:fittrack_vn/repositories/sleep_repository.dart';
import 'package:fittrack_vn/repositories/sync_repository.dart';
import 'package:fittrack_vn/repositories/wellness_repository.dart';
import 'package:fittrack_vn/services/api_service.dart';
import 'package:fittrack_vn/services/recovery_engine.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('GĐ4 SleepRecord & SleepRepository', () {
    test('Tính thời lượng qua đêm chính xác và từ chối dữ liệu không hợp lệ', () async {
      SharedPreferences.setMockInitialValues({});
      final store = LocalStore();
      await store.ensureInitialized();
      final repo = SleepRepository(store: store);

      final bed = DateTime.utc(2026, 11, 29, 16, 0); // 23:00 VN
      final wake = DateTime.utc(2026, 11, 29, 23, 30); // 06:30 VN hôm sau
      final record = await repo.createRecord(
        accountId: 'user_a',
        bedTime: bed,
        wakeTime: wake,
        quality: 4,
      );
      expect(record.durationMinutes, 450);

      expect(
        () => repo.createRecord(
          accountId: 'user_a',
          bedTime: bed,
          wakeTime: wake,
          quality: 6, // invalid
        ),
        throwsA(isA<ValidationException>()),
      );

      // Xóa tombstone và phân tách tài khoản
      expect(await repo.getActiveRecords(accountId: 'user_b'), isEmpty);
      await repo.softDeleteRecord(accountId: 'user_a', recordId: record.id);
      expect(await repo.getActiveRecords(accountId: 'user_a'), isEmpty);
    });
  });

  group('GĐ4 WellnessRepository', () {
    test('Mỗi tài khoản chỉ có 1 check-in/ngày và phân tách giữa A, B, guest', () async {
      SharedPreferences.setMockInitialValues({});
      final store = LocalStore();
      await store.ensureInitialized();
      final repo = WellnessRepository(store: store);

      final first = await repo.upsertDailyCheckIn(
        accountId: 'user_a',
        input: WellnessCheckIn(
          id: '',
          date: '2026-11-30',
          fatigue: 2,
          muscleSoreness: const {'Ngực': 3},
        ),
      );
      final updated = await repo.upsertDailyCheckIn(
        accountId: 'user_a',
        input: WellnessCheckIn(
          id: '',
          date: '2026-11-30',
          fatigue: 4,
          muscleSoreness: const {'Ngực': 7},
        ),
      );

      final listA = await repo.getActiveCheckIns(accountId: 'user_a');
      expect(listA.length, 1);
      expect(updated.id, first.id);
      expect(listA.first.fatigue, 4);
      expect(await repo.getActiveCheckIns(accountId: 'user_b'), isEmpty);
      expect(await repo.getActiveCheckIns(accountId: 'guest'), isEmpty);

      expect(
        () => repo.upsertDailyCheckIn(
          accountId: 'user_a',
          input: WellnessCheckIn(
            id: '',
            date: '2026-11-30',
            muscleSoreness: const {'Chân': 12},
          ),
        ),
        throwsA(isA<ValidationException>()),
      );
    });
  });

  group('GĐ4 RecoveryEngine', () {
    const engine = RecoveryEngine();

    test('Red flag override luôn trả safetyAlert bất kể điểm số khác', () {
      final res = engine.assess(
        date: '2026-11-30',
        checkIn: WellnessCheckIn(
          id: 'c1',
          date: '2026-11-30',
          fatigue: 1,
          sleepDurationMinutes: 480,
          sleepQuality: 5,
          redFlags: const [RedFlagSymptom.chestPain],
        ),
      );
      expect(res.status, RecoveryStatus.safetyAlert);
      expect(res.score, isNull);
      expect(res.recommendation.actionType, RecoveryActionType.stopAndSeekCare);
    });

    test('Thiếu dữ liệu (<2 yếu tố) trả insufficientData và không tự điền giá trị tốt', () {
      final res = engine.assess(
        date: '2026-11-30',
        checkIn: WellnessCheckIn(
          id: 'c2',
          date: '2026-11-30',
          fatigue: 1,
        ),
      );
      expect(res.status, RecoveryStatus.insufficientData);
      expect(res.score, isNull);
      expect(res.reasons.first, 'Chưa đủ dữ liệu để đánh giá khả năng phục hồi.');
    });

    test('Phân loại Ready, Moderate, RecoveryNeeded minh bạch & deterministic', () {
      final ready = engine.assess(
        date: '2026-11-30',
        checkIn: WellnessCheckIn(
          id: 'c3',
          date: '2026-11-30',
          fatigue: 1,
          sleepDurationMinutes: 450,
          sleepQuality: 5,
          stress: 1,
        ),
      );
      expect(ready.status, RecoveryStatus.ready);
      expect(ready.score, greaterThanOrEqualTo(72));

      final needed = engine.assess(
        date: '2026-11-30',
        checkIn: WellnessCheckIn(
          id: 'c4',
          date: '2026-11-30',
          fatigue: 5,
          sleepDurationMinutes: 240,
          sleepQuality: 1,
          muscleSoreness: const {'Đùi trước': 9},
        ),
      );
      expect(needed.status, RecoveryStatus.recoveryNeeded);
      expect(needed.score, lessThan(45));
      expect(needed.reasons, isNotEmpty);
    });
  });

  group('GĐ4 FitTrackProvider & Training Plan Integration', () {
    test('Sleep liên kết vào Recovery, giảm cường độ có xác nhận không sửa TrainingPlan gốc', () async {
      SharedPreferences.setMockInitialValues({});
      final store = LocalStore();
      final api = ApiService();
      final syncRepo = SyncRepository(
        store: store,
        api: api,
        checkConnectivity: () async => [ConnectivityResult.none],
      );
      final provider = FitTrackProvider(
        store: store,
        apiService: api,
        syncRepository: syncRepo,
      );
      await provider.load(accountId: 'user_1', listenConnectivity: false);

      final plan = await provider.generateAndActivatePlan(
        profile: TrainingProfile(
          id: '',
          goal: TrainingGoal.muscleGain,
          level: TrainingLevel.intermediate,
          daysPerWeek: 3,
          sessionDurationMinutes: 45,
          availableEquipment: const ['Tạ đơn'],
          availableWeekdays: const [1, 3, 5],
        ),
      );
      final originalSets = plan.workouts.first.exercises.first.targetSets;

      final nowUtc = DateTime.now().toUtc();
      await provider.addSleepRecord(
        bedTime: nowUtc.subtract(const Duration(hours: 5)),
        wakeTime: nowUtc,
        quality: 2,
      );
      await provider.saveDailyCheckIn(
        WellnessCheckIn(
          id: '',
          date: provider.todayVietnamDate,
          fatigue: 4,
        ),
      );

      // SleepRecord tự động kết hợp với Check-in để đánh giá
      expect(
        provider.todaysRecoveryAssessment.status,
        anyOf(RecoveryStatus.moderate, RecoveryStatus.recoveryNeeded),
      );

      // Khi người dùng xác nhận giảm hiệp -> chỉ giảm buổi đang tập, TrainingPlan gốc giữ nguyên!
      final active = await provider.startPlannedWorkoutWithRecoveryAdjustment(
        plan.workouts.first,
        reduceSets: true,
      );
      expect(active.exercises.first.sets.length, (originalSets - 1).clamp(1, 5));
      expect(
        provider.currentPlan!.workouts.first.exercises.first.targetSets,
        originalSets,
      );

      // Kiểm tra hàng đợi offline có cả sleep_record và wellness_checkin
      final queue = await store.getSyncQueue(accountId: 'user_1');
      expect(queue.any((q) => q.entityType == 'sleep_record'), isTrue);
      expect(queue.any((q) => q.entityType == 'wellness_checkin'), isTrue);
    });
  });
}
