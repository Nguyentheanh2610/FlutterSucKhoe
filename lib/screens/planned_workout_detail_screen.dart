import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';
import '../models/fitness_models.dart';
import '../models/training_plan_models.dart';
import '../providers/fittrack_provider.dart';
import 'exercise_library_screen.dart';
import 'recovery_check_dialog.dart';

class PlannedWorkoutDetailScreen extends StatelessWidget {
  final String plannedWorkoutId;

  const PlannedWorkoutDetailScreen({
    super.key,
    required this.plannedWorkoutId,
  });

  static const _weekdayLabels = ['Thứ 2', 'Thứ 3', 'Thứ 4', 'Thứ 5', 'Thứ 6', 'Thứ 7', 'Chủ nhật'];

  Future<void> _replaceExercise(
    BuildContext context,
    FitTrackProvider provider,
    PlannedWorkout pw,
    int exIdx,
  ) async {
    final picked = await Navigator.push<Exercise>(
      context,
      MaterialPageRoute(
        builder: (_) => const ExerciseLibraryScreen(selectionMode: true),
      ),
    );
    if (picked == null) return;
    final exercises = [...pw.exercises];
    final current = exercises[exIdx];
    exercises[exIdx] = current.copyWith(
      exerciseId: picked.id,
      exerciseName: picked.name,
      exerciseType: picked.exerciseType,
      muscleGroup: picked.muscleGroup,
      equipment: picked.equipment,
    );
    await provider.updatePlannedWorkout(pw.copyWith(exercises: exercises));
  }

  Future<void> _editExerciseTargets(
    BuildContext context,
    FitTrackProvider provider,
    PlannedWorkout pw,
    int exIdx,
  ) async {
    final current = pw.exercises[exIdx];
    final setsCtrl = TextEditingController(text: '${current.targetSets}');
    final repsCtrl = TextEditingController(text: '${current.targetReps}');
    final restCtrl = TextEditingController(text: '${current.restSeconds}');

    try {
      final updated = await showDialog<WorkoutExerciseLog>(
        context: context,
        builder: (dialogCtx) => AlertDialog(
          title: Text(current.exerciseName),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(
                controller: setsCtrl,
                keyboardType: TextInputType.number,
                decoration: const InputDecoration(labelText: 'Số hiệp'),
              ),
              const SizedBox(height: 10),
              TextField(
                controller: repsCtrl,
                keyboardType: TextInputType.number,
                decoration: const InputDecoration(labelText: 'Số reps'),
              ),
              const SizedBox(height: 10),
              TextField(
                controller: restCtrl,
                keyboardType: TextInputType.number,
                decoration: const InputDecoration(labelText: 'Nghỉ (giây)'),
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialogCtx),
              child: const Text('Hủy'),
            ),
            FilledButton(
              onPressed: () {
                Navigator.pop(
                  dialogCtx,
                  current.copyWith(
                    targetSets: (int.tryParse(setsCtrl.text) ?? 3).clamp(1, 10),
                    targetReps: (int.tryParse(repsCtrl.text) ?? 10).clamp(1, 100),
                    restSeconds: (int.tryParse(restCtrl.text) ?? 60).clamp(15, 300),
                  ),
                );
              },
              child: const Text('Lưu'),
            ),
          ],
        ),
      );
      if (updated != null) {
        final list = [...pw.exercises];
        list[exIdx] = updated;
        await provider.updatePlannedWorkout(pw.copyWith(exercises: list));
      }
    } finally {
      setsCtrl.dispose();
      repsCtrl.dispose();
      restCtrl.dispose();
    }
  }

  Future<void> _changeWeekday(
    BuildContext context,
    FitTrackProvider provider,
    PlannedWorkout pw,
  ) async {
    final chosen = await showDialog<int>(
      context: context,
      builder: (dialogCtx) => SimpleDialog(
        title: const Text('Chuyển sang ngày nào?'),
        children: List.generate(7, (idx) {
          final day = idx + 1;
          return SimpleDialogOption(
            onPressed: () => Navigator.pop(dialogCtx, day),
            child: Text(
              _weekdayLabels[idx],
              style: TextStyle(
                fontWeight: day == pw.weekday ? FontWeight.bold : FontWeight.normal,
              ),
            ),
          );
        }),
      ),
    );
    if (chosen != null) {
      await provider.reschedulePlannedWorkout(pw.id, chosen);
    }
  }

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<FitTrackProvider>();
    final plan = provider.currentPlan;
    final pw = plan?.workouts
        .where((w) => w.id == plannedWorkoutId)
        .firstOrNull;

    if (pw == null) {
      return Scaffold(
        appBar: AppBar(title: const Text('Chi tiết buổi tập')),
        body: const Center(child: Text('Không tìm thấy buổi tập trong kế hoạch.')),
      );
    }

    return Scaffold(
      appBar: AppBar(
        title: Text(pw.title),
        actions: [
          IconButton(
            tooltip: 'Đổi ngày tập',
            icon: const Icon(Icons.calendar_today_outlined),
            onPressed: () => _changeWeekday(context, provider, pw),
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Wrap(
                    spacing: 8,
                    runSpacing: 6,
                    children: [
                      Chip(label: Text(_weekdayLabels[pw.weekday - 1])),
                      Chip(label: Text('~${pw.estimatedMinutes} phút')),
                      Chip(label: Text(pw.primaryMuscleGroup)),
                    ],
                  ),
                  if (pw.guidance.isNotEmpty) ...[
                    const SizedBox(height: 10),
                    Text(pw.guidance),
                  ],
                ],
              ),
            ),
          ),
          const SizedBox(height: 16),
          const Text(
            'Bài tập trong buổi (chạm để sửa, icon đổi bài)',
            style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 8),
          ...pw.exercises.asMap().entries.map((entry) {
            final idx = entry.key;
            final ex = entry.value;
            return Card(
              margin: const EdgeInsets.only(bottom: 10),
              child: ListTile(
                leading: CircleAvatar(
                  backgroundColor: const Color(0xFFE4F4EC),
                  child: Text('${idx + 1}'),
                ),
                title: Text(ex.exerciseName, style: const TextStyle(fontWeight: FontWeight.w600)),
                subtitle: Text(
                  '${ex.targetSets} hiệp × ${ex.targetReps} reps • Nghỉ ${ex.restSeconds}s • ${ex.equipment}',
                ),
                onTap: () => _editExerciseTargets(context, provider, pw, idx),
                trailing: IconButton(
                  tooltip: 'Thay thế bài tập',
                  icon: const Icon(Icons.swap_horiz),
                  onPressed: () => _replaceExercise(context, provider, pw, idx),
                ),
              ),
            );
          }),
          const SizedBox(height: 80),
        ],
      ),
      bottomNavigationBar: SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 16),
          child: FilledButton.icon(
            onPressed: () => confirmStartPlannedWorkoutWithRecovery(
              context,
              provider,
              pw,
            ),
            icon: const Icon(Icons.play_arrow),
            label: const Text('Bắt đầu buổi tập này'),
            style: FilledButton.styleFrom(minimumSize: const Size.fromHeight(52)),
          ),
        ),
      ),
    );
  }
}
