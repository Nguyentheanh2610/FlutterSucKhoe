import '../data/exercise_seed.dart';
import '../models/fitness_models.dart';

class ExerciseRepository {
  final List<Exercise> _exercises;

  const ExerciseRepository({
    List<Exercise> exercises = ExerciseSeedData.exercises,
  }) : _exercises = exercises;

  List<Exercise> getAll({bool activeOnly = true}) {
    if (!activeOnly) return List.unmodifiable(_exercises);
    return _exercises.where((e) => e.isActive).toList(growable: false);
  }

  Exercise? findById(String id) {
    for (final e in _exercises) {
      if (e.id == id) return e;
    }
    return null;
  }

  List<Exercise> searchAndFilter({
    String query = '',
    String? muscleGroup,
    String? equipment,
    String? level,
    String? exerciseType,
  }) {
    final normalizedQuery = query.trim().toLowerCase();
    return _exercises.where((e) {
      if (!e.isActive) return false;
      if (normalizedQuery.isNotEmpty) {
        final matchName = e.name.toLowerCase().contains(normalizedQuery);
        final matchEnglish =
            e.englishName.toLowerCase().contains(normalizedQuery);
        final matchMuscle =
            e.muscleGroup.toLowerCase().contains(normalizedQuery);
        if (!matchName && !matchEnglish && !matchMuscle) return false;
      }
      if (muscleGroup != null &&
          muscleGroup.isNotEmpty &&
          e.muscleGroup != muscleGroup &&
          !e.secondaryMuscles.contains(muscleGroup)) {
        return false;
      }
      if (equipment != null &&
          equipment.isNotEmpty &&
          e.equipment != equipment) {
        return false;
      }
      if (level != null && level.isNotEmpty && e.level != level) {
        return false;
      }
      if (exerciseType != null &&
          exerciseType.isNotEmpty &&
          e.exerciseType != exerciseType) {
        return false;
      }
      return true;
    }).toList(growable: false);
  }
}
