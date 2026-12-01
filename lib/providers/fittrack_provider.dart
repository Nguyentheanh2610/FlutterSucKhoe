import 'dart:async';
import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:flutter/foundation.dart';
import 'package:uuid/uuid.dart';
import '../core/date_time_utils.dart';
import '../data/local_store.dart';
import '../models/assistant_models.dart';
import '../models/fitness_models.dart';
import '../models/gamification_models.dart';
import '../models/recovery_models.dart';
import '../models/sync_models.dart';
import '../models/training_plan_models.dart';
import '../repositories/exercise_repository.dart';
import '../repositories/health_metric_repository.dart';
import '../repositories/sleep_repository.dart';
import '../repositories/sync_repository.dart';
import '../repositories/training_plan_repository.dart';
import '../repositories/user_preferences_repository.dart';
import '../repositories/wellness_repository.dart';
import '../repositories/workout_repository.dart';
import '../services/adaptive_plan_engine.dart';
import '../services/api_service.dart';
import '../services/fittrack_assistant_engine.dart';
import '../services/gamification_engine.dart';
import '../services/notification_service.dart';
import '../services/progress_analytics_service.dart';
import '../services/progress_insight_engine.dart';
import '../services/recovery_engine.dart';
import '../services/smart_notification_service.dart';
import '../services/smart_plan_generator.dart';

class FitTrackProvider extends ChangeNotifier {
  final LocalStore _store;
  final ApiService api;
  final NotificationService notifications;
  final WorkoutRepository _workoutRepo;
  final HealthMetricRepository _metricRepo;
  final UserPreferencesRepository _prefsRepo;
  final SyncRepository _syncRepo;
  final ExerciseRepository exerciseRepo;
  final TrainingPlanRepository _planRepo;
  final SmartPlanGenerator _planGenerator;
  final AdaptivePlanEngine _adaptiveEngine;
  final SleepRepository _sleepRepo;
  final WellnessRepository _wellnessRepo;
  final RecoveryEngine _recoveryEngine;
  final ProgressAnalyticsService progressAnalytics =
      const ProgressAnalyticsService();
  final ProgressInsightEngine _insightEngine = const ProgressInsightEngine();
  final AssistantContextBuilder _assistantContextBuilder =
      AssistantContextBuilder();
  final FitTrackAssistantEngine _assistantEngine =
      const FitTrackAssistantEngine();
  final GamificationEngine _gamificationEngine = const GamificationEngine();
  final SmartNotificationRuleEngine _notificationRuleEngine =
      const SmartNotificationRuleEngine();
  late final SmartNotificationService smartNotifications =
      SmartNotificationService(native: notifications);
  List<ProgressInsight>? _cachedInsights;
  List<AssistantMessage> assistantMessages = [];
  GamificationState gamificationState = GamificationState.empty();
  NotificationPreferences notificationPrefs = const NotificationPreferences();
  List<NotificationHistoryEntry> notificationHistory = [];
  GamificationReconcileResult? lastGamificationHighlight;
  final Stream<List<ConnectivityResult>>? _connectivityStream;
  final Uuid _uuid = const Uuid();

  StreamSubscription<List<ConnectivityResult>>? _connectivitySubscription;

  String currentAccountId = LocalStore.guestNamespace;
  List<WorkoutSession> sessions = [];
  List<HealthMetric> metrics = [];
  List<WorkoutTemplate> templates = [];
  ActiveWorkoutState? activeWorkout;
  TrainingProfile? trainingProfile;
  List<TrainingPlan> trainingPlans = [];
  TrainingPlan? currentPlan;
  List<PlanRecommendation> recommendations = [];
  List<SleepRecord> sleepRecords = [];
  List<WellnessCheckIn> wellnessCheckIns = [];
  String? _activePlannedWorkoutId;
  List<int> plannedWeekdays = [1, 3, 5];
  int weeklyGoal = 3;
  String userName = 'Bạn';
  bool isLoaded = false;
  bool isSyncing = false;
  bool _syncRequested = false;
  bool reminderEnabled = false;
  SyncStateStatus syncState = SyncStateStatus.pending;
  String syncMessage = 'Chưa đồng bộ';
  String? lastError;

  List<Exercise> get exercises => exerciseRepo.getAll();

  FitTrackProvider({
    LocalStore? store,
    ApiService? apiService,
    NotificationService? notificationService,
    WorkoutRepository? workoutRepository,
    HealthMetricRepository? metricRepository,
    UserPreferencesRepository? preferencesRepository,
    SyncRepository? syncRepository,
    ExerciseRepository? exerciseRepository,
    TrainingPlanRepository? trainingPlanRepository,
    SmartPlanGenerator? planGenerator,
    AdaptivePlanEngine? adaptiveEngine,
    SleepRepository? sleepRepository,
    WellnessRepository? wellnessRepository,
    RecoveryEngine? recoveryEngine,
    Stream<List<ConnectivityResult>>? connectivityStream,
  })  : _store = store ?? LocalStore(),
        api = apiService ?? ApiService(),
        notifications = notificationService ?? NotificationService(),
        _workoutRepo =
            workoutRepository ?? WorkoutRepository(store: store ?? LocalStore()),
        _metricRepo = metricRepository ??
            HealthMetricRepository(store: store ?? LocalStore()),
        _prefsRepo = preferencesRepository ??
            UserPreferencesRepository(store: store ?? LocalStore()),
        _syncRepo = syncRepository ??
            SyncRepository(
              store: store ?? LocalStore(),
              api: apiService ?? ApiService(),
            ),
        exerciseRepo = exerciseRepository ?? const ExerciseRepository(),
        _planRepo = trainingPlanRepository ??
            TrainingPlanRepository(store: store ?? LocalStore()),
        _planGenerator = planGenerator ?? const SmartPlanGenerator(),
        _adaptiveEngine = adaptiveEngine ?? const AdaptivePlanEngine(),
        _sleepRepo =
            sleepRepository ?? SleepRepository(store: store ?? LocalStore()),
        _wellnessRepo = wellnessRepository ??
            WellnessRepository(store: store ?? LocalStore()),
        _recoveryEngine = recoveryEngine ?? const RecoveryEngine(),
        _connectivityStream = connectivityStream;

  Future<void> load({String? accountId, bool listenConnectivity = true}) async {
    await _store.ensureInitialized();
    currentAccountId = _normalizeAccountId(accountId);
    await _loadAccountData();
    isLoaded = true;

    if (listenConnectivity) {
      _connectivitySubscription ??=
          (_connectivityStream ?? Connectivity().onConnectivityChanged)
              .listen((results) {
        if (!results.contains(ConnectivityResult.none)) {
          unawaited(syncNow());
        }
      });
    }
    notifyListeners();
  }

  Future<void> switchAccount(String? accountId) async {
    final nextId = _normalizeAccountId(accountId);
    if (nextId == currentAccountId && isLoaded) return;
    currentAccountId = nextId;
    lastError = null;
    await _store.ensureInitialized();
    await _loadAccountData();
    notifyListeners();
  }

  String _normalizeAccountId(String? accountId) {
    final clean = accountId?.trim() ?? '';
    return clean.isEmpty ? LocalStore.guestNamespace : clean;
  }

  Future<void> _loadAccountData() async {
    sessions = await _workoutRepo.getActiveSessions(accountId: currentAccountId);
    metrics = await _metricRepo.getActiveMetrics(accountId: currentAccountId);
    templates = await _workoutRepo.getTemplates(accountId: currentAccountId);
    activeWorkout =
        await _workoutRepo.getActiveWorkout(accountId: currentAccountId);
    trainingProfile = await _planRepo.getProfile(accountId: currentAccountId);
    trainingPlans = await _planRepo.getAllPlans(accountId: currentAccountId);
    currentPlan = await _planRepo.getCurrentPlan(accountId: currentAccountId);
    sleepRecords = await _sleepRepo.getActiveRecords(accountId: currentAccountId);
    wellnessCheckIns =
        await _wellnessRepo.getActiveCheckIns(accountId: currentAccountId);
    assistantMessages =
        await _store.getAssistantMessages(accountId: currentAccountId);
    gamificationState =
        await _store.getGamificationState(accountId: currentAccountId);
    notificationPrefs =
        await _store.getNotificationPreferences(accountId: currentAccountId);
    notificationHistory =
        await _store.getNotificationHistory(accountId: currentAccountId);
    await _reconcileGamification(recordHighlight: false);
    recommendations =
        await _planRepo.getRecommendations(accountId: currentAccountId);
    if (currentPlan != null) {
      recommendations = _adaptiveEngine.evaluateRecommendations(
        plan: currentPlan!,
        profile: trainingProfile,
        sessions: sessions,
        existing: recommendations,
      );
      await _planRepo.saveRecommendations(
        accountId: currentAccountId,
        items: recommendations,
      );
    }
    final prefs = await _prefsRepo.load(accountId: currentAccountId);
    weeklyGoal = prefs.weeklyGoal;
    plannedWeekdays = prefs.plannedWeekdays;
    userName = prefs.userName;
    reminderEnabled = prefs.reminderEnabled;

    if (reminderEnabled && !kIsWeb) {
      try {
        await notifications.initialize();
        await notifications.scheduleDailyReminder();
      } catch (_) {}
    }

    final queue = await _syncRepo.getQueue(accountId: currentAccountId);
    _updateQueueStatusMessage(queue);
  }

  void _updateQueueStatusMessage(List<SyncQueueItem> queue) {
    final failed = queue.where((q) => q.status == SyncQueueStatus.failed).length;
    final conflict =
        queue.where((q) => q.status == SyncQueueStatus.conflict).length;
    final pending = queue.length - failed - conflict;

    if (conflict > 0) {
      syncState = SyncStateStatus.failed;
      syncMessage = 'Có $conflict mục xung đột phiên bản';
    } else if (failed > 0) {
      syncState = SyncStateStatus.failed;
      syncMessage = 'Có $failed mục đồng bộ thất bại';
    } else if (pending > 0) {
      syncState = SyncStateStatus.pending;
      syncMessage = 'Có $pending mục chờ đồng bộ';
    } else {
      syncState = SyncStateStatus.synced;
      syncMessage = 'Chưa đồng bộ';
    }
  }

  // --- Workout Session CRUD ---

  Future<void> addSession({
    required String title,
    required String category,
    required int durationMinutes,
    required List<SetLog> sets,
    String notes = '',
    List<WorkoutExerciseLog> exercises = const [],
    WorkoutStatus status = WorkoutStatus.completed,
  }) async {
    lastError = null;
    await _workoutRepo.createSession(
      accountId: currentAccountId,
      title: title,
      category: category,
      durationMinutes: durationMinutes,
      status: status,
      notes: notes,
      exercises: exercises,
      sets: sets,
    );
    sessions = await _workoutRepo.getActiveSessions(accountId: currentAccountId);
    final queue = await _syncRepo.getQueue(accountId: currentAccountId);
    _updateQueueStatusMessage(queue);
    await _reconcileGamification(recordHighlight: true);
    notifyListeners();
    unawaited(syncNow());
  }

  Future<void> updateSession(WorkoutSession updated) async {
    lastError = null;
    final saved = await _workoutRepo.updateSession(
      accountId: currentAccountId,
      updated: updated,
    );
    if (saved == null) return;
    sessions = await _workoutRepo.getActiveSessions(accountId: currentAccountId);
    final queue = await _syncRepo.getQueue(accountId: currentAccountId);
    _updateQueueStatusMessage(queue);
    await _reconcileGamification(recordHighlight: false);
    notifyListeners();
    unawaited(syncNow());
  }

  Future<void> deleteSession(String sessionId) async {
    lastError = null;
    final deleted = await _workoutRepo.softDeleteSession(
      accountId: currentAccountId,
      sessionId: sessionId,
    );
    if (deleted == null) return;
    sessions = await _workoutRepo.getActiveSessions(accountId: currentAccountId);
    final queue = await _syncRepo.getQueue(accountId: currentAccountId);
    _updateQueueStatusMessage(queue);
    await _reconcileGamification(recordHighlight: false);
    notifyListeners();
    unawaited(syncNow());
  }

  // --- Templates ---

  Future<WorkoutTemplate> saveTemplate({
    String? id,
    required String name,
    required String category,
    String notes = '',
    required List<WorkoutExerciseLog> exercises,
  }) async {
    final saved = await _workoutRepo.saveUserTemplate(
      accountId: currentAccountId,
      id: id,
      name: name,
      category: category,
      notes: notes,
      exercises: exercises,
    );
    templates = await _workoutRepo.getTemplates(accountId: currentAccountId);
    notifyListeners();
    return saved;
  }

  Future<void> deleteTemplate(String templateId) async {
    await _workoutRepo.deleteUserTemplate(
      accountId: currentAccountId,
      templateId: templateId,
    );
    templates = await _workoutRepo.getTemplates(accountId: currentAccountId);
    notifyListeners();
  }

  // --- Active Workout Engine ---

  Future<ActiveWorkoutState> startWorkout({
    required String title,
    required String category,
    String notes = '',
    required List<WorkoutExerciseLog> exercises,
    int defaultRestSeconds = 60,
  }) async {
    final initializedExercises = exercises.asMap().entries.map((entry) {
      final idx = entry.key;
      final item = entry.value;
      final initialSets = item.sets.isNotEmpty
          ? item.sets
          : List<SetLog>.generate(
              item.targetSets.clamp(1, 20),
              (setIdx) => SetLog(
                setId: _uuid.v4(),
                exerciseId: item.exerciseId,
                exerciseName: item.exerciseName,
                setNumber: setIdx + 1,
                weightKg: item.exerciseType == 'Bodyweight' ||
                        item.exerciseType == 'Cardio'
                    ? 0.0
                    : item.targetWeightKg,
                reps: item.targetReps,
                durationSeconds: item.exerciseType == 'Cardio' ? 600 : null,
                completed: false,
              ),
            );
      return item.copyWith(
        orderIndex: idx,
        sets: initialSets,
      );
    }).toList();

    final state = ActiveWorkoutState(
      sessionId: _uuid.v4(),
      accountId: currentAccountId,
      title: title.trim().isEmpty ? 'Buổi tập mới' : title.trim(),
      category: category,
      startedAt: DateTime.now().toUtc(),
      notes: notes,
      defaultRestSeconds: defaultRestSeconds,
      exercises: initializedExercises,
    );
    activeWorkout = state;
    await _workoutRepo.saveActiveWorkout(state, accountId: currentAccountId);
    notifyListeners();
    return state;
  }

  Future<ActiveWorkoutState> startWorkoutFromTemplate(WorkoutTemplate template) {
    return startWorkout(
      title: template.name,
      category: template.category,
      notes: template.notes,
      exercises: template.exercises,
    );
  }

  Future<void> updateActiveWorkout(ActiveWorkoutState state) async {
    activeWorkout = state;
    await _workoutRepo.saveActiveWorkout(state, accountId: currentAccountId);
    notifyListeners();
  }

  Future<void> addExerciseToActiveWorkout(Exercise exercise) async {
    final current = activeWorkout;
    if (current == null) return;
    final defaultRest = exercise.exerciseType == 'Strength' ? 75 : 45;
    final newLog = WorkoutExerciseLog(
      id: _uuid.v4(),
      exerciseId: exercise.id,
      exerciseName: exercise.name,
      exerciseType: exercise.exerciseType,
      muscleGroup: exercise.muscleGroup,
      equipment: exercise.equipment,
      orderIndex: current.exercises.length,
      targetSets: 3,
      targetReps: exercise.isCardio ? 1 : 10,
      targetWeightKg: (exercise.isCardio || exercise.isBodyweight) ? 0.0 : 10.0,
      restSeconds: defaultRest,
      sets: List<SetLog>.generate(
        3,
        (i) => SetLog(
          setId: _uuid.v4(),
          exerciseId: exercise.id,
          exerciseName: exercise.name,
          setNumber: i + 1,
          weightKg: (exercise.isCardio || exercise.isBodyweight) ? 0.0 : 10.0,
          reps: exercise.isCardio ? 1 : 10,
          durationSeconds: exercise.isCardio ? 600 : null,
          completed: false,
        ),
      ),
    );
    final updated = current.copyWith(
      exercises: [...current.exercises, newLog],
    );
    await updateActiveWorkout(updated);
  }

  Future<WorkoutSession?> finishActiveWorkout({
    WorkoutStatus status = WorkoutStatus.completed,
    String? notesOverride,
  }) async {
    final current = activeWorkout;
    if (current == null) return null;

    if (status == WorkoutStatus.cancelled) {
      await discardActiveWorkout();
      return null;
    }

    final now = DateTime.now().toUtc();
    final elapsedMinutes =
        now.difference(current.startedAt).inMinutes.clamp(1, 1440);

    final flattenedSets = <SetLog>[];
    var setCounter = 1;
    for (final ex in current.exercises) {
      for (final s in ex.sets) {
        if (s.completed) {
          flattenedSets.add(
            s.copyWith(
              setNumber: setCounter++,
              exerciseId: ex.exerciseId,
              exerciseName: ex.exerciseName,
            ),
          );
        }
      }
    }

    final saved = await _workoutRepo.createSession(
      accountId: currentAccountId,
      sessionId: current.sessionId,
      title: current.title,
      category: current.category,
      durationMinutes: elapsedMinutes,
      startedAtOverride: current.startedAt,
      endedAtOverride: now,
      status: status,
      notes: notesOverride ?? current.notes,
      exercises: current.exercises,
      sets: flattenedSets,
      nowOverride: now,
    );

    activeWorkout = null;
    await _workoutRepo.saveActiveWorkout(null, accountId: currentAccountId);
    sessions = await _workoutRepo.getActiveSessions(accountId: currentAccountId);

    if (_activePlannedWorkoutId != null &&
        currentPlan != null &&
        status == WorkoutStatus.completed) {
      final targetId = _activePlannedWorkoutId!;
      final updatedWorkouts = currentPlan!.workouts
          .map((w) => w.id == targetId
              ? w.copyWith(completedSessionId: saved.id, isSkipped: false)
              : w)
          .toList();
      final nextPlan = await _planRepo.updatePlan(
        accountId: currentAccountId,
        updated: currentPlan!.copyWith(workouts: updatedWorkouts),
      );
      if (nextPlan != null) {
        currentPlan = nextPlan;
        trainingPlans =
            await _planRepo.getAllPlans(accountId: currentAccountId);
      }
    }
    _activePlannedWorkoutId = null;
    await _reconcileGamification(recordHighlight: status == WorkoutStatus.completed);
    if (status == WorkoutStatus.completed) {
      await _notifyWorkoutCompleted(saved);
    }
    await _refreshRecommendations();

    final queue = await _syncRepo.getQueue(accountId: currentAccountId);
    _updateQueueStatusMessage(queue);
    notifyListeners();
    unawaited(syncNow());
    return saved;
  }

  Future<void> discardActiveWorkout() async {
    activeWorkout = null;
    _activePlannedWorkoutId = null;
    await _workoutRepo.saveActiveWorkout(null, accountId: currentAccountId);
    notifyListeners();
  }

  // --- Health Metrics ---

  Future<void> addMetric(String type, double value, String unit) async {
    lastError = null;
    await _metricRepo.createMetric(
      accountId: currentAccountId,
      type: type,
      value: value,
      unit: unit,
    );
    metrics = await _metricRepo.getActiveMetrics(accountId: currentAccountId);
    final queue = await _syncRepo.getQueue(accountId: currentAccountId);
    _updateQueueStatusMessage(queue);
    notifyListeners();
    unawaited(syncNow());
  }

  Future<void> updateMetric(HealthMetric updated) async {
    lastError = null;
    final saved = await _metricRepo.updateMetric(
      accountId: currentAccountId,
      updated: updated,
    );
    if (saved == null) return;
    metrics = await _metricRepo.getActiveMetrics(accountId: currentAccountId);
    final queue = await _syncRepo.getQueue(accountId: currentAccountId);
    _updateQueueStatusMessage(queue);
    notifyListeners();
    unawaited(syncNow());
  }

  Future<void> deleteMetric(String metricId) async {
    lastError = null;
    final deleted = await _metricRepo.softDeleteMetric(
      accountId: currentAccountId,
      metricId: metricId,
    );
    if (deleted == null) return;
    metrics = await _metricRepo.getActiveMetrics(accountId: currentAccountId);
    final queue = await _syncRepo.getQueue(accountId: currentAccountId);
    _updateQueueStatusMessage(queue);
    notifyListeners();
    unawaited(syncNow());
  }

  // --- Preferences & Sync ---

  Future<void> updateGoal(int value) async {
    weeklyGoal = value;
    await _prefsRepo.saveWeeklyGoal(value, accountId: currentAccountId);
    await _reconcileGamification(recordHighlight: false);
    notifyListeners();
  }

  Future<void> updatePlannedWeekdays(List<int> days) async {
    plannedWeekdays = days.toSet().toList()..sort();
    await _prefsRepo.savePlannedWeekdays(
      plannedWeekdays,
      accountId: currentAccountId,
    );
    notifyListeners();
  }

  Future<void> updateName(String value) async {
    userName = value.trim().isEmpty ? 'Bạn' : value.trim();
    await _prefsRepo.saveUserName(userName, accountId: currentAccountId);
    notifyListeners();
  }

  Future<void> syncNow() async {
    if (isSyncing) {
      _syncRequested = true;
      return;
    }
    isSyncing = true;
    syncState = SyncStateStatus.syncing;
    notifyListeners();

    try {
      final summary = await _syncRepo.syncAccount(accountId: currentAccountId);
      sessions =
          await _workoutRepo.getActiveSessions(accountId: currentAccountId);
      metrics = await _metricRepo.getActiveMetrics(accountId: currentAccountId);
      syncState = summary.state;
      syncMessage = summary.message;
      await _reconcileGamification(recordHighlight: false);

      if (summary.syncedAny && !kIsWeb) {
        try {
          await notifications.showSyncDone();
        } catch (_) {}
      }
    } catch (_) {
      syncState = SyncStateStatus.failed;
      syncMessage = 'Chưa thể đồng bộ – sẽ thử lại sau';
    } finally {
      isSyncing = false;
      notifyListeners();
      if (_syncRequested) {
        _syncRequested = false;
        unawaited(syncNow());
      }
    }
  }

  Future<void> setDailyReminder(bool enabled) async {
    if (kIsWeb) return;
    reminderEnabled = enabled;
    await _prefsRepo.setReminderEnabled(enabled, accountId: currentAccountId);
    await notifications.initialize();
    if (enabled) {
      await notifications.scheduleDailyReminder();
    } else {
      await notifications.cancelReminder();
    }
    notifyListeners();
  }

  @override
  void notifyListeners() {
    _cachedInsights = null;
    super.notifyListeners();
  }

  @override
  void dispose() {
    _connectivitySubscription?.cancel();
    super.dispose();
  }

  // --- Analytics Getters ---

  RecoveryEngine get recoveryEngine => _recoveryEngine;

  List<WorkoutSession> get completedSessions =>
      progressAnalytics.completedSessions(sessions);

  int get completedSessionsCount => completedSessions.length;

  int get sessionsThisWeek {
    final start = DateTimeUtils.startOfVietnamWeek(DateTime.now());
    return completedSessions.where((s) => !s.startedAt.isBefore(start)).length;
  }

  int get activeDaysThisWeek {
    final start = DateTimeUtils.startOfVietnamWeek(DateTime.now());
    final days = <String>{};
    for (final s in completedSessions) {
      if (!s.startedAt.isBefore(start)) {
        final vn = DateTimeUtils.toVietnamWallClock(s.startedAt);
        days.add('${vn.year}-${vn.month}-${vn.day}');
      }
    }
    return days.length;
  }

  int get totalMinutes =>
      completedSessions.fold(0, (sum, item) => sum + item.durationMinutes);

  double get totalVolume =>
      completedSessions.fold(0.0, (sum, item) => sum + item.totalVolume);

  int get totalSetsCount =>
      completedSessions.fold(0, (sum, item) => sum + item.totalCompletedSets);

  int get totalRepsCount =>
      completedSessions.fold(0, (sum, item) => sum + item.totalReps);

  Map<String, int> get muscleGroupFrequency =>
      progressAnalytics.muscleGroupFrequency(sessions);

  List<ProgressInsight> get progressInsights {
    return _cachedInsights ??= _insightEngine.generate(
      sessions: sessions,
      metrics: metrics,
      sleepRecords: sleepRecords,
      checkIns: wellnessCheckIns,
      weeklyGoal: weeklyGoal,
    );
  }

  double? get latestWeight {
    final item = metrics.where((m) => m.type == 'Cân nặng').firstOrNull;
    return item?.value;
  }

  // --- GĐ3 Smart Training Plan ---

  Future<void> saveTrainingProfile(TrainingProfile profile) async {
    trainingProfile = await _planRepo.saveProfile(
      accountId: currentAccountId,
      profile: profile,
    );
    weeklyGoal = trainingProfile!.daysPerWeek;
    plannedWeekdays = [...trainingProfile!.availableWeekdays]..sort();
    await _prefsRepo.saveWeeklyGoal(weeklyGoal, accountId: currentAccountId);
    await _prefsRepo.savePlannedWeekdays(
      plannedWeekdays,
      accountId: currentAccountId,
    );
    await _refreshRecommendations();
    final queue = await _syncRepo.getQueue(accountId: currentAccountId);
    _updateQueueStatusMessage(queue);
    notifyListeners();
    unawaited(syncNow());
  }

  TrainingPlan previewGeneratedPlan({
    required TrainingProfile profile,
    String? customName,
  }) {
    return _planGenerator.generatePlan(
      profile: profile,
      customName: customName,
    );
  }

  Future<TrainingPlan> generateAndActivatePlan({
    required TrainingProfile profile,
    String? customName,
  }) async {
    await saveTrainingProfile(profile);
    final generated = _planGenerator.generatePlan(
      profile: trainingProfile!,
      customName: customName,
    );
    final saved = await _planRepo.saveNewActivePlan(
      accountId: currentAccountId,
      plan: generated,
    );
    currentPlan = saved;
    trainingPlans = await _planRepo.getAllPlans(accountId: currentAccountId);
    await _refreshRecommendations();
    final queue = await _syncRepo.getQueue(accountId: currentAccountId);
    _updateQueueStatusMessage(queue);
    notifyListeners();
    unawaited(syncNow());
    return saved;
  }

  Future<void> activateGeneratedPlan(TrainingPlan plan) async {
    final saved = await _planRepo.saveNewActivePlan(
      accountId: currentAccountId,
      plan: plan,
    );
    currentPlan = saved;
    trainingPlans = await _planRepo.getAllPlans(accountId: currentAccountId);
    await _refreshRecommendations();
    notifyListeners();
    unawaited(syncNow());
  }

  Future<void> setPlanStatus(TrainingPlanStatus status) async {
    final plan = currentPlan;
    if (plan == null) return;
    final saved = await _planRepo.updatePlan(
      accountId: currentAccountId,
      updated: plan.copyWith(status: status),
    );
    if (saved != null) {
      trainingPlans = await _planRepo.getAllPlans(accountId: currentAccountId);
      currentPlan = await _planRepo.getCurrentPlan(accountId: currentAccountId);
      notifyListeners();
      unawaited(syncNow());
    }
  }

  Future<void> updatePlannedWorkout(PlannedWorkout updated) async {
    final plan = currentPlan;
    if (plan == null) return;
    final list = plan.workouts
        .map((w) => w.id == updated.id ? updated : w)
        .toList()
      ..sort((a, b) => a.weekday.compareTo(b.weekday));
    final saved = await _planRepo.updatePlan(
      accountId: currentAccountId,
      updated: plan.copyWith(workouts: list),
    );
    if (saved != null) {
      currentPlan = saved;
      trainingPlans = await _planRepo.getAllPlans(accountId: currentAccountId);
      notifyListeners();
      unawaited(syncNow());
    }
  }

  Future<void> reschedulePlannedWorkout(
    String plannedWorkoutId,
    int newWeekday,
  ) async {
    final plan = currentPlan;
    if (plan == null) return;
    final target = plan.workouts.where((w) => w.id == plannedWorkoutId).firstOrNull;
    if (target == null) return;
    await updatePlannedWorkout(
      target.copyWith(weekday: newWeekday.clamp(1, 7), isSkipped: false),
    );
  }

  Future<void> skipPlannedWorkout(
    String plannedWorkoutId, {
    bool skipped = true,
  }) async {
    final plan = currentPlan;
    if (plan == null) return;
    final target = plan.workouts.where((w) => w.id == plannedWorkoutId).firstOrNull;
    if (target == null) return;
    await updatePlannedWorkout(target.copyWith(isSkipped: skipped));
  }

  Future<ActiveWorkoutState> startPlannedWorkout(PlannedWorkout pw) async {
    _activePlannedWorkoutId = pw.id;
    return startWorkout(
      title: pw.title,
      category: pw.category,
      notes: pw.guidance,
      exercises: pw.exercises,
    );
  }

  PlannedWorkout? get todaysPlannedWorkout {
    final plan = currentPlan;
    if (plan == null || plan.status != TrainingPlanStatus.active) return null;
    final todayWeekday = DateTimeUtils.toVietnamWallClock(DateTime.now()).weekday;
    return plan.workouts.where((w) => w.weekday == todayWeekday).firstOrNull;
  }

  Map<String, PlannedSessionStatus> getWeeklyPlanStatuses({DateTime? now}) {
    final plan = currentPlan;
    if (plan == null) return const {};
    return _adaptiveEngine.resolveWeeklyStatuses(
      plan: plan,
      sessions: sessions,
      nowOverride: now,
    );
  }

  PlanProgressSummary? getPlanProgress({DateTime? now}) {
    final plan = currentPlan;
    if (plan == null) return null;
    return _adaptiveEngine.calculateProgress(
      plan: plan,
      sessions: sessions,
      nowOverride: now,
    );
  }

  Future<void> _refreshRecommendations() async {
    if (currentPlan == null) return;
    recommendations = _adaptiveEngine.evaluateRecommendations(
      plan: currentPlan!,
      profile: trainingProfile,
      sessions: sessions,
      existing: recommendations,
    );
    await _planRepo.saveRecommendations(
      accountId: currentAccountId,
      items: recommendations,
    );
  }

  Future<void> applyRecommendation(PlanRecommendation rec) async {
    final plan = currentPlan;
    if (plan == null) return;

    switch (rec.actionType) {
      case RecommendationActionType.reduceDays:
        if (plan.workouts.length > 2) {
          final trimmed = [...plan.workouts]..removeLast();
          final updated = await _planRepo.updatePlan(
            accountId: currentAccountId,
            updated: plan.copyWith(
              daysPerWeek: trimmed.length,
              workouts: trimmed,
            ),
          );
          if (updated != null) currentPlan = updated;
        }
        break;
      case RecommendationActionType.reduceDuration:
      case RecommendationActionType.resumeLight:
        final lighter = plan.workouts.map((w) {
          final lighterExercises = w.exercises
              .map((ex) => ex.copyWith(
                    targetSets: (ex.targetSets - 1).clamp(1, 5),
                  ))
              .toList();
          return w.copyWith(
            estimatedMinutes: (w.estimatedMinutes * 0.75).round().clamp(15, 90),
            exercises: lighterExercises,
          );
        }).toList();
        final updated = await _planRepo.updatePlan(
          accountId: currentAccountId,
          updated: plan.copyWith(workouts: lighter),
        );
        if (updated != null) currentPlan = updated;
        break;
      case RecommendationActionType.shiftWeekdays:
        final avail = [...(trainingProfile?.availableWeekdays ?? [1, 3, 5])]
          ..sort();
        if (avail.isNotEmpty) {
          final shifted = <PlannedWorkout>[];
          for (var i = 0; i < plan.workouts.length; i++) {
            final nextDay = avail[i % avail.length];
            shifted.add(plan.workouts[i].copyWith(weekday: nextDay));
          }
          shifted.sort((a, b) => a.weekday.compareTo(b.weekday));
          final updated = await _planRepo.updatePlan(
            accountId: currentAccountId,
            updated: plan.copyWith(workouts: shifted),
          );
          if (updated != null) currentPlan = updated;
        }
        break;
      case RecommendationActionType.increaseDifficulty:
        final harder = plan.workouts.map((w) {
          final nextEx = w.exercises.asMap().entries.map((e) {
            if (e.key == 0 && !e.value.isCardio) {
              return e.value.copyWith(
                targetSets: (e.value.targetSets + 1).clamp(2, 5),
              );
            }
            return e.value;
          }).toList();
          return w.copyWith(exercises: nextEx);
        }).toList();
        final updated = await _planRepo.updatePlan(
          accountId: currentAccountId,
          updated: plan.copyWith(workouts: harder),
        );
        if (updated != null) currentPlan = updated;
        break;
      case RecommendationActionType.none:
        break;
    }

    recommendations = recommendations
        .map((r) => r.id == rec.id
            ? r.copyWith(status: RecommendationStatus.applied)
            : r)
        .toList();
    await _planRepo.saveRecommendations(
      accountId: currentAccountId,
      items: recommendations,
    );
    trainingPlans = await _planRepo.getAllPlans(accountId: currentAccountId);
    notifyListeners();
    unawaited(syncNow());
  }

  Future<void> dismissRecommendation(String recommendationId) async {
    recommendations = recommendations
        .map((r) => r.id == recommendationId
            ? r.copyWith(status: RecommendationStatus.dismissed)
            : r)
        .toList();
    await _planRepo.saveRecommendations(
      accountId: currentAccountId,
      items: recommendations,
    );
    notifyListeners();
  }

  // --- GĐ4 Health, Sleep, Wellness & Recovery ---

  String get todayVietnamDate => DateTimeUtils.toVietnamDateString(DateTime.now());

  SleepRecord? get latestSleepRecord => sleepRecords.firstOrNull;

  SleepRecord? get todaysSleepRecord {
    final today = todayVietnamDate;
    for (final r in sleepRecords) {
      if (r.date == today) return r;
    }
    return null;
  }

  List<SleepRecord> get recentSleep7Days {
    final cutoff = DateTimeUtils.toVietnamDateString(
      DateTimeUtils.startOfVietnamDay(DateTime.now())
          .subtract(const Duration(days: 6)),
    );
    return sleepRecords.where((r) => r.date.compareTo(cutoff) >= 0).toList();
  }

  int get averageSleepMinutes7Days {
    final recent = recentSleep7Days;
    if (recent.isEmpty) return 0;
    final total = recent.fold<int>(0, (sum, r) => sum + r.durationMinutes);
    return (total / recent.length).round();
  }

  WellnessCheckIn? get todaysCheckIn {
    final today = todayVietnamDate;
    for (final c in wellnessCheckIns) {
      if (c.date == today) return c;
    }
    return null;
  }

  List<WellnessCheckIn> get recentCheckIns7Days {
    final cutoff = DateTimeUtils.toVietnamDateString(
      DateTimeUtils.startOfVietnamDay(DateTime.now())
          .subtract(const Duration(days: 6)),
    );
    return wellnessCheckIns.where((c) => c.date.compareTo(cutoff) >= 0).toList();
  }

  RecoveryAssessment get todaysRecoveryAssessment {
    return _recoveryEngine.assess(
      date: todayVietnamDate,
      checkIn: todaysCheckIn,
      sleepRecord: todaysSleepRecord,
    );
  }

  RecoveryAssessment assessCheckIn(WellnessCheckIn checkIn) {
    SleepRecord? matchingSleep;
    for (final r in sleepRecords) {
      if (r.date == checkIn.date) {
        matchingSleep = r;
        break;
      }
    }
    return _recoveryEngine.assess(
      date: checkIn.date,
      checkIn: checkIn,
      sleepRecord: matchingSleep,
    );
  }

  Future<SleepRecord> addSleepRecord({
    required DateTime bedTime,
    required DateTime wakeTime,
    required int quality,
    String? dateOverride,
    String notes = '',
  }) async {
    final saved = await _sleepRepo.createRecord(
      accountId: currentAccountId,
      bedTime: bedTime,
      wakeTime: wakeTime,
      quality: quality,
      dateOverride: dateOverride,
      notes: notes,
    );
    sleepRecords = await _sleepRepo.getActiveRecords(accountId: currentAccountId);
    final queue = await _syncRepo.getQueue(accountId: currentAccountId);
    _updateQueueStatusMessage(queue);
    await _reconcileGamification(recordHighlight: true);
    notifyListeners();
    unawaited(syncNow());
    return saved;
  }

  Future<void> deleteSleepRecord(String recordId) async {
    await _sleepRepo.softDeleteRecord(
      accountId: currentAccountId,
      recordId: recordId,
    );
    sleepRecords = await _sleepRepo.getActiveRecords(accountId: currentAccountId);
    final queue = await _syncRepo.getQueue(accountId: currentAccountId);
    _updateQueueStatusMessage(queue);
    await _reconcileGamification(recordHighlight: false);
    notifyListeners();
    unawaited(syncNow());
  }

  Future<WellnessCheckIn> saveDailyCheckIn(WellnessCheckIn input) async {
    final saved = await _wellnessRepo.upsertDailyCheckIn(
      accountId: currentAccountId,
      input: input,
    );
    wellnessCheckIns =
        await _wellnessRepo.getActiveCheckIns(accountId: currentAccountId);
    final queue = await _syncRepo.getQueue(accountId: currentAccountId);
    _updateQueueStatusMessage(queue);
    await _reconcileGamification(recordHighlight: false);
    notifyListeners();
    unawaited(syncNow());
    return saved;
  }

  /// Starts a planned workout with optional user-confirmed intensity reduction
  /// (never mutates the underlying [TrainingPlan]).
  Future<ActiveWorkoutState> startPlannedWorkoutWithRecoveryAdjustment(
    PlannedWorkout pw, {
    bool reduceSets = false,
  }) async {
    _activePlannedWorkoutId = pw.id;
    final adjustedExercises = reduceSets
        ? pw.exercises
            .map((e) => e.copyWith(targetSets: (e.targetSets - 1).clamp(1, 5)))
            .toList()
        : pw.exercises;
    return startWorkout(
      title: reduceSets ? '${pw.title} (Nhẹ hơn)' : pw.title,
      category: pw.category,
      notes: pw.guidance,
      exercises: adjustedExercises,
    );
  }

  // --- GĐ6 FitTrack Assistant ---

  AssistantUserContext buildAssistantContext({DateTime? nowOverride}) {
    return _assistantContextBuilder.build(
      accountId: currentAccountId,
      trainingProfile: trainingProfile,
      currentPlan: currentPlan,
      activeWorkout: activeWorkout,
      sessions: sessions,
      metrics: metrics,
      sleepRecords: sleepRecords,
      wellnessCheckIns: wellnessCheckIns,
      exercises: exercises,
      weeklyGoal: weeklyGoal,
      gamification: gamificationState,
      nowOverride: nowOverride,
    );
  }

  List<String> getAssistantSuggestedQuestions({String? currentScreen}) {
    return _assistantEngine.buildSuggestedQuestions(
      buildAssistantContext(),
      currentScreen: currentScreen,
    );
  }

  Future<AssistantMessage> sendAssistantMessage(
    String query, {
    DateTime? nowOverride,
  }) async {
    final trimmed = query.trim();
    final now = (nowOverride ?? DateTime.now()).toUtc();
    final userMsg = AssistantMessage(
      id: const Uuid().v4(),
      role: AssistantMessageRole.user,
      content: trimmed,
      timestamp: now,
    );
    final ctx = buildAssistantContext(nowOverride: nowOverride);
    final response = _assistantEngine.respond(
      trimmed,
      ctx,
      nowOverride: nowOverride,
    );
    final assistantMsg = AssistantMessage(
      id: const Uuid().v4(),
      role: AssistantMessageRole.assistant,
      content: response.text,
      timestamp: now.add(const Duration(milliseconds: 1)),
      intent: response.intent,
      title: response.title,
      reason: response.reason,
      evidence: response.evidence,
      suggestions: response.suggestions,
      actions: response.actions,
      isSafetyBlocked: response.isSafetyBlocked,
    );

    assistantMessages = [...assistantMessages, userMsg, assistantMsg];
    await _store.saveAssistantMessages(
      assistantMessages,
      accountId: currentAccountId,
    );
    notifyListeners();
    return assistantMsg;
  }

  Future<void> clearAssistantHistory() async {
    assistantMessages = [];
    await _store.clearAssistantMessages(accountId: currentAccountId);
    notifyListeners();
  }

  // --- GĐ7 Gamification & Smart Notifications ---

  List<AchievementProgress> get achievementProgressList {
    return _gamificationEngine.buildAchievementProgressList(
      unlockedMap: gamificationState.unlockedAchievements,
      completedSessions: completedSessions,
      longestStreak: gamificationState.profile.longestStreak,
      personalRecordsCount: gamificationState.personalRecords.length,
    );
  }

  void clearGamificationHighlight() {
    lastGamificationHighlight = null;
    notifyListeners();
  }

  Future<void> _reconcileGamification({bool recordHighlight = false}) async {
    final result = _gamificationEngine.reconcile(
      currentState: gamificationState,
      sessions: sessions,
      sleepRecords: sleepRecords,
      checkIns: wellnessCheckIns,
      weeklyGoal: weeklyGoal,
    );
    gamificationState = result.state;
    if (recordHighlight && result.hasHighlights) {
      lastGamificationHighlight = result;
    }
    await _store.saveGamificationState(
      gamificationState,
      accountId: currentAccountId,
    );
    await smartNotifications.syncSchedules(buildNotificationContext());
  }

  Future<void> joinChallenge(String challengeId) async {
    gamificationState =
        _gamificationEngine.joinChallenge(gamificationState, challengeId);
    await _reconcileGamification(recordHighlight: true);
    notifyListeners();
  }

  Future<void> leaveChallenge(String challengeId) async {
    gamificationState =
        _gamificationEngine.leaveChallenge(gamificationState, challengeId);
    await _store.saveGamificationState(
      gamificationState,
      accountId: currentAccountId,
    );
    notifyListeners();
  }

  NotificationContext buildNotificationContext() {
    final todayStr = DateTimeUtils.toVietnamDateString(DateTime.now());
    final completedToday = completedSessions.any(
      (s) => DateTimeUtils.toVietnamDateString(s.startedAt) == todayStr,
    );
    final activeChallenges = gamificationState.challenges
        .where((c) => c.status == ChallengeStatus.active)
        .toList();
    return NotificationContext(
      todaySchedule: todaysPlannedWorkout,
      completedToday: completedToday,
      weeklyGoal: weeklyGoal,
      weeklyProgress: sessionsThisWeek,
      activeChallenges: activeChallenges,
      hasSleepToday: sleepRecords.any((r) => !r.isDeleted && r.date == todayStr),
      hasCheckInToday:
          wellnessCheckIns.any((c) => !c.isDeleted && c.date == todayStr),
      recoveryStatus: todaysRecoveryAssessment.status,
      lastWorkoutAt:
          completedSessions.isNotEmpty ? completedSessions.first.startedAt : null,
      preferences: notificationPrefs,
      history: notificationHistory,
      platformSupported: smartNotifications.isSupportedPlatform,
    );
  }

  Future<void> _notifyWorkoutCompleted(WorkoutSession session) async {
    final decision = _notificationRuleEngine.evaluateWorkoutCompletion(
      buildNotificationContext(),
      sessionId: session.id,
      sessionTitle: session.title,
    );
    if (decision == null) return;
    notificationHistory = await smartNotifications.dispatchDecisions(
      [decision],
      notificationHistory,
    );
    await _store.saveNotificationHistory(
      notificationHistory,
      accountId: currentAccountId,
    );
  }

  Future<void> updateNotificationPreferences(
    NotificationPreferences next, {
    bool requestNativePermission = false,
  }) async {
    var updated = next;
    if (requestNativePermission && next.masterEnabled) {
      final granted = await smartNotifications.requestPermission();
      updated = next.copyWith(permissionGranted: granted);
    }
    notificationPrefs = updated;
    await _store.saveNotificationPreferences(
      notificationPrefs,
      accountId: currentAccountId,
    );
    await smartNotifications.syncSchedules(buildNotificationContext());
    notifyListeners();
  }

  Future<bool> sendTestNotification() async {
    final ok = await smartNotifications.sendTestNotification(notificationPrefs);
    if (ok && !notificationPrefs.permissionGranted) {
      notificationPrefs = notificationPrefs.copyWith(permissionGranted: true);
      await _store.saveNotificationPreferences(
        notificationPrefs,
        accountId: currentAccountId,
      );
      notifyListeners();
    }
    return ok;
  }
}
