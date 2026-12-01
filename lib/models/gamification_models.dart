import '../core/date_time_utils.dart';

class UserGamificationProfile {
  final int totalXp;
  final int currentLevel;
  final int currentLevelXp;
  final int nextLevelXp;
  final int currentStreak;
  final int longestStreak;
  final int totalCompletedWorkouts;
  final int totalAchievements;
  final DateTime lastUpdatedAt;

  UserGamificationProfile({
    this.totalXp = 0,
    this.currentLevel = 1,
    this.currentLevelXp = 0,
    this.nextLevelXp = 100,
    this.currentStreak = 0,
    this.longestStreak = 0,
    this.totalCompletedWorkouts = 0,
    this.totalAchievements = 0,
    DateTime? lastUpdatedAt,
  }) : lastUpdatedAt = (lastUpdatedAt ?? DateTime.now()).toUtc();

  String get levelTitle {
    switch (currentLevel) {
      case 1:
        return 'Beginner';
      case 2:
        return 'Active';
      case 3:
        return 'Consistent';
      case 4:
        return 'Dedicated';
      case 5:
        return 'Athlete';
      default:
        return 'Master Lv.$currentLevel';
    }
  }

  double get levelProgress =>
      nextLevelXp <= 0 ? 0.0 : (currentLevelXp / nextLevelXp).clamp(0.0, 1.0);

  UserGamificationProfile copyWith({
    int? totalXp,
    int? currentLevel,
    int? currentLevelXp,
    int? nextLevelXp,
    int? currentStreak,
    int? longestStreak,
    int? totalCompletedWorkouts,
    int? totalAchievements,
    DateTime? lastUpdatedAt,
  }) {
    return UserGamificationProfile(
      totalXp: totalXp ?? this.totalXp,
      currentLevel: currentLevel ?? this.currentLevel,
      currentLevelXp: currentLevelXp ?? this.currentLevelXp,
      nextLevelXp: nextLevelXp ?? this.nextLevelXp,
      currentStreak: currentStreak ?? this.currentStreak,
      longestStreak: longestStreak ?? this.longestStreak,
      totalCompletedWorkouts:
          totalCompletedWorkouts ?? this.totalCompletedWorkouts,
      totalAchievements: totalAchievements ?? this.totalAchievements,
      lastUpdatedAt: lastUpdatedAt ?? this.lastUpdatedAt,
    );
  }

  Map<String, dynamic> toJson() => {
        'totalXp': totalXp,
        'currentLevel': currentLevel,
        'currentLevelXp': currentLevelXp,
        'nextLevelXp': nextLevelXp,
        'currentStreak': currentStreak,
        'longestStreak': longestStreak,
        'totalCompletedWorkouts': totalCompletedWorkouts,
        'totalAchievements': totalAchievements,
        'lastUpdatedAt': DateTimeUtils.toUtcIso(lastUpdatedAt),
      };

  factory UserGamificationProfile.fromJson(Map<String, dynamic> json) {
    return UserGamificationProfile(
      totalXp: (json['totalXp'] as num?)?.toInt() ?? 0,
      currentLevel: (json['currentLevel'] as num?)?.toInt() ?? 1,
      currentLevelXp: (json['currentLevelXp'] as num?)?.toInt() ?? 0,
      nextLevelXp: (json['nextLevelXp'] as num?)?.toInt() ?? 100,
      currentStreak: (json['currentStreak'] as num?)?.toInt() ?? 0,
      longestStreak: (json['longestStreak'] as num?)?.toInt() ?? 0,
      totalCompletedWorkouts:
          (json['totalCompletedWorkouts'] as num?)?.toInt() ?? 0,
      totalAchievements: (json['totalAchievements'] as num?)?.toInt() ?? 0,
      lastUpdatedAt: DateTimeUtils.parseUtc(json['lastUpdatedAt']),
    );
  }
}

class XpTransaction {
  final String id; // Idempotency key
  final String sourceType;
  final String sourceId;
  final int xpAmount;
  final String description;
  final DateTime createdAt;

  XpTransaction({
    required this.id,
    required this.sourceType,
    required this.sourceId,
    required this.xpAmount,
    required this.description,
    DateTime? createdAt,
  }) : createdAt = (createdAt ?? DateTime.now()).toUtc();

  Map<String, dynamic> toJson() => {
        'id': id,
        'sourceType': sourceType,
        'sourceId': sourceId,
        'xpAmount': xpAmount,
        'description': description,
        'createdAt': DateTimeUtils.toUtcIso(createdAt),
      };

  factory XpTransaction.fromJson(Map<String, dynamic> json) {
    return XpTransaction(
      id: (json['id'] ?? '').toString(),
      sourceType: (json['sourceType'] ?? '').toString(),
      sourceId: (json['sourceId'] ?? '').toString(),
      xpAmount: (json['xpAmount'] as num?)?.toInt() ?? 0,
      description: (json['description'] ?? '').toString(),
      createdAt: DateTimeUtils.parseUtc(json['createdAt']),
    );
  }
}

enum AchievementCategory {
  workout('Buổi tập'),
  consistency('Đều đặn'),
  training('Đa dạng'),
  progress('Tiến bộ');

  final String label;
  const AchievementCategory(this.label);
}

class AchievementDefinition {
  final String id;
  final String title;
  final String description;
  final AchievementCategory category;
  final String iconName;
  final int target;
  final int rewardXp;

  const AchievementDefinition({
    required this.id,
    required this.title,
    required this.description,
    required this.category,
    required this.iconName,
    required this.target,
    this.rewardXp = 25,
  });
}

class AchievementProgress {
  final AchievementDefinition definition;
  final int currentProgress;
  final DateTime? unlockedAt;

  const AchievementProgress({
    required this.definition,
    required this.currentProgress,
    this.unlockedAt,
  });

  bool get isUnlocked => unlockedAt != null;
  double get progressRatio => definition.target <= 0
      ? 0.0
      : (currentProgress / definition.target).clamp(0.0, 1.0);
}

enum ChallengeCategory {
  frequency('Tần suất'),
  duration('Thời lượng'),
  exploration('Khám phá'),
  recovery('Phục hồi');

  final String label;
  const ChallengeCategory(this.label);
}

enum ChallengeStatus {
  available('Có thể tham gia'),
  active('Đang tham gia'),
  completed('Hoàn thành'),
  expired('Đã hết hạn');

  final String label;
  const ChallengeStatus(this.label);

  static ChallengeStatus fromString(Object? raw) {
    if (raw is String) {
      for (final s in ChallengeStatus.values) {
        if (s.name == raw) return s;
      }
    }
    return ChallengeStatus.available;
  }
}

class Challenge {
  final String id;
  final String title;
  final String description;
  final ChallengeCategory category;
  final DateTime startDate;
  final DateTime endDate;
  final int target;
  final int currentProgress;
  final int rewardXp;
  final ChallengeStatus status;
  final DateTime? completedAt;
  final bool rewardClaimed;

  Challenge({
    required this.id,
    required this.title,
    required this.description,
    required this.category,
    required DateTime startDate,
    required DateTime endDate,
    required this.target,
    this.currentProgress = 0,
    required this.rewardXp,
    this.status = ChallengeStatus.available,
    DateTime? completedAt,
    this.rewardClaimed = false,
  })  : startDate = startDate.toUtc(),
        endDate = endDate.toUtc(),
        completedAt = completedAt?.toUtc();

  double get progressRatio =>
      target <= 0 ? 0.0 : (currentProgress / target).clamp(0.0, 1.0);

  Challenge copyWith({
    int? currentProgress,
    ChallengeStatus? status,
    DateTime? completedAt,
    bool clearCompletedAt = false,
    bool? rewardClaimed,
  }) {
    return Challenge(
      id: id,
      title: title,
      description: description,
      category: category,
      startDate: startDate,
      endDate: endDate,
      target: target,
      currentProgress: currentProgress ?? this.currentProgress,
      rewardXp: rewardXp,
      status: status ?? this.status,
      completedAt: clearCompletedAt ? null : (completedAt ?? this.completedAt),
      rewardClaimed: rewardClaimed ?? this.rewardClaimed,
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'title': title,
        'description': description,
        'category': category.name,
        'startDate': DateTimeUtils.toUtcIso(startDate),
        'endDate': DateTimeUtils.toUtcIso(endDate),
        'target': target,
        'currentProgress': currentProgress,
        'rewardXp': rewardXp,
        'status': status.name,
        'completedAt':
            completedAt == null ? null : DateTimeUtils.toUtcIso(completedAt!),
        'rewardClaimed': rewardClaimed,
      };

  factory Challenge.fromJson(Map<String, dynamic> json) {
    final catStr = json['category']?.toString();
    final cat = ChallengeCategory.values.firstWhere(
      (c) => c.name == catStr,
      orElse: () => ChallengeCategory.frequency,
    );
    return Challenge(
      id: (json['id'] ?? '').toString(),
      title: (json['title'] ?? '').toString(),
      description: (json['description'] ?? '').toString(),
      category: cat,
      startDate: DateTimeUtils.parseUtc(json['startDate']),
      endDate: DateTimeUtils.parseUtc(json['endDate']),
      target: (json['target'] as num?)?.toInt() ?? 1,
      currentProgress: (json['currentProgress'] as num?)?.toInt() ?? 0,
      rewardXp: (json['rewardXp'] as num?)?.toInt() ?? 30,
      status: ChallengeStatus.fromString(json['status']),
      completedAt: DateTimeUtils.parseNullableUtc(json['completedAt']),
      rewardClaimed: json['rewardClaimed'] == true,
    );
  }
}

enum PersonalRecordType {
  maxWeightKg('Mức tạ cao nhất', 'kg'),
  maxReps('Reps tối đa', 'reps'),
  maxVolumeKg('Volume bài tập cao nhất', 'kg'),
  longestCardioMinutes('Thời lượng Cardio dài nhất', 'phút');

  final String label;
  final String unit;
  const PersonalRecordType(this.label, this.unit);
}

class PersonalRecord {
  final String id;
  final String exerciseId;
  final String exerciseName;
  final PersonalRecordType type;
  final double value;
  final String sessionId;
  final DateTime achievedAt;

  PersonalRecord({
    required this.id,
    required this.exerciseId,
    required this.exerciseName,
    required this.type,
    required this.value,
    required this.sessionId,
    DateTime? achievedAt,
  }) : achievedAt = (achievedAt ?? DateTime.now()).toUtc();

  Map<String, dynamic> toJson() => {
        'id': id,
        'exerciseId': exerciseId,
        'exerciseName': exerciseName,
        'type': type.name,
        'value': value,
        'sessionId': sessionId,
        'achievedAt': DateTimeUtils.toUtcIso(achievedAt),
      };

  factory PersonalRecord.fromJson(Map<String, dynamic> json) {
    final typeStr = json['type']?.toString();
    final type = PersonalRecordType.values.firstWhere(
      (t) => t.name == typeStr,
      orElse: () => PersonalRecordType.maxWeightKg,
    );
    return PersonalRecord(
      id: (json['id'] ?? '').toString(),
      exerciseId: (json['exerciseId'] ?? '').toString(),
      exerciseName: (json['exerciseName'] ?? '').toString(),
      type: type,
      value: (json['value'] as num?)?.toDouble() ?? 0.0,
      sessionId: (json['sessionId'] ?? '').toString(),
      achievedAt: DateTimeUtils.parseUtc(json['achievedAt']),
    );
  }
}

enum SmartNotificationType {
  workoutReminder('Nhắc lịch tập', 'Nhắc khi bạn có lịch tập trong ngày'),
  workoutCompletion('Hoàn thành buổi tập', 'Ghi nhận ngay sau khi kết thúc buổi tập'),
  weeklyGoal('Mục tiêu tuần', 'Cập nhật tiến độ mục tiêu tuần'),
  challengeReminder('Nhắc thử thách', 'Nhắc khi thử thách đang tham gia sắp hết hạn'),
  recoveryReminder('Nhắc phục hồi', 'Nhắc check-in cảm nhận phục hồi'),
  sleepReminder('Nhắc giờ nghỉ ngơi', 'Nhắc theo giờ đi ngủ bạn đã chọn'),
  comebackReminder('Nhắc quay lại tập luyện', 'Nhắc nhẹ nhàng khi bạn nghỉ vài ngày');

  final String label;
  final String description;
  const SmartNotificationType(this.label, this.description);
}

class NotificationPreferences {
  final bool masterEnabled;
  final Map<SmartNotificationType, bool> enabledTypes;
  final int workoutReminderHour;
  final int workoutReminderMinute;
  final int sleepReminderHour;
  final int sleepReminderMinute;
  final List<int> allowedWeekdays; // 1..7
  final int quietStartHour; // 0..23
  final int quietEndHour; // 0..23
  final int dailyLimit;
  final bool permissionGranted;

  const NotificationPreferences({
    this.masterEnabled = false,
    this.enabledTypes = const {
      SmartNotificationType.workoutReminder: true,
      SmartNotificationType.workoutCompletion: true,
      SmartNotificationType.weeklyGoal: true,
      SmartNotificationType.challengeReminder: true,
      SmartNotificationType.recoveryReminder: true,
      SmartNotificationType.sleepReminder: false,
      SmartNotificationType.comebackReminder: true,
    },
    this.workoutReminderHour = 18,
    this.workoutReminderMinute = 0,
    this.sleepReminderHour = 22,
    this.sleepReminderMinute = 30,
    this.allowedWeekdays = const [1, 2, 3, 4, 5, 6, 7],
    this.quietStartHour = 22,
    this.quietEndHour = 6,
    this.dailyLimit = 2,
    this.permissionGranted = false,
  });

  bool isTypeEnabled(SmartNotificationType type) =>
      masterEnabled && (enabledTypes[type] ?? false);

  NotificationPreferences copyWith({
    bool? masterEnabled,
    Map<SmartNotificationType, bool>? enabledTypes,
    int? workoutReminderHour,
    int? workoutReminderMinute,
    int? sleepReminderHour,
    int? sleepReminderMinute,
    List<int>? allowedWeekdays,
    int? quietStartHour,
    int? quietEndHour,
    int? dailyLimit,
    bool? permissionGranted,
  }) {
    return NotificationPreferences(
      masterEnabled: masterEnabled ?? this.masterEnabled,
      enabledTypes: enabledTypes ?? this.enabledTypes,
      workoutReminderHour: workoutReminderHour ?? this.workoutReminderHour,
      workoutReminderMinute:
          workoutReminderMinute ?? this.workoutReminderMinute,
      sleepReminderHour: sleepReminderHour ?? this.sleepReminderHour,
      sleepReminderMinute: sleepReminderMinute ?? this.sleepReminderMinute,
      allowedWeekdays: allowedWeekdays ?? this.allowedWeekdays,
      quietStartHour: quietStartHour ?? this.quietStartHour,
      quietEndHour: quietEndHour ?? this.quietEndHour,
      dailyLimit: dailyLimit ?? this.dailyLimit,
      permissionGranted: permissionGranted ?? this.permissionGranted,
    );
  }

  Map<String, dynamic> toJson() => {
        'masterEnabled': masterEnabled,
        'enabledTypes': enabledTypes.map((k, v) => MapEntry(k.name, v)),
        'workoutReminderHour': workoutReminderHour,
        'workoutReminderMinute': workoutReminderMinute,
        'sleepReminderHour': sleepReminderHour,
        'sleepReminderMinute': sleepReminderMinute,
        'allowedWeekdays': allowedWeekdays,
        'quietStartHour': quietStartHour,
        'quietEndHour': quietEndHour,
        'dailyLimit': dailyLimit,
        'permissionGranted': permissionGranted,
      };

  factory NotificationPreferences.fromJson(Map<String, dynamic> json) {
    final defaults = const NotificationPreferences().enabledTypes;
    final parsedTypes = Map<SmartNotificationType, bool>.from(defaults);
    final rawTypes = json['enabledTypes'];
    if (rawTypes is Map) {
      for (final type in SmartNotificationType.values) {
        if (rawTypes[type.name] is bool) {
          parsedTypes[type] = rawTypes[type.name] as bool;
        }
      }
    }
    return NotificationPreferences(
      masterEnabled: json['masterEnabled'] == true,
      enabledTypes: parsedTypes,
      workoutReminderHour:
          (json['workoutReminderHour'] as num?)?.toInt() ?? 18,
      workoutReminderMinute:
          (json['workoutReminderMinute'] as num?)?.toInt() ?? 0,
      sleepReminderHour: (json['sleepReminderHour'] as num?)?.toInt() ?? 22,
      sleepReminderMinute:
          (json['sleepReminderMinute'] as num?)?.toInt() ?? 30,
      allowedWeekdays: (json['allowedWeekdays'] as List?)
              ?.map((e) => (e as num).toInt())
              .toList() ??
          const [1, 2, 3, 4, 5, 6, 7],
      quietStartHour: (json['quietStartHour'] as num?)?.toInt() ?? 22,
      quietEndHour: (json['quietEndHour'] as num?)?.toInt() ?? 6,
      dailyLimit: (json['dailyLimit'] as num?)?.toInt() ?? 2,
      permissionGranted: json['permissionGranted'] == true,
    );
  }
}

class NotificationHistoryEntry {
  final String id;
  final SmartNotificationType type;
  final String title;
  final String body;
  final DateTime sentAt;
  final String dedupeKey;

  NotificationHistoryEntry({
    required this.id,
    required this.type,
    required this.title,
    required this.body,
    required DateTime sentAt,
    required this.dedupeKey,
  }) : sentAt = sentAt.toUtc();

  Map<String, dynamic> toJson() => {
        'id': id,
        'type': type.name,
        'title': title,
        'body': body,
        'sentAt': DateTimeUtils.toUtcIso(sentAt),
        'dedupeKey': dedupeKey,
      };

  factory NotificationHistoryEntry.fromJson(Map<String, dynamic> json) {
    final typeStr = json['type']?.toString();
    final type = SmartNotificationType.values.firstWhere(
      (t) => t.name == typeStr,
      orElse: () => SmartNotificationType.workoutReminder,
    );
    return NotificationHistoryEntry(
      id: (json['id'] ?? '').toString(),
      type: type,
      title: (json['title'] ?? '').toString(),
      body: (json['body'] ?? '').toString(),
      sentAt: DateTimeUtils.parseUtc(json['sentAt']),
      dedupeKey: (json['dedupeKey'] ?? '').toString(),
    );
  }
}

class GamificationState {
  final UserGamificationProfile profile;
  final List<XpTransaction> transactions;
  final Map<String, DateTime> unlockedAchievements;
  final List<Challenge> challenges;
  final List<PersonalRecord> personalRecords;

  const GamificationState({
    required this.profile,
    this.transactions = const [],
    this.unlockedAchievements = const {},
    this.challenges = const [],
    this.personalRecords = const [],
  });

  factory GamificationState.empty() => GamificationState(
        profile: UserGamificationProfile(),
      );

  GamificationState copyWith({
    UserGamificationProfile? profile,
    List<XpTransaction>? transactions,
    Map<String, DateTime>? unlockedAchievements,
    List<Challenge>? challenges,
    List<PersonalRecord>? personalRecords,
  }) {
    return GamificationState(
      profile: profile ?? this.profile,
      transactions: transactions ?? this.transactions,
      unlockedAchievements: unlockedAchievements ?? this.unlockedAchievements,
      challenges: challenges ?? this.challenges,
      personalRecords: personalRecords ?? this.personalRecords,
    );
  }

  Map<String, dynamic> toJson() => {
        'profile': profile.toJson(),
        'transactions': transactions.map((e) => e.toJson()).toList(),
        'unlockedAchievements': unlockedAchievements.map(
          (k, v) => MapEntry(k, DateTimeUtils.toUtcIso(v)),
        ),
        'challenges': challenges.map((e) => e.toJson()).toList(),
        'personalRecords': personalRecords.map((e) => e.toJson()).toList(),
      };

  factory GamificationState.fromJson(Map<String, dynamic> json) {
    final unlocked = <String, DateTime>{};
    final rawUnlocked = json['unlockedAchievements'];
    if (rawUnlocked is Map) {
      for (final entry in rawUnlocked.entries) {
        final dt = DateTimeUtils.parseNullableUtc(entry.value);
        if (dt != null) unlocked[entry.key.toString()] = dt;
      }
    }

    return GamificationState(
      profile: json['profile'] is Map
          ? UserGamificationProfile.fromJson(
              Map<String, dynamic>.from(json['profile'] as Map),
            )
          : UserGamificationProfile(),
      transactions: (json['transactions'] as List? ?? const [])
          .whereType<Map>()
          .map((e) => XpTransaction.fromJson(Map<String, dynamic>.from(e)))
          .toList(),
      unlockedAchievements: unlocked,
      challenges: (json['challenges'] as List? ?? const [])
          .whereType<Map>()
          .map((e) => Challenge.fromJson(Map<String, dynamic>.from(e)))
          .toList(),
      personalRecords: (json['personalRecords'] as List? ?? const [])
          .whereType<Map>()
          .map((e) => PersonalRecord.fromJson(Map<String, dynamic>.from(e)))
          .toList(),
    );
  }
}
