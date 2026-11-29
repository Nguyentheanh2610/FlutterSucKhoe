import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:intl/intl.dart';
import '../models/fitness_models.dart';
import '../providers/fittrack_provider.dart';

class CalendarScreen extends StatelessWidget {
  const CalendarScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final p = context.watch<FitTrackProvider>();
    final now = DateTime.now();
    return ListView(padding: const EdgeInsets.all(20), children: [
      Text('Lịch tập',
          style: Theme.of(context)
              .textTheme
              .headlineSmall
              ?.copyWith(fontWeight: FontWeight.bold)),
      const SizedBox(height: 6),
      Text(
          'Ngày ${now.day.toString().padLeft(2, '0')}/${now.month.toString().padLeft(2, '0')}/${now.year}'),
      const SizedBox(height: 18),
      Card(
          child: Padding(
        padding: const EdgeInsets.all(18),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          const Text('Ngày dự kiến tập',
              style: TextStyle(fontWeight: FontWeight.bold)),
          const SizedBox(height: 6),
          Text(p.plannedWeekdays.isEmpty
              ? 'Chưa chọn ngày tập trong tuần.'
              : 'Đã chọn ${p.plannedWeekdays.length} ngày trong tuần.'),
          const SizedBox(height: 10),
          Wrap(
              spacing: 8,
              runSpacing: 4,
              children: List.generate(7, (index) {
                const labels = ['T2', 'T3', 'T4', 'T5', 'T6', 'T7', 'CN'];
                final day = index + 1;
                final selected = p.plannedWeekdays.contains(day);
                return FilterChip(
                  label: Text(labels[index]),
                  selected: selected,
                  onSelected: (value) {
                    final days = [...p.plannedWeekdays];
                    if (value) {
                      days.add(day);
                    } else {
                      days.remove(day);
                    }
                    p.updatePlannedWeekdays(days);
                  },
                );
              })),
        ]),
      )),
      const SizedBox(height: 18),
      Card(
          child: Padding(
        padding: const EdgeInsets.all(18),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          const Text('Mục tiêu mỗi tuần',
              style: TextStyle(fontWeight: FontWeight.bold)),
          const SizedBox(height: 10),
          Text('${p.sessionsThisWeek} / ${p.weeklyGoal} buổi hoàn thành'),
          Slider(
              value: p.weeklyGoal.toDouble(),
              min: 1,
              max: 7,
              divisions: 6,
              label: '${p.weeklyGoal} buổi',
              onChanged: (v) => p.updateGoal(v.round())),
        ]),
      )),
      const SizedBox(height: 18),
      const Text('Lịch sử buổi tập',
          style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
      const SizedBox(height: 10),
      if (p.sessions.isEmpty)
        const Card(
            child: Padding(
                padding: EdgeInsets.all(18),
                child: Text('Chưa có dữ liệu lịch tập.')))
      else
        ...p.sessions.map((s) => Card(
                child: ListTile(
              leading: const CircleAvatar(child: Icon(Icons.event_available)),
              title: Text(s.title),
              subtitle: Text(
                  '${DateFormat('dd/MM/yyyy • HH:mm').format(s.startedAt)}\n${s.category} • ${s.durationMinutes} phút'),
              isThreeLine: true,
              trailing: IconButton(
                tooltip: 'Sửa buổi tập',
                icon: const Icon(Icons.edit_outlined),
                onPressed: () => _editWorkout(context, p, s),
              ),
            ))),
    ]);
  }
}

Future<void> _editWorkout(
  BuildContext context,
  FitTrackProvider provider,
  WorkoutSession session,
) async {
  final formKey = GlobalKey<FormState>();
  final titleController = TextEditingController(text: session.title);
  final durationController =
      TextEditingController(text: '${session.durationMinutes}');
  var category = session.category;
  const knownCategories = [
    'Gym',
    'Tập tại nhà',
    'Chạy bộ',
    'Đạp xe',
    'HIIT',
    'Mobility'
  ];
  final categories = {...knownCategories, session.category}.toList();

  try {
    final updated = await showDialog<WorkoutSession>(
      context: context,
      builder: (dialogContext) => StatefulBuilder(
        builder: (dialogContext, setDialogState) => AlertDialog(
          title: const Text('Sửa buổi tập'),
          content: Form(
            key: formKey,
            child: Column(mainAxisSize: MainAxisSize.min, children: [
              TextFormField(
                controller: titleController,
                decoration: const InputDecoration(labelText: 'Tên buổi tập'),
                validator: (value) => value == null || value.trim().isEmpty
                    ? 'Nhập tên buổi tập'
                    : null,
              ),
              const SizedBox(height: 12),
              DropdownButtonFormField<String>(
                initialValue: category,
                decoration: const InputDecoration(labelText: 'Loại hình'),
                items: categories
                    .map((value) => DropdownMenuItem(
                          value: value,
                          child: Text(value),
                        ))
                    .toList(),
                onChanged: (value) {
                  if (value != null) setDialogState(() => category = value);
                },
              ),
              const SizedBox(height: 12),
              TextFormField(
                controller: durationController,
                keyboardType: TextInputType.number,
                decoration:
                    const InputDecoration(labelText: 'Thời lượng (phút)'),
                validator: (value) {
                  final duration = int.tryParse(value ?? '');
                  return duration == null || duration < 1 || duration > 1440
                      ? 'Nhập thời lượng từ 1 đến 1440 phút'
                      : null;
                },
              ),
            ]),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialogContext),
              child: const Text('Hủy'),
            ),
            FilledButton(
              onPressed: () {
                if (!formKey.currentState!.validate()) return;
                final duration = int.parse(durationController.text);
                final endedAt = session.endedAt ??
                    session.startedAt
                        .add(Duration(minutes: session.durationMinutes));
                Navigator.pop(
                    dialogContext,
                    WorkoutSession(
                      id: session.id,
                      title: titleController.text.trim(),
                      category: category,
                      startedAt: endedAt.subtract(Duration(minutes: duration)),
                      endedAt: endedAt,
                      durationMinutes: duration,
                      sets: session.sets,
                    ));
              },
              child: const Text('Lưu'),
            ),
          ],
        ),
      ),
    );
    if (updated != null) await provider.updateSession(updated);
  } finally {
    titleController.dispose();
    durationController.dispose();
  }
}
