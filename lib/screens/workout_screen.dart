import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';
import '../models/fitness_models.dart';
import '../providers/fittrack_provider.dart';
import '../theme/app_theme.dart';
import '../widgets/app_widgets.dart';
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
    final userTemplates =
        provider.templates.where((t) => !t.isSystem).toList();
    final systemTemplates =
        provider.templates.where((t) => t.isSystem).toList();

    return ListView(
      padding: const EdgeInsets.all(AppSpacing.lg),
      children: [
        const Text(
          'Tập luyện',
          style: TextStyle(
            fontSize: 22,
            fontWeight: FontWeight.w800,
            color: AppColors.textPrimary,
            letterSpacing: -0.4,
          ),
        ),
        const SizedBox(height: 2),
        const Text(
          'Chọn mẫu có sẵn, tự thiết kế buổi tập hoặc ghi nhanh kết quả.',
          style: TextStyle(fontSize: 13, color: AppColors.textSecondary),
        ),
        const SizedBox(height: AppSpacing.lg),

        // A. Active Workout Banner
        if (active != null) ...[
          Container(
            padding: const EdgeInsets.all(AppSpacing.lg),
            decoration: BoxDecoration(
              color: AppColors.secondary,
              borderRadius: BorderRadius.circular(AppRadius.lg),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const StatusBadge(
                  label: 'ĐANG TẬP',
                  backgroundColor: Colors.white12,
                  foregroundColor: AppColors.accent,
                  icon: Icons.bolt,
                ),
                const SizedBox(height: AppSpacing.sm),
                Text(
                  active.title,
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 18,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  '${active.totalCompletedSets}/${active.totalTargetSets} hiệp hoàn thành',
                  style: const TextStyle(color: Colors.white70, fontSize: 13),
                ),
                const SizedBox(height: AppSpacing.md),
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
                      icon: const Icon(Icons.play_arrow),
                      label: const Text('Tiếp tục tập'),
                    ),
                    const SizedBox(width: AppSpacing.sm),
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
          const SizedBox(height: AppSpacing.xl),
        ],

        // B. Quick Start
        const AppSectionHeader(title: 'Bắt đầu nhanh'),
        Row(
          children: [
            Expanded(
              child: FilledButton.icon(
                onPressed: () {
                  Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (_) =>
                          WorkoutBuilderScreen(initialCategory: category),
                    ),
                  );
                },
                icon: const Icon(Icons.add_circle_outline),
                label: const Text('Tạo buổi tập'),
                style: FilledButton.styleFrom(
                  minimumSize: const Size.fromHeight(48),
                ),
              ),
            ),
            const SizedBox(width: AppSpacing.sm),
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
                style: OutlinedButton.styleFrom(
                  minimumSize: const Size.fromHeight(48),
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: AppSpacing.xl),

        // C. Templates
        if (userTemplates.isNotEmpty) ...[
          const AppSectionHeader(title: 'Mẫu của bạn'),
          ...userTemplates.map(
            (tpl) => _TemplateCard(
              tpl: tpl,
              onStart: () => _startFromTemplate(context, provider, tpl),
              onEdit: () => Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (_) => WorkoutBuilderScreen(initialTemplate: tpl),
                ),
              ),
            ),
          ),
          const SizedBox(height: AppSpacing.lg),
        ],
        const AppSectionHeader(title: 'Mẫu buổi tập gợi ý'),
        ...systemTemplates.map(
          (tpl) => _TemplateCard(
            tpl: tpl,
            onStart: () => _startFromTemplate(context, provider, tpl),
            onEdit: () => Navigator.push(
              context,
              MaterialPageRoute(
                builder: (_) => WorkoutBuilderScreen(initialTemplate: tpl),
              ),
            ),
          ),
        ),
        const SizedBox(height: AppSpacing.xl),

        // D. Quick Workout Logging (Preserves existing quick-log feature)
        const AppSectionHeader(title: 'Ghi buổi tập'),
        Card(
          child: Padding(
            padding: const EdgeInsets.all(AppSpacing.lg),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                const Text(
                  'Ghi lại kết quả nhanh chóng, kể cả khi không có Internet.',
                  style: TextStyle(fontSize: 13, color: AppColors.textSecondary),
                ),
                const SizedBox(height: AppSpacing.md),
                DropdownButtonFormField<String>(
                  initialValue: category,
                  decoration: const InputDecoration(labelText: 'Loại hình'),
                  items: [
                    'Gym',
                    'Tập tại nhà',
                    'Chạy bộ',
                    'Đạp xe',
                    'HIIT',
                    'Mobility'
                  ]
                      .map((e) => DropdownMenuItem(value: e, child: Text(e)))
                      .toList(),
                  onChanged: (v) => setState(() => category = v ?? 'Gym'),
                ),
                const SizedBox(height: AppSpacing.md),
                TextField(
                  controller: titleController,
                  decoration: const InputDecoration(labelText: 'Tên buổi tập'),
                ),
                const SizedBox(height: AppSpacing.md),
                TextField(
                  controller: durationController,
                  keyboardType: TextInputType.number,
                  decoration:
                      const InputDecoration(labelText: 'Thời lượng (phút)'),
                ),
                const SizedBox(height: AppSpacing.md),
                Row(
                  children: [
                    Expanded(
                      child: TextField(
                        controller: weightController,
                        keyboardType: const TextInputType.numberWithOptions(
                            decimal: true),
                        decoration:
                            const InputDecoration(labelText: 'Mức tạ (kg)'),
                      ),
                    ),
                    const SizedBox(width: AppSpacing.md),
                    Expanded(
                      child: TextField(
                        controller: repsController,
                        keyboardType: TextInputType.number,
                        decoration:
                            const InputDecoration(labelText: 'Số lần lặp'),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: AppSpacing.lg),
                FilledButton.icon(
                  onPressed: isSaving ? null : saveWorkout,
                  icon: const Icon(Icons.save_outlined),
                  label: Text(isSaving ? 'Đang lưu...' : 'Lưu buổi tập'),
                  style: FilledButton.styleFrom(
                    minimumSize: const Size.fromHeight(48),
                  ),
                ),
                const SizedBox(height: AppSpacing.sm),
                Text(
                  provider.syncMessage,
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                    fontSize: 12,
                    color: AppColors.textMuted,
                  ),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}

class _TemplateCard extends StatelessWidget {
  final WorkoutTemplate tpl;
  final VoidCallback onStart;
  final VoidCallback onEdit;

  const _TemplateCard({
    required this.tpl,
    required this.onStart,
    required this.onEdit,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: AppSpacing.sm),
      child: Card(
        child: ListTile(
          leading: CircleAvatar(
            backgroundColor: AppColors.successSoft,
            child: Icon(
              tpl.isSystem ? Icons.bolt : Icons.bookmark,
              color: AppColors.primaryDark,
              size: 18,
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
                onPressed: onEdit,
              ),
              FilledButton.tonal(
                onPressed: onStart,
                child: const Text('Tập'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
