import '../core/date_time_utils.dart';
import 'sync_models.dart';

class SleepRecord {
  final String id;
  final String? accountId;
  final String date; // YYYY-MM-DD in Asia/Ho_Chi_Minh
  final DateTime bedTime;
  final DateTime wakeTime;
  final int durationMinutes;
  final int quality; // 1..5
  final String notes;
  final DateTime createdAt;
  final DateTime updatedAt;
  final DateTime? deletedAt;
  final int version;
  final SyncStatus syncStatus;

  SleepRecord({
    required this.id,
    this.accountId,
    required this.date,
    required DateTime bedTime,
    required DateTime wakeTime,
    required this.durationMinutes,
    required this.quality,
    this.notes = '',
    DateTime? createdAt,
    DateTime? updatedAt,
    DateTime? deletedAt,
    this.version = 1,
    this.syncStatus = SyncStatus.pending,
  })  : bedTime = bedTime.toUtc(),
        wakeTime = wakeTime.toUtc(),
        createdAt = (createdAt ?? DateTime.now()).toUtc(),
        updatedAt = (updatedAt ?? DateTime.now()).toUtc(),
        deletedAt = deletedAt?.toUtc();

  bool get isDeleted => deletedAt != null;

  /// Computes sleep duration in minutes, safely handling overnight sleep.
  static int calculateDurationMinutes(DateTime bedTime, DateTime wakeTime) {
    var wake = wakeTime;
    if (!wake.isAfter(bedTime)) {
      wake = wake.add(const Duration(days: 1));
    }
    return wake.difference(bedTime).inMinutes;
  }

  SleepRecord copyWith({
    String? id,
    String? accountId,
    String? date,
    DateTime? bedTime,
    DateTime? wakeTime,
    int? durationMinutes,
    int? quality,
    String? notes,
    DateTime? createdAt,
    DateTime? updatedAt,
    DateTime? deletedAt,
    bool clearDeletedAt = false,
    int? version,
    SyncStatus? syncStatus,
  }) {
    return SleepRecord(
      id: id ?? this.id,
      accountId: accountId ?? this.accountId,
      date: date ?? this.date,
      bedTime: bedTime ?? this.bedTime,
      wakeTime: wakeTime ?? this.wakeTime,
      durationMinutes: durationMinutes ?? this.durationMinutes,
      quality: quality ?? this.quality,
      notes: notes ?? this.notes,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
      deletedAt: clearDeletedAt ? null : (deletedAt ?? this.deletedAt),
      version: version ?? this.version,
      syncStatus: syncStatus ?? this.syncStatus,
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        if (accountId != null) 'accountId': accountId,
        'date': date,
        'bedTime': DateTimeUtils.toUtcIso(bedTime),
        'wakeTime': DateTimeUtils.toUtcIso(wakeTime),
        'durationMinutes': durationMinutes,
        'quality': quality,
        'notes': notes,
        'createdAt': DateTimeUtils.toUtcIso(createdAt),
        'updatedAt': DateTimeUtils.toUtcIso(updatedAt),
        'deletedAt': deletedAt == null ? null : DateTimeUtils.toUtcIso(deletedAt!),
        'version': version,
        'syncStatus': syncStatus.name,
      };

  Map<String, dynamic> toSyncPayload() => {
        'id': id,
        'date': date,
        'bedTime': DateTimeUtils.toUtcIso(bedTime),
        'wakeTime': DateTimeUtils.toUtcIso(wakeTime),
        'durationMinutes': durationMinutes,
        'quality': quality,
        'notes': notes,
        'updatedAt': DateTimeUtils.toUtcIso(updatedAt),
        'version': version,
        if (deletedAt != null) 'deletedAt': DateTimeUtils.toUtcIso(deletedAt!),
      };

  factory SleepRecord.fromJson(
    Map<String, dynamic> json, {
    String? defaultAccountId,
  }) {
    final bed = DateTimeUtils.parseUtc(json['bedTime'] ?? json['bed_time']);
    final wake = DateTimeUtils.parseUtc(json['wakeTime'] ?? json['wake_time']);
    final rawDate = (json['date'] ?? json['record_date'])?.toString();
    final resolvedDate = (rawDate != null && rawDate.length >= 10)
        ? rawDate.substring(0, 10)
        : DateTimeUtils.toVietnamDateString(wake);

    return SleepRecord(
      id: (json['client_id'] ?? json['id'] ?? '').toString(),
      accountId: json['accountId']?.toString() ?? defaultAccountId,
      date: resolvedDate,
      bedTime: bed,
      wakeTime: wake,
      durationMinutes: (json['durationMinutes'] ??
                  json['duration_minutes'] as num?)
              ?.toInt() ??
          calculateDurationMinutes(bed, wake),
      quality: ((json['quality'] as num?)?.toInt() ?? 3).clamp(1, 5),
      notes: (json['notes'] ?? '').toString(),
      createdAt: DateTimeUtils.parseUtc(
        json['createdAt'] ?? json['created_at'],
        fallback: wake,
      ),
      updatedAt: DateTimeUtils.parseUtc(
        json['updatedAt'] ?? json['client_updated_at'] ?? json['updated_at'],
        fallback: wake,
      ),
      deletedAt: DateTimeUtils.parseNullableUtc(
        json['deletedAt'] ?? json['deleted_at'],
      ),
      version: (json['version'] as num?)?.toInt() ?? 1,
      syncStatus: SyncStatus.fromString(
        json['syncStatus'],
        fallback: SyncStatus.synced,
      ),
    );
  }
}

enum WellnessMood {
  veryBad('Rất tệ'),
  bad('Không vui'),
  neutral('Bình thường'),
  good('Tốt'),
  veryGood('Rất tốt');

  final String label;
  const WellnessMood(this.label);

  static WellnessMood? fromString(Object? raw) {
    if (raw is String) {
      for (final v in WellnessMood.values) {
        if (v.name == raw) return v;
      }
    }
    return null;
  }
}

enum PerceivedRecoveryLevel {
  veryPoor('Rất kém'),
  poor('Kém'),
  normal('Bình thường'),
  good('Tốt'),
  veryGood('Rất tốt');

  final String label;
  const PerceivedRecoveryLevel(this.label);

  static PerceivedRecoveryLevel? fromString(Object? raw) {
    if (raw is String) {
      for (final v in PerceivedRecoveryLevel.values) {
        if (v.name == raw) return v;
      }
    }
    return null;
  }
}

enum RedFlagSymptom {
  chestPain('Đau ngực'),
  severeShortnessOfBreath('Khó thở nghiêm trọng'),
  fainting('Ngất hoặc gần ngất'),
  suddenSeverePain('Đau đột ngột hoặc nghiêm trọng'),
  severeDizziness('Chóng mặt nghiêm trọng');

  final String label;
  const RedFlagSymptom(this.label);

  static RedFlagSymptom? fromString(Object? raw) {
    if (raw is String) {
      for (final v in RedFlagSymptom.values) {
        if (v.name == raw) return v;
      }
    }
    return null;
  }
}

class WellnessCheckIn {
  static const List<String> sorenessMuscleGroups = [
    'Ngực',
    'Lưng',
    'Vai',
    'Tay trước',
    'Tay sau',
    'Cẳng tay',
    'Bụng / Core',
    'Mông',
    'Đùi trước',
    'Đùi sau',
    'Bắp chân',
    'Toàn thân / Khác',
  ];

  final String id;
  final String? accountId;
  final String date; // YYYY-MM-DD in Asia/Ho_Chi_Minh
  final int? sleepDurationMinutes;
  final int? sleepQuality; // 1..5
  final int? fatigue; // 1..5 (1=Rất khỏe, 5=Rất mệt)
  final Map<String, int> muscleSoreness; // muscleGroup -> 0..10
  final int? stress; // 1..5
  final WellnessMood? mood;
  final PerceivedRecoveryLevel? perceivedRecovery;
  final List<RedFlagSymptom> redFlags;
  final String notes;
  final DateTime createdAt;
  final DateTime updatedAt;
  final DateTime? deletedAt;
  final int version;
  final SyncStatus syncStatus;

  WellnessCheckIn({
    required this.id,
    this.accountId,
    required this.date,
    this.sleepDurationMinutes,
    this.sleepQuality,
    this.fatigue,
    this.muscleSoreness = const {},
    this.stress,
    this.mood,
    this.perceivedRecovery,
    this.redFlags = const [],
    this.notes = '',
    DateTime? createdAt,
    DateTime? updatedAt,
    DateTime? deletedAt,
    this.version = 1,
    this.syncStatus = SyncStatus.pending,
  })  : createdAt = (createdAt ?? DateTime.now()).toUtc(),
        updatedAt = (updatedAt ?? DateTime.now()).toUtc(),
        deletedAt = deletedAt?.toUtc();

  bool get isDeleted => deletedAt != null;
  bool get hasRedFlags => redFlags.isNotEmpty;

  WellnessCheckIn copyWith({
    String? id,
    String? accountId,
    String? date,
    int? sleepDurationMinutes,
    bool clearSleepDuration = false,
    int? sleepQuality,
    bool clearSleepQuality = false,
    int? fatigue,
    bool clearFatigue = false,
    Map<String, int>? muscleSoreness,
    int? stress,
    bool clearStress = false,
    WellnessMood? mood,
    bool clearMood = false,
    PerceivedRecoveryLevel? perceivedRecovery,
    bool clearPerceivedRecovery = false,
    List<RedFlagSymptom>? redFlags,
    String? notes,
    DateTime? createdAt,
    DateTime? updatedAt,
    DateTime? deletedAt,
    bool clearDeletedAt = false,
    int? version,
    SyncStatus? syncStatus,
  }) {
    return WellnessCheckIn(
      id: id ?? this.id,
      accountId: accountId ?? this.accountId,
      date: date ?? this.date,
      sleepDurationMinutes: clearSleepDuration
          ? null
          : (sleepDurationMinutes ?? this.sleepDurationMinutes),
      sleepQuality:
          clearSleepQuality ? null : (sleepQuality ?? this.sleepQuality),
      fatigue: clearFatigue ? null : (fatigue ?? this.fatigue),
      muscleSoreness: muscleSoreness ?? this.muscleSoreness,
      stress: clearStress ? null : (stress ?? this.stress),
      mood: clearMood ? null : (mood ?? this.mood),
      perceivedRecovery: clearPerceivedRecovery
          ? null
          : (perceivedRecovery ?? this.perceivedRecovery),
      redFlags: redFlags ?? this.redFlags,
      notes: notes ?? this.notes,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
      deletedAt: clearDeletedAt ? null : (deletedAt ?? this.deletedAt),
      version: version ?? this.version,
      syncStatus: syncStatus ?? this.syncStatus,
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        if (accountId != null) 'accountId': accountId,
        'date': date,
        if (sleepDurationMinutes != null)
          'sleepDurationMinutes': sleepDurationMinutes,
        if (sleepQuality != null) 'sleepQuality': sleepQuality,
        if (fatigue != null) 'fatigue': fatigue,
        'muscleSoreness': muscleSoreness,
        if (stress != null) 'stress': stress,
        if (mood != null) 'mood': mood!.name,
        if (perceivedRecovery != null)
          'perceivedRecovery': perceivedRecovery!.name,
        'redFlags': redFlags.map((e) => e.name).toList(),
        'notes': notes,
        'createdAt': DateTimeUtils.toUtcIso(createdAt),
        'updatedAt': DateTimeUtils.toUtcIso(updatedAt),
        'deletedAt': deletedAt == null ? null : DateTimeUtils.toUtcIso(deletedAt!),
        'version': version,
        'syncStatus': syncStatus.name,
      };

  Map<String, dynamic> toSyncPayload() => {
        'id': id,
        'date': date,
        if (sleepDurationMinutes != null)
          'sleepDurationMinutes': sleepDurationMinutes,
        if (sleepQuality != null) 'sleepQuality': sleepQuality,
        if (fatigue != null) 'fatigue': fatigue,
        'muscleSoreness': muscleSoreness,
        if (stress != null) 'stress': stress,
        if (mood != null) 'mood': mood!.name,
        if (perceivedRecovery != null)
          'perceivedRecovery': perceivedRecovery!.name,
        'redFlags': redFlags.map((e) => e.name).toList(),
        'notes': notes,
        'updatedAt': DateTimeUtils.toUtcIso(updatedAt),
        'version': version,
        if (deletedAt != null) 'deletedAt': DateTimeUtils.toUtcIso(deletedAt!),
      };

  factory WellnessCheckIn.fromJson(
    Map<String, dynamic> json, {
    String? defaultAccountId,
  }) {
    final rawDate = (json['date'] ?? json['check_in_date'])?.toString();
    final resolvedDate = (rawDate != null && rawDate.length >= 10)
        ? rawDate.substring(0, 10)
        : DateTimeUtils.toVietnamDateString(DateTime.now());

    final rawSoreness = json['muscleSoreness'] ?? json['muscle_soreness'];
    final soreness = <String, int>{};
    if (rawSoreness is Map) {
      for (final entry in rawSoreness.entries) {
        final v = (entry.value as num?)?.toInt();
        if (v != null) soreness[entry.key.toString()] = v.clamp(0, 10);
      }
    }

    final rawFlags = json['redFlags'] ?? json['red_flags'];
    final flags = <RedFlagSymptom>[];
    if (rawFlags is List) {
      for (final item in rawFlags) {
        final parsed = RedFlagSymptom.fromString(item);
        if (parsed != null) flags.add(parsed);
      }
    }

    return WellnessCheckIn(
      id: (json['client_id'] ?? json['id'] ?? '').toString(),
      accountId: json['accountId']?.toString() ?? defaultAccountId,
      date: resolvedDate,
      sleepDurationMinutes: (json['sleepDurationMinutes'] ??
              json['sleep_duration_minutes'] as num?)
          ?.toInt(),
      sleepQuality:
          (json['sleepQuality'] ?? json['sleep_quality'] as num?)?.toInt(),
      fatigue: (json['fatigue'] as num?)?.toInt(),
      muscleSoreness: soreness,
      stress: (json['stress'] as num?)?.toInt(),
      mood: WellnessMood.fromString(json['mood']),
      perceivedRecovery: PerceivedRecoveryLevel.fromString(
        json['perceivedRecovery'] ?? json['perceived_recovery'],
      ),
      redFlags: flags,
      notes: (json['notes'] ?? '').toString(),
      createdAt: DateTimeUtils.parseUtc(
        json['createdAt'] ?? json['created_at'],
      ),
      updatedAt: DateTimeUtils.parseUtc(
        json['updatedAt'] ?? json['client_updated_at'] ?? json['updated_at'],
      ),
      deletedAt: DateTimeUtils.parseNullableUtc(
        json['deletedAt'] ?? json['deleted_at'],
      ),
      version: (json['version'] as num?)?.toInt() ?? 1,
      syncStatus: SyncStatus.fromString(
        json['syncStatus'],
        fallback: SyncStatus.synced,
      ),
    );
  }
}

enum RecoveryStatus {
  ready('Sẵn sàng'),
  moderate('Trung bình'),
  recoveryNeeded('Cần phục hồi'),
  safetyAlert('Cảnh báo an toàn'),
  insufficientData('Chưa đủ dữ liệu');

  final String label;
  const RecoveryStatus(this.label);
}

enum RecoveryActionType {
  continuePlanned,
  reduceIntensity,
  reduceSets,
  replaceLight,
  takeRestDay,
  reviewTomorrow,
  stopAndSeekCare,
}

enum RecoveryPriority { low, medium, high, critical }

class RecoveryRecommendation {
  final String title;
  final String content;
  final String reason;
  final RecoveryPriority priority;
  final RecoveryActionType actionType;

  const RecoveryRecommendation({
    required this.title,
    required this.content,
    required this.reason,
    required this.priority,
    required this.actionType,
  });
}

class RecoveryAssessment {
  final String date;
  final RecoveryStatus status;
  final int? score; // 0..100 when sufficient and no red flags
  final List<String> reasons;
  final List<String> missingDataNotes;
  final RecoveryRecommendation recommendation;
  final String? safetyWarning;

  const RecoveryAssessment({
    required this.date,
    required this.status,
    required this.score,
    required this.reasons,
    required this.missingDataNotes,
    required this.recommendation,
    this.safetyWarning,
  });
}
