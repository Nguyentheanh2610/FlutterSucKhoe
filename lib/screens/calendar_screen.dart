import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';
import '../core/date_time_utils.dart';
import '../models/fitness_models.dart';
import '../providers/fittrack_provider.dart';
import 'training_plan_screen.dart';
import 'workout_detail_screen.dart';

enum _HistoryFilter { today, days7, days30, all }

class CalendarScreen extends StatefulWidget {
  const CalendarScreen({super.key});

  @override
  State<CalendarScreen> createState() => _CalendarScreenState();
}

class _CalendarScreenState extends State<CalendarScreen> {
  _HistoryFilter _filter = _HistoryFilter.all;

  List<WorkoutSession> _applyFilter(List<WorkoutSession> sessions) {
    final now = DateTime.now();
    switch (_filter) {
      case _HistoryFilter.today:
        return sessions
            .where((s) => DateTimeUtils.isSameVietnamDay(s.startedAt, now))
            .toList();
      case _HistoryFilter.days7:
        final cutoff =
            DateTimeUtils.startOfVietnamDay(now).subtract(const Duration(days: 6));
        return sessions.where((s) => !s.startedAt.isBefore(cutoff)).toList();
      case _HistoryFilter.days30:
        final cutoff =
            DateTimeUtils.startOfVietnamDay(now).subtract(const Duration(days: 29));
        return sessions.where((s) => !s.startedAt.isBefore(cutoff)).toList();
      case _HistoryFilter.all:
        return sessions;
    }
  }

  @override
  Widget build(BuildContext context) {
    final p = context.watch<FitTrackProvider>();
    final now = DateTime.now();
    final filtered = _applyFilter(p.sessions);

    return ListView(padding: const EdgeInsets.all(20), children: [
      Text('Lịch tập',
          style: Theme.of(context)
              .textTheme
              .headlineSmall
              ?.copyWith(fontWeight: FontWeight.bold)),
      const SizedBox(height: 6),
      Text(
          'Ngày ${now.day.toString().padLeft(2, '0')}/${now.month.toString().padLeft(2, '0')}/${now.year}'),
      const SizedBox(height: 14),
      Card(
        color: const Color(0xFFE4F4EC),
        child: ListTile(
          leading: const CircleAvatar(
            backgroundColor: Color(0xFF16A36A),
            child: Icon(Icons.auto_awesome, color: Colors.white),
          ),
          title: Text(
            p.currentPlan?.name ?? 'Kế hoạch tập thông minh',
            style: const TextStyle(fontWeight: FontWeight.bold),
          ),
          subtitle: Text(
            p.currentPlan == null
                ? 'Tạo lịch tập tự động phù hợp mục tiêu & thiết bị'
                : '${p.currentPlan!.daysPerWeek} buổi/tuần • Xem lịch 7 ngày & đề xuất',
          ),
          trailing: const Icon(Icons.chevron_right),
          onTap: () {
            Navigator.push(
              context,
              MaterialPageRoute(builder: (_) => const TrainingPlanScreen()),
            );
          },
        ),
      ),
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
      Wrap(
        spacing: 8,
        children: [
          ChoiceChip(
            label: const Text('Hôm nay'),
            selected: _filter == _HistoryFilter.today,
            onSelected: (_) => setState(() => _filter = _HistoryFilter.today),
          ),
          ChoiceChip(
            label: const Text('7 ngày'),
            selected: _filter == _HistoryFilter.days7,
            onSelected: (_) => setState(() => _filter = _HistoryFilter.days7),
          ),
          ChoiceChip(
            label: const Text('30 ngày'),
            selected: _filter == _HistoryFilter.days30,
            onSelected: (_) => setState(() => _filter = _HistoryFilter.days30),
          ),
          ChoiceChip(
            label: const Text('Tất cả'),
            selected: _filter == _HistoryFilter.all,
            onSelected: (_) => setState(() => _filter = _HistoryFilter.all),
          ),
        ],
      ),
      const SizedBox(height: 10),
      if (filtered.isEmpty)
        const Card(
            child: Padding(
                padding: EdgeInsets.all(18),
                child: Text(
                    'Chưa có buổi tập nào trong khoảng thời gian này. Hãy bắt đầu một buổi tập nhé!')))
      else
        ...filtered.map((s) {
          final vol = s.totalVolume;
          final volText = vol > 0 ? ' • ${vol.toStringAsFixed(0)} kg vol' : '';
          return Card(
            child: ListTile(
              leading: const CircleAvatar(child: Icon(Icons.event_available)),
              title: Text(s.title),
              subtitle: Text(
                  '${DateFormat('dd/MM/yyyy • HH:mm').format(s.startedAt.toLocal())}\n${s.category} • ${s.durationMinutes} phút$volText'),
              isThreeLine: true,
              onTap: () {
                Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (_) => WorkoutDetailScreen(sessionId: s.id),
                  ),
                );
              },
              trailing: IconButton(
                tooltip: 'Sửa buổi tập',
                icon: const Icon(Icons.edit_outlined),
                onPressed: () => _editWorkout(context, p, s),
              ),
            ),
          );
        }),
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
                    session.copyWith(
                      title: titleController.text.trim(),
                      category: category,
                      startedAt: endedAt.subtract(Duration(minutes: duration)),
                      endedAt: endedAt,
                      durationMinutes: duration,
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
