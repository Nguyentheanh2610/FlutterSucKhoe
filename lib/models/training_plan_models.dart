import '../core/date_time_utils.dart';
import 'fitness_models.dart';
import 'sync_models.dart';

enum TrainingGoal {
  muscleGain(
    'Tăng cơ',
    'Ưu tiên các bài tập kháng lực và tăng khối lượng cơ bắp cân đối.',
  ),
  fatLoss(
    'Giảm mỡ',
    'Kết hợp tập sức mạnh và cardio để tăng tiêu hao năng lượng hợp lý.',
  ),
  endurance(
    'Tăng sức bền',
    'Tập trung cải thiện sức bền tim mạch và khả năng duy trì vận động.',
  ),
  generalFitness(
    'Sức khỏe tổng thể',
    'Cân bằng giữa sức mạnh, tim mạch và độ linh hoạt cho lối sống khỏe.',
  ),
  maintenance(
    'Duy trì thể lực',
    'Giữ thói quen vận động đều đặn với cường độ vừa phải, dễ duy trì.',
  ),
  strength(
    'Tăng sức mạnh',
    'Ưu tiên các bài tập sức mạnh cơ bản với mức tạ và thời gian nghỉ phù hợp.',
  );

  final String label;
  final String description;

  const TrainingGoal(this.label, this.description);

  static TrainingGoal fromString(Object? raw) {
    if (raw is String) {
      for (final g in TrainingGoal.values) {
        if (g.name == raw) return g;
      }
    }
    return TrainingGoal.generalFitness;
  }
}

enum TrainingLevel {
  beginner('Người mới bắt đầu', 'Beginner'),
  intermediate('Trung cấp', 'Intermediate'),
  advanced('Nâng cao', 'Advanced');

  final String label;
  final String exerciseLevel;

  const TrainingLevel(this.label, this.exerciseLevel);

  static TrainingLevel fromString(Object? raw) {
    if (raw is String) {
      for (final l in TrainingLevel.values) {
        if (l.name == raw || l.exerciseLevel == raw) return l;
      }
    }
    return TrainingLevel.beginner;
  }
}

enum TrainingPlanStatus {
  draft('Bản nháp'),
  active('Đang áp dụng'),
  paused('Tạm dừng'),
  completed('Hoàn thành'),
  archived('Lưu trữ');

  final String label;
  const TrainingPlanStatus(this.label);

  static TrainingPlanStatus fromString(Object? raw) {
    if (raw is String) {
      for (final s in TrainingPlanStatus.values) {
        if (s.name == raw) return s;
      }
    }
    return TrainingPlanStatus.active;
  }
}

enum PlannedSessionStatus {
  upcoming('Sắp tới'),
  today('Hôm nay'),
  completed('Hoàn thành'),
  missed('Bỏ lỡ'),
  skipped('Đã bỏ qua'),
  restDay('Ngày nghỉ');

  final String label;
  const PlannedSessionStatus(this.label);
}

class TrainingProfile {
  final String id;
  final String? accountId;
  final TrainingGoal goal;
  final TrainingLevel level;
  final int daysPerWeek;
  final int sessionDurationMinutes;
  final List<String> availableEquipment;
  final List<int> availableWeekdays;
  final int? age;
  final double? heightCm;
  final double? weightKg;
  final String? activityLevel;
  final DateTime updatedAt;
  final int version;
  final SyncStatus syncStatus;

  TrainingProfile({
    required this.id,
    this.accountId,
    required this.goal,
    required this.level,
    required this.daysPerWeek,
    required this.sessionDurationMinutes,
    required this.availableEquipment,
    required this.availableWeekdays,
    this.age,
    this.heightCm,
    this.weightKg,
    this.activityLevel,
    DateTime? updatedAt,
    this.version = 1,
    this.syncStatus = SyncStatus.pending,
  }) : updatedAt = (updatedAt ?? DateTime.now()).toUtc();

  TrainingProfile copyWith({
    String? id,
    String? accountId,
    TrainingGoal? goal,
    TrainingLevel? level,
    int? daysPerWeek,
    int? sessionDurationMinutes,
    List<String>? availableEquipment,
    List<int>? availableWeekdays,
    int? age,
    bool clearAge = false,
    double? heightCm,
    bool clearHeight = false,
    double? weightKg,
    bool clearWeight = false,
    String? activityLevel,
    DateTime? updatedAt,
    int? version,
    SyncStatus? syncStatus,
  }) {
    return TrainingProfile(
      id: id ?? this.id,
      accountId: accountId ?? this.accountId,
      goal: goal ?? this.goal,
      level: level ?? this.level,
      daysPerWeek: daysPerWeek ?? this.daysPerWeek,
      sessionDurationMinutes:
          sessionDurationMinutes ?? this.sessionDurationMinutes,
      availableEquipment: availableEquipment ?? this.availableEquipment,
      availableWeekdays: availableWeekdays ?? this.availableWeekdays,
      age: clearAge ? null : (age ?? this.age),
      heightCm: clearHeight ? null : (heightCm ?? this.heightCm),
      weightKg: clearWeight ? null : (weightKg ?? this.weightKg),
      activityLevel: activityLevel ?? this.activityLevel,
      updatedAt: updatedAt ?? this.updatedAt,
      version: version ?? this.version,
      syncStatus: syncStatus ?? this.syncStatus,
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        if (accountId != null) 'accountId': accountId,
        'goal': goal.name,
        'level': level.name,
        'daysPerWeek': daysPerWeek,
        'sessionDurationMinutes': sessionDurationMinutes,
        'availableEquipment': availableEquipment,
        'availableWeekdays': availableWeekdays,
        if (age != null) 'age': age,
        if (heightCm != null) 'heightCm': heightCm,
        if (weightKg != null) 'weightKg': weightKg,
        if (activityLevel != null) 'activityLevel': activityLevel,
        'updatedAt': DateTimeUtils.toUtcIso(updatedAt),
        'version': version,
        'syncStatus': syncStatus.name,
      };

  Map<String, dynamic> toSyncPayload() => {
        'id': id,
        'goal': goal.name,
        'level': level.name,
        'daysPerWeek': daysPerWeek,
        'sessionDurationMinutes': sessionDurationMinutes,
        'availableEquipment': availableEquipment,
        'availableWeekdays': availableWeekdays,
        if (age != null) 'age': age,
        if (heightCm != null) 'heightCm': heightCm,
        if (weightKg != null) 'weightKg': weightKg,
        if (activityLevel != null) 'activityLevel': activityLevel,
        'updatedAt': DateTimeUtils.toUtcIso(updatedAt),
        'version': version,
      };

  factory TrainingProfile.fromJson(
    Map<String, dynamic> json, {
    String? defaultAccountId,
  }) {
    final rawEquip = json['availableEquipment'] ?? json['available_equipment'];
    final rawDays = json['availableWeekdays'] ?? json['available_weekdays'];
    return TrainingProfile(
      id: (json['client_id'] ?? json['id'] ?? '').toString(),
      accountId: json['accountId']?.toString() ?? defaultAccountId,
      goal: TrainingGoal.fromString(json['goal']),
      level: TrainingLevel.fromString(json['level']),
      daysPerWeek:
          (json['daysPerWeek'] ?? json['days_per_week'] as num?)?.toInt() ?? 3,
      sessionDurationMinutes: (json['sessionDurationMinutes'] ??
                  json['session_duration_minutes'] as num?)
              ?.toInt() ??
          45,
      availableEquipment: rawEquip is List
          ? rawEquip.map((e) => e.toString()).toList()
          : const ['Không cần dụng cụ'],
      availableWeekdays: rawDays is List
          ? rawDays
              .map((e) => (e as num?)?.toInt() ?? 1)
              .where((d) => d >= 1 && d <= 7)
              .toList()
          : const [1, 3, 5],
      age: (json['age'] as num?)?.toInt(),
      heightCm: (json['heightCm'] ?? json['height_cm'] as num?)?.toDouble(),
      weightKg: (json['weightKg'] ?? json['weight_kg'] as num?)?.toDouble(),
      activityLevel:
          (json['activityLevel'] ?? json['activity_level'])?.toString(),
      updatedAt: DateTimeUtils.parseUtc(
        json['updatedAt'] ?? json['client_updated_at'] ?? json['updated_at'],
      ),
      version: (json['version'] as num?)?.toInt() ?? 1,
      syncStatus: SyncStatus.fromString(
        json['syncStatus'],
        fallback: SyncStatus.synced,
      ),
    );
  }
}

class PlannedWorkout {
  final String id;
  final String title;
  final String category;
  final int weekday; // 1 (T2) .. 7 (CN)
  final int estimatedMinutes;
  final String primaryMuscleGroup;
  final String guidance;
  final List<WorkoutExerciseLog> exercises;
  final String? completedSessionId;
  final bool isSkipped;

  const PlannedWorkout({
    required this.id,
    required this.title,
    required this.category,
    required this.weekday,
    required this.estimatedMinutes,
    required this.primaryMuscleGroup,
    this.guidance = '',
    this.exercises = const [],
    this.completedSessionId,
    this.isSkipped = false,
  });

  PlannedWorkout copyWith({
    String? id,
    String? title,
    String? category,
    int? weekday,
    int? estimatedMinutes,
    String? primaryMuscleGroup,
    String? guidance,
    List<WorkoutExerciseLog>? exercises,
    String? completedSessionId,
    bool clearCompletedSession = false,
    bool? isSkipped,
  }) {
    return PlannedWorkout(
      id: id ?? this.id,
      title: title ?? this.title,
      category: category ?? this.category,
      weekday: weekday ?? this.weekday,
      estimatedMinutes: estimatedMinutes ?? this.estimatedMinutes,
      primaryMuscleGroup: primaryMuscleGroup ?? this.primaryMuscleGroup,
      guidance: guidance ?? this.guidance,
      exercises: exercises ?? this.exercises,
      completedSessionId: clearCompletedSession
          ? null
          : (completedSessionId ?? this.completedSessionId),
      isSkipped: isSkipped ?? this.isSkipped,
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'title': title,
        'category': category,
        'weekday': weekday,
        'estimatedMinutes': estimatedMinutes,
        'primaryMuscleGroup': primaryMuscleGroup,
        'guidance': guidance,
        'exercises': exercises.map((e) => e.toJson()).toList(),
        if (completedSessionId != null)
          'completedSessionId': completedSessionId,
        'isSkipped': isSkipped,
      };

  factory PlannedWorkout.fromJson(Map<String, dynamic> json) {
    final rawExercises = json['exercises'];
    return PlannedWorkout(
      id: (json['id'] ?? '').toString(),
      title: (json['title'] ?? '').toString(),
      category: (json['category'] ?? 'Gym').toString(),
      weekday: ((json['weekday'] as num?)?.toInt() ?? 1).clamp(1, 7),
      estimatedMinutes: (json['estimatedMinutes'] as num?)?.toInt() ?? 30,
      primaryMuscleGroup: (json['primaryMuscleGroup'] ?? 'Toàn thân').toString(),
      guidance: (json['guidance'] ?? '').toString(),
      exercises: rawExercises is List
          ? rawExercises
              .whereType<Map>()
              .map((e) =>
                  WorkoutExerciseLog.fromJson(Map<String, dynamic>.from(e)))
              .toList()
          : const [],
      completedSessionId: json['completedSessionId']?.toString(),
      isSkipped: json['isSkipped'] is bool ? json['isSkipped'] as bool : false,
    );
  }
}

class TrainingPlan {
  final String id;
  final String? accountId;
  final String name;
  final TrainingGoal goal;
  final TrainingLevel level;
  final DateTime startDate;
  final DateTime endDate;
  final int daysPerWeek;
  final TrainingPlanStatus status;
  final List<PlannedWorkout> workouts;
  final DateTime createdAt;
  final DateTime updatedAt;
  final DateTime? deletedAt;
  final int version;
  final SyncStatus syncStatus;

  TrainingPlan({
    required this.id,
    this.accountId,
    required this.name,
    required this.goal,
    required this.level,
    required DateTime startDate,
    required DateTime endDate,
    required this.daysPerWeek,
    this.status = TrainingPlanStatus.active,
    this.workouts = const [],
    DateTime? createdAt,
    DateTime? updatedAt,
    DateTime? deletedAt,
    this.version = 1,
    this.syncStatus = SyncStatus.pending,
  })  : startDate = startDate.toUtc(),
        endDate = endDate.toUtc(),
        createdAt = (createdAt ?? startDate).toUtc(),
        updatedAt = (updatedAt ?? DateTime.now()).toUtc(),
        deletedAt = deletedAt?.toUtc();

  bool get isDeleted => deletedAt != null;

  TrainingPlan copyWith({
    String? id,
    String? accountId,
    String? name,
    TrainingGoal? goal,
    TrainingLevel? level,
    DateTime? startDate,
    DateTime? endDate,
    int? daysPerWeek,
    TrainingPlanStatus? status,
    List<PlannedWorkout>? workouts,
    DateTime? createdAt,
    DateTime? updatedAt,
    DateTime? deletedAt,
    bool clearDeletedAt = false,
    int? version,
    SyncStatus? syncStatus,
  }) {
    return TrainingPlan(
      id: id ?? this.id,
      accountId: accountId ?? this.accountId,
      name: name ?? this.name,
      goal: goal ?? this.goal,
      level: level ?? this.level,
      startDate: startDate ?? this.startDate,
      endDate: endDate ?? this.endDate,
      daysPerWeek: daysPerWeek ?? this.daysPerWeek,
      status: status ?? this.status,
      workouts: workouts ?? this.workouts,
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
        'name': name,
        'goal': goal.name,
        'level': level.name,
        'startDate': DateTimeUtils.toVietnamDateString(startDate),
        'endDate': DateTimeUtils.toVietnamDateString(endDate),
        'daysPerWeek': daysPerWeek,
        'status': status.name,
        'workouts': workouts.map((w) => w.toJson()).toList(),
        'createdAt': DateTimeUtils.toUtcIso(createdAt),
        'updatedAt': DateTimeUtils.toUtcIso(updatedAt),
        'deletedAt': deletedAt == null ? null : DateTimeUtils.toUtcIso(deletedAt!),
        'version': version,
        'syncStatus': syncStatus.name,
      };

  Map<String, dynamic> toSyncPayload() => {
        'id': id,
        'name': name,
        'goal': goal.name,
        'level': level.name,
        'startDate': DateTimeUtils.toVietnamDateString(startDate),
        'endDate': DateTimeUtils.toVietnamDateString(endDate),
        'daysPerWeek': daysPerWeek,
        'status': status.name,
        'workouts': workouts.map((w) => w.toJson()).toList(),
        'updatedAt': DateTimeUtils.toUtcIso(updatedAt),
        'version': version,
        if (deletedAt != null) 'deletedAt': DateTimeUtils.toUtcIso(deletedAt!),
      };

  factory TrainingPlan.fromJson(
    Map<String, dynamic> json, {
    String? defaultAccountId,
  }) {
    final start = DateTimeUtils.parseVietnamDateOrUtc(
      json['startDate'] ?? json['start_date'],
    );
    final end = DateTimeUtils.parseVietnamDateOrUtc(
      json['endDate'] ?? json['end_date'],
      fallback: start.add(const Duration(days: 28)),
    );
    final rawWorkouts = json['workouts'];
    return TrainingPlan(
      id: (json['client_id'] ?? json['id'] ?? '').toString(),
      accountId: json['accountId']?.toString() ?? defaultAccountId,
      name: (json['name'] ?? '').toString(),
      goal: TrainingGoal.fromString(json['goal']),
      level: TrainingLevel.fromString(json['level']),
      startDate: start,
      endDate: end,
      daysPerWeek:
          (json['daysPerWeek'] ?? json['days_per_week'] as num?)?.toInt() ?? 3,
      status: TrainingPlanStatus.fromString(json['status']),
      workouts: rawWorkouts is List
          ? rawWorkouts
              .whereType<Map>()
              .map((w) => PlannedWorkout.fromJson(Map<String, dynamic>.from(w)))
              .toList()
          : const [],
      createdAt: DateTimeUtils.parseUtc(
        json['createdAt'] ?? json['created_at'],
        fallback: start,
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

enum RecommendationPriority { low, medium, high }

enum RecommendationStatus { unread, applied, dismissed }

enum RecommendationActionType {
  reduceDays,
  reduceDuration,
  shiftWeekdays,
  increaseDifficulty,
  resumeLight,
  none,
}

class PlanRecommendation {
  final String id;
  final String planId;
  final String title;
  final String content;
  final String reason;
  final RecommendationPriority priority;
  final RecommendationActionType actionType;
  final RecommendationStatus status;
  final DateTime createdAt;

  PlanRecommendation({
    required this.id,
    required this.planId,
    required this.title,
    required this.content,
    required this.reason,
    this.priority = RecommendationPriority.medium,
    this.actionType = RecommendationActionType.none,
    this.status = RecommendationStatus.unread,
    DateTime? createdAt,
  }) : createdAt = (createdAt ?? DateTime.now()).toUtc();

  PlanRecommendation copyWith({
    RecommendationStatus? status,
  }) {
    return PlanRecommendation(
      id: id,
      planId: planId,
      title: title,
      content: content,
      reason: reason,
      priority: priority,
      actionType: actionType,
      status: status ?? this.status,
      createdAt: createdAt,
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'planId': planId,
        'title': title,
        'content': content,
        'reason': reason,
        'priority': priority.name,
        'actionType': actionType.name,
        'status': status.name,
        'createdAt': DateTimeUtils.toUtcIso(createdAt),
      };

  factory PlanRecommendation.fromJson(Map<String, dynamic> json) {
    return PlanRecommendation(
      id: (json['id'] ?? '').toString(),
      planId: (json['planId'] ?? '').toString(),
      title: (json['title'] ?? '').toString(),
      content: (json['content'] ?? '').toString(),
      reason: (json['reason'] ?? '').toString(),
      priority: RecommendationPriority.values.firstWhere(
        (e) => e.name == json['priority'],
        orElse: () => RecommendationPriority.medium,
      ),
      actionType: RecommendationActionType.values.firstWhere(
        (e) => e.name == json['actionType'],
        orElse: () => RecommendationActionType.none,
      ),
      status: RecommendationStatus.values.firstWhere(
        (e) => e.name == json['status'],
        orElse: () => RecommendationStatus.unread,
      ),
      createdAt: DateTimeUtils.parseUtc(json['createdAt']),
    );
  }
}

class PlanProgressSummary {
  final int scheduledThisWeek;
  final int completedThisWeek;
  final int missedThisWeek;
  final int restDaysThisWeek;
  final double weeklyCompletionRate;
  final int totalCompletedInPlan;
  final int totalMinutesInPlan;
  final int totalSetsInPlan;
  final double totalVolumeInPlan;
  final int streakWeeks;
  final String evaluationMessage;

  const PlanProgressSummary({
    required this.scheduledThisWeek,
    required this.completedThisWeek,
    required this.missedThisWeek,
    required this.restDaysThisWeek,
    required this.weeklyCompletionRate,
    required this.totalCompletedInPlan,
    required this.totalMinutesInPlan,
    required this.totalSetsInPlan,
    required this.totalVolumeInPlan,
    required this.streakWeeks,
    required this.evaluationMessage,
  });
}
