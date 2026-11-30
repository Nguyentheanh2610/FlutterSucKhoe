import 'package:uuid/uuid.dart';
import '../core/date_time_utils.dart';
import '../models/fitness_models.dart';
import '../models/sync_models.dart';
import '../models/training_plan_models.dart';
import '../repositories/exercise_repository.dart';

class SmartPlanGenerator {
  final ExerciseRepository _exerciseRepo;
  final Uuid _uuid;

  const SmartPlanGenerator({
    ExerciseRepository exerciseRepo = const ExerciseRepository(),
    Uuid uuid = const Uuid(),
  })  : _exerciseRepo = exerciseRepo,
        _uuid = uuid;

  TrainingPlan generatePlan({
    required TrainingProfile profile,
    String? customName,
    DateTime? nowOverride,
  }) {
    final now = (nowOverride ?? DateTime.now()).toUtc();
    final startDate = DateTimeUtils.startOfVietnamWeek(now);
    final endDate = startDate.add(const Duration(days: 28));

    final pool = _filterExercisesByProfile(profile);
    final weekdays = _resolveWeekdays(
      profile.daysPerWeek,
      profile.availableWeekdays,
    );
    final templates = _buildDayBlueprints(profile.goal, weekdays.length);

    final workouts = <PlannedWorkout>[];
    final usedRecently = <String>{};

    for (var i = 0; i < weekdays.length; i++) {
      final weekday = weekdays[i];
      final bp = templates[i % templates.length];
      final selected = _selectExercisesForDay(
        pool: pool,
        targetMuscles: bp.targetMuscles,
        preferredTypes: bp.preferredTypes,
        level: profile.level,
        targetMinutes: profile.sessionDurationMinutes,
        avoidIds: usedRecently,
      );

      // Keep rotation fresh across consecutive sessions.
      usedRecently
        ..clear()
        ..addAll(selected.map((e) => e.id));

      final exerciseLogs = _buildExerciseLogs(
        exercises: selected,
        goal: profile.goal,
        level: profile.level,
        targetMinutes: profile.sessionDurationMinutes,
      );

      final estimatedMinutes = _estimateMinutes(
        exerciseLogs,
        targetMinutes: profile.sessionDurationMinutes,
      );

      workouts.add(
        PlannedWorkout(
          id: _uuid.v4(),
          title: bp.title,
          category: bp.category,
          weekday: weekday,
          estimatedMinutes: estimatedMinutes,
          primaryMuscleGroup: bp.primaryMuscleGroup,
          guidance: bp.guidance,
          exercises: exerciseLogs,
        ),
      );
    }

    final planName = (customName != null && customName.trim().isNotEmpty)
        ? customName.trim()
        : 'Kế hoạch ${profile.goal.label} (${weekdays.length} buổi/tuần)';

    return TrainingPlan(
      id: _uuid.v4(),
      accountId: profile.accountId,
      name: planName,
      goal: profile.goal,
      level: profile.level,
      startDate: startDate,
      endDate: endDate,
      daysPerWeek: weekdays.length,
      status: TrainingPlanStatus.active,
      workouts: workouts,
      createdAt: now,
      updatedAt: now,
      version: 1,
      syncStatus: SyncStatus.pending,
    );
  }

  List<Exercise> _filterExercisesByProfile(TrainingProfile profile) {
    final all = _exerciseRepo.getAll();
    final hasGym = profile.availableEquipment.contains('Thiết bị tại phòng gym');
    final allowedEquipments = <String>{
      'Không cần dụng cụ',
      ...profile.availableEquipment,
      if (hasGym) ...[
        'Tạ đơn',
        'Tạ đòn',
        'Máy tập',
        'Dây kháng lực',
        'Xà đơn',
        'Ghế tập',
        'Khác',
      ],
    };

    final byEquipment = all
        .where((e) => allowedEquipments.contains(e.equipment))
        .toList();

    if (byEquipment.isEmpty) return all;

    // Filter by level, keeping simpler exercises available and avoiding Advanced for Beginners.
    final byLevel = byEquipment.where((e) {
      switch (profile.level) {
        case TrainingLevel.beginner:
          return e.level == 'Beginner' || e.level == 'Intermediate';
        case TrainingLevel.intermediate:
          return e.level == 'Beginner' || e.level == 'Intermediate';
        case TrainingLevel.advanced:
          return true;
      }
    }).toList();

    return byLevel.isNotEmpty ? byLevel : byEquipment;
  }

  List<int> _resolveWeekdays(int daysPerWeek, List<int> available) {
    final targetCount = daysPerWeek.clamp(2, 6);
    final valid = available.where((d) => d >= 1 && d <= 7).toSet().toList()
      ..sort();

    if (valid.length == targetCount) return valid;
    if (valid.length > targetCount) {
      // Pick evenly spaced days from user's available days.
      final picked = <int>[];
      final step = valid.length / targetCount;
      for (var i = 0; i < targetCount; i++) {
        picked.add(valid[(i * step).floor().clamp(0, valid.length - 1)]);
      }
      return picked.toSet().toList()..sort();
    }

    // Fill remaining days avoiding consecutive days where possible.
    const fallbackOrders = {
      2: [1, 4],
      3: [1, 3, 5],
      4: [1, 2, 4, 5],
      5: [1, 2, 3, 5, 6],
      6: [1, 2, 3, 4, 5, 6],
    };
    final result = <int>{...valid};
    for (final d in fallbackOrders[targetCount] ?? [1, 3, 5]) {
      if (result.length >= targetCount) break;
      result.add(d);
    }
    for (var d = 1; d <= 7 && result.length < targetCount; d++) {
      result.add(d);
    }
    return result.toList()..sort();
  }

  List<_DayBlueprint> _buildDayBlueprints(TrainingGoal goal, int days) {
    switch (goal) {
      case TrainingGoal.muscleGain:
      case TrainingGoal.strength:
        if (days <= 3) {
          return const [
            _DayBlueprint(
              title: 'Toàn thân A (Sức mạnh & Đẩy)',
              category: 'Gym',
              primaryMuscleGroup: 'Ngực',
              targetMuscles: ['Ngực', 'Đùi trước', 'Vai', 'Bụng'],
              preferredTypes: ['Strength', 'Bodyweight'],
              guidance: 'Khởi động 5 phút, tập trung đúng kỹ thuật từng hiệp.',
            ),
            _DayBlueprint(
              title: 'Toàn thân B (Kéo & Thân dưới)',
              category: 'Gym',
              primaryMuscleGroup: 'Lưng',
              targetMuscles: ['Lưng', 'Đùi sau', 'Mông', 'Tay trước'],
              preferredTypes: ['Strength', 'Bodyweight'],
              guidance: 'Giữ lưng thẳng khi thực hiện các bài kéo và gập hông.',
            ),
            _DayBlueprint(
              title: 'Toàn thân C (Cân bằng & Core)',
              category: 'Gym',
              primaryMuscleGroup: 'Toàn thân',
              targetMuscles: ['Ngực', 'Lưng', 'Tay sau', 'Bắp chân', 'Bụng'],
              preferredTypes: ['Strength', 'Bodyweight', 'Flexibility'],
              guidance: 'Hoàn thành nhịp độ ổn định và giãn cơ cuối buổi.',
            ),
          ];
        }
        if (days == 4) {
          return const [
            _DayBlueprint(
              title: 'Thân trên A (Ngực - Lưng - Vai)',
              category: 'Gym',
              primaryMuscleGroup: 'Ngực',
              targetMuscles: ['Ngực', 'Lưng', 'Vai', 'Tay sau'],
              preferredTypes: ['Strength', 'Bodyweight'],
              guidance: 'Tập trung nhóm cơ thân trên với thời gian nghỉ 75–90s.',
            ),
            _DayBlueprint(
              title: 'Thân dưới A (Đùi - Mông)',
              category: 'Gym',
              primaryMuscleGroup: 'Đùi trước',
              targetMuscles: ['Đùi trước', 'Đùi sau', 'Mông', 'Bắp chân'],
              preferredTypes: ['Strength', 'Bodyweight'],
              guidance: 'Khởi động kỹ khớp gối và hông trước khi vào bài chính.',
            ),
            _DayBlueprint(
              title: 'Thân trên B (Lưng - Vai - Tay)',
              category: 'Gym',
              primaryMuscleGroup: 'Lưng',
              targetMuscles: ['Lưng', 'Vai', 'Tay trước', 'Bụng'],
              preferredTypes: ['Strength', 'Bodyweight'],
              guidance: 'Cảm nhận cơ lưng và giữ nhịp thở đều.',
            ),
            _DayBlueprint(
              title: 'Thân dưới B & Core',
              category: 'Gym',
              primaryMuscleGroup: 'Mông',
              targetMuscles: ['Mông', 'Đùi trước', 'Đùi sau', 'Bụng'],
              preferredTypes: ['Strength', 'Bodyweight', 'Flexibility'],
              guidance: 'Ưu tiên biên độ chuyển động đầy đủ và kiểm soát.',
            ),
          ];
        }
        return const [
          _DayBlueprint(
            title: 'Đẩy (Ngực - Vai - Tay sau)',
            category: 'Gym',
            primaryMuscleGroup: 'Ngực',
            targetMuscles: ['Ngực', 'Vai', 'Tay sau'],
            preferredTypes: ['Strength', 'Bodyweight'],
            guidance: 'Ưu tiên bài đẩy chính trước, bài cô lập sau.',
          ),
          _DayBlueprint(
            title: 'Kéo (Lưng - Tay trước)',
            category: 'Gym',
            primaryMuscleGroup: 'Lưng',
            targetMuscles: ['Lưng', 'Tay trước', 'Vai'],
            preferredTypes: ['Strength', 'Bodyweight'],
            guidance: 'Ép bả vai có kiểm soát ở mỗi lần kéo.',
          ),
          _DayBlueprint(
            title: 'Chân & Mông',
            category: 'Gym',
            primaryMuscleGroup: 'Đùi trước',
            targetMuscles: ['Đùi trước', 'Đùi sau', 'Mông', 'Bắp chân'],
            preferredTypes: ['Strength', 'Bodyweight'],
            guidance: 'Giữ trọng tâm trên gót và giữa bàn chân.',
          ),
          _DayBlueprint(
            title: 'Thân trên & Bụng',
            category: 'Gym',
            primaryMuscleGroup: 'Vai',
            targetMuscles: ['Ngực', 'Lưng', 'Vai', 'Bụng'],
            preferredTypes: ['Strength', 'Bodyweight'],
            guidance: 'Tập vừa sức, chú trọng cơ lõi ổn định.',
          ),
          _DayBlueprint(
            title: 'Toàn thân & Phục hồi',
            category: 'Mobility',
            primaryMuscleGroup: 'Toàn thân',
            targetMuscles: ['Toàn thân', 'Mông', 'Bụng'],
            preferredTypes: ['Bodyweight', 'Flexibility', 'Strength'],
            guidance: 'Tăng tuần hoàn và giãn cơ giúp phục hồi.',
          ),
        ];

      case TrainingGoal.fatLoss:
        return const [
          _DayBlueprint(
            title: 'Sức mạnh Toàn thân A',
            category: 'Gym',
            primaryMuscleGroup: 'Toàn thân',
            targetMuscles: ['Đùi trước', 'Ngực', 'Lưng', 'Bụng'],
            preferredTypes: ['Strength', 'Bodyweight'],
            guidance: 'Duy trì cơ bắp với các bài đa khớp.',
          ),
          _DayBlueprint(
            title: 'Cardio & Core Đốt năng lượng',
            category: 'HIIT',
            primaryMuscleGroup: 'Cardio',
            targetMuscles: ['Cardio', 'Bụng', 'Toàn thân'],
            preferredTypes: ['Cardio', 'Bodyweight'],
            guidance: 'Giữ nhịp tim vừa sức, nghỉ ngắn giữa các hiệp.',
          ),
          _DayBlueprint(
            title: 'Sức mạnh Toàn thân B',
            category: 'Tập tại nhà',
            primaryMuscleGroup: 'Mông',
            targetMuscles: ['Mông', 'Đùi sau', 'Vai', 'Bụng'],
            preferredTypes: ['Strength', 'Bodyweight'],
            guidance: 'Tập đều hai bên cơ thể, hít thở nhịp nhàng.',
          ),
          _DayBlueprint(
            title: 'Cardio Bền & Giãn cơ',
            category: 'Chạy bộ',
            primaryMuscleGroup: 'Cardio',
            targetMuscles: ['Cardio', 'Toàn thân'],
            preferredTypes: ['Cardio', 'Flexibility'],
            guidance: 'Duy trì nhịp độ ổn định và thả lỏng cuối buổi.',
          ),
        ];

      case TrainingGoal.endurance:
        return const [
          _DayBlueprint(
            title: 'Cardio Nhịp ổn định',
            category: 'Chạy bộ',
            primaryMuscleGroup: 'Cardio',
            targetMuscles: ['Cardio', 'Bắp chân'],
            preferredTypes: ['Cardio'],
            guidance: 'Giữ tốc độ vừa phải, tập trung vào nhịp thở đều.',
          ),
          _DayBlueprint(
            title: 'Sức bền Toàn thân & Core',
            category: 'HIIT',
            primaryMuscleGroup: 'Toàn thân',
            targetMuscles: ['Toàn thân', 'Bụng', 'Đùi trước'],
            preferredTypes: ['Bodyweight', 'Cardio'],
            guidance: 'Số lần lặp cao hơn với thời gian nghỉ ngắn 45s.',
          ),
          _DayBlueprint(
            title: 'Cardio Biến tốc nhẹ & Mobility',
            category: 'Đạp xe',
            primaryMuscleGroup: 'Cardio',
            targetMuscles: ['Cardio', 'Toàn thân'],
            preferredTypes: ['Cardio', 'Flexibility'],
            guidance: 'Kết hợp vận động tim mạch và giãn cơ cuối buổi.',
          ),
        ];

      case TrainingGoal.generalFitness:
      case TrainingGoal.maintenance:
        return const [
          _DayBlueprint(
            title: 'Vận động Toàn thân A',
            category: 'Tập tại nhà',
            primaryMuscleGroup: 'Toàn thân',
            targetMuscles: ['Đùi trước', 'Ngực', 'Bụng', 'Toàn thân'],
            preferredTypes: ['Strength', 'Bodyweight', 'Flexibility'],
            guidance: 'Cân bằng sức mạnh cơ bản và độ dẻo dai.',
          ),
          _DayBlueprint(
            title: 'Tim mạch & Cơ lõi',
            category: 'Chạy bộ',
            primaryMuscleGroup: 'Cardio',
            targetMuscles: ['Cardio', 'Bụng'],
            preferredTypes: ['Cardio', 'Bodyweight'],
            guidance: 'Duy trì thể lực tim mạch nhẹ nhàng.',
          ),
          _DayBlueprint(
            title: 'Vận động Toàn thân B & Giãn cơ',
            category: 'Mobility',
            primaryMuscleGroup: 'Lưng',
            targetMuscles: ['Lưng', 'Mông', 'Vai', 'Toàn thân'],
            preferredTypes: ['Strength', 'Bodyweight', 'Flexibility'],
            guidance: 'Chú trọng tư thế lưng vai và giãn cơ phục hồi.',
          ),
        ];
    }
  }

  List<Exercise> _selectExercisesForDay({
    required List<Exercise> pool,
    required List<String> targetMuscles,
    required List<String> preferredTypes,
    required TrainingLevel level,
    required int targetMinutes,
    required Set<String> avoidIds,
  }) {
    final maxExercises = targetMinutes <= 20
        ? 3
        : (targetMinutes <= 35 ? 4 : (targetMinutes <= 55 ? 5 : 6));
    final desiredCount = level == TrainingLevel.beginner
        ? maxExercises.clamp(2, 4)
        : maxExercises.clamp(3, 6);

    final picked = <Exercise>[];
    final pickedIds = <String>{};

    // 1. Pick 1 exercise per target muscle group, prioritizing preferred types & fresh exercises.
    for (final muscle in targetMuscles) {
      if (picked.length >= desiredCount) break;
      final candidates = pool.where((e) {
        if (pickedIds.contains(e.id)) return false;
        return e.muscleGroup == muscle;
      }).toList();

      candidates.sort((a, b) {
        final scoreA = _scoreExercise(a, level, preferredTypes, avoidIds);
        final scoreB = _scoreExercise(b, level, preferredTypes, avoidIds);
        return scoreB.compareTo(scoreA);
      });

      if (candidates.isNotEmpty) {
        picked.add(candidates.first);
        pickedIds.add(candidates.first.id);
      }
    }

    // 2. Fill up to desiredCount if needed from pool matching preferred types.
    if (picked.length < desiredCount) {
      final remaining = pool.where((e) => !pickedIds.contains(e.id)).toList()
        ..sort((a, b) {
          final scoreA = _scoreExercise(a, level, preferredTypes, avoidIds);
          final scoreB = _scoreExercise(b, level, preferredTypes, avoidIds);
          return scoreB.compareTo(scoreA);
        });
      for (final ex in remaining) {
        if (picked.length >= desiredCount) break;
        picked.add(ex);
        pickedIds.add(ex.id);
      }
    }

    return picked;
  }

  int _scoreExercise(
    Exercise e,
    TrainingLevel level,
    List<String> preferredTypes,
    Set<String> avoidIds,
  ) {
    var score = 0;
    if (preferredTypes.contains(e.exerciseType)) score += 10;
    if (e.level == level.exerciseLevel) score += 5;
    if (!avoidIds.contains(e.id)) score += 4;
    if (e.exerciseType == 'Flexibility') score += 1;
    return score;
  }

  List<WorkoutExerciseLog> _buildExerciseLogs({
    required List<Exercise> exercises,
    required TrainingGoal goal,
    required TrainingLevel level,
    required int targetMinutes,
  }) {
    var baseSets = level == TrainingLevel.beginner ? 2 : 3;
    if (level == TrainingLevel.advanced && targetMinutes >= 60) {
      baseSets = 4;
    }
    if (targetMinutes <= 20) {
      baseSets = 2;
    }

    final baseReps = goal == TrainingGoal.strength
        ? 8
        : (goal == TrainingGoal.endurance ? 15 : 12);
    final baseRest = goal == TrainingGoal.strength
        ? 90
        : (goal == TrainingGoal.fatLoss || goal == TrainingGoal.endurance
            ? 45
            : 60);

    return exercises.asMap().entries.map((entry) {
      final idx = entry.key;
      final ex = entry.value;
      final setsCount = ex.isCardio ? 1 : baseSets;
      final reps = ex.isCardio ? 1 : baseReps;
      final rest = ex.isCardio ? 45 : baseRest;
      final weight = (ex.exerciseType == 'Strength')
          ? (level == TrainingLevel.beginner ? 10.0 : 20.0)
          : 0.0;

      return WorkoutExerciseLog(
        id: _uuid.v4(),
        exerciseId: ex.id,
        exerciseName: ex.name,
        exerciseType: ex.exerciseType,
        muscleGroup: ex.muscleGroup,
        equipment: ex.equipment,
        orderIndex: idx,
        targetSets: setsCount,
        targetReps: reps,
        targetWeightKg: weight,
        restSeconds: rest,
      );
    }).toList();
  }

  int _estimateMinutes(
    List<WorkoutExerciseLog> logs, {
    required int targetMinutes,
  }) {
    if (logs.isEmpty) return targetMinutes;
    var totalSeconds = 300; // 5 phút khởi động/giãn cơ
    for (final ex in logs) {
      if (ex.isCardio) {
        totalSeconds += 600; // ~10 phút cardio
      } else {
        totalSeconds += ex.targetSets * (45 + ex.restSeconds);
      }
    }
    final rawMinutes = (totalSeconds / 60).round();
    return rawMinutes.clamp(10, targetMinutes + 10);
  }
}

class _DayBlueprint {
  final String title;
  final String category;
  final String primaryMuscleGroup;
  final List<String> targetMuscles;
  final List<String> preferredTypes;
  final String guidance;

  const _DayBlueprint({
    required this.title,
    required this.category,
    required this.primaryMuscleGroup,
    required this.targetMuscles,
    required this.preferredTypes,
    required this.guidance,
  });
}
