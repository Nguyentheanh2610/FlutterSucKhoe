import '../core/date_time_utils.dart';

enum SyncStatus {
  pending,
  synced,
  failed,
  conflict;

  static SyncStatus fromString(Object? raw, {SyncStatus fallback = SyncStatus.synced}) {
    if (raw is String) {
      for (final value in SyncStatus.values) {
        if (value.name == raw) return value;
      }
    }
    return fallback;
  }
}

enum SyncOperation {
  create,
  update,
  delete;

  static SyncOperation fromString(Object? raw) {
    if (raw is String) {
      for (final value in SyncOperation.values) {
        if (value.name == raw) return value;
      }
    }
    return SyncOperation.create;
  }
}

enum SyncQueueStatus {
  pending,
  inProgress,
  failed,
  conflict;

  static SyncQueueStatus fromString(Object? raw) {
    if (raw is String) {
      for (final value in SyncQueueStatus.values) {
        if (value.name == raw) return value;
      }
    }
    return SyncQueueStatus.pending;
  }
}

enum SyncStateStatus {
  synced,
  syncing,
  pending,
  offline,
  failed,
  authRequired,
}

class SyncQueueItem {
  final String queueId;
  final String entityType; // 'workout' | 'metric'
  final String entityId;
  final SyncOperation operation;
  final Map<String, dynamic> payload;
  final String accountId;
  final DateTime createdAt;
  final int retryCount;
  final DateTime? lastAttemptAt;
  final String? lastError;
  final SyncQueueStatus status;

  const SyncQueueItem({
    required this.queueId,
    required this.entityType,
    required this.entityId,
    required this.operation,
    required this.payload,
    required this.accountId,
    required this.createdAt,
    this.retryCount = 0,
    this.lastAttemptAt,
    this.lastError,
    this.status = SyncQueueStatus.pending,
  });

  SyncQueueItem copyWith({
    String? queueId,
    String? entityType,
    String? entityId,
    SyncOperation? operation,
    Map<String, dynamic>? payload,
    String? accountId,
    DateTime? createdAt,
    int? retryCount,
    DateTime? lastAttemptAt,
    bool clearLastAttemptAt = false,
    String? lastError,
    bool clearLastError = false,
    SyncQueueStatus? status,
  }) {
    return SyncQueueItem(
      queueId: queueId ?? this.queueId,
      entityType: entityType ?? this.entityType,
      entityId: entityId ?? this.entityId,
      operation: operation ?? this.operation,
      payload: payload ?? this.payload,
      accountId: accountId ?? this.accountId,
      createdAt: createdAt ?? this.createdAt,
      retryCount: retryCount ?? this.retryCount,
      lastAttemptAt:
          clearLastAttemptAt ? null : (lastAttemptAt ?? this.lastAttemptAt),
      lastError: clearLastError ? null : (lastError ?? this.lastError),
      status: status ?? this.status,
    );
  }

  /// Payload sent to `POST /api/sync` keeping backward compatibility with `{type, data}`.
  Map<String, dynamic> toApiSyncItem() {
    return {
      'queueId': queueId,
      'type': entityType,
      'operation': operation.name,
      'data': payload,
    };
  }

  Map<String, dynamic> toJson() {
    return {
      'queueId': queueId,
      'entityType': entityType,
      'entityId': entityId,
      'operation': operation.name,
      'payload': payload,
      'accountId': accountId,
      'createdAt': DateTimeUtils.toUtcIso(createdAt),
      'retryCount': retryCount,
      'lastAttemptAt':
          lastAttemptAt == null ? null : DateTimeUtils.toUtcIso(lastAttemptAt!),
      'lastError': lastError,
      'status': status.name,
    };
  }

  factory SyncQueueItem.fromJson(
    Map<String, dynamic> json, {
    String defaultAccountId = 'guest',
  }) {
    // Support legacy queue item format: {'type': 'workout', 'data': {...}}
    if (!json.containsKey('queueId') && json.containsKey('type')) {
      final legacyType = (json['type'] ?? 'workout').toString();
      final rawData = json['data'];
      final legacyData = rawData is Map
          ? Map<String, dynamic>.from(rawData)
          : <String, dynamic>{};
      final entityId = (legacyData['id'] ?? '').toString();
      return SyncQueueItem(
        queueId: 'legacy_${legacyType}_$entityId',
        entityType: legacyType,
        entityId: entityId,
        operation: SyncOperation.create,
        payload: legacyData,
        accountId: defaultAccountId,
        createdAt: DateTimeUtils.parseUtc(
          legacyData['updatedAt'] ?? legacyData['startedAt'] ?? legacyData['recordedAt'],
        ),
      );
    }

    final rawPayload = json['payload'];
    return SyncQueueItem(
      queueId: (json['queueId'] ?? '').toString(),
      entityType: (json['entityType'] ?? 'workout').toString(),
      entityId: (json['entityId'] ?? '').toString(),
      operation: SyncOperation.fromString(json['operation']),
      payload: rawPayload is Map
          ? Map<String, dynamic>.from(rawPayload)
          : <String, dynamic>{},
      accountId: (json['accountId'] ?? defaultAccountId).toString(),
      createdAt: DateTimeUtils.parseUtc(json['createdAt']),
      retryCount: (json['retryCount'] as num?)?.toInt() ?? 0,
      lastAttemptAt: DateTimeUtils.parseNullableUtc(json['lastAttemptAt']),
      lastError: json['lastError']?.toString(),
      status: SyncQueueStatus.fromString(json['status']),
    );
  }
}

class SyncSummary {
  final SyncStateStatus state;
  final String message;
  final int pendingCount;
  final int failedCount;
  final int conflictCount;
  final bool syncedAny;

  const SyncSummary({
    required this.state,
    required this.message,
    this.pendingCount = 0,
    this.failedCount = 0,
    this.conflictCount = 0,
    this.syncedAny = false,
  });
}
