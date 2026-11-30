import 'package:uuid/uuid.dart';
import '../core/app_exceptions.dart';
import '../core/date_time_utils.dart';
import '../data/local_store.dart';
import '../models/recovery_models.dart';
import '../models/sync_models.dart';

class SleepRepository {
  final LocalStore _store;
  final Uuid _uuid;

  SleepRepository({LocalStore? store, Uuid? uuid})
      : _store = store ?? LocalStore(),
        _uuid = uuid ?? const Uuid();

  Future<List<SleepRecord>> getActiveRecords({String? accountId}) async {
    final all = await _store.getSleepRecords(accountId: accountId);
    final active = all.where((r) => !r.isDeleted).toList()
      ..sort((a, b) => b.date.compareTo(a.date));
    return active;
  }

  Future<SleepRecord?> getByDate(String date, {String? accountId}) async {
    final active = await getActiveRecords(accountId: accountId);
    for (final r in active) {
      if (r.date == date) return r;
    }
    return null;
  }

  Future<List<SleepRecord>> getRecentDays({
    required int days,
    String? accountId,
    DateTime? nowOverride,
  }) async {
    final now = nowOverride ?? DateTime.now();
    final cutoff = DateTimeUtils.toVietnamDateString(
      DateTimeUtils.startOfVietnamDay(now).subtract(Duration(days: days - 1)),
    );
    final active = await getActiveRecords(accountId: accountId);
    return active.where((r) => r.date.compareTo(cutoff) >= 0).toList();
  }

  Future<SleepRecord> createRecord({
    required String accountId,
    required DateTime bedTime,
    required DateTime wakeTime,
    required int quality,
    String? dateOverride,
    String notes = '',
    DateTime? nowOverride,
  }) async {
    final normalizedWake = wakeTime.isAfter(bedTime)
        ? wakeTime
        : wakeTime.add(const Duration(days: 1));
    final duration = SleepRecord.calculateDurationMinutes(bedTime, normalizedWake);
    if (duration <= 0 || duration > 1440) {
      throw const ValidationException(
        'Thời lượng giấc ngủ cần nằm trong khoảng từ 1 phút đến 24 giờ.',
      );
    }
    if (quality < 1 || quality > 5) {
      throw const ValidationException('Chất lượng giấc ngủ phải từ 1 đến 5.');
    }

    final now = (nowOverride ?? DateTime.now()).toUtc();
    final date = dateOverride ?? DateTimeUtils.toVietnamDateString(normalizedWake);
    final record = SleepRecord(
      id: _uuid.v4(),
      accountId: accountId,
      date: date,
      bedTime: bedTime,
      wakeTime: normalizedWake,
      durationMinutes: duration,
      quality: quality,
      notes: notes.trim(),
      createdAt: now,
      updatedAt: now,
      version: 1,
      syncStatus: SyncStatus.pending,
    );

    final all = await _store.getSleepRecords(accountId: accountId);
    all.insert(0, record);
    all.sort((a, b) => b.date.compareTo(a.date));
    await _store.saveSleepRecords(all, accountId: accountId);
    await _enqueue(accountId, record, SyncOperation.create, now);
    return record;
  }

  Future<SleepRecord?> updateRecord({
    required String accountId,
    required SleepRecord updated,
    DateTime? nowOverride,
  }) async {
    if (updated.durationMinutes <= 0 || updated.durationMinutes > 1440) {
      throw const ValidationException(
        'Thời lượng giấc ngủ cần nằm trong khoảng từ 1 phút đến 24 giờ.',
      );
    }
    if (updated.quality < 1 || updated.quality > 5) {
      throw const ValidationException('Chất lượng giấc ngủ phải từ 1 đến 5.');
    }

    final all = await _store.getSleepRecords(accountId: accountId);
    final idx = all.indexWhere((r) => r.id == updated.id);
    if (idx < 0) return null;

    final now = (nowOverride ?? DateTime.now()).toUtc();
    final existing = all[idx];
    final next = updated.copyWith(
      accountId: accountId,
      createdAt: existing.createdAt,
      updatedAt: now,
      version: existing.version + 1,
      syncStatus: SyncStatus.pending,
    );
    all[idx] = next;
    all.sort((a, b) => b.date.compareTo(a.date));
    await _store.saveSleepRecords(all, accountId: accountId);
    await _enqueue(accountId, next, SyncOperation.update, now);
    return next;
  }

  Future<SleepRecord?> softDeleteRecord({
    required String accountId,
    required String recordId,
    DateTime? nowOverride,
  }) async {
    final all = await _store.getSleepRecords(accountId: accountId);
    final idx = all.indexWhere((r) => r.id == recordId);
    if (idx < 0) return null;

    final now = (nowOverride ?? DateTime.now()).toUtc();
    final existing = all[idx];
    final deleted = existing.copyWith(
      accountId: accountId,
      updatedAt: now,
      deletedAt: now,
      version: existing.version + 1,
      syncStatus: SyncStatus.pending,
    );
    all[idx] = deleted;
    await _store.saveSleepRecords(all, accountId: accountId);
    await _enqueue(accountId, deleted, SyncOperation.delete, now);
    return deleted;
  }

  Future<void> _enqueue(
    String accountId,
    SleepRecord record,
    SyncOperation operation,
    DateTime now,
  ) async {
    final queueItem = SyncQueueItem(
      queueId: _uuid.v4(),
      entityType: 'sleep_record',
      entityId: record.id,
      operation: operation,
      payload: record.toSyncPayload(),
      accountId: accountId,
      createdAt: now,
    );
    await _store.mutateSyncQueue(
      (current) => [...current, queueItem],
      accountId: accountId,
    );
  }
}
