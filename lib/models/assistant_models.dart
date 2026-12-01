import '../core/date_time_utils.dart';

enum AssistantIntent {
  greeting,
  workoutRecommendation,
  workoutToday,
  workoutHistory,
  workoutConsistency,
  progressSummary,
  progressExplanation,
  weightAnalysis,
  sleepAnalysis,
  recoveryStatus,
  restRecommendation,
  planExplanation,
  missedWorkout,
  exerciseInformation,
  appHelp,
  gamificationStatus,
  unsupported,
  unknown,
}

class AssistantIntentMatch {
  final AssistantIntent intent;
  final double confidence;
  final Map<String, String> parameters;
  final List<String> matchedKeywords;

  const AssistantIntentMatch({
    required this.intent,
    required this.confidence,
    this.parameters = const {},
    this.matchedKeywords = const [],
  });
}

enum AssistantActionType {
  openPlannedWorkout,
  openTrainingPlan,
  openTrainingProfile,
  openExerciseLibrary,
  openExerciseDetail,
  openActiveWorkout,
  openSleepTracking,
  openWellnessCheckIn,
  openRecoveryDashboard,
  openHealthMetrics,
  openProgressTab,
  openWorkoutTab,
}

class AssistantAction {
  final AssistantActionType type;
  final String label;
  final String? targetId;
  final bool requiresConfirmation;

  const AssistantAction({
    required this.type,
    required this.label,
    this.targetId,
    this.requiresConfirmation = false,
  });

  Map<String, dynamic> toJson() => {
        'type': type.name,
        'label': label,
        if (targetId != null) 'targetId': targetId,
        'requiresConfirmation': requiresConfirmation,
      };

  factory AssistantAction.fromJson(Map<String, dynamic> json) {
    final rawType = json['type']?.toString();
    final type = AssistantActionType.values.firstWhere(
      (t) => t.name == rawType,
      orElse: () => AssistantActionType.openWorkoutTab,
    );
    return AssistantAction(
      type: type,
      label: (json['label'] ?? '').toString(),
      targetId: json['targetId']?.toString(),
      requiresConfirmation: json['requiresConfirmation'] == true,
    );
  }
}

class AssistantDataAvailability {
  final bool hasCompletedWorkouts;
  final bool hasActivePlan;
  final bool hasTrainingProfile;
  final bool hasSleepData;
  final bool hasCheckInData;
  final bool hasWeightData;

  const AssistantDataAvailability({
    required this.hasCompletedWorkouts,
    required this.hasActivePlan,
    required this.hasTrainingProfile,
    required this.hasSleepData,
    required this.hasCheckInData,
    required this.hasWeightData,
  });

  bool get hasAnyData =>
      hasCompletedWorkouts ||
      hasActivePlan ||
      hasTrainingProfile ||
      hasSleepData ||
      hasCheckInData ||
      hasWeightData;
}

class AssistantResponse {
  final String text;
  final AssistantIntent intent;
  final double confidence;
  final String? title;
  final String? reason;
  final List<String> evidence;
  final List<String> suggestions;
  final List<AssistantAction> actions;
  final AssistantDataAvailability dataAvailability;
  final bool isSafetyBlocked;

  const AssistantResponse({
    required this.text,
    required this.intent,
    required this.confidence,
    this.title,
    this.reason,
    this.evidence = const [],
    this.suggestions = const [],
    this.actions = const [],
    required this.dataAvailability,
    this.isSafetyBlocked = false,
  });
}

enum AssistantMessageRole { user, assistant }

class AssistantMessage {
  final String id;
  final AssistantMessageRole role;
  final String content;
  final DateTime timestamp;
  final AssistantIntent? intent;
  final String? title;
  final String? reason;
  final List<String> evidence;
  final List<String> suggestions;
  final List<AssistantAction> actions;
  final bool isSafetyBlocked;

  AssistantMessage({
    required this.id,
    required this.role,
    required this.content,
    DateTime? timestamp,
    this.intent,
    this.title,
    this.reason,
    this.evidence = const [],
    this.suggestions = const [],
    this.actions = const [],
    this.isSafetyBlocked = false,
  }) : timestamp = (timestamp ?? DateTime.now()).toUtc();

  Map<String, dynamic> toJson() => {
        'id': id,
        'role': role.name,
        'content': content,
        'timestamp': DateTimeUtils.toUtcIso(timestamp),
        if (intent != null) 'intent': intent!.name,
        if (title != null) 'title': title,
        if (reason != null) 'reason': reason,
        if (evidence.isNotEmpty) 'evidence': evidence,
        if (suggestions.isNotEmpty) 'suggestions': suggestions,
        if (actions.isNotEmpty)
          'actions': actions.map((a) => a.toJson()).toList(),
        if (isSafetyBlocked) 'isSafetyBlocked': true,
      };

  factory AssistantMessage.fromJson(Map<String, dynamic> json) {
    final roleStr = json['role']?.toString();
    final role = roleStr == AssistantMessageRole.user.name
        ? AssistantMessageRole.user
        : AssistantMessageRole.assistant;
    final intentStr = json['intent']?.toString();
    final intent = intentStr == null
        ? null
        : AssistantIntent.values.firstWhere(
            (i) => i.name == intentStr,
            orElse: () => AssistantIntent.unknown,
          );
    final rawActions = json['actions'];
    return AssistantMessage(
      id: (json['id'] ?? '').toString(),
      role: role,
      content: (json['content'] ?? '').toString(),
      timestamp: DateTimeUtils.parseUtc(json['timestamp']),
      intent: intent,
      title: json['title']?.toString(),
      reason: json['reason']?.toString(),
      evidence: (json['evidence'] as List? ?? const [])
          .map((e) => e.toString())
          .toList(),
      suggestions: (json['suggestions'] as List? ?? const [])
          .map((e) => e.toString())
          .toList(),
      actions: rawActions is List
          ? rawActions
              .whereType<Map>()
              .map((e) => AssistantAction.fromJson(Map<String, dynamic>.from(e)))
              .toList()
          : const [],
      isSafetyBlocked: json['isSafetyBlocked'] == true,
    );
  }
}
