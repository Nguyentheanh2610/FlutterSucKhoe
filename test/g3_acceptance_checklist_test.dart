import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:fittrack_vn/core/date_time_utils.dart';
import 'package:fittrack_vn/data/local_store.dart';
import 'package:fittrack_vn/models/fitness_models.dart';
import 'package:fittrack_vn/models/sync_models.dart';
import 'package:fittrack_vn/models/training_plan_models.dart';
import 'package:fittrack_vn/providers/fittrack_provider.dart';
import 'package:fittrack_vn/repositories/sync_repository.dart';
import 'package:fittrack_vn/services/api_service.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

class _ChecklistFakeApi extends ApiService {
  bool online = false;
  final List<Map<String, dynamic>> syncedItems = [];
  Map<String, dynamic>? savedProfile;
  final List<Map<String, dynamic>> savedPlans = [];

  _ChecklistFakeApi() : super() {
    setToken('token-user-1');
  }

  @override
  Future<Map<String, dynamic>> sync(Map<String, dynamic> payload) async {
    final items = (payload['items'] as List).cast<Map<String, dynamic>>();
    for (final item in items) {
      syncedItems.add(item);
      if (item['type'] == 'training_profile') {
        final d = Map<String, dynamic>.from(item['data'] as Map);
        savedProfile = {
          'id': 1,
          'client_id': d['id'],
          'goal': d['goal'],
          'level': d['level'],
          'days_per_week': d['daysPerWeek'],
          'session_duration_minutes': d['sessionDurationMinutes'],
          'available_equipment': d['availableEquipment'],
          'available_weekdays': d['availableWeekdays'],
          'version': d['version'],
          'client_updated_at': d['updatedAt'],
        };
      } else if (item['type'] == 'training_plan') {
        final d = Map<String, dynamic>.from(item['data'] as Map);
        savedPlans.removeWhere((p) => p['client_id'] == d['id']);
        savedPlans.add({
          'id': savedPlans.length + 1,
          'client_id': d['id'],
          'name': d['name'],
          'goal': d['goal'],
          'level': d['level'],
          'start_date': d['startDate'],
          'end_date': d['endDate'],
          'days_per_week': d['daysPerWeek'],
          'status': d['status'],
          'workouts': d['workouts'],
          'version': d['version'],
          'client_updated_at': d['updatedAt'],
        });
      }
    }
    return {
      'accepted': items.length,
      'acceptedIds': items.map((e) => e['queueId']).toList(),
      'rejected': [],
      'conflicts': [],
    };
  }

  @override
  Future<List<Map<String, dynamic>>> fetchWorkouts({bool includeDeleted = true}) async => [];

  @override
  Future<List<Map<String, dynamic>>> fetchMetrics({bool includeDeleted = true}) async => [];

  @override
  Future<Map<String, dynamic>?> fetchTrainingProfile() async => savedProfile;

  @override
  Future<List<Map<String, dynamic>>> fetchTrainingPlans({bool includeDeleted = true}) async => savedPlans;

  @override
  Future<List<Map<String, dynamic>>> fetchSleepRecords({bool includeDeleted = true}) async => [];

  @override
  Future<List<Map<String, dynamic>>> fetchWellnessCheckIns({bool includeDeleted = true}) async => [];
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('Nghiệm thu GĐ3 – kiểm chứng đầy đủ 12/12 hạng mục', () async {
    SharedPreferences.setMockInitialValues({});
    final store = LocalStore();
    final api = _ChecklistFakeApi();
    var isOnline = false;

    final syncRepo = SyncRepository(
      store: store,
      api: api,
      checkConnectivity: () async =>
          isOnline ? [ConnectivityResult.wifi] : [ConnectivityResult.none],
    );
    final provider = FitTrackProvider(
      store: store,
      apiService: api,
      syncRepository: syncRepo,
    );
    await provider.load(accountId: 'user_1', listenConnectivity: false);

    // 1 & 2. Tạo Training Profile (Tăng cơ, Beginner, 3 ngày/tuần, Tạ đơn) và kiểm tra bài tập phù hợp thiết bị
    final muscleProfile = TrainingProfile(
      id: '',
      goal: TrainingGoal.muscleGain,
      level: TrainingLevel.beginner,
      daysPerWeek: 3,
      sessionDurationMinutes: 45,
      availableEquipment: const ['Tạ đơn'],
      availableWeekdays: const [1, 3, 5],
    );
    final musclePlan = await provider.generateAndActivatePlan(profile: muscleProfile);
    expect(musclePlan.goal, TrainingGoal.muscleGain);
    expect(musclePlan.level, TrainingLevel.beginner);
    expect(musclePlan.daysPerWeek, 3);
    for (final w in musclePlan.workouts) {
      for (final ex in w.exercises) {
        expect(['Tạ đơn', 'Không cần dụng cụ'].contains(ex.equipment), isTrue);
      }
    }

    // 3. Tạo kế hoạch Giảm mỡ và so sánh nội dung với kế hoạch Tăng cơ
    final fatLossProfile = muscleProfile.copyWith(goal: TrainingGoal.fatLoss);
    final fatLossPlan = await provider.generateAndActivatePlan(profile: fatLossProfile);
    expect(fatLossPlan.goal, TrainingGoal.fatLoss);
    expect(
      fatLossPlan.workouts.map((w) => w.title).toList(),
      isNot(equals(musclePlan.workouts.map((w) => w.title).toList())),
    );

    // 9. Tạo kế hoạch mới -> kế hoạch cũ được lưu trữ (archived)
    expect(
      provider.trainingPlans.firstWhere((p) => p.id == musclePlan.id).status,
      TrainingPlanStatus.archived,
    );

    // 4. Kiểm tra lịch tập 7 ngày, ngày nghỉ và thời gian tập
    final scheduledDays = fatLossPlan.workouts.map((w) => w.weekday).toSet();
    final restDays = List.generate(7, (i) => i + 1)
        .where((d) => !scheduledDays.contains(d))
        .toList();
    expect(scheduledDays.length, 3);
    expect(restDays.length, 4);
    expect(fatLossPlan.workouts.every((w) => w.estimatedMinutes > 0), isTrue);

    // 5 & 6. Bắt đầu buổi tập trực tiếp từ một ngày trong kế hoạch, hoàn thành và kiểm tra tiến độ cập nhật
    final firstDay = fatLossPlan.workouts.first;
    await provider.startPlannedWorkout(firstDay);
    expect(provider.activeWorkout, isNotNull);
    final finishedSession = await provider.finishActiveWorkout(status: WorkoutStatus.completed);
    expect(finishedSession, isNotNull);
    expect(provider.getPlanProgress()!.totalCompletedInPlan, 1);

    // 7. Bỏ lỡ một buổi tập và thử các lựa chọn xử lý (bỏ qua / chuyển sang ngày nghỉ)
    final sundayVn = DateTimeUtils.startOfVietnamWeek(DateTime.now())
        .add(const Duration(days: 6, hours: 12));
    final secondDay = provider.currentPlan!.workouts[1];
    final statusesOnSunday = provider.getWeeklyPlanStatuses(now: sundayVn);
    expect(statusesOnSunday[secondDay.id], PlannedSessionStatus.missed);

    await provider.skipPlannedWorkout(secondDay.id, skipped: true);
    expect(
      provider.getWeeklyPlanStatuses(now: sundayVn)[secondDay.id],
      PlannedSessionStatus.skipped,
    );
    await provider.reschedulePlannedWorkout(secondDay.id, restDays.first);
    expect(
      provider.currentPlan!.workouts.firstWhere((w) => w.id == secondDay.id).weekday,
      restDays.first,
    );

    // 8. Tạm dừng, tiếp tục và kết thúc kế hoạch
    await provider.setPlanStatus(TrainingPlanStatus.paused);
    expect(provider.currentPlan!.status, TrainingPlanStatus.paused);
    await provider.setPlanStatus(TrainingPlanStatus.active);
    expect(provider.currentPlan!.status, TrainingPlanStatus.active);
    await provider.setPlanStatus(TrainingPlanStatus.completed);
    expect(provider.currentPlan, isNull); // completed không còn là active/paused

    // 10 & 11. Tạo và chỉnh sửa kế hoạch khi offline -> đồng bộ sau khi kết nối Internet
    final offlinePlan = await provider.generateAndActivatePlan(
      profile: muscleProfile.copyWith(goal: TrainingGoal.generalFitness),
    );
    await provider.reschedulePlannedWorkout(offlinePlan.workouts.first.id, 2);
    final queueBeforeSync = await store.getSyncQueue(accountId: 'user_1');
    expect(queueBeforeSync.isNotEmpty, isTrue);

    isOnline = true;
    await provider.syncNow();
    while (provider.isSyncing) {
      await Future<void>.delayed(const Duration(milliseconds: 10));
    }
    expect(provider.syncState, SyncStateStatus.synced);
    expect(await store.getSyncQueue(accountId: 'user_1'), isEmpty);
    expect(api.savedPlans.any((p) => p['client_id'] == offlinePlan.id), isTrue);

    // 12. Đăng xuất, đăng nhập lại và kiểm tra dữ liệu kế hoạch được bảo toàn
    await provider.switchAccount(null); // guest
    expect(provider.currentPlan, isNull);
    await provider.switchAccount('user_1');
    expect(provider.currentPlan?.id, offlinePlan.id);
    expect(provider.trainingPlans.length, 3);
  });
}
