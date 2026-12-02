import 'package:material_ui/material_ui.dart';
import '../models/fitness_models.dart';
import '../theme/app_theme.dart';
import '../widgets/app_widgets.dart';

class ExerciseDetailScreen extends StatelessWidget {
  final Exercise exercise;
  final VoidCallback? onAddToWorkout;

  const ExerciseDetailScreen({
    super.key,
    required this.exercise,
    this.onAddToWorkout,
  });

  IconData _iconForType(String type) {
    switch (type) {
      case 'Cardio':
        return Icons.directions_run;
      case 'Flexibility':
        return Icons.self_improvement;
      case 'Bodyweight':
        return Icons.accessibility_new;
      default:
        return Icons.fitness_center;
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text(exercise.name)),
      body: ListView(
        padding: const EdgeInsets.all(AppSpacing.lg),
        children: [
          Container(
            padding: const EdgeInsets.all(AppSpacing.xl),
            decoration: BoxDecoration(
              color: AppColors.secondary,
              borderRadius: BorderRadius.circular(AppRadius.xl),
            ),
            child: Column(
              children: [
                CircleAvatar(
                  radius: 30,
                  backgroundColor: Colors.white12,
                  child: Icon(
                    _iconForType(exercise.exerciseType),
                    size: 32,
                    color: AppColors.accent,
                  ),
                ),
                const SizedBox(height: AppSpacing.md),
                Text(
                  exercise.name,
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 20,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                if (exercise.englishName.isNotEmpty) ...[
                  const SizedBox(height: 4),
                  Text(
                    exercise.englishName,
                    style: const TextStyle(color: Colors.white70, fontSize: 13),
                  ),
                ],
                const SizedBox(height: AppSpacing.md),
                Wrap(
                  spacing: 8,
                  runSpacing: 6,
                  alignment: WrapAlignment.center,
                  children: [
                    StatusBadge(
                      label: exercise.muscleGroup,
                      backgroundColor: Colors.white12,
                      foregroundColor: Colors.white,
                    ),
                    StatusBadge(
                      label: exercise.equipment,
                      backgroundColor: Colors.white12,
                      foregroundColor: Colors.white,
                    ),
                    StatusBadge(
                      label: exercise.level,
                      backgroundColor: Colors.white12,
                      foregroundColor: AppColors.accent,
                    ),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(height: AppSpacing.lg),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(AppSpacing.lg),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'Thông tin nhóm cơ & Mô tả',
                    style: TextStyle(fontWeight: FontWeight.w700, fontSize: 16),
                  ),
                  const SizedBox(height: AppSpacing.sm),
                  Text('Nhóm cơ chính: ${exercise.muscleGroup}'),
                  if (exercise.secondaryMuscles.isNotEmpty) ...[
                    const SizedBox(height: 4),
                    Text(
                      'Nhóm cơ phụ: ${exercise.secondaryMuscles.join(', ')}',
                      style: const TextStyle(color: AppColors.textSecondary),
                    ),
                  ],
                  if (exercise.description.isNotEmpty) ...[
                    const SizedBox(height: AppSpacing.sm),
                    Text(exercise.description),
                  ],
                ],
              ),
            ),
          ),
          const SizedBox(height: AppSpacing.md),
          if (exercise.instructions.isNotEmpty)
            Card(
              child: Padding(
                padding: const EdgeInsets.all(AppSpacing.lg),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'Hướng dẫn thực hiện',
                      style:
                          TextStyle(fontWeight: FontWeight.w700, fontSize: 16),
                    ),
                    const SizedBox(height: AppSpacing.md),
                    ...exercise.instructions.asMap().entries.map(
                          (entry) => Padding(
                            padding: const EdgeInsets.only(bottom: 10),
                            child: Row(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                CircleAvatar(
                                  radius: 12,
                                  backgroundColor: AppColors.successSoft,
                                  child: Text(
                                    '${entry.key + 1}',
                                    style: const TextStyle(
                                      fontSize: 12,
                                      fontWeight: FontWeight.w700,
                                      color: AppColors.primaryDark,
                                    ),
                                  ),
                                ),
                                const SizedBox(width: 10),
                                Expanded(child: Text(entry.value)),
                              ],
                            ),
                          ),
                        ),
                  ],
                ),
              ),
            ),
          if (exercise.safetyNotes.isNotEmpty) ...[
            const SizedBox(height: AppSpacing.md),
            Card(
              color: AppColors.warningSoft,
              child: Padding(
                padding: const EdgeInsets.all(AppSpacing.lg),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Row(
                      children: [
                        Icon(
                          Icons.health_and_safety_outlined,
                          color: AppColors.warning,
                        ),
                        SizedBox(width: 8),
                        Text(
                          'Lưu ý tư thế & an toàn',
                          style: TextStyle(
                            fontWeight: FontWeight.w700,
                            fontSize: 16,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: AppSpacing.sm),
                    ...exercise.safetyNotes.map(
                      (note) => Padding(
                        padding: const EdgeInsets.only(bottom: 6),
                        child: Text('• $note'),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
          const SizedBox(height: AppSpacing.xl),
        ],
      ),
      bottomNavigationBar: onAddToWorkout == null
          ? null
          : SafeArea(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(
                  AppSpacing.lg,
                  AppSpacing.sm,
                  AppSpacing.lg,
                  AppSpacing.lg,
                ),
                child: FilledButton.icon(
                  onPressed: () {
                    onAddToWorkout!();
                    Navigator.pop(context, exercise);
                  },
                  icon: const Icon(Icons.add),
                  label: const Text('Thêm vào buổi tập'),
                  style: FilledButton.styleFrom(
                    minimumSize: const Size.fromHeight(50),
                  ),
                ),
              ),
            ),
    );
  }
}
