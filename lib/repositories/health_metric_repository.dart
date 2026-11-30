import 'package:uuid/uuid.dart';
import '../data/local_store.dart';
import '../models/fitness_models.dart';
import '../models/sync_models.dart';

class HealthMetricRepository {
  final LocalStore _store;
  final Uuid _uuid;

  HealthMetricRepository({LocalStore? store, Uuid? uuid})
      : _store = store ?? LocalStore(),
        _uuid = uuid ?? const Uuid();

  Future<List<HealthMetric>> getActiveMetrics({String? accountId}) async {
    final all = await _store.getMetrics(accountId: accountId);
    final active = all.where((m) => !m.isDeleted).toList()
      ..sort((a, b) => b.recordedAt.compareTo(a.recordedAt));
    return active;
  }

  Future<HealthMetric> createMetric({
    required String accountId,
    required String type,
    required double value,
    required String unit,
    DateTime? nowOverride,
  }) async {
    final now = (nowOverride ?? DateTime.now()).toUtc();
    final metric = HealthMetric(
      id: _uuid.v4(),
      accountId: accountId,
      type: type,
      value: value,
      unit: unit,
      recordedAt: now,
      createdAt: now,
      updatedAt: now,
      syncStatus: SyncStatus.pending,
      version: 1,
    );

    final all = await _store.getMetrics(accountId: accountId);
    all.insert(0, metric);
    all.sort((a, b) => b.recordedAt.compareTo(a.recordedAt));
    await _store.saveMetrics(all, accountId: accountId);

    await _enqueue(accountId, metric, SyncOperation.create, now);
    return metric;
  }

  Future<HealthMetric?> updateMetric({
    required String accountId,
    required HealthMetric updated,
    DateTime? nowOverride,
  }) async {
    final all = await _store.getMetrics(accountId: accountId);
    final index = all.indexWhere((m) => m.id == updated.id);
    if (index < 0) return null;

    final existing = all[index];
    final now = (nowOverride ?? DateTime.now()).toUtc();
    final next = updated.copyWith(
      accountId: accountId,
      createdAt: existing.createdAt,
      updatedAt: now,
      syncStatus: SyncStatus.pending,
      version: existing.version + 1,
    );

    all[index] = next;
    all.sort((a, b) => b.recordedAt.compareTo(a.recordedAt));
    await _store.saveMetrics(all, accountId: accountId);

    await _enqueue(accountId, next, SyncOperation.update, now);
    return next;
  }

  Future<HealthMetric?> softDeleteMetric({
    required String accountId,
    required String metricId,
    DateTime? nowOverride,
  }) async {
    final all = await _store.getMetrics(accountId: accountId);
    final index = all.indexWhere((m) => m.id == metricId);
    if (index < 0) return null;

    final existing = all[index];
    final now = (nowOverride ?? DateTime.now()).toUtc();
    final deleted = existing.copyWith(
      accountId: accountId,
      updatedAt: now,
      deletedAt: now,
      syncStatus: SyncStatus.pending,
      version: existing.version + 1,
    );

    all[index] = deleted;
    await _store.saveMetrics(all, accountId: accountId);
    await _enqueue(accountId, deleted, SyncOperation.delete, now);
    return deleted;
  }

  Future<void> _enqueue(
    String accountId,
    HealthMetric metric,
    SyncOperation operation,
    DateTime now,
  ) async {
    final queueItem = SyncQueueItem(
      queueId: _uuid.v4(),
      entityType: 'metric',
      entityId: metric.id,
      operation: operation,
      payload: metric.toSyncPayload(),
      accountId: accountId,
      createdAt: now,
    );
    await _store.mutateSyncQueue(
      (current) => [...current, queueItem],
      accountId: accountId,
    );
  }
}
