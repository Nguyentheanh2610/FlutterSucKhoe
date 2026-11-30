import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../models/fitness_models.dart';
import '../providers/fittrack_provider.dart';
import 'active_workout_screen.dart';
import 'exercise_library_screen.dart';
import 'workout_builder_screen.dart';

class WorkoutScreen extends StatefulWidget {
  final String? initialCategory;

  const WorkoutScreen({super.key, this.initialCategory});
  @override
  State<WorkoutScreen> createState() => _WorkoutScreenState();
}

class _WorkoutScreenState extends State<WorkoutScreen> {
  final titleController = TextEditingController(text: 'Buổi tập sức mạnh');
  final durationController = TextEditingController(text: '45');
  final weightController = TextEditingController(text: '20');
  final repsController = TextEditingController(text: '10');
  late String category = widget.initialCategory ?? 'Gym';
  bool isSaving = false;

  @override
  void didUpdateWidget(covariant WorkoutScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.initialCategory != null &&
        widget.initialCategory != oldWidget.initialCategory) {
      category = widget.initialCategory!;
    }
  }

  @override
  void dispose() {
    titleController.dispose();
    durationController.dispose();
    weightController.dispose();
    repsController.dispose();
    super.dispose();
  }

  Future<void> saveWorkout() async {
    final duration = int.tryParse(durationController.text) ?? 0;
    final weight = double.tryParse(weightController.text) ?? 0;
    final reps = int.tryParse(repsController.text) ?? 0;
    if (titleController.text.trim().isEmpty ||
        duration <= 0 ||
        reps < 0 ||
        weight < 0) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
          content: Text('Vui lòng kiểm tra thông tin buổi tập.')));
      return;
    }
    setState(() => isSaving = true);
    try {
      await context.read<FitTrackProvider>().addSession(
        title: titleController.text.trim(),
        category: category,
        durationMinutes: duration,
        sets: [SetLog(setNumber: 1, weightKg: weight, reps: reps)],
      );
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Đã lưu buổi tập trên thiết bị.')));
      titleController.text = 'Buổi tập tiếp theo';
    } catch (_) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
          content: Text('Không thể lưu buổi tập. Thử lại nhé.')));
    } finally {
      if (mounted) setState(() => isSaving = false);
    }
  }

  Future<void> _startFromTemplate(
    BuildContext context,
    FitTrackProvider provider,
    WorkoutTemplate tpl,
  ) async {
    await provider.startWorkoutFromTemplate(tpl);
    if (!context.mounted) return;
    await Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => const ActiveWorkoutScreen()),
    );
  }

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<FitTrackProvider>();
    final active = provider.activeWorkout;

    return ListView(padding: const EdgeInsets.all(20), children: [
      if (active != null) ...[
        Card(
          color: const Color(0xFF133F32),
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'BUỔI TẬP ĐANG DIỄN RA',
                  style: TextStyle(color: Colors.white70, fontSize: 12),
                ),
                const SizedBox(height: 6),
                Text(
                  active.title,
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  '${active.totalCompletedSets}/${active.totalTargetSets} hiệp hoàn thành',
                  style: const TextStyle(color: Colors.white70),
                ),
                const SizedBox(height: 12),
                Row(
                  children: [
                    FilledButton.icon(
                      onPressed: () {
                        Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (_) => const ActiveWorkoutScreen(),
                          ),
                        );
                      },
                      style: FilledButton.styleFrom(
                        backgroundColor: const Color(0xFF67D7A5),
                        foregroundColor: const Color(0xFF133F32),
                      ),
                      icon: const Icon(Icons.play_arrow),
                      label: const Text('Tiếp tục tập'),
                    ),
                    const SizedBox(width: 8),
                    TextButton(
                      onPressed: () => provider.discardActiveWorkout(),
                      child: const Text(
                        'Bỏ qua',
                        style: TextStyle(color: Colors.white70),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 16),
      ],
      Row(
        children: [
          Expanded(
            child: FilledButton.icon(
              onPressed: () {
                Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (_) => WorkoutBuilderScreen(initialCategory: category),
                  ),
                );
              },
              icon: const Icon(Icons.add_circle_outline),
              label: const Text('Tạo buổi tập'),
              style: FilledButton.styleFrom(minimumSize: const Size.fromHeight(48)),
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: OutlinedButton.icon(
              onPressed: () {
                Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (_) => const ExerciseLibraryScreen(),
                  ),
                );
              },
              icon: const Icon(Icons.menu_book_outlined),
              label: const Text('Thư viện bài'),
              style: OutlinedButton.styleFrom(minimumSize: const Size.fromHeight(48)),
            ),
          ),
        ],
      ),
      const SizedBox(height: 22),
      const Text(
        'Mẫu buổi tập gợi ý',
        style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
      ),
      const SizedBox(height: 8),
      ...provider.templates.map(
        (tpl) => Card(
          margin: const EdgeInsets.only(bottom: 10),
          child: ListTile(
            leading: CircleAvatar(
              backgroundColor: const Color(0xFFE4F4EC),
              child: Icon(
                tpl.isSystem ? Icons.auto_awesome : Icons.bookmark,
                color: const Color(0xFF133F32),
              ),
            ),
            title: Text(
              tpl.name,
              style: const TextStyle(fontWeight: FontWeight.w600),
            ),
            subtitle: Text('${tpl.category} • ${tpl.exercises.length} bài tập'),
            trailing: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                IconButton(
                  tooltip: 'Tùy chỉnh mẫu',
                  icon: const Icon(Icons.edit_outlined),
                  onPressed: () {
                    Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (_) => WorkoutBuilderScreen(initialTemplate: tpl),
                      ),
                    );
                  },
                ),
                FilledButton.tonal(
                  onPressed: () => _startFromTemplate(context, provider, tpl),
                  child: const Text('Tập'),
                ),
              ],
            ),
          ),
        ),
      ),
      const SizedBox(height: 22),
      Text('Ghi buổi tập',
          style: Theme.of(context)
              .textTheme
              .headlineSmall
              ?.copyWith(fontWeight: FontWeight.bold)),
      const SizedBox(height: 6),
      const Text('Ghi lại kết quả nhanh chóng, kể cả khi không có Internet.'),
      const SizedBox(height: 16),
      const Text('Loại hình tập luyện',
          style: TextStyle(fontWeight: FontWeight.w600)),
      const SizedBox(height: 8),
      DropdownButtonFormField<String>(
        initialValue: category,
        items: ['Gym', 'Tập tại nhà', 'Chạy bộ', 'Đạp xe', 'HIIT', 'Mobility']
            .map((e) => DropdownMenuItem(value: e, child: Text(e)))
            .toList(),
        onChanged: (v) => setState(() => category = v ?? 'Gym'),
      ),
      const SizedBox(height: 14),
      TextField(
          controller: titleController,
          decoration: const InputDecoration(labelText: 'Tên buổi tập')),
      const SizedBox(height: 14),
      TextField(
          controller: durationController,
          keyboardType: TextInputType.number,
          decoration: const InputDecoration(labelText: 'Thời lượng (phút)')),
      const SizedBox(height: 14),
      const Text('Kết quả bài tập đầu tiên',
          style: TextStyle(fontWeight: FontWeight.w600)),
      const SizedBox(height: 8),
      Row(children: [
        Expanded(
            child: TextField(
                controller: weightController,
                keyboardType:
                    const TextInputType.numberWithOptions(decimal: true),
                decoration: const InputDecoration(labelText: 'Mức tạ (kg)'))),
        const SizedBox(width: 12),
        Expanded(
            child: TextField(
                controller: repsController,
                keyboardType: TextInputType.number,
                decoration: const InputDecoration(labelText: 'Số lần lặp'))),
      ]),
      const SizedBox(height: 20),
      FilledButton.icon(
        onPressed: isSaving ? null : saveWorkout,
        icon: const Icon(Icons.save_outlined),
        label: Text(isSaving ? 'Đang lưu...' : 'Lưu buổi tập'),
        style: FilledButton.styleFrom(minimumSize: const Size.fromHeight(52)),
      ),
      const SizedBox(height: 16),
      Card(
          child: Padding(
        padding: const EdgeInsets.all(16),
        child: Row(children: [
          const Icon(Icons.cloud_done_outlined, color: Color(0xFF16A36A)),
          const SizedBox(width: 12),
          Expanded(child: Text(provider.syncMessage)),
        ]),
      )),
    ]);
  }
}
