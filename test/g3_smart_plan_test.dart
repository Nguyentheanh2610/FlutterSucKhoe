import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:fittrack_vn/core/date_time_utils.dart';
import 'package:fittrack_vn/data/local_store.dart';
import 'package:fittrack_vn/models/fitness_models.dart';
import 'package:fittrack_vn/models/training_plan_models.dart';
import 'package:fittrack_vn/providers/fittrack_provider.dart';
import 'package:fittrack_vn/repositories/sync_repository.dart';
import 'package:fittrack_vn/services/adaptive_plan_engine.dart';
import 'package:fittrack_vn/services/api_service.dart';
import 'package:fittrack_vn/services/smart_plan_generator.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('GĐ3 Models & Account Isolation', () {
    test('TrainingProfile & TrainingPlan serialize/deserialize đầy đủ và phân tách theo tài khoản', () async {
      SharedPreferences.setMockInitialValues({});
      final store = LocalStore();
      await store.ensureInitialized();

      final profileA = TrainingProfile(
        id: 'prof-a',
        accountId: 'user_a',
        goal: TrainingGoal.muscleGain,
        level: TrainingLevel.beginner,
        daysPerWeek: 3,
        sessionDurationMinutes: 45,
        availableEquipment: const ['Tạ đơn'],
        availableWeekdays: const [1, 3, 5],
        age: 24,
        heightCm: 170,
        weightKg: 65,
      );

      final roundTrip = TrainingProfile.fromJson(profileA.toJson());
      expect(roundTrip.goal, TrainingGoal.muscleGain);
      expect(roundTrip.level, TrainingLevel.beginner);
      expect(roundTrip.daysPerWeek, 3);
      expect(roundTrip.availableEquipment, ['Tạ đơn']);
      expect(roundTrip.age, 24);

      await store.saveTrainingProfile(profileA, accountId: 'user_a');
      expect(await store.getTrainingProfile(accountId: 'user_a'), isNotNull);
      expect(await store.getTrainingProfile(accountId: 'user_b'), isNull);
    });
  });

  group('GĐ3 SmartPlanGenerator', () {
    const generator = SmartPlanGenerator();

    test('Lọc đúng thiết bị, phân bổ nhóm cơ và giới hạn thời lượng hợp lý', () {
      final homeProfile = TrainingProfile(
        id: 'p-home',
        accountId: 'u1',
        goal: TrainingGoal.fatLoss,
        level: TrainingLevel.beginner,
        daysPerWeek: 3,
        sessionDurationMinutes: 30,
        availableEquipment: const ['Không cần dụng cụ'],
        availableWeekdays: const [1, 3, 5],
      );

      final plan = generator.generatePlan(profile: homeProfile);
      expect(plan.workouts.length, 3);
      expect(plan.workouts.map((w) => w.weekday).toList(), [1, 3, 5]);

      for (final w in plan.workouts) {
        expect(w.exercises, isNotEmpty);
        expect(w.estimatedMinutes, lessThanOrEqualTo(40));
        for (final ex in w.exercises) {
          expect(ex.equipment, 'Không cần dụng cụ');
        }
      }

      // FatLoss phải có cả bài Strength/Bodyweight lẫn Cardio, không chỉ toàn Cardio
      final hasCardio = plan.workouts.any((w) => w.category == 'HIIT' || w.category == 'Chạy bộ');
      final hasStrength = plan.workouts.any((w) => w.category == 'Gym' || w.category == 'Tập tại nhà');
      expect(hasCardio, isTrue);
      expect(hasStrength, isTrue);
    });

    test('Lịch 4 ngày MuscleGain chia Thân trên / Thân dưới xen kẽ không trùng nhóm cơ nặng sát nhau', () {
      final gymProfile = TrainingProfile(
        id: 'p-gym',
        accountId: 'u1',
        goal: TrainingGoal.muscleGain,
        level: TrainingLevel.intermediate,
        daysPerWeek: 4,
        sessionDurationMinutes: 60,
        availableEquipment: const ['Thiết bị tại phòng gym'],
        availableWeekdays: const [1, 2, 4, 5],
      );

      final plan = generator.generatePlan(profile: gymProfile);
      expect(plan.workouts.length, 4);
      expect(plan.workouts[0].primaryMuscleGroup, 'Ngực');
      expect(plan.workouts[1].primaryMuscleGroup, 'Đùi trước');
      expect(plan.workouts[2].primaryMuscleGroup, 'Lưng');
      expect(plan.workouts[3].primaryMuscleGroup, 'Mông');
    });
  });

  group('GĐ3 Plan Management, Weekly Schedule, Adaptive Engine & Offline Flow', () {
    test('Tạo kế hoạch mới lưu trữ kế hoạch cũ; bắt đầu & hoàn thành buổi tập từ kế hoạch khi offline', () async {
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

      final p1 = TrainingProfile(
        id: '',
        goal: TrainingGoal.generalFitness,
        level: TrainingLevel.beginner,
        daysPerWeek: 3,
        sessionDurationMinutes: 30,
        availableEquipment: const ['Không cần dụng cụ'],
        availableWeekdays: const [1, 3, 5],
      );
      final plan1 = await provider.generateAndActivatePlan(profile: p1);
      expect(provider.currentPlan?.id, plan1.id);

      // Tạo kế hoạch mới -> plan1 chuyển sang archived, không bị mất
      final plan2 = await provider.generateAndActivatePlan(
        profile: p1.copyWith(goal: TrainingGoal.strength, daysPerWeek: 4),
      );
      expect(provider.currentPlan?.id, plan2.id);
      expect(provider.trainingPlans.length, 2);
      expect(
        provider.trainingPlans.firstWhere((p) => p.id == plan1.id).status,
        TrainingPlanStatus.archived,
      );

      // Chuyển ngày tập và bắt đầu tập bằng Workout Engine GĐ2
      final firstWorkout = plan2.workouts.first;
      await provider.reschedulePlannedWorkout(firstWorkout.id, 6);
      final rescheduled = provider.currentPlan!.workouts
          .firstWhere((w) => w.id == firstWorkout.id);
      expect(rescheduled.weekday, 6);

      await provider.startPlannedWorkout(rescheduled);
      expect(provider.activeWorkout, isNotNull);

      final savedSession = await provider.finishActiveWorkout(
        status: WorkoutStatus.completed,
      );
      expect(savedSession, isNotNull);
      final linked = provider.currentPlan!.workouts
          .firstWhere((w) => w.id == firstWorkout.id);
      expect(linked.completedSessionId, savedSession!.id);

      final progress = provider.getPlanProgress();
      expect(progress, isNotNull);
      expect(progress!.totalCompletedInPlan, 1);
    });

    test('AdaptivePlanEngine phát hiện bỏ lỡ buổi, đề xuất giảm ngày và áp dụng khi người dùng đồng ý', () async {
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

      final profile = TrainingProfile(
        id: 'p-1',
        accountId: 'user_1',
        goal: TrainingGoal.generalFitness,
        level: TrainingLevel.beginner,
        daysPerWeek: 4,
        sessionDurationMinutes: 45,
        availableEquipment: const ['Không cần dụng cụ'],
        availableWeekdays: const [1, 2, 3, 4],
      );
      final plan = await provider.generateAndActivatePlan(profile: profile);

      // Giả lập hôm nay là Chủ Nhật (weekday 7) và chưa tập buổi nào -> bỏ lỡ 4 buổi
      final sundayVn = DateTimeUtils.startOfVietnamWeek(DateTime.now())
          .add(const Duration(days: 6, hours: 12));
      const engine = AdaptivePlanEngine();
      final progress = engine.calculateProgress(
        plan: plan,
        sessions: const [],
        nowOverride: sundayVn,
      );
      expect(progress.missedThisWeek, 4);

      final recs = engine.evaluateRecommendations(
        plan: plan,
        profile: profile,
        sessions: const [],
        existing: const [],
        nowOverride: sundayVn,
      );
      expect(
        recs.any((r) => r.actionType == RecommendationActionType.reduceDays),
        isTrue,
      );

      final reduceRec = recs.firstWhere(
        (r) => r.actionType == RecommendationActionType.reduceDays,
      );
      await provider.applyRecommendation(reduceRec);
      expect(provider.currentPlan!.daysPerWeek, 3);
      expect(provider.currentPlan!.workouts.length, 3);
    });
  });
}
