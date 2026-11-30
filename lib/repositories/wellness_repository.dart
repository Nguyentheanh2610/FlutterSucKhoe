import 'package:uuid/uuid.dart';
import '../core/app_exceptions.dart';
import '../core/date_time_utils.dart';
import '../data/local_store.dart';
import '../models/recovery_models.dart';
import '../models/sync_models.dart';

class WellnessRepository {
  final LocalStore _store;
  final Uuid _uuid;

  WellnessRepository({LocalStore? store, Uuid? uuid})
      : _store = store ?? LocalStore(),
        _uuid = uuid ?? const Uuid();

  Future<List<WellnessCheckIn>> getActiveCheckIns({String? accountId}) async {
    final all = await _store.getWellnessCheckIns(accountId: accountId);
    final active = all.where((c) => !c.isDeleted).toList()
      ..sort((a, b) => b.date.compareTo(a.date));
    return active;
  }

  Future<WellnessCheckIn?> getByDate(String date, {String? accountId}) async {
    final active = await getActiveCheckIns(accountId: accountId);
    for (final c in active) {
      if (c.date == date) return c;
    }
    return null;
  }

  Future<List<WellnessCheckIn>> getRecentDays({
    required int days,
    String? accountId,
    DateTime? nowOverride,
  }) async {
    final now = nowOverride ?? DateTime.now();
    final cutoff = DateTimeUtils.toVietnamDateString(
      DateTimeUtils.startOfVietnamDay(now).subtract(Duration(days: days - 1)),
    );
    final active = await getActiveCheckIns(accountId: accountId);
    return active.where((c) => c.date.compareTo(cutoff) >= 0).toList();
  }

  /// Creates or updates the single daily check-in for [date] and [accountId].
  /// Prevents duplicate same-day check-in records per account.
  Future<WellnessCheckIn> upsertDailyCheckIn({
    required String accountId,
    required WellnessCheckIn input,
    DateTime? nowOverride,
  }) async {
    _validateCheckIn(input);

    final now = (nowOverride ?? DateTime.now()).toUtc();
    final all = await _store.getWellnessCheckIns(accountId: accountId);
    final existingIdx = all.indexWhere((c) => !c.isDeleted && c.date == input.date);

    late final WellnessCheckIn saved;
    late final SyncOperation op;

    if (existingIdx >= 0) {
      final existing = all[existingIdx];
      saved = input.copyWith(
        id: existing.id,
        accountId: accountId,
        createdAt: existing.createdAt,
        updatedAt: now,
        version: existing.version + 1,
        syncStatus: SyncStatus.pending,
      );
      all[existingIdx] = saved;
      op = SyncOperation.update;
    } else {
      saved = input.copyWith(
        id: input.id.isNotEmpty ? input.id : _uuid.v4(),
        accountId: accountId,
        createdAt: now,
        updatedAt: now,
        version: 1,
        syncStatus: SyncStatus.pending,
      );
      all.insert(0, saved);
      op = SyncOperation.create;
    }

    all.sort((a, b) => b.date.compareTo(a.date));
    await _store.saveWellnessCheckIns(all, accountId: accountId);
    await _enqueue(accountId, saved, op, now);
    return saved;
  }

  Future<WellnessCheckIn?> softDeleteCheckIn({
    required String accountId,
    required String checkInId,
    DateTime? nowOverride,
  }) async {
    final all = await _store.getWellnessCheckIns(accountId: accountId);
    final idx = all.indexWhere((c) => c.id == checkInId);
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
    await _store.saveWellnessCheckIns(all, accountId: accountId);
    await _enqueue(accountId, deleted, SyncOperation.delete, now);
    return deleted;
  }

  void _validateCheckIn(WellnessCheckIn input) {
    if (input.fatigue != null && (input.fatigue! < 1 || input.fatigue! > 5)) {
      throw const ValidationException('Mức độ mệt mỏi phải từ 1 đến 5.');
    }
    if (input.sleepQuality != null &&
        (input.sleepQuality! < 1 || input.sleepQuality! > 5)) {
      throw const ValidationException('Chất lượng giấc ngủ phải từ 1 đến 5.');
    }
    if (input.sleepDurationMinutes != null &&
        (input.sleepDurationMinutes! < 0 ||
            input.sleepDurationMinutes! > 1440)) {
      throw const ValidationException(
        'Thời lượng ngủ phải nằm trong khoảng 0–1440 phút.',
      );
    }
    if (input.stress != null && (input.stress! < 1 || input.stress! > 5)) {
      throw const ValidationException('Mức độ căng thẳng phải từ 1 đến 5.');
    }
    for (final entry in input.muscleSoreness.entries) {
      if (entry.value < 0 || entry.value > 10) {
        throw ValidationException(
          'Mức độ đau nhức cơ (${entry.key}) phải từ 0 đến 10.',
        );
      }
    }
  }

  Future<void> _enqueue(
    String accountId,
    WellnessCheckIn checkIn,
    SyncOperation operation,
    DateTime now,
  ) async {
    final queueItem = SyncQueueItem(
      queueId: _uuid.v4(),
      entityType: 'wellness_checkin',
      entityId: checkIn.id,
      operation: operation,
      payload: checkIn.toSyncPayload(),
      accountId: accountId,
      createdAt: now,
    );
    await _store.mutateSyncQueue(
      (current) => [...current, queueItem],
      accountId: accountId,
    );
  }
}
