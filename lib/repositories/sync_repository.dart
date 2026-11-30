import 'dart:math';
import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:dio/dio.dart';
import '../core/app_exceptions.dart';
import '../data/local_store.dart';
import '../models/fitness_models.dart';
import '../models/recovery_models.dart';
import '../models/sync_models.dart';
import '../models/training_plan_models.dart';
import '../services/api_service.dart';

class SyncRepository {
  static const int maxBatchSize = 500;
  static const int maxRetryAttempts = 5;

  final LocalStore _store;
  final ApiService _api;
  final Future<List<ConnectivityResult>> Function() _checkConnectivity;

  SyncRepository({
    LocalStore? store,
    required ApiService api,
    Future<List<ConnectivityResult>> Function()? checkConnectivity,
  })  : _store = store ?? LocalStore(),
        _api = api,
        _checkConnectivity =
            checkConnectivity ?? (() => Connectivity().checkConnectivity());

  Future<List<SyncQueueItem>> getQueue({required String accountId}) {
    return _store.getSyncQueue(accountId: accountId);
  }

  Future<SyncSummary> syncAccount({
    required String accountId,
    DateTime? nowOverride,
  }) async {
    final now = (nowOverride ?? DateTime.now()).toUtc();
    final queue = await _store.getSyncQueue(accountId: accountId);

    // Connectivity signal alone does not guarantee API reachability.
    final connectivity = await _checkConnectivity();
    if (connectivity.contains(ConnectivityResult.none)) {
      return _buildSummary(
        queue,
        state: SyncStateStatus.offline,
        message: 'Đang ngoại tuyến – dữ liệu được lưu trên máy',
      );
    }

    if (_api.currentToken == null || _api.currentToken!.isEmpty) {
      return _buildSummary(
        queue,
        state: SyncStateStatus.authRequired,
        message: 'Cần đăng nhập để đồng bộ dữ liệu lên máy chủ',
      );
    }

    var syncedAny = false;

    try {
      while (true) {
        final latestQueue = await _store.getSyncQueue(accountId: accountId);
        final eligible = latestQueue
            .where((item) =>
                item.accountId == accountId && _isEligibleForAttempt(item, now))
            .take(maxBatchSize)
            .toList();

        if (eligible.isEmpty) break;

        final response = await _api.sync({
          'items': eligible.map((e) => e.toApiSyncItem()).toList(),
        });

        final processedResult = _parseSyncResponse(response, eligible);
        syncedAny = syncedAny || processedResult.acceptedQueueIds.isNotEmpty;

        await _applyBatchResult(
          accountId: accountId,
          eligible: eligible,
          result: processedResult,
          now: now,
        );

        if (processedResult.acceptedQueueIds.isEmpty) break;
      }

      final remoteWorkouts = await _api.fetchWorkouts(includeDeleted: true);
      await _mergeRemoteWorkouts(accountId, remoteWorkouts);

      final remoteMetrics = await _api.fetchMetrics(includeDeleted: true);
      await _mergeRemoteMetrics(accountId, remoteMetrics);

      try {
        final remoteProfile = await _api.fetchTrainingProfile();
        if (remoteProfile != null) {
          await _mergeRemoteProfile(accountId, remoteProfile);
        }
        final remotePlans = await _api.fetchTrainingPlans(includeDeleted: true);
        await _mergeRemotePlans(accountId, remotePlans);
        final remoteSleep = await _api.fetchSleepRecords(includeDeleted: true);
        await _mergeRemoteSleepRecords(accountId, remoteSleep);
        final remoteCheckIns =
            await _api.fetchWellnessCheckIns(includeDeleted: true);
        await _mergeRemoteCheckIns(accountId, remoteCheckIns);
      } on DioException catch (e) {
        if (e.response?.statusCode != 404) rethrow;
      }

      final remainingQueue = await _store.getSyncQueue(accountId: accountId);
      final failedCount =
          remainingQueue.where((q) => q.status == SyncQueueStatus.failed).length;
      final conflictCount = remainingQueue
          .where((q) => q.status == SyncQueueStatus.conflict)
          .length;
      final pendingCount = remainingQueue.length - failedCount - conflictCount;

      if (conflictCount > 0) {
        return SyncSummary(
          state: SyncStateStatus.failed,
          message: 'Có $conflictCount mục xung đột phiên bản cần kiểm tra',
          pendingCount: pendingCount,
          failedCount: failedCount,
          conflictCount: conflictCount,
          syncedAny: syncedAny,
        );
      }

      if (failedCount > 0) {
        return SyncSummary(
          state: SyncStateStatus.failed,
          message: 'Có $failedCount mục đồng bộ thất bại',
          pendingCount: pendingCount,
          failedCount: failedCount,
          syncedAny: syncedAny,
        );
      }

      if (pendingCount > 0) {
        return SyncSummary(
          state: SyncStateStatus.pending,
          message: 'Còn $pendingCount mục chờ đồng bộ',
          pendingCount: pendingCount,
          syncedAny: syncedAny,
        );
      }

      return SyncSummary(
        state: SyncStateStatus.synced,
        message: 'Dữ liệu đã đồng bộ',
        syncedAny: syncedAny,
      );
    } on DioException catch (e) {
      final appError = mapToAppException(e);
      if (appError is AuthenticationException) {
        return _buildSummary(
          await _store.getSyncQueue(accountId: accountId),
          state: SyncStateStatus.authRequired,
          message: 'Phiên đăng nhập hết hạn – vui lòng đăng nhập lại',
          syncedAny: syncedAny,
        );
      }

      if (appError is ValidationException) {
        await _markPendingValidationError(accountId, appError.message, now);
        return _buildSummary(
          await _store.getSyncQueue(accountId: accountId),
          state: SyncStateStatus.failed,
          message: appError.message,
          syncedAny: syncedAny,
        );
      }

      await _recordRetryAttempt(accountId, appError.message, now);
      return _buildSummary(
        await _store.getSyncQueue(accountId: accountId),
        state: SyncStateStatus.offline,
        message: 'Chưa thể đồng bộ – sẽ thử lại sau',
        syncedAny: syncedAny,
      );
    } catch (_) {
      await _recordRetryAttempt(
        accountId,
        'Lỗi không xác định khi đồng bộ',
        now,
      );
      return _buildSummary(
        await _store.getSyncQueue(accountId: accountId),
        state: SyncStateStatus.failed,
        message: 'Chưa thể đồng bộ – sẽ thử lại sau',
        syncedAny: syncedAny,
      );
    }
  }

  bool _isEligibleForAttempt(SyncQueueItem item, DateTime now) {
    if (item.status == SyncQueueStatus.failed ||
        item.status == SyncQueueStatus.conflict) {
      return false;
    }
    if (item.retryCount <= 0 || item.lastAttemptAt == null) return true;
    final backoffSeconds = min(300, pow(2, min(item.retryCount, 8)).toInt() * 2);
    final nextEligible =
        item.lastAttemptAt!.add(Duration(seconds: backoffSeconds));
    return !now.isBefore(nextEligible);
  }

  _ParsedSyncResponse _parseSyncResponse(
    Map<String, dynamic> response,
    List<SyncQueueItem> sentBatch,
  ) {
    final acceptedQueueIds = <String>{};
    final rejectedMap = <String, String>{};
    final conflictIds = <String>{};

    if (response['acceptedIds'] is List) {
      for (final id in response['acceptedIds'] as List) {
        acceptedQueueIds.add(id.toString());
      }
    }
    if (response['rejected'] is List) {
      for (final entry in response['rejected'] as List) {
        if (entry is Map) {
          final qId = entry['queueId']?.toString();
          if (qId != null) {
            rejectedMap[qId] =
                (entry['error'] ?? 'Dữ liệu bị từ chối').toString();
          }
        }
      }
    }
    if (response['conflicts'] is List) {
      for (final entry in response['conflicts'] as List) {
        if (entry is Map && entry['queueId'] != null) {
          conflictIds.add(entry['queueId'].toString());
        } else if (entry != null) {
          conflictIds.add(entry.toString());
        }
      }
    }

    // Backward compatibility with legacy response: {'accepted': N}
    if (!response.containsKey('acceptedIds') &&
        !response.containsKey('rejected') &&
        !response.containsKey('conflicts')) {
      final acceptedCount = (response['accepted'] as num?)?.toInt() ?? 0;
      if (acceptedCount >= sentBatch.length) {
        acceptedQueueIds.addAll(sentBatch.map((e) => e.queueId));
      }
    }

    return _ParsedSyncResponse(
      acceptedQueueIds: acceptedQueueIds,
      rejectedErrors: rejectedMap,
      conflictQueueIds: conflictIds,
    );
  }

  Future<void> _applyBatchResult({
    required String accountId,
    required List<SyncQueueItem> eligible,
    required _ParsedSyncResponse result,
    required DateTime now,
  }) async {
    final acceptedEntityIds = <String>{};
    final conflictEntityIds = <String>{};
    final failedEntityIds = <String>{};

    for (final item in eligible) {
      if (result.acceptedQueueIds.contains(item.queueId)) {
        acceptedEntityIds.add('${item.entityType}:${item.entityId}');
      } else if (result.conflictQueueIds.contains(item.queueId)) {
        conflictEntityIds.add('${item.entityType}:${item.entityId}');
      } else if (result.rejectedErrors.containsKey(item.queueId)) {
        failedEntityIds.add('${item.entityType}:${item.entityId}');
      }
    }

    await _store.mutateSyncQueue((latest) {
      final updated = <SyncQueueItem>[];
      for (final item in latest) {
        if (result.acceptedQueueIds.contains(item.queueId)) {
          continue;
        }
        if (result.conflictQueueIds.contains(item.queueId)) {
          updated.add(item.copyWith(
            status: SyncQueueStatus.conflict,
            lastAttemptAt: now,
            lastError: 'Xung đột phiên bản với máy chủ',
          ));
          continue;
        }
        if (result.rejectedErrors.containsKey(item.queueId)) {
          updated.add(item.copyWith(
            status: SyncQueueStatus.failed,
            lastAttemptAt: now,
            lastError: result.rejectedErrors[item.queueId],
          ));
          continue;
        }
        updated.add(item);
      }
      return updated;
    }, accountId: accountId);

    if (acceptedEntityIds.isNotEmpty ||
        conflictEntityIds.isNotEmpty ||
        failedEntityIds.isNotEmpty) {
      final sessions = await _store.getSessions(accountId: accountId);
      var sessionsChanged = false;
      for (var i = 0; i < sessions.length; i++) {
        final key = 'workout:${sessions[i].id}';
        if (acceptedEntityIds.contains(key)) {
          sessions[i] = sessions[i].copyWith(syncStatus: SyncStatus.synced);
          sessionsChanged = true;
        } else if (conflictEntityIds.contains(key)) {
          sessions[i] = sessions[i].copyWith(syncStatus: SyncStatus.conflict);
          sessionsChanged = true;
        } else if (failedEntityIds.contains(key)) {
          sessions[i] = sessions[i].copyWith(syncStatus: SyncStatus.failed);
          sessionsChanged = true;
        }
      }
      if (sessionsChanged) {
        await _store.saveSessions(sessions, accountId: accountId);
      }

      final metrics = await _store.getMetrics(accountId: accountId);
      var metricsChanged = false;
      for (var i = 0; i < metrics.length; i++) {
        final key = 'metric:${metrics[i].id}';
        if (acceptedEntityIds.contains(key)) {
          metrics[i] = metrics[i].copyWith(syncStatus: SyncStatus.synced);
          metricsChanged = true;
        } else if (conflictEntityIds.contains(key)) {
          metrics[i] = metrics[i].copyWith(syncStatus: SyncStatus.conflict);
          metricsChanged = true;
        } else if (failedEntityIds.contains(key)) {
          metrics[i] = metrics[i].copyWith(syncStatus: SyncStatus.failed);
          metricsChanged = true;
        }
      }
      if (metricsChanged) {
        await _store.saveMetrics(metrics, accountId: accountId);
      }
    }
  }

  Future<void> _markPendingValidationError(
    String accountId,
    String errorMessage,
    DateTime now,
  ) async {
    await _store.mutateSyncQueue((latest) {
      var marked = 0;
      return latest.map((item) {
        if (item.status == SyncQueueStatus.pending && marked < maxBatchSize) {
          marked++;
          return item.copyWith(
            status: SyncQueueStatus.failed,
            lastAttemptAt: now,
            lastError: errorMessage,
          );
        }
        return item;
      }).toList();
    }, accountId: accountId);
  }

  Future<void> _recordRetryAttempt(
    String accountId,
    String errorMessage,
    DateTime now,
  ) async {
    await _store.mutateSyncQueue((latest) {
      return latest.map((item) {
        if (item.status != SyncQueueStatus.pending) return item;
        final nextRetry = item.retryCount + 1;
        return item.copyWith(
          retryCount: nextRetry,
          lastAttemptAt: now,
          lastError: errorMessage,
          status: nextRetry >= maxRetryAttempts
              ? SyncQueueStatus.failed
              : SyncQueueStatus.pending,
        );
      }).toList();
    }, accountId: accountId);
  }

  Future<void> _mergeRemoteWorkouts(
    String accountId,
    List<Map<String, dynamic>> remoteRows,
  ) async {
    final localList = await _store.getSessions(accountId: accountId);
    final map = <String, WorkoutSession>{for (final s in localList) s.id: s};

    for (final row in remoteRows) {
      final remote = WorkoutSession.fromJson(
        row,
        defaultAccountId: accountId,
      ).copyWith(accountId: accountId, syncStatus: SyncStatus.synced);
      if (remote.id.isEmpty) continue;

      final local = map[remote.id];
      if (local == null) {
        map[remote.id] = remote;
        continue;
      }

      if (local.syncStatus == SyncStatus.pending ||
          local.syncStatus == SyncStatus.conflict) {
        if (local.updatedAt.isAfter(remote.updatedAt) ||
            local.version > remote.version) {
          continue;
        }
        if (remote.updatedAt.isAfter(local.updatedAt)) {
          map[remote.id] = local.copyWith(syncStatus: SyncStatus.conflict);
          continue;
        }
      }

      if (remote.version > local.version ||
          (remote.version == local.version &&
              !remote.updatedAt.isBefore(local.updatedAt))) {
        map[remote.id] = remote;
      }
    }

    final merged = map.values.toList()
      ..sort((a, b) => b.startedAt.compareTo(a.startedAt));
    await _store.saveSessions(merged, accountId: accountId);
  }

  Future<void> _mergeRemoteMetrics(
    String accountId,
    List<Map<String, dynamic>> remoteRows,
  ) async {
    final localList = await _store.getMetrics(accountId: accountId);
    final map = <String, HealthMetric>{for (final m in localList) m.id: m};

    for (final row in remoteRows) {
      final remote = HealthMetric.fromJson(
        row,
        defaultAccountId: accountId,
      ).copyWith(accountId: accountId, syncStatus: SyncStatus.synced);
      if (remote.id.isEmpty) continue;

      final local = map[remote.id];
      if (local == null) {
        map[remote.id] = remote;
        continue;
      }

      if (local.syncStatus == SyncStatus.pending ||
          local.syncStatus == SyncStatus.conflict) {
        if (local.updatedAt.isAfter(remote.updatedAt) ||
            local.version > remote.version) {
          continue;
        }
        if (remote.updatedAt.isAfter(local.updatedAt)) {
          map[remote.id] = local.copyWith(syncStatus: SyncStatus.conflict);
          continue;
        }
      }

      if (remote.version > local.version ||
          (remote.version == local.version &&
              !remote.updatedAt.isBefore(local.updatedAt))) {
        map[remote.id] = remote;
      }
    }

    final merged = map.values.toList()
      ..sort((a, b) => b.recordedAt.compareTo(a.recordedAt));
    await _store.saveMetrics(merged, accountId: accountId);
  }

  Future<void> _mergeRemoteProfile(
    String accountId,
    Map<String, dynamic> row,
  ) async {
    final remote = TrainingProfile.fromJson(
      row,
      defaultAccountId: accountId,
    ).copyWith(accountId: accountId, syncStatus: SyncStatus.synced);
    if (remote.id.isEmpty) return;

    final local = await _store.getTrainingProfile(accountId: accountId);
    if (local == null) {
      await _store.saveTrainingProfile(remote, accountId: accountId);
      return;
    }
    if (local.syncStatus == SyncStatus.pending &&
        (local.updatedAt.isAfter(remote.updatedAt) ||
            local.version > remote.version)) {
      return;
    }
    if (remote.version > local.version ||
        (remote.version == local.version &&
            !remote.updatedAt.isBefore(local.updatedAt))) {
      await _store.saveTrainingProfile(remote, accountId: accountId);
    }
  }

  Future<void> _mergeRemotePlans(
    String accountId,
    List<Map<String, dynamic>> remoteRows,
  ) async {
    if (remoteRows.isEmpty) return;
    final localList = await _store.getTrainingPlans(accountId: accountId);
    final map = <String, TrainingPlan>{for (final p in localList) p.id: p};

    for (final row in remoteRows) {
      final remote = TrainingPlan.fromJson(
        row,
        defaultAccountId: accountId,
      ).copyWith(accountId: accountId, syncStatus: SyncStatus.synced);
      if (remote.id.isEmpty) continue;

      final local = map[remote.id];
      if (local == null) {
        map[remote.id] = remote;
        continue;
      }
      if (local.syncStatus == SyncStatus.pending &&
          (local.updatedAt.isAfter(remote.updatedAt) ||
              local.version > remote.version)) {
        continue;
      }
      if (remote.version > local.version ||
          (remote.version == local.version &&
              !remote.updatedAt.isBefore(local.updatedAt))) {
        map[remote.id] = remote;
      }
    }

    final merged = map.values.toList()
      ..sort((a, b) => b.updatedAt.compareTo(a.updatedAt));
    await _store.saveTrainingPlans(merged, accountId: accountId);
  }

  Future<void> _mergeRemoteSleepRecords(
    String accountId,
    List<Map<String, dynamic>> remoteRows,
  ) async {
    if (remoteRows.isEmpty) return;
    final localList = await _store.getSleepRecords(accountId: accountId);
    final map = <String, SleepRecord>{for (final r in localList) r.id: r};

    for (final row in remoteRows) {
      final remote = SleepRecord.fromJson(
        row,
        defaultAccountId: accountId,
      ).copyWith(accountId: accountId, syncStatus: SyncStatus.synced);
      if (remote.id.isEmpty) continue;

      final local = map[remote.id];
      if (local == null) {
        map[remote.id] = remote;
        continue;
      }
      if (local.syncStatus == SyncStatus.pending &&
          (local.updatedAt.isAfter(remote.updatedAt) ||
              local.version > remote.version)) {
        continue;
      }
      if (remote.version > local.version ||
          (remote.version == local.version &&
              !remote.updatedAt.isBefore(local.updatedAt))) {
        map[remote.id] = remote;
      }
    }

    final merged = map.values.toList()
      ..sort((a, b) => b.date.compareTo(a.date));
    await _store.saveSleepRecords(merged, accountId: accountId);
  }

  Future<void> _mergeRemoteCheckIns(
    String accountId,
    List<Map<String, dynamic>> remoteRows,
  ) async {
    if (remoteRows.isEmpty) return;
    final localList = await _store.getWellnessCheckIns(accountId: accountId);
    final map = <String, WellnessCheckIn>{for (final c in localList) c.id: c};

    for (final row in remoteRows) {
      final remote = WellnessCheckIn.fromJson(
        row,
        defaultAccountId: accountId,
      ).copyWith(accountId: accountId, syncStatus: SyncStatus.synced);
      if (remote.id.isEmpty) continue;

      final local = map[remote.id];
      if (local == null) {
        map[remote.id] = remote;
        continue;
      }
      if (local.syncStatus == SyncStatus.pending &&
          (local.updatedAt.isAfter(remote.updatedAt) ||
              local.version > remote.version)) {
        continue;
      }
      if (remote.version > local.version ||
          (remote.version == local.version &&
              !remote.updatedAt.isBefore(local.updatedAt))) {
        map[remote.id] = remote;
      }
    }

    final merged = map.values.toList()
      ..sort((a, b) => b.date.compareTo(a.date));
    await _store.saveWellnessCheckIns(merged, accountId: accountId);
  }

  SyncSummary _buildSummary(
    List<SyncQueueItem> queue, {
    required SyncStateStatus state,
    required String message,
    bool syncedAny = false,
  }) {
    final failedCount =
        queue.where((q) => q.status == SyncQueueStatus.failed).length;
    final conflictCount =
        queue.where((q) => q.status == SyncQueueStatus.conflict).length;
    final pendingCount = queue.length - failedCount - conflictCount;
    return SyncSummary(
      state: state,
      message: message,
      pendingCount: pendingCount,
      failedCount: failedCount,
      conflictCount: conflictCount,
      syncedAny: syncedAny,
    );
  }
}

class _ParsedSyncResponse {
  final Set<String> acceptedQueueIds;
  final Map<String, String> rejectedErrors;
  final Set<String> conflictQueueIds;

  const _ParsedSyncResponse({
    required this.acceptedQueueIds,
    required this.rejectedErrors,
    required this.conflictQueueIds,
  });
}
