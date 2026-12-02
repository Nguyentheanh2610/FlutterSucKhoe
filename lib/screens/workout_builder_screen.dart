import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';
import 'package:uuid/uuid.dart';
import '../models/fitness_models.dart';
import '../providers/fittrack_provider.dart';
import 'active_workout_screen.dart';
import 'exercise_library_screen.dart';

class WorkoutBuilderScreen extends StatefulWidget {
  final WorkoutTemplate? initialTemplate;
  final String? initialCategory;

  const WorkoutBuilderScreen({
    super.key,
    this.initialTemplate,
    this.initialCategory,
  });

  @override
  State<WorkoutBuilderScreen> createState() => _WorkoutBuilderScreenState();
}

class _WorkoutBuilderScreenState extends State<WorkoutBuilderScreen> {
  final _uuid = const Uuid();
  late final TextEditingController _nameController;
  late final TextEditingController _notesController;
  late String _category;
  late List<WorkoutExerciseLog> _exercises;

  static const _categories = [
    'Gym',
    'Tập tại nhà',
    'Chạy bộ',
    'Đạp xe',
    'HIIT',
    'Mobility',
  ];

  @override
  void initState() {
    super.initState();
    final tpl = widget.initialTemplate;
    _nameController = TextEditingController(
      text: tpl?.name ?? 'Buổi tập mới',
    );
    _notesController = TextEditingController(text: tpl?.notes ?? '');
    _category = tpl?.category ?? widget.initialCategory ?? 'Gym';
    if (!_categories.contains(_category)) {
      _category = 'Gym';
    }
    _exercises = tpl == null
        ? []
        : tpl.exercises
            .asMap()
            .entries
            .map((e) => e.value.copyWith(orderIndex: e.key))
            .toList();
  }

  @override
  void dispose() {
    _nameController.dispose();
    _notesController.dispose();
    super.dispose();
  }

  Future<void> _pickExercise() async {
    final picked = await Navigator.push<Exercise>(
      context,
      MaterialPageRoute(
        builder: (_) => const ExerciseLibraryScreen(selectionMode: true),
      ),
    );
    if (picked == null) return;
    setState(() {
      _exercises.add(
        WorkoutExerciseLog(
          id: _uuid.v4(),
          exerciseId: picked.id,
          exerciseName: picked.name,
          exerciseType: picked.exerciseType,
          muscleGroup: picked.muscleGroup,
          equipment: picked.equipment,
          orderIndex: _exercises.length,
          targetSets: 3,
          targetReps: picked.isCardio ? 1 : 10,
          targetWeightKg: (picked.isCardio || picked.isBodyweight) ? 0.0 : 10.0,
          restSeconds: picked.exerciseType == 'Strength' ? 75 : 45,
        ),
      );
    });
  }

  void _moveExercise(int index, int delta) {
    final next = index + delta;
    if (next < 0 || next >= _exercises.length) return;
    setState(() {
      final item = _exercises.removeAt(index);
      _exercises.insert(next, item);
      _exercises = _exercises
          .asMap()
          .entries
          .map((e) => e.value.copyWith(orderIndex: e.key))
          .toList();
    });
  }

  Future<void> _editTargets(int index) async {
    final current = _exercises[index];
    final setsCtrl = TextEditingController(text: '${current.targetSets}');
    final repsCtrl = TextEditingController(text: '${current.targetReps}');
    final weightCtrl = TextEditingController(text: '${current.targetWeightKg}');
    final restCtrl = TextEditingController(text: '${current.restSeconds}');

    try {
      final updated = await showDialog<WorkoutExerciseLog>(
        context: context,
        builder: (dialogCtx) => AlertDialog(
          title: Text(current.exerciseName),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                TextField(
                  controller: setsCtrl,
                  keyboardType: TextInputType.number,
                  decoration: const InputDecoration(labelText: 'Số hiệp mục tiêu'),
                ),
                const SizedBox(height: 10),
                TextField(
                  controller: repsCtrl,
                  keyboardType: TextInputType.number,
                  decoration: InputDecoration(
                    labelText: current.isCardio ? 'Số hiệp / lượt' : 'Số reps mục tiêu',
                  ),
                ),
                if (current.exerciseType == 'Strength') ...[
                  const SizedBox(height: 10),
                  TextField(
                    controller: weightCtrl,
                    keyboardType:
                        const TextInputType.numberWithOptions(decimal: true),
                    decoration: const InputDecoration(labelText: 'Mức tạ mục tiêu (kg)'),
                  ),
                ],
                const SizedBox(height: 10),
                TextField(
                  controller: restCtrl,
                  keyboardType: TextInputType.number,
                  decoration: const InputDecoration(labelText: 'Thời gian nghỉ (giây)'),
                ),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialogCtx),
              child: const Text('Hủy'),
            ),
            FilledButton(
              onPressed: () {
                final sets = (int.tryParse(setsCtrl.text) ?? 3).clamp(1, 20);
                final reps = (int.tryParse(repsCtrl.text) ?? 10).clamp(1, 500);
                final weight =
                    (double.tryParse(weightCtrl.text) ?? 0.0).clamp(0.0, 1000.0);
                final rest = (int.tryParse(restCtrl.text) ?? 60).clamp(10, 600);
                Navigator.pop(
                  dialogCtx,
                  current.copyWith(
                    targetSets: sets,
                    targetReps: reps,
                    targetWeightKg: weight,
                    restSeconds: rest,
                  ),
                );
              },
              child: const Text('Lưu'),
            ),
          ],
        ),
      );
      if (updated != null) {
        setState(() => _exercises[index] = updated);
      }
    } finally {
      setsCtrl.dispose();
      repsCtrl.dispose();
      weightCtrl.dispose();
      restCtrl.dispose();
    }
  }

  Future<void> _saveAsTemplate() async {
    if (_nameController.text.trim().isEmpty || _exercises.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Vui lòng nhập tên và thêm ít nhất 1 bài tập.')),
      );
      return;
    }
    await context.read<FitTrackProvider>().saveTemplate(
          id: (widget.initialTemplate != null && !widget.initialTemplate!.isSystem)
              ? widget.initialTemplate!.id
              : null,
          name: _nameController.text.trim(),
          category: _category,
          notes: _notesController.text.trim(),
          exercises: _exercises,
        );
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Đã lưu mẫu buổi tập trên thiết bị.')),
    );
  }

  Future<void> _startWorkout() async {
    if (_nameController.text.trim().isEmpty || _exercises.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Vui lòng nhập tên và thêm ít nhất 1 bài tập.')),
      );
      return;
    }
    final provider = context.read<FitTrackProvider>();
    await provider.startWorkout(
      title: _nameController.text.trim(),
      category: _category,
      notes: _notesController.text.trim(),
      exercises: _exercises,
    );
    if (!mounted) return;
    await Navigator.pushReplacement(
      context,
      MaterialPageRoute(builder: (_) => const ActiveWorkoutScreen()),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Thiết kế buổi tập'),
        actions: [
          IconButton(
            tooltip: 'Lưu thành mẫu',
            icon: const Icon(Icons.bookmark_add_outlined),
            onPressed: _saveAsTemplate,
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          TextField(
            controller: _nameController,
            decoration: const InputDecoration(labelText: 'Tên buổi tập'),
          ),
          const SizedBox(height: 12),
          DropdownButtonFormField<String>(
            initialValue: _category,
            decoration: const InputDecoration(labelText: 'Loại hình'),
            items: _categories
                .map((c) => DropdownMenuItem(value: c, child: Text(c)))
                .toList(),
            onChanged: (v) {
              if (v != null) setState(() => _category = v);
            },
          ),
          const SizedBox(height: 12),
          TextField(
            controller: _notesController,
            maxLines: 2,
            decoration: const InputDecoration(labelText: 'Ghi chú (tùy chọn)'),
          ),
          const SizedBox(height: 18),
          Row(
            children: [
              const Expanded(
                child: Text(
                  'Danh sách bài tập',
                  style: TextStyle(fontSize: 17, fontWeight: FontWeight.bold),
                ),
              ),
              FilledButton.tonalIcon(
                onPressed: _pickExercise,
                icon: const Icon(Icons.add),
                label: const Text('Thêm bài'),
              ),
            ],
          ),
          const SizedBox(height: 10),
          if (_exercises.isEmpty)
            const Card(
              child: Padding(
                padding: EdgeInsets.all(20),
                child: Text(
                  'Chưa có bài tập nào. Nhấn "Thêm bài" để chọn từ thư viện.',
                  textAlign: TextAlign.center,
                ),
              ),
            )
          else
            ..._exercises.asMap().entries.map((entry) {
              final i = entry.key;
              final item = entry.value;
              final targetDesc = item.exerciseType == 'Strength' && item.targetWeightKg > 0
                  ? '${item.targetSets} hiệp × ${item.targetReps} reps • ${item.targetWeightKg} kg • Nghỉ ${item.restSeconds}s'
                  : '${item.targetSets} hiệp × ${item.targetReps} reps • Nghỉ ${item.restSeconds}s';
              return Card(
                margin: const EdgeInsets.only(bottom: 10),
                child: ListTile(
                  leading: CircleAvatar(
                    backgroundColor: const Color(0xFFE4F4EC),
                    child: Text('${i + 1}'),
                  ),
                  title: Text(
                    item.exerciseName,
                    style: const TextStyle(fontWeight: FontWeight.w600),
                  ),
                  subtitle: Text(targetDesc),
                  onTap: () => _editTargets(i),
                  trailing: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      IconButton(
                        icon: const Icon(Icons.arrow_upward, size: 18),
                        onPressed: i == 0 ? null : () => _moveExercise(i, -1),
                      ),
                      IconButton(
                        icon: const Icon(Icons.arrow_downward, size: 18),
                        onPressed: i == _exercises.length - 1
                            ? null
                            : () => _moveExercise(i, 1),
                      ),
                      IconButton(
                        icon: const Icon(Icons.delete_outline, color: Colors.redAccent),
                        onPressed: () {
                          setState(() => _exercises.removeAt(i));
                        },
                      ),
                    ],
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
            onPressed: _startWorkout,
            icon: const Icon(Icons.play_arrow),
            label: const Text('Bắt đầu buổi tập'),
            style: FilledButton.styleFrom(minimumSize: const Size.fromHeight(52)),
          ),
        ),
      ),
    );
  }
}
