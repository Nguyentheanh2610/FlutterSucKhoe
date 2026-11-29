class Exercise {
  final String id;
  final String name;
  final String category;
  final String muscleGroup;
  final String description;

  const Exercise({
    required this.id,
    required this.name,
    required this.category,
    required this.muscleGroup,
    this.description = '',
  });

  Map<String, dynamic> toJson() => {
        'id': id,
        'name': name,
        'category': category,
        'muscleGroup': muscleGroup,
        'description': description,
      };

  factory Exercise.fromJson(Map<String, dynamic> json) => Exercise(
        id: json['id'],
        name: json['name'],
        category: json['category'],
        muscleGroup: json['muscleGroup'],
        description: json['description'] ?? '',
      );
}

class SetLog {
  final int setNumber;
  final double weightKg;
  final int reps;
  final bool completed;

  const SetLog({
    required this.setNumber,
    required this.weightKg,
    required this.reps,
    this.completed = true,
  });

  Map<String, dynamic> toJson() => {
        'setNumber': setNumber,
        'weightKg': weightKg,
        'reps': reps,
        'completed': completed,
      };

  factory SetLog.fromJson(Map<String, dynamic> json) => SetLog(
        setNumber: json['setNumber'],
        weightKg: (json['weightKg'] as num).toDouble(),
        reps: json['reps'],
        completed: json['completed'] ?? true,
      );
}

class WorkoutSession {
  final String id;
  final String title;
  final String category;
  final DateTime startedAt;
  final DateTime? endedAt;
  final int durationMinutes;
  final List<SetLog> sets;

  const WorkoutSession({
    required this.id,
    required this.title,
    required this.category,
    required this.startedAt,
    this.endedAt,
    required this.durationMinutes,
    required this.sets,
  });

  Map<String, dynamic> toJson() => {
        'id': id,
        'title': title,
        'category': category,
        'startedAt': startedAt.toIso8601String(),
        'endedAt': endedAt?.toIso8601String(),
        'durationMinutes': durationMinutes,
        'sets': sets.map((e) => e.toJson()).toList(),
      };

  factory WorkoutSession.fromJson(Map<String, dynamic> json) => WorkoutSession(
        id: json['id'],
        title: json['title'],
        category: json['category'],
        startedAt: DateTime.parse(json['startedAt']),
        endedAt:
            json['endedAt'] == null ? null : DateTime.parse(json['endedAt']),
        durationMinutes: json['durationMinutes'] ?? 0,
        sets: (json['sets'] as List? ?? [])
            .map((e) => SetLog.fromJson(Map<String, dynamic>.from(e)))
            .toList(),
      );
}

class HealthMetric {
  final String id;
  final String type;
  final double value;
  final String unit;
  final DateTime recordedAt;

  const HealthMetric({
    required this.id,
    required this.type,
    required this.value,
    required this.unit,
    required this.recordedAt,
  });

  Map<String, dynamic> toJson() => {
        'id': id,
        'type': type,
        'value': value,
        'unit': unit,
        'recordedAt': recordedAt.toIso8601String(),
      };

  factory HealthMetric.fromJson(Map<String, dynamic> json) => HealthMetric(
        id: json['id'],
        type: json['type'],
        value: (json['value'] as num).toDouble(),
        unit: json['unit'],
        recordedAt: DateTime.parse(json['recordedAt']),
      );
}
