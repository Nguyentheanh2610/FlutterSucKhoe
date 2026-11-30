import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:fittrack_vn/data/exercise_seed.dart';
import 'package:fittrack_vn/data/local_store.dart';
import 'package:fittrack_vn/models/fitness_models.dart';
import 'package:fittrack_vn/providers/fittrack_provider.dart';
import 'package:fittrack_vn/repositories/exercise_repository.dart';
import 'package:fittrack_vn/repositories/sync_repository.dart';
import 'package:fittrack_vn/services/api_service.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('GĐ2 Exercise Library', () {
    const repo = ExerciseRepository();

    test('Thư viện có >= 40 bài tập chất lượng và tìm kiếm/lọc hoạt động', () {
      final all = repo.getAll();
      expect(all.length, greaterThanOrEqualTo(40));

      final bench = repo.searchAndFilter(query: 'Bench Press');
      expect(bench.any((e) => e.id == 'ex_chest_1'), isTrue);

      final chestBodyweight = repo.searchAndFilter(
        muscleGroup: 'Ngực',
        equipment: 'Không cần dụng cụ',
        level: 'Beginner',
        exerciseType: 'Bodyweight',
      );
      expect(chestBodyweight.any((e) => e.id == 'ex_chest_3'), isTrue);

      final empty = repo.searchAndFilter(query: 'Không Tồn Tại XYZ');
      expect(empty, isEmpty);
    });
  });

  group('GĐ2 Workout Builder, Templates & Active Workout', () {
    test('Lưu template cá nhân theo tài khoản và khôi phục ActiveWorkout khi mở lại app', () async {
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

      expect(provider.templates.length, greaterThanOrEqualTo(5));

      final customTpl = await provider.saveTemplate(
        name: 'Lịch tự tạo',
        category: 'Gym',
        exercises: const [
          WorkoutExerciseLog(
            id: 'item_1',
            exerciseId: 'ex_chest_1',
            exerciseName: 'Đẩy ngực ngang với tạ đòn',
            exerciseType: 'Strength',
            muscleGroup: 'Ngực',
            equipment: 'Tạ đòn',
            targetSets: 2,
            targetReps: 8,
            targetWeightKg: 40,
            restSeconds: 90,
          ),
        ],
      );
      expect(provider.templates.first.id, customTpl.id);

      // Bắt đầu buổi tập từ template
      final active = await provider.startWorkoutFromTemplate(customTpl);
      expect(active.exercises.length, 1);
      expect(active.exercises.first.sets.length, 2);

      // Hoàn thành hiệp 1 + bật rest timer
      final ex0 = active.exercises.first;
      final sets0 = [...ex0.sets];
      sets0[0] = sets0[0].copyWith(weightKg: 45, reps: 10, completed: true);
      await provider.updateActiveWorkout(
        active.copyWith(
          exercises: [ex0.copyWith(sets: sets0)],
          restEndAt: DateTime.now().toUtc().add(const Duration(seconds: 90)),
        ),
      );

      // Giả lập đóng và mở lại app với một FitTrackProvider mới
      final reloaded = FitTrackProvider(
        store: store,
        apiService: api,
        syncRepository: syncRepo,
      );
      await reloaded.load(accountId: 'user_1', listenConnectivity: false);
      expect(reloaded.activeWorkout, isNotNull);
      expect(reloaded.activeWorkout!.title, 'Lịch tự tạo');
      expect(reloaded.activeWorkout!.totalCompletedSets, 1);
      expect(reloaded.activeWorkout!.totalVolume, 450.0);

      // Kết thúc buổi tập (offline)
      final saved = await reloaded.finishActiveWorkout(
        status: WorkoutStatus.completed,
        notesOverride: 'Tập tốt',
      );
      expect(saved, isNotNull);
      expect(saved!.status, WorkoutStatus.completed);
      expect(saved.notes, 'Tập tốt');
      expect(saved.totalVolume, 450.0);
      expect(reloaded.activeWorkout, isNull);
      expect(reloaded.sessions.length, 1);

      // Hàng đợi sync offline phải có buổi tập vừa lưu
      final queue = await store.getSyncQueue(accountId: 'user_1');
      expect(queue.length, 1);
      expect(queue.first.entityId, saved.id);
    });
  });

  group('GĐ2 Workout Analytics & Volume Rules', () {
    test('Không tính cardio hoặc bodyweight không tạ vào volume tạ', () {
      final session = WorkoutSession(
        id: 'w-vol-1',
        title: 'Mixed Workout',
        category: 'Gym',
        startedAt: DateTime.utc(2026, 11, 20, 7),
        durationMinutes: 45,
        exercises: const [
          WorkoutExerciseLog(
            id: 'e1',
            exerciseId: 'ex_chest_1',
            exerciseName: 'Bench Press',
            exerciseType: 'Strength',
            muscleGroup: 'Ngực',
            sets: [
              SetLog(setNumber: 1, weightKg: 50, reps: 10, completed: true),
              SetLog(setNumber: 2, weightKg: 50, reps: 10, completed: false), // chưa xong
            ],
          ),
          WorkoutExerciseLog(
            id: 'e2',
            exerciseId: 'ex_chest_3',
            exerciseName: 'Push Up',
            exerciseType: 'Bodyweight',
            muscleGroup: 'Ngực',
            sets: [
              SetLog(setNumber: 1, weightKg: 0, reps: 15, completed: true),
            ],
          ),
          WorkoutExerciseLog(
            id: 'e3',
            exerciseId: 'ex_cardio_1',
            exerciseName: 'Running',
            exerciseType: 'Cardio',
            muscleGroup: 'Cardio',
            sets: [
              SetLog(setNumber: 1, weightKg: 0, reps: 1, durationSeconds: 1200, completed: true),
            ],
          ),
        ],
        sets: const [],
      );

      expect(session.totalVolume, 500.0);
      expect(session.totalCompletedSets, 3);
      expect(session.totalReps, 26);
      expect(ExerciseSeedData.exercises.length, greaterThanOrEqualTo(40));
    });
  });
}
