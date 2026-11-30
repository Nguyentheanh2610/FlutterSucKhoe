import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:dio/dio.dart';
import 'package:fittrack_vn/data/local_store.dart';
import 'package:fittrack_vn/models/fitness_models.dart';
import 'package:fittrack_vn/models/sync_models.dart';
import 'package:fittrack_vn/providers/fittrack_provider.dart';
import 'package:fittrack_vn/repositories/health_metric_repository.dart';
import 'package:fittrack_vn/repositories/sync_repository.dart';
import 'package:fittrack_vn/repositories/workout_repository.dart';
import 'package:fittrack_vn/services/api_service.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

class FakeApiService extends ApiService {
  List<Map<String, dynamic>> sentPayloads = [];
  List<Map<String, dynamic>> remoteWorkoutsPage1 = [];
  List<Map<String, dynamic>> remoteWorkoutsPage2 = [];
  List<Map<String, dynamic>> remoteMetrics = [];
  DioException? syncError;
  bool usePartialAccepted = false;
  Future<void> Function()? onSyncCalled;

  FakeApiService() : super() {
    setToken('test-token');
  }

  @override
  Future<Map<String, dynamic>> sync(Map<String, dynamic> payload) async {
    sentPayloads.add(payload);
    if (onSyncCalled != null) {
      await onSyncCalled!();
    }
    if (syncError != null) throw syncError!;

    final items = (payload['items'] as List).cast<Map<String, dynamic>>();
    if (usePartialAccepted && items.isNotEmpty) {
      return {
        'accepted': 1,
        'acceptedIds': [items.first['queueId']],
        'rejected': items
            .skip(1)
            .map((e) => {'queueId': e['queueId'], 'error': 'Lỗi dữ liệu'})
            .toList(),
        'conflicts': [],
      };
    }

    return {
      'accepted': items.length,
      'acceptedIds': items.map((e) => e['queueId']).toList(),
      'rejected': [],
      'conflicts': [],
    };
  }

  @override
  Future<List<Map<String, dynamic>>> fetchWorkouts({
    bool includeDeleted = true,
  }) async {
    return [...remoteWorkoutsPage1, ...remoteWorkoutsPage2];
  }

  @override
  Future<List<Map<String, dynamic>>> fetchMetrics({
    bool includeDeleted = true,
  }) async {
    return remoteMetrics;
  }

  @override
  Future<Map<String, dynamic>?> fetchTrainingProfile() async {
    return null;
  }

  @override
  Future<List<Map<String, dynamic>>> fetchTrainingPlans({
    bool includeDeleted = true,
  }) async {
    return [];
  }

  @override
  Future<List<Map<String, dynamic>>> fetchSleepRecords({
    bool includeDeleted = true,
  }) async {
    return [];
  }

  @override
  Future<List<Map<String, dynamic>>> fetchWellnessCheckIns({
    bool includeDeleted = true,
  }) async {
    return [];
  }
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('Repository, Sync Engine & Provider', () {
    test('Local-first: tạo buổi tập offline vẫn lưu local và xếp vào hàng đợi', () async {
      SharedPreferences.setMockInitialValues({});
      final store = LocalStore();
      final api = FakeApiService();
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
      await provider.addSession(
        title: 'Tập tay',
        category: 'Gym',
        durationMinutes: 35,
        sets: const [SetLog(setNumber: 1, weightKg: 15, reps: 12)],
      );

      expect(provider.sessions.length, 1);
      expect(provider.sessions.first.title, 'Tập tay');
      expect(provider.sessions.first.syncStatus, SyncStatus.pending);

      final queue = await store.getSyncQueue(accountId: 'user_1');
      expect(queue.length, 1);
      expect(queue.first.operation, SyncOperation.create);
      expect(queue.first.accountId, 'user_1');
    });

    test('Chuyển tài khoản không làm lộ dữ liệu và không mất pending queue cũ', () async {
      SharedPreferences.setMockInitialValues({});
      final store = LocalStore();
      final api = FakeApiService();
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

      await provider.load(accountId: 'user_a', listenConnectivity: false);
      await provider.addSession(
        title: 'Buổi của A',
        category: 'Gym',
        durationMinutes: 30,
        sets: const [],
      );
      expect(provider.sessions.length, 1);

      // Đăng xuất -> chuyển sang tài khoản B
      await provider.switchAccount('user_b');
      expect(provider.sessions, isEmpty);
      expect(await store.getSyncQueue(accountId: 'user_b'), isEmpty);

      // Pending queue của A vẫn còn nguyên trên máy
      expect((await store.getSyncQueue(accountId: 'user_a')).length, 1);
    });

    test('Concurrent queue update: không làm mất item mới thêm khi batch cũ đang gửi', () async {
      SharedPreferences.setMockInitialValues({});
      final store = LocalStore();
      await store.ensureInitialized();
      final workoutRepo = WorkoutRepository(store: store);
      final api = FakeApiService();
      final syncRepo = SyncRepository(
        store: store,
        api: api,
        checkConnectivity: () async => [ConnectivityResult.wifi],
      );

      await workoutRepo.createSession(
        accountId: 'user_1',
        title: 'Buổi 1',
        category: 'Gym',
        durationMinutes: 30,
        sets: const [],
      );

      var addedDuringSync = false;
      api.onSyncCalled = () async {
        if (!addedDuringSync) {
          addedDuringSync = true;
          await workoutRepo.createSession(
            accountId: 'user_1',
            title: 'Buổi 2 thêm lúc đang sync',
            category: 'HIIT',
            durationMinutes: 20,
            sets: const [],
          );
        }
      };

      final summary = await syncRepo.syncAccount(accountId: 'user_1');
      expect(summary.state, SyncStateStatus.synced);
      expect(api.sentPayloads.length, 2); // Batch 1 gửi Buổi 1, Batch 2 gửi Buổi 2
      expect(await store.getSyncQueue(accountId: 'user_1'), isEmpty);
    });

    test('Xử lý 401/403 dừng sync và yêu cầu đăng nhập lại; 422 đánh dấu failed không retry vô hạn', () async {
      SharedPreferences.setMockInitialValues({});
      final store = LocalStore();
      await store.ensureInitialized();
      final workoutRepo = WorkoutRepository(store: store);
      final api = FakeApiService();
      final syncRepo = SyncRepository(
        store: store,
        api: api,
        checkConnectivity: () async => [ConnectivityResult.wifi],
      );

      await workoutRepo.createSession(
        accountId: 'user_1',
        title: 'Buổi test lỗi',
        category: 'Gym',
        durationMinutes: 30,
        sets: const [],
      );

      // Test 401
      api.syncError = DioException(
        requestOptions: RequestOptions(path: '/sync'),
        response: Response(
          requestOptions: RequestOptions(path: '/sync'),
          statusCode: 401,
        ),
        type: DioExceptionType.badResponse,
      );
      final authRes = await syncRepo.syncAccount(accountId: 'user_1');
      expect(authRes.state, SyncStateStatus.authRequired);
      expect((await store.getSyncQueue(accountId: 'user_1')).first.status,
          SyncQueueStatus.pending);

      // Test 422
      api.syncError = DioException(
        requestOptions: RequestOptions(path: '/sync'),
        response: Response(
          requestOptions: RequestOptions(path: '/sync'),
          statusCode: 422,
          data: {'message': 'Dữ liệu không hợp lệ'},
        ),
        type: DioExceptionType.badResponse,
      );
      final valRes = await syncRepo.syncAccount(accountId: 'user_1');
      expect(valRes.state, SyncStateStatus.failed);
      expect((await store.getSyncQueue(accountId: 'user_1')).first.status,
          SyncQueueStatus.failed);
    });

    test('Conflict-safe merge & Delete tombstone: bản ghi đã xóa không tự xuất hiện lại', () async {
      SharedPreferences.setMockInitialValues({});
      final store = LocalStore();
      await store.ensureInitialized();
      final workoutRepo = WorkoutRepository(store: store);
      final metricRepo = HealthMetricRepository(store: store);
      final api = FakeApiService();
      final syncRepo = SyncRepository(
        store: store,
        api: api,
        checkConnectivity: () async => [ConnectivityResult.wifi],
      );

      final t0 = DateTime.utc(2026, 11, 20, 8, 0);
      final tNewer = DateTime.utc(2026, 11, 20, 10, 0);

      final created = await workoutRepo.createSession(
        accountId: 'user_1',
        title: 'Bản local mới hơn',
        category: 'Gym',
        durationMinutes: 45,
        sets: const [],
        nowOverride: tNewer,
      );
      await metricRepo.createMetric(
        accountId: 'user_1',
        type: 'Cân nặng',
        value: 65.0,
        unit: 'kg',
        nowOverride: t0,
      );

      // Remote trả về bản cũ hơn cho workout local đang pending -> không được ghi đè!
      api.remoteWorkoutsPage1 = [
        {
          'client_id': created.id,
          'title': 'Bản server cũ',
          'category': 'Gym',
          'started_at': t0.toIso8601String(),
          'duration_minutes': 30,
          'sets': [],
          'version': 1,
          'client_updated_at': t0.toIso8601String(),
        },
        {
          'client_id': 'deleted-on-server',
          'title': 'Đã xóa ở thiết bị khác',
          'category': 'HIIT',
          'started_at': t0.toIso8601String(),
          'duration_minutes': 20,
          'sets': [],
          'version': 2,
          'client_updated_at': tNewer.toIso8601String(),
          'deleted_at': tNewer.toIso8601String(),
        },
      ];

      await syncRepo.syncAccount(accountId: 'user_1');
      final active = await workoutRepo.getActiveSessions(accountId: 'user_1');
      expect(active.length, 1);
      expect(active.first.title, 'Bản local mới hơn');
    });

    test('Chiều tải từ Laravel về Flutter giữ đúng client_id và khôi phục status, notes, exercises, SetLog', () async {
      SharedPreferences.setMockInitialValues({});
      final store = LocalStore();
      await store.ensureInitialized();
      final workoutRepo = WorkoutRepository(store: store);
      final metricRepo = HealthMetricRepository(store: store);
      final api = FakeApiService();
      final syncRepo = SyncRepository(
        store: store,
        api: api,
        checkConnectivity: () async => [ConnectivityResult.wifi],
      );

      final t0 = DateTime.utc(2026, 11, 30, 8, 0);
      final created = await workoutRepo.createSession(
        accountId: 'user_1',
        title: 'Chest Day',
        category: 'Gym',
        durationMinutes: 40,
        status: WorkoutStatus.completed,
        notes: 'Ban đầu',
        sets: const [SetLog(setNumber: 1, weightKg: 40, reps: 10)],
        nowOverride: t0,
      );
      final createdMetric = await metricRepo.createMetric(
        accountId: 'user_1',
        type: 'Cân nặng',
        value: 66.0,
        unit: 'kg',
        nowOverride: t0,
      );

      final tServer = DateTime.utc(2026, 11, 30, 9, 0);
      // Laravel DB rows include both numeric DB `id` and UUID `client_id`.
      api.remoteWorkoutsPage1 = [
        {
          'id': 99,
          'client_id': created.id,
          'title': 'Chest Day',
          'category': 'Gym',
          'started_at': t0.toIso8601String(),
          'ended_at': tServer.toIso8601String(),
          'duration_minutes': 45,
          'status': 'incomplete',
          'notes': 'Khôi phục từ server',
          'exercises': [
            {
              'id': 'ex-log-1',
              'exerciseId': 'ex_chest_1',
              'exerciseName': 'Đẩy ngực ngang với tạ đòn',
              'exerciseType': 'Strength',
              'muscleGroup': 'Ngực',
              'equipment': 'Tạ đòn',
              'orderIndex': 0,
              'targetSets': 2,
              'targetReps': 10,
              'targetWeightKg': 45.0,
              'restSeconds': 90,
              'notes': '',
              'sets': [
                {
                  'setId': 's-1',
                  'exerciseId': 'ex_chest_1',
                  'exerciseName': 'Đẩy ngực ngang với tạ đòn',
                  'setNumber': 1,
                  'weightKg': 45.0,
                  'reps': 10,
                  'completed': true,
                },
              ],
            },
          ],
          'sets': [
            {
              'setId': 's-1',
              'exerciseId': 'ex_chest_1',
              'exerciseName': 'Đẩy ngực ngang với tạ đòn',
              'setNumber': 1,
              'weightKg': 45.0,
              'reps': 10,
              'completed': true,
            },
          ],
          'version': 2,
          'client_updated_at': tServer.toIso8601String(),
        },
      ];
      api.remoteMetrics = [
        {
          'id': 88,
          'client_id': createdMetric.id,
          'type': 'Cân nặng',
          'value': 65.2,
          'unit': 'kg',
          'recorded_at': tServer.toIso8601String(),
          'version': 2,
          'client_updated_at': tServer.toIso8601String(),
        },
      ];

      await syncRepo.syncAccount(accountId: 'user_1');

      final sessions = await workoutRepo.getActiveSessions(accountId: 'user_1');
      expect(sessions.length, 1);
      expect(sessions.first.id, created.id);
      expect(sessions.first.status, WorkoutStatus.incomplete);
      expect(sessions.first.notes, 'Khôi phục từ server');
      expect(sessions.first.exercises.length, 1);
      expect(sessions.first.exercises.first.sets.first.weightKg, 45.0);
      expect(sessions.first.sets.length, 1);
      expect(sessions.first.totalVolume, 450.0);

      final metrics = await metricRepo.getActiveMetrics(accountId: 'user_1');
      expect(metrics.length, 1);
      expect(metrics.first.id, createdMetric.id);
      expect(metrics.first.value, 65.2);
    });
  });
}
