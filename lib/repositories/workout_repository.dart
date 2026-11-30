import 'package:uuid/uuid.dart';
import '../data/exercise_seed.dart';
import '../data/local_store.dart';
import '../models/fitness_models.dart';
import '../models/sync_models.dart';

class WorkoutRepository {
  final LocalStore _store;
  final Uuid _uuid;

  WorkoutRepository({LocalStore? store, Uuid? uuid})
      : _store = store ?? LocalStore(),
        _uuid = uuid ?? const Uuid();

  Future<List<WorkoutSession>> getActiveSessions({String? accountId}) async {
    final all = await _store.getSessions(accountId: accountId);
    final active = all.where((s) => !s.isDeleted).toList()
      ..sort((a, b) => b.startedAt.compareTo(a.startedAt));
    return active;
  }

  Future<List<WorkoutSession>> getAllSessionsIncludingDeleted({
    String? accountId,
  }) async {
    final all = await _store.getSessions(accountId: accountId);
    all.sort((a, b) => b.startedAt.compareTo(a.startedAt));
    return all;
  }

  Future<WorkoutSession> createSession({
    required String accountId,
    String? sessionId,
    required String title,
    required String category,
    required int durationMinutes,
    DateTime? startedAtOverride,
    DateTime? endedAtOverride,
    WorkoutStatus status = WorkoutStatus.completed,
    String notes = '',
    List<WorkoutExerciseLog> exercises = const [],
    required List<SetLog> sets,
    DateTime? nowOverride,
  }) async {
    final now = (nowOverride ?? DateTime.now()).toUtc();
    final endedAt = (endedAtOverride ?? now).toUtc();
    final startedAt = (startedAtOverride ??
            endedAt.subtract(Duration(minutes: durationMinutes)))
        .toUtc();
    final session = WorkoutSession(
      id: sessionId ?? _uuid.v4(),
      accountId: accountId,
      title: title,
      category: category,
      startedAt: startedAt,
      endedAt: endedAt,
      durationMinutes: durationMinutes,
      status: status,
      notes: notes,
      exercises: exercises,
      sets: sets,
      createdAt: now,
      updatedAt: now,
      syncStatus: SyncStatus.pending,
      version: 1,
    );

    final all = await _store.getSessions(accountId: accountId);
    all.insert(0, session);
    all.sort((a, b) => b.startedAt.compareTo(a.startedAt));
    await _store.saveSessions(all, accountId: accountId);

    await _enqueue(accountId, session, SyncOperation.create, now);
    return session;
  }

  Future<WorkoutSession?> updateSession({
    required String accountId,
    required WorkoutSession updated,
    DateTime? nowOverride,
  }) async {
    final all = await _store.getSessions(accountId: accountId);
    final index = all.indexWhere((s) => s.id == updated.id);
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
    all.sort((a, b) => b.startedAt.compareTo(a.startedAt));
    await _store.saveSessions(all, accountId: accountId);

    await _enqueue(accountId, next, SyncOperation.update, now);
    return next;
  }

  Future<WorkoutSession?> softDeleteSession({
    required String accountId,
    required String sessionId,
    DateTime? nowOverride,
  }) async {
    final all = await _store.getSessions(accountId: accountId);
    final index = all.indexWhere((s) => s.id == sessionId);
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
    await _store.saveSessions(all, accountId: accountId);
    await _enqueue(accountId, deleted, SyncOperation.delete, now);
    return deleted;
  }

  Future<List<WorkoutTemplate>> getTemplates({required String accountId}) async {
    final userTemplates = await _store.getTemplates(accountId: accountId);
    return [...userTemplates, ...ExerciseSeedData.defaultTemplates()];
  }

  Future<WorkoutTemplate> saveUserTemplate({
    required String accountId,
    String? id,
    required String name,
    required String category,
    String notes = '',
    required List<WorkoutExerciseLog> exercises,
  }) async {
    final current = await _store.getTemplates(accountId: accountId);
    final template = WorkoutTemplate(
      id: id ?? _uuid.v4(),
      accountId: accountId,
      name: name.trim(),
      category: category,
      notes: notes.trim(),
      isSystem: false,
      exercises: exercises,
      updatedAt: DateTime.now().toUtc(),
    );
    final idx = current.indexWhere((t) => t.id == template.id);
    if (idx >= 0) {
      current[idx] = template;
    } else {
      current.insert(0, template);
    }
    await _store.saveTemplates(current, accountId: accountId);
    return template;
  }

  Future<void> deleteUserTemplate({
    required String accountId,
    required String templateId,
  }) async {
    final current = await _store.getTemplates(accountId: accountId);
    current.removeWhere((t) => t.id == templateId);
    await _store.saveTemplates(current, accountId: accountId);
  }

  Future<ActiveWorkoutState?> getActiveWorkout({required String accountId}) {
    return _store.getActiveWorkout(accountId: accountId);
  }

  Future<void> saveActiveWorkout(
    ActiveWorkoutState? active, {
    required String accountId,
  }) {
    return _store.saveActiveWorkout(active, accountId: accountId);
  }

  Future<void> _enqueue(
    String accountId,
    WorkoutSession session,
    SyncOperation operation,
    DateTime now,
  ) async {
    final queueItem = SyncQueueItem(
      queueId: _uuid.v4(),
      entityType: 'workout',
      entityId: session.id,
      operation: operation,
      payload: session.toSyncPayload(),
      accountId: accountId,
      createdAt: now,
    );
    await _store.mutateSyncQueue(
      (current) => [...current, queueItem],
      accountId: accountId,
    );
  }
}
