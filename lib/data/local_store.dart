import 'dart:async';
import 'dart:convert';
import 'package:shared_preferences/shared_preferences.dart';
import '../core/app_exceptions.dart';
import '../models/assistant_models.dart';
import '../models/fitness_models.dart';
import '../models/gamification_models.dart';
import '../models/recovery_models.dart';
import '../models/sync_models.dart';
import '../models/training_plan_models.dart';

class LocalStore {
  static const int currentStorageVersion = 2;
  static const String storageVersionKey = 'fittrack_storage_version';
  static const String legacyNamespace = 'legacy';
  static const String guestNamespace = 'guest';

  // Legacy v1 keys
  static const _v1SessionsKey = 'fittrack_sessions_v1';
  static const _v1MetricsKey = 'fittrack_metrics_v1';
  static const _v1GoalKey = 'fittrack_weekly_goal_v1';
  static const _v1NameKey = 'fittrack_user_name_v1';
  static const _v1PendingKey = 'fittrack_pending_sync_v1';
  static const _v1ReminderKey = 'fittrack_reminder_enabled_v1';
  static const _v1PlannedDaysKey = 'fittrack_planned_weekdays_v1';

  final Future<SharedPreferences> Function() _prefsProvider;
  Future<void> _writeLock = Future.value();
  String? lastMigrationError;

  LocalStore({Future<SharedPreferences> Function()? prefsProvider})
      : _prefsProvider = prefsProvider ?? SharedPreferences.getInstance;

  /// Serializes read-modify-write operations to prevent async overwrite races.
  Future<T> _synchronized<T>(Future<T> Function() action) {
    final completer = Completer<T>();
    _writeLock = _writeLock.then((_) async {
      try {
        final result = await action();
        completer.complete(result);
      } catch (e, st) {
        completer.completeError(e, st);
      }
    });
    return completer.future;
  }

  String _ns(String? accountId) {
    final clean = accountId?.trim() ?? '';
    return clean.isEmpty ? guestNamespace : clean;
  }

  String _key(String? accountId, String suffix) =>
      'fittrack_u_${_ns(accountId)}_$suffix';

  /// Runs storage version check and safe migration from v1 to v2.
  Future<void> ensureInitialized() async {
    await _synchronized(() async {
      final prefs = await _prefsProvider();
      final version = prefs.getInt(storageVersionKey) ?? 1;
      if (version >= currentStorageVersion) return;

      try {
        await _migrateV1ToV2(prefs);
        await prefs.setInt(storageVersionKey, currentStorageVersion);
        lastMigrationError = null;
      } catch (e) {
        // Keep original v1 data intact and record failure without marking migrated.
        lastMigrationError = e.toString();
        throw const StorageException(
          'Không thể nâng cấp dữ liệu lưu trữ cục bộ. Dữ liệu gốc vẫn được giữ nguyên.',
        );
      }
    });
  }

  Future<void> _migrateV1ToV2(SharedPreferences prefs) async {
    final hasV1Sessions = prefs.containsKey(_v1SessionsKey);
    final hasV1Metrics = prefs.containsKey(_v1MetricsKey);
    final hasV1Pending = prefs.containsKey(_v1PendingKey);
    final hasV1Goal = prefs.containsKey(_v1GoalKey);
    final hasV1Name = prefs.containsKey(_v1NameKey);
    final hasV1Reminder = prefs.containsKey(_v1ReminderKey);
    final hasV1PlannedDays = prefs.containsKey(_v1PlannedDaysKey);

    final hasAnyV1 = hasV1Sessions ||
        hasV1Metrics ||
        hasV1Pending ||
        hasV1Goal ||
        hasV1Name ||
        hasV1Reminder ||
        hasV1PlannedDays;

    if (!hasAnyV1) return;

    // Copy v1 data into isolated `legacy` namespace without deleting v1 originals.
    if (hasV1Sessions) {
      final raw = prefs.getString(_v1SessionsKey);
      if (raw != null) {
        final decoded = _safeDecodeList(raw);
        final migrated = decoded
            .map((e) => WorkoutSession.fromJson(
                  e,
                  defaultAccountId: legacyNamespace,
                ).toJson())
            .toList();
        await prefs.setString(
          _key(legacyNamespace, 'sessions'),
          jsonEncode(migrated),
        );
      }
    }

    if (hasV1Metrics) {
      final raw = prefs.getString(_v1MetricsKey);
      if (raw != null) {
        final decoded = _safeDecodeList(raw);
        final migrated = decoded
            .map((e) => HealthMetric.fromJson(
                  e,
                  defaultAccountId: legacyNamespace,
                ).toJson())
            .toList();
        await prefs.setString(
          _key(legacyNamespace, 'metrics'),
          jsonEncode(migrated),
        );
      }
    }

    if (hasV1Pending) {
      final raw = prefs.getString(_v1PendingKey);
      if (raw != null) {
        final decoded = _safeDecodeList(raw);
        final migrated = decoded
            .map((e) => SyncQueueItem.fromJson(
                  e,
                  defaultAccountId: legacyNamespace,
                ).toJson())
            .toList();
        await prefs.setString(
          _key(legacyNamespace, 'pending_sync'),
          jsonEncode(migrated),
        );
      }
    }

    if (hasV1Goal) {
      final goal = prefs.getInt(_v1GoalKey);
      if (goal != null) {
        await prefs.setInt(_key(legacyNamespace, 'weekly_goal'), goal);
      }
    }

    if (hasV1Name) {
      final name = prefs.getString(_v1NameKey);
      if (name != null) {
        await prefs.setString(_key(legacyNamespace, 'user_name'), name);
      }
    }

    if (hasV1Reminder) {
      final enabled = prefs.getBool(_v1ReminderKey);
      if (enabled != null) {
        await prefs.setBool(_key(legacyNamespace, 'reminder_enabled'), enabled);
      }
    }

    if (hasV1PlannedDays) {
      final days = prefs.getStringList(_v1PlannedDaysKey);
      if (days != null) {
        await prefs.setStringList(
          _key(legacyNamespace, 'planned_weekdays'),
          days,
        );
      }
    }
  }

  List<Map<String, dynamic>> _safeDecodeList(String raw) {
    final decoded = jsonDecode(raw);
    if (decoded is! List) {
      throw const FormatException('Dữ liệu JSON không phải danh sách hợp lệ.');
    }
    return decoded
        .whereType<Map>()
        .map((e) => Map<String, dynamic>.from(e))
        .toList();
  }

  Future<List<WorkoutSession>> getSessions({String? accountId}) async {
    final prefs = await _prefsProvider();
    final raw = prefs.getString(_key(accountId, 'sessions'));
    if (raw == null || raw.isEmpty) return [];
    try {
      return _safeDecodeList(raw)
          .map((e) => WorkoutSession.fromJson(e, defaultAccountId: _ns(accountId)))
          .toList();
    } catch (_) {
      return [];
    }
  }

  Future<void> saveSessions(
    List<WorkoutSession> sessions, {
    String? accountId,
  }) async {
    await _synchronized(() async {
      final prefs = await _prefsProvider();
      await prefs.setString(
        _key(accountId, 'sessions'),
        jsonEncode(sessions.map((e) => e.toJson()).toList()),
      );
    });
  }

  Future<List<HealthMetric>> getMetrics({String? accountId}) async {
    final prefs = await _prefsProvider();
    final raw = prefs.getString(_key(accountId, 'metrics'));
    if (raw == null || raw.isEmpty) return [];
    try {
      return _safeDecodeList(raw)
          .map((e) => HealthMetric.fromJson(e, defaultAccountId: _ns(accountId)))
          .toList();
    } catch (_) {
      return [];
    }
  }

  Future<void> saveMetrics(
    List<HealthMetric> metrics, {
    String? accountId,
  }) async {
    await _synchronized(() async {
      final prefs = await _prefsProvider();
      await prefs.setString(
        _key(accountId, 'metrics'),
        jsonEncode(metrics.map((e) => e.toJson()).toList()),
      );
    });
  }

  Future<List<SyncQueueItem>> getSyncQueue({String? accountId}) async {
    final prefs = await _prefsProvider();
    final raw = prefs.getString(_key(accountId, 'pending_sync'));
    if (raw == null || raw.isEmpty) return [];
    try {
      return _safeDecodeList(raw)
          .map((e) => SyncQueueItem.fromJson(e, defaultAccountId: _ns(accountId)))
          .toList();
    } catch (_) {
      return [];
    }
  }

  Future<void> saveSyncQueue(
    List<SyncQueueItem> items, {
    String? accountId,
  }) async {
    await _synchronized(() async {
      final prefs = await _prefsProvider();
      await prefs.setString(
        _key(accountId, 'pending_sync'),
        jsonEncode(items.map((e) => e.toJson()).toList()),
      );
    });
  }

  Future<void> mutateSyncQueue(
    FutureOr<List<SyncQueueItem>> Function(List<SyncQueueItem> current) mutator, {
    String? accountId,
  }) async {
    await _synchronized(() async {
      final prefs = await _prefsProvider();
      final key = _key(accountId, 'pending_sync');
      final raw = prefs.getString(key);
      var current = <SyncQueueItem>[];
      if (raw != null && raw.isNotEmpty) {
        try {
          current = _safeDecodeList(raw)
              .map((e) => SyncQueueItem.fromJson(e, defaultAccountId: _ns(accountId)))
              .toList();
        } catch (_) {
          current = <SyncQueueItem>[];
        }
      }
      final updated = await mutator(current);
      await prefs.setString(
        key,
        jsonEncode(updated.map((e) => e.toJson()).toList()),
      );
    });
  }

  Future<int> getWeeklyGoal({String? accountId}) async {
    final prefs = await _prefsProvider();
    return prefs.getInt(_key(accountId, 'weekly_goal')) ?? 3;
  }

  Future<void> saveWeeklyGoal(int value, {String? accountId}) async {
    await _synchronized(() async {
      final prefs = await _prefsProvider();
      await prefs.setInt(_key(accountId, 'weekly_goal'), value);
    });
  }

  Future<List<int>> getPlannedWeekdays({String? accountId}) async {
    final prefs = await _prefsProvider();
    final values = prefs.getStringList(_key(accountId, 'planned_weekdays'));
    if (values == null) return [1, 3, 5];
    final parsed = <int>[];
    for (final v in values) {
      final day = int.tryParse(v);
      if (day != null && day >= 1 && day <= 7) parsed.add(day);
    }
    return parsed;
  }

  Future<void> savePlannedWeekdays(
    List<int> days, {
    String? accountId,
  }) async {
    await _synchronized(() async {
      final prefs = await _prefsProvider();
      await prefs.setStringList(
        _key(accountId, 'planned_weekdays'),
        days.map((day) => day.toString()).toList(),
      );
    });
  }

  Future<String> getUserName({String? accountId}) async {
    final prefs = await _prefsProvider();
    return prefs.getString(_key(accountId, 'user_name')) ?? 'Bạn';
  }

  Future<void> saveUserName(String value, {String? accountId}) async {
    await _synchronized(() async {
      final prefs = await _prefsProvider();
      await prefs.setString(_key(accountId, 'user_name'), value);
    });
  }

  Future<bool> getReminderEnabled({String? accountId}) async {
    final prefs = await _prefsProvider();
    return prefs.getBool(_key(accountId, 'reminder_enabled')) ?? false;
  }

  Future<void> setReminderEnabled(bool value, {String? accountId}) async {
    await _synchronized(() async {
      final prefs = await _prefsProvider();
      await prefs.setBool(_key(accountId, 'reminder_enabled'), value);
    });
  }

  Future<List<WorkoutTemplate>> getTemplates({String? accountId}) async {
    final prefs = await _prefsProvider();
    final raw = prefs.getString(_key(accountId, 'templates'));
    if (raw == null || raw.isEmpty) return [];
    try {
      return _safeDecodeList(raw)
          .map((e) => WorkoutTemplate.fromJson(e, defaultAccountId: _ns(accountId)))
          .toList();
    } catch (_) {
      return [];
    }
  }

  Future<void> saveTemplates(
    List<WorkoutTemplate> templates, {
    String? accountId,
  }) async {
    await _synchronized(() async {
      final prefs = await _prefsProvider();
      await prefs.setString(
        _key(accountId, 'templates'),
        jsonEncode(templates.map((e) => e.toJson()).toList()),
      );
    });
  }

  Future<ActiveWorkoutState?> getActiveWorkout({String? accountId}) async {
    final prefs = await _prefsProvider();
    final raw = prefs.getString(_key(accountId, 'active_workout'));
    if (raw == null || raw.isEmpty) return null;
    try {
      final decoded = jsonDecode(raw);
      if (decoded is! Map) return null;
      return ActiveWorkoutState.fromJson(
        Map<String, dynamic>.from(decoded),
        defaultAccountId: _ns(accountId),
      );
    } catch (_) {
      return null;
    }
  }

  Future<void> saveActiveWorkout(
    ActiveWorkoutState? active, {
    String? accountId,
  }) async {
    await _synchronized(() async {
      final prefs = await _prefsProvider();
      final key = _key(accountId, 'active_workout');
      if (active == null) {
        await prefs.remove(key);
      } else {
        await prefs.setString(key, jsonEncode(active.toJson()));
      }
    });
  }

  Future<TrainingProfile?> getTrainingProfile({String? accountId}) async {
    final prefs = await _prefsProvider();
    final raw = prefs.getString(_key(accountId, 'training_profile'));
    if (raw == null || raw.isEmpty) return null;
    try {
      final decoded = jsonDecode(raw);
      if (decoded is! Map) return null;
      return TrainingProfile.fromJson(
        Map<String, dynamic>.from(decoded),
        defaultAccountId: _ns(accountId),
      );
    } catch (_) {
      return null;
    }
  }

  Future<void> saveTrainingProfile(
    TrainingProfile profile, {
    String? accountId,
  }) async {
    await _synchronized(() async {
      final prefs = await _prefsProvider();
      await prefs.setString(
        _key(accountId, 'training_profile'),
        jsonEncode(profile.toJson()),
      );
    });
  }

  Future<List<TrainingPlan>> getTrainingPlans({String? accountId}) async {
    final prefs = await _prefsProvider();
    final raw = prefs.getString(_key(accountId, 'training_plans'));
    if (raw == null || raw.isEmpty) return [];
    try {
      return _safeDecodeList(raw)
          .map((e) => TrainingPlan.fromJson(e, defaultAccountId: _ns(accountId)))
          .toList();
    } catch (_) {
      return [];
    }
  }

  Future<void> saveTrainingPlans(
    List<TrainingPlan> plans, {
    String? accountId,
  }) async {
    await _synchronized(() async {
      final prefs = await _prefsProvider();
      await prefs.setString(
        _key(accountId, 'training_plans'),
        jsonEncode(plans.map((e) => e.toJson()).toList()),
      );
    });
  }

  Future<List<PlanRecommendation>> getRecommendations({String? accountId}) async {
    final prefs = await _prefsProvider();
    final raw = prefs.getString(_key(accountId, 'plan_recommendations'));
    if (raw == null || raw.isEmpty) return [];
    try {
      return _safeDecodeList(raw)
          .map((e) => PlanRecommendation.fromJson(e))
          .toList();
    } catch (_) {
      return [];
    }
  }

  Future<void> saveRecommendations(
    List<PlanRecommendation> items, {
    String? accountId,
  }) async {
    await _synchronized(() async {
      final prefs = await _prefsProvider();
      await prefs.setString(
        _key(accountId, 'plan_recommendations'),
        jsonEncode(items.map((e) => e.toJson()).toList()),
      );
    });
  }

  Future<List<SleepRecord>> getSleepRecords({String? accountId}) async {
    final prefs = await _prefsProvider();
    final raw = prefs.getString(_key(accountId, 'sleep_records'));
    if (raw == null || raw.isEmpty) return [];
    try {
      return _safeDecodeList(raw)
          .map((e) => SleepRecord.fromJson(e, defaultAccountId: _ns(accountId)))
          .toList();
    } catch (_) {
      return [];
    }
  }

  Future<void> saveSleepRecords(
    List<SleepRecord> records, {
    String? accountId,
  }) async {
    await _synchronized(() async {
      final prefs = await _prefsProvider();
      await prefs.setString(
        _key(accountId, 'sleep_records'),
        jsonEncode(records.map((e) => e.toJson()).toList()),
      );
    });
  }

  Future<List<WellnessCheckIn>> getWellnessCheckIns({String? accountId}) async {
    final prefs = await _prefsProvider();
    final raw = prefs.getString(_key(accountId, 'wellness_checkins'));
    if (raw == null || raw.isEmpty) return [];
    try {
      return _safeDecodeList(raw)
          .map((e) =>
              WellnessCheckIn.fromJson(e, defaultAccountId: _ns(accountId)))
          .toList();
    } catch (_) {
      return [];
    }
  }

  Future<void> saveWellnessCheckIns(
    List<WellnessCheckIn> items, {
    String? accountId,
  }) async {
    await _synchronized(() async {
      final prefs = await _prefsProvider();
      await prefs.setString(
        _key(accountId, 'wellness_checkins'),
        jsonEncode(items.map((e) => e.toJson()).toList()),
      );
    });
  }

  static const int maxAssistantMessages = 100;

  Future<List<AssistantMessage>> getAssistantMessages({
    String? accountId,
  }) async {
    final prefs = await _prefsProvider();
    final raw = prefs.getString(_key(accountId, 'assistant_messages'));
    if (raw == null || raw.isEmpty) return [];
    try {
      return _safeDecodeList(raw).map(AssistantMessage.fromJson).toList();
    } catch (_) {
      return [];
    }
  }

  Future<void> saveAssistantMessages(
    List<AssistantMessage> messages, {
    String? accountId,
  }) async {
    await _synchronized(() async {
      final prefs = await _prefsProvider();
      final trimmed = messages.length > maxAssistantMessages
          ? messages.sublist(messages.length - maxAssistantMessages)
          : messages;
      await prefs.setString(
        _key(accountId, 'assistant_messages'),
        jsonEncode(trimmed.map((e) => e.toJson()).toList()),
      );
    });
  }

  Future<void> clearAssistantMessages({String? accountId}) async {
    await _synchronized(() async {
      final prefs = await _prefsProvider();
      await prefs.remove(_key(accountId, 'assistant_messages'));
    });
  }

  Future<GamificationState> getGamificationState({String? accountId}) async {
    final prefs = await _prefsProvider();
    final raw = prefs.getString(_key(accountId, 'gamification_state'));
    if (raw == null || raw.isEmpty) return GamificationState.empty();
    try {
      final decoded = jsonDecode(raw);
      if (decoded is Map<String, dynamic>) {
        return GamificationState.fromJson(decoded);
      }
      if (decoded is Map) {
        return GamificationState.fromJson(Map<String, dynamic>.from(decoded));
      }
      return GamificationState.empty();
    } catch (_) {
      return GamificationState.empty();
    }
  }

  Future<void> saveGamificationState(
    GamificationState state, {
    String? accountId,
  }) async {
    await _synchronized(() async {
      final prefs = await _prefsProvider();
      await prefs.setString(
        _key(accountId, 'gamification_state'),
        jsonEncode(state.toJson()),
      );
    });
  }

  Future<NotificationPreferences> getNotificationPreferences({
    String? accountId,
  }) async {
    final prefs = await _prefsProvider();
    final raw = prefs.getString(_key(accountId, 'notification_prefs'));
    if (raw == null || raw.isEmpty) return const NotificationPreferences();
    try {
      final decoded = jsonDecode(raw);
      if (decoded is Map) {
        return NotificationPreferences.fromJson(
          Map<String, dynamic>.from(decoded),
        );
      }
      return const NotificationPreferences();
    } catch (_) {
      return const NotificationPreferences();
    }
  }

  Future<void> saveNotificationPreferences(
    NotificationPreferences preferences, {
    String? accountId,
  }) async {
    await _synchronized(() async {
      final prefs = await _prefsProvider();
      await prefs.setString(
        _key(accountId, 'notification_prefs'),
        jsonEncode(preferences.toJson()),
      );
    });
  }

  Future<List<NotificationHistoryEntry>> getNotificationHistory({
    String? accountId,
  }) async {
    final prefs = await _prefsProvider();
    final raw = prefs.getString(_key(accountId, 'notification_history'));
    if (raw == null || raw.isEmpty) return [];
    try {
      return _safeDecodeList(raw)
          .map(NotificationHistoryEntry.fromJson)
          .toList();
    } catch (_) {
      return [];
    }
  }

  Future<void> saveNotificationHistory(
    List<NotificationHistoryEntry> entries, {
    String? accountId,
  }) async {
    await _synchronized(() async {
      final prefs = await _prefsProvider();
      final trimmed = entries.length > 100
          ? entries.sublist(entries.length - 100)
          : entries;
      await prefs.setString(
        _key(accountId, 'notification_history'),
        jsonEncode(trimmed.map((e) => e.toJson()).toList()),
      );
    });
  }
}
