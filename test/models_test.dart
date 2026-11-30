import 'package:fittrack_vn/core/date_time_utils.dart';
import 'package:fittrack_vn/models/fitness_models.dart';
import 'package:fittrack_vn/models/sync_models.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('Fitness models & backward compatibility', () {
    test('WorkoutSession đọc được JSON cũ thiếu metadata GĐ1', () {
      final legacyJson = {
        'id': 'w-legacy-1',
        'title': 'Chạy bộ sáng',
        'category': 'Chạy bộ',
        'startedAt': '2026-11-10T06:00:00.000',
        'endedAt': '2026-11-10T06:30:00.000',
        'durationMinutes': 30,
        'sets': [
          {'setNumber': 1, 'weightKg': 0, 'reps': 1},
        ],
      };

      final session = WorkoutSession.fromJson(legacyJson);
      expect(session.id, 'w-legacy-1');
      expect(session.title, 'Chạy bộ sáng');
      expect(session.durationMinutes, 30);
      expect(session.sets.length, 1);
      expect(session.sets.first.completed, isTrue);
      expect(session.version, 1);
      expect(session.deletedAt, isNull);
      expect(session.syncStatus, SyncStatus.synced);
      expect(session.createdAt.isUtc, isTrue);
      expect(session.updatedAt.isUtc, isTrue);
    });

    test('HealthMetric xử lý null và kiểu num an toàn', () {
      final json = {
        'id': 'm-1',
        'type': 'Cân nặng',
        'value': 65, // int instead of double
        'unit': 'kg',
        'recordedAt': '2026-11-10T07:00:00Z',
      };

      final metric = HealthMetric.fromJson(json);
      expect(metric.value, 65.0);
      expect(metric.syncStatus, SyncStatus.synced);
      expect(metric.isDeleted, isFalse);

      final roundTrip = HealthMetric.fromJson(metric.toJson());
      expect(roundTrip.id, metric.id);
      expect(roundTrip.value, 65.0);
      expect(roundTrip.version, 1);
    });

    test('SyncQueueItem đọc được format hàng đợi cũ {type, data}', () {
      final legacyQueue = {
        'type': 'workout',
        'data': {
          'id': 'w-123',
          'title': 'Gym',
          'startedAt': '2026-11-11T08:00:00Z',
        },
      };

      final item = SyncQueueItem.fromJson(
        legacyQueue,
        defaultAccountId: 'user_1',
      );
      expect(item.entityType, 'workout');
      expect(item.entityId, 'w-123');
      expect(item.accountId, 'user_1');
      expect(item.operation, SyncOperation.create);
      expect(item.status, SyncQueueStatus.pending);
    });

    test('DateTimeUtils tính ranh giới ngày và tuần theo giờ Việt Nam (UTC+7)', () {
      // 2026-11-30T18:30:00Z = 2026-12-01 01:30:00 (UTC+7, thứ Ba)
      final utcTime = DateTime.utc(2026, 11, 30, 18, 30);
      final sameVnDay = DateTime.utc(2026, 12, 1, 10, 0); // 17:00 UTC+7 cùng ngày 01/12
      final prevVnDay = DateTime.utc(2026, 11, 30, 16, 0); // 23:00 UTC+7 ngày 30/11

      expect(DateTimeUtils.isSameVietnamDay(utcTime, sameVnDay), isTrue);
      expect(DateTimeUtils.isSameVietnamDay(utcTime, prevVnDay), isFalse);

      final weekStart = DateTimeUtils.startOfVietnamWeek(utcTime);
      // Thứ Hai tuần đó là 30/11/2026 00:00 UTC+7 = 29/11/2026 17:00 UTC
      expect(weekStart, DateTime.utc(2026, 11, 29, 17, 0));
    });
  });
}
