import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../models/fitness_models.dart';
import '../providers/fittrack_provider.dart';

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

  @override
  Widget build(BuildContext context) {
    return ListView(padding: const EdgeInsets.all(20), children: [
      Text('Ghi buổi tập',
          style: Theme.of(context)
              .textTheme
              .headlineSmall
              ?.copyWith(fontWeight: FontWeight.bold)),
      const SizedBox(height: 6),
      const Text('Ghi lại kết quả nhanh chóng, kể cả khi không có Internet.'),
      const SizedBox(height: 20),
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
      const SizedBox(height: 20),
      const Card(
          child: Padding(
        padding: EdgeInsets.all(16),
        child: Row(children: [
          Icon(Icons.cloud_off_outlined, color: Color(0xFF16A36A)),
          SizedBox(width: 12),
          Expanded(
              child: Text(
                  'Dữ liệu được lưu cục bộ trên thiết bị. Bản MVP chưa bật đồng bộ máy chủ.')),
        ]),
      )),
    ]);
  }
}
