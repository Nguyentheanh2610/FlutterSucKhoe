import 'package:uuid/uuid.dart';
import '../data/local_store.dart';
import '../models/sync_models.dart';
import '../models/training_plan_models.dart';

class TrainingPlanRepository {
  final LocalStore _store;
  final Uuid _uuid;

  TrainingPlanRepository({LocalStore? store, Uuid? uuid})
      : _store = store ?? LocalStore(),
        _uuid = uuid ?? const Uuid();

  Future<TrainingProfile?> getProfile({required String accountId}) {
    return _store.getTrainingProfile(accountId: accountId);
  }

  Future<TrainingProfile> saveProfile({
    required String accountId,
    required TrainingProfile profile,
    DateTime? nowOverride,
  }) async {
    final now = (nowOverride ?? DateTime.now()).toUtc();
    final existing = await _store.getTrainingProfile(accountId: accountId);
    final next = profile.copyWith(
      id: profile.id.isNotEmpty ? profile.id : (existing?.id ?? _uuid.v4()),
      accountId: accountId,
      updatedAt: now,
      version: existing == null ? 1 : existing.version + 1,
      syncStatus: SyncStatus.pending,
    );
    await _store.saveTrainingProfile(next, accountId: accountId);
    await _enqueue(
      accountId: accountId,
      entityType: 'training_profile',
      entityId: next.id,
      operation: existing == null ? SyncOperation.create : SyncOperation.update,
      payload: next.toSyncPayload(),
      now: now,
    );
    return next;
  }

  Future<List<TrainingPlan>> getAllPlans({required String accountId}) async {
    final all = await _store.getTrainingPlans(accountId: accountId);
    final active = all.where((p) => !p.isDeleted).toList()
      ..sort((a, b) => b.updatedAt.compareTo(a.updatedAt));
    return active;
  }

  Future<TrainingPlan?> getCurrentPlan({required String accountId}) async {
    final plans = await getAllPlans(accountId: accountId);
    for (final p in plans) {
      if (p.status == TrainingPlanStatus.active) return p;
    }
    for (final p in plans) {
      if (p.status == TrainingPlanStatus.paused) return p;
    }
    return null;
  }

  /// Activates a newly generated/created plan and archives any previous active plan
  /// without overwriting or deleting historical plans.
  Future<TrainingPlan> saveNewActivePlan({
    required String accountId,
    required TrainingPlan plan,
    DateTime? nowOverride,
  }) async {
    final now = (nowOverride ?? DateTime.now()).toUtc();
    final existing = await _store.getTrainingPlans(accountId: accountId);
    final updatedList = <TrainingPlan>[];

    for (final item in existing) {
      if (item.status == TrainingPlanStatus.active && item.id != plan.id) {
        final archived = item.copyWith(
          status: TrainingPlanStatus.archived,
          updatedAt: now,
          version: item.version + 1,
          syncStatus: SyncStatus.pending,
        );
        updatedList.add(archived);
        await _enqueue(
          accountId: accountId,
          entityType: 'training_plan',
          entityId: archived.id,
          operation: SyncOperation.update,
          payload: archived.toSyncPayload(),
          now: now,
        );
      } else if (item.id != plan.id) {
        updatedList.add(item);
      }
    }

    final saved = plan.copyWith(
      accountId: accountId,
      status: TrainingPlanStatus.active,
      updatedAt: now,
      syncStatus: SyncStatus.pending,
    );
    updatedList.insert(0, saved);
    await _store.saveTrainingPlans(updatedList, accountId: accountId);
    await _enqueue(
      accountId: accountId,
      entityType: 'training_plan',
      entityId: saved.id,
      operation: SyncOperation.create,
      payload: saved.toSyncPayload(),
      now: now,
    );
    return saved;
  }

  Future<TrainingPlan?> updatePlan({
    required String accountId,
    required TrainingPlan updated,
    DateTime? nowOverride,
  }) async {
    final all = await _store.getTrainingPlans(accountId: accountId);
    final idx = all.indexWhere((p) => p.id == updated.id);
    if (idx < 0) return null;

    final now = (nowOverride ?? DateTime.now()).toUtc();
    final existing = all[idx];
    final next = updated.copyWith(
      accountId: accountId,
      updatedAt: now,
      version: existing.version + 1,
      syncStatus: SyncStatus.pending,
    );
    all[idx] = next;
    await _store.saveTrainingPlans(all, accountId: accountId);
    await _enqueue(
      accountId: accountId,
      entityType: 'training_plan',
      entityId: next.id,
      operation: SyncOperation.update,
      payload: next.toSyncPayload(),
      now: now,
    );
    return next;
  }

  Future<List<PlanRecommendation>> getRecommendations({
    required String accountId,
  }) {
    return _store.getRecommendations(accountId: accountId);
  }

  Future<void> saveRecommendations({
    required String accountId,
    required List<PlanRecommendation> items,
  }) {
    return _store.saveRecommendations(items, accountId: accountId);
  }

  Future<void> _enqueue({
    required String accountId,
    required String entityType,
    required String entityId,
    required SyncOperation operation,
    required Map<String, dynamic> payload,
    required DateTime now,
  }) async {
    final queueItem = SyncQueueItem(
      queueId: _uuid.v4(),
      entityType: entityType,
      entityId: entityId,
      operation: operation,
      payload: payload,
      accountId: accountId,
      createdAt: now,
    );
    await _store.mutateSyncQueue(
      (current) => [...current, queueItem],
      accountId: accountId,
    );
  }
}
