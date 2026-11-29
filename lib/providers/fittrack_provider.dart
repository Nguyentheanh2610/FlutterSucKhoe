import 'dart:async';
import 'dart:convert';
import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:flutter/foundation.dart';
import 'package:uuid/uuid.dart';
import '../data/local_store.dart';
import '../models/fitness_models.dart';
import '../services/api_service.dart';
import '../services/notification_service.dart';

class FitTrackProvider extends ChangeNotifier {
  final LocalStore _store = LocalStore();
  final Uuid _uuid = const Uuid();
  final ApiService api = ApiService();
  final NotificationService notifications = NotificationService();
  StreamSubscription<List<ConnectivityResult>>? _connectivitySubscription;

  List<WorkoutSession> sessions = [];
  List<HealthMetric> metrics = [];
  List<int> plannedWeekdays = [1, 3, 5];
  int weeklyGoal = 3;
  String userName = 'Bạn';
  bool isLoaded = false;
  bool isSyncing = false;
  bool _syncRequested = false;
  bool reminderEnabled = false;
  String syncMessage = 'Chưa đồng bộ';

  final List<Exercise> exercises = const [
    Exercise(id: 'e1', name: 'Squat', category: 'Gym', muscleGroup: 'Chân'),
    Exercise(
        id: 'e2', name: 'Chống đẩy', category: 'Tập nhà', muscleGroup: 'Ngực'),
    Exercise(id: 'e3', name: 'Plank', category: 'HIIT', muscleGroup: 'Core'),
    Exercise(
        id: 'e4',
        name: 'Chạy bộ',
        category: 'Chạy bộ',
        muscleGroup: 'Tim mạch'),
    Exercise(
        id: 'e5', name: 'Đạp xe', category: 'Đạp xe', muscleGroup: 'Tim mạch'),
    Exercise(
        id: 'e6',
        name: 'Giãn cơ toàn thân',
        category: 'Mobility',
        muscleGroup: 'Toàn thân'),
  ];

  Future<void> load() async {
    sessions = await _store.getSessions();
    metrics = await _store.getMetrics();
    weeklyGoal = await _store.getWeeklyGoal();
    plannedWeekdays = await _store.getPlannedWeekdays();
    userName = await _store.getUserName();
    reminderEnabled = await _store.getReminderEnabled();
    if (reminderEnabled) {
      try {
        await notifications.initialize();
        await notifications.scheduleDailyReminder();
      } catch (_) {}
    }
    isLoaded = true;
    _connectivitySubscription ??=
        Connectivity().onConnectivityChanged.listen((results) {
      if (!results.contains(ConnectivityResult.none)) syncNow();
    });
    notifyListeners();
  }

  Future<void> addSession({
    required String title,
    required String category,
    required int durationMinutes,
    required List<SetLog> sets,
  }) async {
    final now = DateTime.now();
    final session = WorkoutSession(
      id: _uuid.v4(),
      title: title,
      category: category,
      startedAt: now.subtract(Duration(minutes: durationMinutes)),
      endedAt: now,
      durationMinutes: durationMinutes,
      sets: sets,
    );
    sessions.insert(0, session);
    await _store.saveSessions(sessions);
    await _queueSync({'type': 'workout', 'data': session.toJson()});
    notifyListeners();
    unawaited(syncNow());
  }

  Future<void> addMetric(String type, double value, String unit) async {
    final metric = HealthMetric(
        id: _uuid.v4(),
        type: type,
        value: value,
        unit: unit,
        recordedAt: DateTime.now());
    metrics.insert(0, metric);
    await _store.saveMetrics(metrics);
    await _queueSync({'type': 'metric', 'data': metric.toJson()});
    notifyListeners();
    unawaited(syncNow());
  }

  Future<void> updateSession(WorkoutSession updated) async {
    final index = sessions.indexWhere((session) => session.id == updated.id);
    if (index < 0) return;
    sessions[index] = updated;
    sessions.sort((a, b) => b.startedAt.compareTo(a.startedAt));
    await _store.saveSessions(sessions);
    await _queueSync({'type': 'workout', 'data': updated.toJson()});
    notifyListeners();
    unawaited(syncNow());
  }

  Future<void> updateMetric(HealthMetric updated) async {
    final index = metrics.indexWhere((metric) => metric.id == updated.id);
    if (index < 0) return;
    metrics[index] = updated;
    metrics.sort((a, b) => b.recordedAt.compareTo(a.recordedAt));
    await _store.saveMetrics(metrics);
    await _queueSync({'type': 'metric', 'data': updated.toJson()});
    notifyListeners();
    unawaited(syncNow());
  }

  Future<void> updateGoal(int value) async {
    weeklyGoal = value;
    await _store.saveWeeklyGoal(value);
    notifyListeners();
  }

  Future<void> updatePlannedWeekdays(List<int> days) async {
    plannedWeekdays = days.toSet().toList()..sort();
    await _store.savePlannedWeekdays(plannedWeekdays);
    notifyListeners();
  }

  Future<void> updateName(String value) async {
    userName = value.trim().isEmpty ? 'Bạn' : value.trim();
    await _store.saveUserName(userName);
    notifyListeners();
  }

  Future<void> _queueSync(Map<String, dynamic> item) async {
    final pending = await _store.getPendingSync();
    pending.add(item);
    await _store.savePendingSync(pending);
    syncMessage = 'Có ${pending.length} mục chờ đồng bộ';
  }

  Future<void> syncNow() async {
    if (isSyncing) {
      _syncRequested = true;
      return;
    }
    isSyncing = true;
    notifyListeners();
    var syncedPendingItems = false;
    try {
      final connection = await Connectivity().checkConnectivity();
      if (connection.contains(ConnectivityResult.none)) {
        syncMessage = 'Đang ngoại tuyến – dữ liệu được lưu trên máy';
        return;
      }

      while (true) {
        final pendingBatch = (await _store.getPendingSync()).take(500).toList();
        if (pendingBatch.isEmpty) break;

        await api.sync({'items': pendingBatch});
        syncedPendingItems = true;
        // Preserve newer edits to the same record that arrived during the request.
        final sentSnapshots = pendingBatch.map(jsonEncode).toSet();
        final latestQueue = await _store.getPendingSync();
        latestQueue.removeWhere((item) => sentSnapshots.contains(jsonEncode(item)));
        await _store.savePendingSync(latestQueue);
      }

      // Tải dữ liệu từ máy chủ và hợp nhất với bản lưu trên thiết bị.
      final remoteWorkouts = await api.fetchWorkouts();
      final workoutMap = {for (final item in sessions) item.id: item};
      for (final row in remoteWorkouts) {
        final normalized = <String, dynamic>{
          'id': row['client_id'],
          'title': row['title'],
          'category': row['category'],
          'startedAt': row['started_at'],
          'endedAt': row['ended_at'],
          'durationMinutes': row['duration_minutes'] ?? 0,
          'sets': row['sets'] ?? [],
        };
        final item = WorkoutSession.fromJson(normalized);
        workoutMap[item.id] = item;
      }
      sessions = workoutMap.values.toList()
        ..sort((a, b) => b.startedAt.compareTo(a.startedAt));
      await _store.saveSessions(sessions);

      final remoteMetrics = await api.fetchMetrics();
      final metricMap = {for (final item in metrics) item.id: item};
      for (final row in remoteMetrics) {
        final item = HealthMetric.fromJson({
          'id': row['client_id'],
          'type': row['type'],
          'value': row['value'],
          'unit': row['unit'],
          'recordedAt': row['recorded_at'],
        });
        metricMap[item.id] = item;
      }
      metrics = metricMap.values.toList()
        ..sort((a, b) => b.recordedAt.compareTo(a.recordedAt));
      await _store.saveMetrics(metrics);

      final remaining = await _store.getPendingSync();
      syncMessage = remaining.isEmpty
          ? 'Dữ liệu đã đồng bộ'
          : 'Còn ${remaining.length} mục chờ đồng bộ';
      if (syncedPendingItems) await notifications.showSyncDone();
    } catch (_) {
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
    await _store.setReminderEnabled(enabled);
    await notifications.initialize();
    if (enabled) {
      await notifications.scheduleDailyReminder();
    } else {
      await notifications.cancelReminder();
    }
    notifyListeners();
  }

  @override
  void dispose() {
    _connectivitySubscription?.cancel();
    super.dispose();
  }

  int get sessionsThisWeek {
    final now = DateTime.now();
    final start = DateTime(now.year, now.month, now.day)
        .subtract(Duration(days: now.weekday - 1));
    return sessions.where((s) => s.startedAt.isAfter(start)).length;
  }

  int get totalMinutes =>
      sessions.fold(0, (sum, item) => sum + item.durationMinutes);

  double? get latestWeight {
    final item = metrics.where((m) => m.type == 'Cân nặng').firstOrNull;
    return item?.value;
  }
}
