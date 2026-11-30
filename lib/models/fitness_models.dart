import '../core/date_time_utils.dart';
import 'sync_models.dart';

enum WorkoutStatus {
  completed,
  incomplete,
  cancelled;

  static WorkoutStatus fromString(Object? raw) {
    if (raw is String) {
      for (final value in WorkoutStatus.values) {
        if (value.name == raw) return value;
      }
    }
    return WorkoutStatus.completed;
  }
}

class Exercise {
  final String id;
  final String name;
  final String englishName;
  final String category;
  final String muscleGroup;
  final List<String> secondaryMuscles;
  final String equipment;
  final String level; // Beginner | Intermediate | Advanced
  final String exerciseType; // Strength | Cardio | Flexibility | Bodyweight
  final String description;
  final List<String> instructions;
  final List<String> safetyNotes;
  final bool isActive;

  const Exercise({
    required this.id,
    required this.name,
    this.englishName = '',
    required this.category,
    required this.muscleGroup,
    this.secondaryMuscles = const [],
    this.equipment = 'Không cần dụng cụ',
    this.level = 'Beginner',
    this.exerciseType = 'Strength',
    this.description = '',
    this.instructions = const [],
    this.safetyNotes = const [],
    this.isActive = true,
  });

  bool get isCardio => exerciseType == 'Cardio';
  bool get isBodyweight =>
      exerciseType == 'Bodyweight' ||
      (equipment == 'Không cần dụng cụ' && exerciseType != 'Cardio');

  Map<String, dynamic> toJson() => {
        'id': id,
        'name': name,
        'englishName': englishName,
        'category': category,
        'muscleGroup': muscleGroup,
        'secondaryMuscles': secondaryMuscles,
        'equipment': equipment,
        'level': level,
        'exerciseType': exerciseType,
        'description': description,
        'instructions': instructions,
        'safetyNotes': safetyNotes,
        'isActive': isActive,
      };

  factory Exercise.fromJson(Map<String, dynamic> json) => Exercise(
        id: (json['id'] ?? '').toString(),
        name: (json['name'] ?? '').toString(),
        englishName: (json['englishName'] ?? '').toString(),
        category: (json['category'] ?? '').toString(),
        muscleGroup: (json['muscleGroup'] ?? '').toString(),
        secondaryMuscles: (json['secondaryMuscles'] as List? ?? const [])
            .map((e) => e.toString())
            .toList(),
        equipment: (json['equipment'] ?? 'Không cần dụng cụ').toString(),
        level: (json['level'] ?? 'Beginner').toString(),
        exerciseType: (json['exerciseType'] ?? 'Strength').toString(),
        description: (json['description'] ?? '').toString(),
        instructions: (json['instructions'] as List? ?? const [])
            .map((e) => e.toString())
            .toList(),
        safetyNotes: (json['safetyNotes'] as List? ?? const [])
            .map((e) => e.toString())
            .toList(),
        isActive: json['isActive'] is bool ? json['isActive'] as bool : true,
      );
}

class SetLog {
  final String? setId;
  final String? exerciseId;
  final String? exerciseName;
  final int setNumber;
  final double weightKg;
  final int reps;
  final int? durationSeconds;
  final double? distanceMeters;
  final bool completed;
  final DateTime? completedAt;
  final String? notes;

  const SetLog({
    this.setId,
    this.exerciseId,
    this.exerciseName,
    required this.setNumber,
    required this.weightKg,
    required this.reps,
    this.durationSeconds,
    this.distanceMeters,
    this.completed = true,
    this.completedAt,
    this.notes,
  });

  double get volume =>
      (completed && weightKg > 0 && reps > 0) ? weightKg * reps : 0.0;

  SetLog copyWith({
    String? setId,
    String? exerciseId,
    String? exerciseName,
    int? setNumber,
    double? weightKg,
    int? reps,
    int? durationSeconds,
    bool clearDuration = false,
    double? distanceMeters,
    bool clearDistance = false,
    bool? completed,
    DateTime? completedAt,
    bool clearCompletedAt = false,
    String? notes,
    bool clearNotes = false,
  }) {
    return SetLog(
      setId: setId ?? this.setId,
      exerciseId: exerciseId ?? this.exerciseId,
      exerciseName: exerciseName ?? this.exerciseName,
      setNumber: setNumber ?? this.setNumber,
      weightKg: weightKg ?? this.weightKg,
      reps: reps ?? this.reps,
      durationSeconds:
          clearDuration ? null : (durationSeconds ?? this.durationSeconds),
      distanceMeters:
          clearDistance ? null : (distanceMeters ?? this.distanceMeters),
      completed: completed ?? this.completed,
      completedAt:
          clearCompletedAt ? null : (completedAt ?? this.completedAt),
      notes: clearNotes ? null : (notes ?? this.notes),
    );
  }

  Map<String, dynamic> toJson() => {
        if (setId != null) 'setId': setId,
        if (exerciseId != null) 'exerciseId': exerciseId,
        if (exerciseName != null) 'exerciseName': exerciseName,
        'setNumber': setNumber,
        'weightKg': weightKg,
        'reps': reps,
        if (durationSeconds != null) 'durationSeconds': durationSeconds,
        if (distanceMeters != null) 'distanceMeters': distanceMeters,
        'completed': completed,
        if (completedAt != null)
          'completedAt': DateTimeUtils.toUtcIso(completedAt!),
        if (notes != null && notes!.isNotEmpty) 'notes': notes,
      };

  factory SetLog.fromJson(Map<String, dynamic> json) => SetLog(
        setId: json['setId']?.toString(),
        exerciseId: json['exerciseId']?.toString(),
        exerciseName: json['exerciseName']?.toString(),
        setNumber: (json['setNumber'] as num?)?.toInt() ?? 1,
        weightKg: (json['weightKg'] as num?)?.toDouble() ?? 0.0,
        reps: (json['reps'] as num?)?.toInt() ?? 0,
        durationSeconds: (json['durationSeconds'] as num?)?.toInt(),
        distanceMeters: (json['distanceMeters'] as num?)?.toDouble(),
        completed: json['completed'] is bool ? json['completed'] as bool : true,
        completedAt: DateTimeUtils.parseNullableUtc(json['completedAt']),
        notes: json['notes']?.toString(),
      );
}

class WorkoutExerciseLog {
  final String id;
  final String exerciseId;
  final String exerciseName;
  final String exerciseType; // Strength | Cardio | Flexibility | Bodyweight
  final String muscleGroup;
  final String equipment;
  final int orderIndex;
  final int targetSets;
  final int targetReps;
  final double targetWeightKg;
  final int restSeconds;
  final String notes;
  final List<SetLog> sets;

  const WorkoutExerciseLog({
    required this.id,
    required this.exerciseId,
    required this.exerciseName,
    this.exerciseType = 'Strength',
    this.muscleGroup = 'Toàn thân',
    this.equipment = 'Không cần dụng cụ',
    this.orderIndex = 0,
    this.targetSets = 3,
    this.targetReps = 10,
    this.targetWeightKg = 0.0,
    this.restSeconds = 60,
    this.notes = '',
    this.sets = const [],
  });

  bool get isCardio => exerciseType == 'Cardio';

  double get totalVolume {
    if (isCardio) return 0.0;
    return sets.fold(0.0, (sum, s) => sum + s.volume);
  }

  int get completedSetsCount => sets.where((s) => s.completed).length;

  int get totalCompletedReps =>
      sets.where((s) => s.completed).fold(0, (sum, s) => sum + s.reps);

  WorkoutExerciseLog copyWith({
    String? id,
    String? exerciseId,
    String? exerciseName,
    String? exerciseType,
    String? muscleGroup,
    String? equipment,
    int? orderIndex,
    int? targetSets,
    int? targetReps,
    double? targetWeightKg,
    int? restSeconds,
    String? notes,
    List<SetLog>? sets,
  }) {
    return WorkoutExerciseLog(
      id: id ?? this.id,
      exerciseId: exerciseId ?? this.exerciseId,
      exerciseName: exerciseName ?? this.exerciseName,
      exerciseType: exerciseType ?? this.exerciseType,
      muscleGroup: muscleGroup ?? this.muscleGroup,
      equipment: equipment ?? this.equipment,
      orderIndex: orderIndex ?? this.orderIndex,
      targetSets: targetSets ?? this.targetSets,
      targetReps: targetReps ?? this.targetReps,
      targetWeightKg: targetWeightKg ?? this.targetWeightKg,
      restSeconds: restSeconds ?? this.restSeconds,
      notes: notes ?? this.notes,
      sets: sets ?? this.sets,
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'exerciseId': exerciseId,
        'exerciseName': exerciseName,
        'exerciseType': exerciseType,
        'muscleGroup': muscleGroup,
        'equipment': equipment,
        'orderIndex': orderIndex,
        'targetSets': targetSets,
        'targetReps': targetReps,
        'targetWeightKg': targetWeightKg,
        'restSeconds': restSeconds,
        'notes': notes,
        'sets': sets.map((e) => e.toJson()).toList(),
      };

  factory WorkoutExerciseLog.fromJson(Map<String, dynamic> json) {
    final rawSets = json['sets'];
    return WorkoutExerciseLog(
      id: (json['id'] ?? '').toString(),
      exerciseId: (json['exerciseId'] ?? '').toString(),
      exerciseName: (json['exerciseName'] ?? '').toString(),
      exerciseType: (json['exerciseType'] ?? 'Strength').toString(),
      muscleGroup: (json['muscleGroup'] ?? 'Toàn thân').toString(),
      equipment: (json['equipment'] ?? 'Không cần dụng cụ').toString(),
      orderIndex: (json['orderIndex'] as num?)?.toInt() ?? 0,
      targetSets: (json['targetSets'] as num?)?.toInt() ?? 3,
      targetReps: (json['targetReps'] as num?)?.toInt() ?? 10,
      targetWeightKg: (json['targetWeightKg'] as num?)?.toDouble() ?? 0.0,
      restSeconds: (json['restSeconds'] as num?)?.toInt() ?? 60,
      notes: (json['notes'] ?? '').toString(),
      sets: rawSets is List
          ? rawSets
              .whereType<Map>()
              .map((e) => SetLog.fromJson(Map<String, dynamic>.from(e)))
              .toList()
          : const [],
    );
  }
}

class WorkoutTemplate {
  final String id;
  final String? accountId;
  final String name;
  final String category;
  final String notes;
  final bool isSystem;
  final List<WorkoutExerciseLog> exercises;
  final DateTime updatedAt;

  WorkoutTemplate({
    required this.id,
    this.accountId,
    required this.name,
    required this.category,
    this.notes = '',
    this.isSystem = false,
    this.exercises = const [],
    DateTime? updatedAt,
  }) : updatedAt = (updatedAt ?? DateTime.now()).toUtc();

  WorkoutTemplate copyWith({
    String? id,
    String? accountId,
    String? name,
    String? category,
    String? notes,
    bool? isSystem,
    List<WorkoutExerciseLog>? exercises,
    DateTime? updatedAt,
  }) {
    return WorkoutTemplate(
      id: id ?? this.id,
      accountId: accountId ?? this.accountId,
      name: name ?? this.name,
      category: category ?? this.category,
      notes: notes ?? this.notes,
      isSystem: isSystem ?? this.isSystem,
      exercises: exercises ?? this.exercises,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        if (accountId != null) 'accountId': accountId,
        'name': name,
        'category': category,
        'notes': notes,
        'isSystem': isSystem,
        'exercises': exercises.map((e) => e.toJson()).toList(),
        'updatedAt': DateTimeUtils.toUtcIso(updatedAt),
      };

  factory WorkoutTemplate.fromJson(
    Map<String, dynamic> json, {
    String? defaultAccountId,
  }) {
    final rawExercises = json['exercises'];
    return WorkoutTemplate(
      id: (json['id'] ?? '').toString(),
      accountId: json['accountId']?.toString() ?? defaultAccountId,
      name: (json['name'] ?? '').toString(),
      category: (json['category'] ?? 'Gym').toString(),
      notes: (json['notes'] ?? '').toString(),
      isSystem: json['isSystem'] is bool ? json['isSystem'] as bool : false,
      exercises: rawExercises is List
          ? rawExercises
              .whereType<Map>()
              .map((e) =>
                  WorkoutExerciseLog.fromJson(Map<String, dynamic>.from(e)))
              .toList()
          : const [],
      updatedAt: DateTimeUtils.parseUtc(json['updatedAt']),
    );
  }
}

class ActiveWorkoutState {
  final String sessionId;
  final String accountId;
  final String title;
  final String category;
  final DateTime startedAt;
  final String notes;
  final int currentExerciseIndex;
  final DateTime? restEndAt;
  final int restTotalSeconds;
  final int? restPausedRemainingSeconds;
  final bool autoStartRest;
  final int defaultRestSeconds;
  final List<WorkoutExerciseLog> exercises;

  ActiveWorkoutState({
    required this.sessionId,
    required this.accountId,
    required this.title,
    required this.category,
    required DateTime startedAt,
    this.notes = '',
    this.currentExerciseIndex = 0,
    DateTime? restEndAt,
    this.restTotalSeconds = 60,
    this.restPausedRemainingSeconds,
    this.autoStartRest = true,
    this.defaultRestSeconds = 60,
    this.exercises = const [],
  })  : startedAt = startedAt.toUtc(),
        restEndAt = restEndAt?.toUtc();

  int get totalCompletedSets =>
      exercises.fold(0, (sum, e) => sum + e.completedSetsCount);

  int get totalTargetSets =>
      exercises.fold(0, (sum, e) => sum + e.sets.length);

  int get totalCompletedReps =>
      exercises.fold(0, (sum, e) => sum + e.totalCompletedReps);

  double get totalVolume =>
      exercises.fold(0.0, (sum, e) => sum + e.totalVolume);

  ActiveWorkoutState copyWith({
    String? sessionId,
    String? accountId,
    String? title,
    String? category,
    DateTime? startedAt,
    String? notes,
    int? currentExerciseIndex,
    DateTime? restEndAt,
    bool clearRestEndAt = false,
    int? restTotalSeconds,
    int? restPausedRemainingSeconds,
    bool clearRestPaused = false,
    bool? autoStartRest,
    int? defaultRestSeconds,
    List<WorkoutExerciseLog>? exercises,
  }) {
    return ActiveWorkoutState(
      sessionId: sessionId ?? this.sessionId,
      accountId: accountId ?? this.accountId,
      title: title ?? this.title,
      category: category ?? this.category,
      startedAt: startedAt ?? this.startedAt,
      notes: notes ?? this.notes,
      currentExerciseIndex: currentExerciseIndex ?? this.currentExerciseIndex,
      restEndAt: clearRestEndAt ? null : (restEndAt ?? this.restEndAt),
      restTotalSeconds: restTotalSeconds ?? this.restTotalSeconds,
      restPausedRemainingSeconds: clearRestPaused
          ? null
          : (restPausedRemainingSeconds ?? this.restPausedRemainingSeconds),
      autoStartRest: autoStartRest ?? this.autoStartRest,
      defaultRestSeconds: defaultRestSeconds ?? this.defaultRestSeconds,
      exercises: exercises ?? this.exercises,
    );
  }

  Map<String, dynamic> toJson() => {
        'sessionId': sessionId,
        'accountId': accountId,
        'title': title,
        'category': category,
        'startedAt': DateTimeUtils.toUtcIso(startedAt),
        'notes': notes,
        'currentExerciseIndex': currentExerciseIndex,
        'restEndAt': restEndAt == null ? null : DateTimeUtils.toUtcIso(restEndAt!),
        'restTotalSeconds': restTotalSeconds,
        'restPausedRemainingSeconds': restPausedRemainingSeconds,
        'autoStartRest': autoStartRest,
        'defaultRestSeconds': defaultRestSeconds,
        'exercises': exercises.map((e) => e.toJson()).toList(),
      };

  factory ActiveWorkoutState.fromJson(
    Map<String, dynamic> json, {
    required String defaultAccountId,
  }) {
    final rawExercises = json['exercises'];
    return ActiveWorkoutState(
      sessionId: (json['sessionId'] ?? '').toString(),
      accountId: (json['accountId'] ?? defaultAccountId).toString(),
      title: (json['title'] ?? 'Buổi tập').toString(),
      category: (json['category'] ?? 'Gym').toString(),
      startedAt: DateTimeUtils.parseUtc(json['startedAt']),
      notes: (json['notes'] ?? '').toString(),
      currentExerciseIndex:
          (json['currentExerciseIndex'] as num?)?.toInt() ?? 0,
      restEndAt: DateTimeUtils.parseNullableUtc(json['restEndAt']),
      restTotalSeconds: (json['restTotalSeconds'] as num?)?.toInt() ?? 60,
      restPausedRemainingSeconds:
          (json['restPausedRemainingSeconds'] as num?)?.toInt(),
      autoStartRest:
          json['autoStartRest'] is bool ? json['autoStartRest'] as bool : true,
      defaultRestSeconds: (json['defaultRestSeconds'] as num?)?.toInt() ?? 60,
      exercises: rawExercises is List
          ? rawExercises
              .whereType<Map>()
              .map((e) =>
                  WorkoutExerciseLog.fromJson(Map<String, dynamic>.from(e)))
              .toList()
          : const [],
    );
  }
}

class WorkoutSession {
  final String id;
  final String? accountId;
  final String title;
  final String category;
  final DateTime startedAt;
  final DateTime? endedAt;
  final int durationMinutes;
  final WorkoutStatus status;
  final String notes;
  final List<WorkoutExerciseLog> exercises;
  final List<SetLog> sets;
  final DateTime createdAt;
  final DateTime updatedAt;
  final DateTime? deletedAt;
  final SyncStatus syncStatus;
  final int version;

  WorkoutSession({
    required this.id,
    this.accountId,
    required this.title,
    required this.category,
    required DateTime startedAt,
    DateTime? endedAt,
    required this.durationMinutes,
    this.status = WorkoutStatus.completed,
    this.notes = '',
    this.exercises = const [],
    required this.sets,
    DateTime? createdAt,
    DateTime? updatedAt,
    DateTime? deletedAt,
    this.syncStatus = SyncStatus.synced,
    this.version = 1,
  })  : startedAt = startedAt.toUtc(),
        endedAt = endedAt?.toUtc(),
        createdAt = (createdAt ?? startedAt).toUtc(),
        updatedAt = (updatedAt ?? endedAt ?? startedAt).toUtc(),
        deletedAt = deletedAt?.toUtc();

  bool get isDeleted => deletedAt != null;

  /// Calculates total strength volume (`weightKg * reps`), excluding cardio
  /// and bodyweight sets without external weight.
  double get totalVolume {
    if (exercises.isNotEmpty) {
      return exercises.fold(0.0, (sum, e) => sum + e.totalVolume);
    }
    if (category == 'Chạy bộ' || category == 'Đạp xe') return 0.0;
    return sets.fold(0.0, (sum, s) => sum + s.volume);
  }

  int get totalCompletedSets {
    if (exercises.isNotEmpty) {
      return exercises.fold(0, (sum, e) => sum + e.completedSetsCount);
    }
    return sets.where((s) => s.completed).length;
  }

  int get totalReps {
    if (exercises.isNotEmpty) {
      return exercises.fold(0, (sum, e) => sum + e.totalCompletedReps);
    }
    return sets.where((s) => s.completed).fold(0, (sum, s) => sum + s.reps);
  }

  WorkoutSession copyWith({
    String? id,
    String? accountId,
    String? title,
    String? category,
    DateTime? startedAt,
    DateTime? endedAt,
    bool clearEndedAt = false,
    int? durationMinutes,
    WorkoutStatus? status,
    String? notes,
    List<WorkoutExerciseLog>? exercises,
    List<SetLog>? sets,
    DateTime? createdAt,
    DateTime? updatedAt,
    DateTime? deletedAt,
    bool clearDeletedAt = false,
    SyncStatus? syncStatus,
    int? version,
  }) {
    return WorkoutSession(
      id: id ?? this.id,
      accountId: accountId ?? this.accountId,
      title: title ?? this.title,
      category: category ?? this.category,
      startedAt: startedAt ?? this.startedAt,
      endedAt: clearEndedAt ? null : (endedAt ?? this.endedAt),
      durationMinutes: durationMinutes ?? this.durationMinutes,
      status: status ?? this.status,
      notes: notes ?? this.notes,
      exercises: exercises ?? this.exercises,
      sets: sets ?? this.sets,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
      deletedAt: clearDeletedAt ? null : (deletedAt ?? this.deletedAt),
      syncStatus: syncStatus ?? this.syncStatus,
      version: version ?? this.version,
    );
  }

  /// Serializes to local JSON (including sync metadata).
  Map<String, dynamic> toJson() => {
        'id': id,
        if (accountId != null) 'accountId': accountId,
        'title': title,
        'category': category,
        'startedAt': DateTimeUtils.toUtcIso(startedAt),
        'endedAt': endedAt == null ? null : DateTimeUtils.toUtcIso(endedAt!),
        'durationMinutes': durationMinutes,
        'status': status.name,
        'notes': notes,
        'exercises': exercises.map((e) => e.toJson()).toList(),
        'sets': sets.map((e) => e.toJson()).toList(),
        'createdAt': DateTimeUtils.toUtcIso(createdAt),
        'updatedAt': DateTimeUtils.toUtcIso(updatedAt),
        'deletedAt': deletedAt == null ? null : DateTimeUtils.toUtcIso(deletedAt!),
        'syncStatus': syncStatus.name,
        'version': version,
      };

  /// Serializes strictly to the API `/sync` payload contract.
  Map<String, dynamic> toSyncPayload() => {
        'id': id,
        'title': title,
        'category': category,
        'startedAt': DateTimeUtils.toUtcIso(startedAt),
        'endedAt': endedAt == null ? null : DateTimeUtils.toUtcIso(endedAt!),
        'durationMinutes': durationMinutes,
        'status': status.name,
        'notes': notes,
        'exercises': exercises.map((e) => e.toJson()).toList(),
        'sets': sets.map((e) => e.toJson()).toList(),
        'updatedAt': DateTimeUtils.toUtcIso(updatedAt),
        'version': version,
        if (deletedAt != null) 'deletedAt': DateTimeUtils.toUtcIso(deletedAt!),
      };

  factory WorkoutSession.fromJson(
    Map<String, dynamic> json, {
    String? defaultAccountId,
  }) {
    final startedAt = DateTimeUtils.parseUtc(
      json['startedAt'] ?? json['started_at'],
    );
    final endedAt = DateTimeUtils.parseNullableUtc(
      json['endedAt'] ?? json['ended_at'],
    );
    final createdAt = DateTimeUtils.parseUtc(
      json['createdAt'] ?? json['created_at'],
      fallback: startedAt,
    );
    final updatedAt = DateTimeUtils.parseUtc(
      json['updatedAt'] ?? json['client_updated_at'] ?? json['updated_at'],
      fallback: endedAt ?? startedAt,
    );
    final deletedAt = DateTimeUtils.parseNullableUtc(
      json['deletedAt'] ?? json['deleted_at'],
    );

    final rawSets = json['sets'];
    final sets = rawSets is List
        ? rawSets
            .whereType<Map>()
            .map((e) => SetLog.fromJson(Map<String, dynamic>.from(e)))
            .toList()
        : <SetLog>[];

    final rawExercises = json['exercises'];
    final exercises = rawExercises is List
        ? rawExercises
            .whereType<Map>()
            .map((e) =>
                WorkoutExerciseLog.fromJson(Map<String, dynamic>.from(e)))
            .toList()
        : <WorkoutExerciseLog>[];

    return WorkoutSession(
      id: (json['client_id'] ?? json['id'] ?? '').toString(),
      accountId: json['accountId']?.toString() ?? defaultAccountId,
      title: (json['title'] ?? '').toString(),
      category: (json['category'] ?? 'Gym').toString(),
      startedAt: startedAt,
      endedAt: endedAt,
      durationMinutes:
          (json['durationMinutes'] ?? json['duration_minutes'] as num?)
                  ?.toInt() ??
              0,
      status: WorkoutStatus.fromString(json['status']),
      notes: (json['notes'] ?? '').toString(),
      exercises: exercises,
      sets: sets,
      createdAt: createdAt,
      updatedAt: updatedAt,
      deletedAt: deletedAt,
      syncStatus: SyncStatus.fromString(
        json['syncStatus'],
        fallback: SyncStatus.synced,
      ),
      version: (json['version'] as num?)?.toInt() ?? 1,
    );
  }
}

class HealthMetric {
  final String id;
  final String? accountId;
  final String type;
  final double value;
  final String unit;
  final DateTime recordedAt;
  final DateTime createdAt;
  final DateTime updatedAt;
  final DateTime? deletedAt;
  final SyncStatus syncStatus;
  final int version;

  HealthMetric({
    required this.id,
    this.accountId,
    required this.type,
    required this.value,
    required this.unit,
    required DateTime recordedAt,
    DateTime? createdAt,
    DateTime? updatedAt,
    DateTime? deletedAt,
    this.syncStatus = SyncStatus.synced,
    this.version = 1,
  })  : recordedAt = recordedAt.toUtc(),
        createdAt = (createdAt ?? recordedAt).toUtc(),
        updatedAt = (updatedAt ?? recordedAt).toUtc(),
        deletedAt = deletedAt?.toUtc();

  bool get isDeleted => deletedAt != null;

  HealthMetric copyWith({
    String? id,
    String? accountId,
    String? type,
    double? value,
    String? unit,
    DateTime? recordedAt,
    DateTime? createdAt,
    DateTime? updatedAt,
    DateTime? deletedAt,
    bool clearDeletedAt = false,
    SyncStatus? syncStatus,
    int? version,
  }) {
    return HealthMetric(
      id: id ?? this.id,
      accountId: accountId ?? this.accountId,
      type: type ?? this.type,
      value: value ?? this.value,
      unit: unit ?? this.unit,
      recordedAt: recordedAt ?? this.recordedAt,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
      deletedAt: clearDeletedAt ? null : (deletedAt ?? this.deletedAt),
      syncStatus: syncStatus ?? this.syncStatus,
      version: version ?? this.version,
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        if (accountId != null) 'accountId': accountId,
        'type': type,
        'value': value,
        'unit': unit,
        'recordedAt': DateTimeUtils.toUtcIso(recordedAt),
        'createdAt': DateTimeUtils.toUtcIso(createdAt),
        'updatedAt': DateTimeUtils.toUtcIso(updatedAt),
        'deletedAt': deletedAt == null ? null : DateTimeUtils.toUtcIso(deletedAt!),
        'syncStatus': syncStatus.name,
        'version': version,
      };

  Map<String, dynamic> toSyncPayload() => {
        'id': id,
        'type': type,
        'value': value,
        'unit': unit,
        'recordedAt': DateTimeUtils.toUtcIso(recordedAt),
        'updatedAt': DateTimeUtils.toUtcIso(updatedAt),
        'version': version,
        if (deletedAt != null) 'deletedAt': DateTimeUtils.toUtcIso(deletedAt!),
      };

  factory HealthMetric.fromJson(
    Map<String, dynamic> json, {
    String? defaultAccountId,
  }) {
    final recordedAt = DateTimeUtils.parseUtc(
      json['recordedAt'] ?? json['recorded_at'],
    );
    final createdAt = DateTimeUtils.parseUtc(
      json['createdAt'] ?? json['created_at'],
      fallback: recordedAt,
    );
    final updatedAt = DateTimeUtils.parseUtc(
      json['updatedAt'] ?? json['client_updated_at'] ?? json['updated_at'],
      fallback: recordedAt,
    );
    final deletedAt = DateTimeUtils.parseNullableUtc(
      json['deletedAt'] ?? json['deleted_at'],
    );

    return HealthMetric(
      id: (json['client_id'] ?? json['id'] ?? '').toString(),
      accountId: json['accountId']?.toString() ?? defaultAccountId,
      type: (json['type'] ?? '').toString(),
      value: (json['value'] as num?)?.toDouble() ?? 0.0,
      unit: (json['unit'] ?? '').toString(),
      recordedAt: recordedAt,
      createdAt: createdAt,
      updatedAt: updatedAt,
      deletedAt: deletedAt,
      syncStatus: SyncStatus.fromString(
        json['syncStatus'],
        fallback: SyncStatus.synced,
      ),
      version: (json['version'] as num?)?.toInt() ?? 1,
    );
  }
}
