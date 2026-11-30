import 'package:flutter/material.dart';
import '../models/fitness_models.dart';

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
    final theme = Theme.of(context);
    return Scaffold(
      appBar: AppBar(title: Text(exercise.name)),
      body: ListView(
        padding: const EdgeInsets.all(20),
        children: [
          Container(
            height: 160,
            decoration: BoxDecoration(
              gradient: const LinearGradient(
                colors: [Color(0xFF133F32), Color(0xFF16A36A)],
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
              ),
              borderRadius: BorderRadius.circular(20),
            ),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(
                  _iconForType(exercise.exerciseType),
                  size: 56,
                  color: Colors.white,
                ),
                const SizedBox(height: 10),
                Text(
                  exercise.englishName.isNotEmpty
                      ? exercise.englishName
                      : exercise.muscleGroup,
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 16,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  '${exercise.muscleGroup} • ${exercise.equipment}',
                  style: const TextStyle(color: Colors.white70, fontSize: 13),
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              Chip(
                avatar: const Icon(Icons.bolt, size: 16),
                label: Text(exercise.level),
              ),
              Chip(
                avatar: const Icon(Icons.category_outlined, size: 16),
                label: Text(exercise.exerciseType),
              ),
              Chip(
                avatar: const Icon(Icons.build_outlined, size: 16),
                label: Text(exercise.equipment),
              ),
            ],
          ),
          const SizedBox(height: 16),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('Thông tin nhóm cơ', style: theme.textTheme.titleMedium?.copyWith(fontWeight: FontWeight.bold)),
                  const SizedBox(height: 8),
                  Text('Nhóm cơ chính: ${exercise.muscleGroup}'),
                  if (exercise.secondaryMuscles.isNotEmpty) ...[
                    const SizedBox(height: 4),
                    Text('Nhóm cơ phụ: ${exercise.secondaryMuscles.join(', ')}'),
                  ],
                  if (exercise.description.isNotEmpty) ...[
                    const SizedBox(height: 10),
                    Text(exercise.description),
                  ],
                ],
              ),
            ),
          ),
          const SizedBox(height: 12),
          if (exercise.instructions.isNotEmpty)
            Card(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('Hướng dẫn thực hiện', style: theme.textTheme.titleMedium?.copyWith(fontWeight: FontWeight.bold)),
                    const SizedBox(height: 10),
                    ...exercise.instructions.asMap().entries.map(
                          (entry) => Padding(
                            padding: const EdgeInsets.only(bottom: 8),
                            child: Row(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                CircleAvatar(
                                  radius: 12,
                                  backgroundColor: const Color(0xFFE4F4EC),
                                  child: Text(
                                    '${entry.key + 1}',
                                    style: const TextStyle(
                                      fontSize: 12,
                                      fontWeight: FontWeight.bold,
                                      color: Color(0xFF133F32),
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
          const SizedBox(height: 12),
          if (exercise.safetyNotes.isNotEmpty)
            Card(
              color: const Color(0xFFFFF8EC),
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Row(
                      children: [
                        Icon(Icons.health_and_safety_outlined, color: Color(0xFFB45309)),
                        SizedBox(width: 8),
                        Text(
                          'Lưu ý tư thế & an toàn',
                          style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),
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
          const SizedBox(height: 24),
        ],
      ),
      bottomNavigationBar: onAddToWorkout == null
          ? null
          : SafeArea(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(20, 8, 20, 16),
                child: FilledButton.icon(
                  onPressed: () {
                    onAddToWorkout!();
                    Navigator.pop(context, exercise);
                  },
                  icon: const Icon(Icons.add),
                  label: const Text('Thêm vào buổi tập'),
                  style: FilledButton.styleFrom(minimumSize: const Size.fromHeight(50)),
                ),
              ),
            ),
    );
  }
}
