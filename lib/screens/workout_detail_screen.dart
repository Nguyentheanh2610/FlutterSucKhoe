import 'package:material_ui/material_ui.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';
import '../models/fitness_models.dart';
import '../providers/fittrack_provider.dart';

class WorkoutDetailScreen extends StatefulWidget {
  final String sessionId;

  const WorkoutDetailScreen({super.key, required this.sessionId});

  @override
  State<WorkoutDetailScreen> createState() => _WorkoutDetailScreenState();
}

class _WorkoutDetailScreenState extends State<WorkoutDetailScreen> {
  Future<void> _editNotes(
    BuildContext context,
    FitTrackProvider provider,
    WorkoutSession session,
  ) async {
    final ctrl = TextEditingController(text: session.notes);
    try {
      final savedNotes = await showDialog<String>(
        context: context,
        builder: (dialogCtx) => AlertDialog(
          title: const Text('Sửa ghi chú'),
          content: TextField(
            controller: ctrl,
            maxLines: 3,
            decoration: const InputDecoration(labelText: 'Ghi chú buổi tập'),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialogCtx),
              child: const Text('Hủy'),
            ),
            FilledButton(
              onPressed: () => Navigator.pop(dialogCtx, ctrl.text.trim()),
              child: const Text('Lưu'),
            ),
          ],
        ),
      );
      if (savedNotes != null) {
        await provider.updateSession(session.copyWith(notes: savedNotes));
      }
    } finally {
      ctrl.dispose();
    }
  }

  Future<void> _confirmDelete(
    BuildContext context,
    FitTrackProvider provider,
    WorkoutSession session,
  ) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogCtx) => AlertDialog(
        title: const Text('Xóa buổi tập?'),
        content: Text('Bạn có chắc muốn xóa "${session.title}" khỏi lịch sử?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogCtx, false),
            child: const Text('Hủy'),
          ),
          FilledButton(
            style: FilledButton.styleFrom(backgroundColor: Colors.red),
            onPressed: () => Navigator.pop(dialogCtx, true),
            child: const Text('Xóa'),
          ),
        ],
      ),
    );
    if (confirmed == true) {
      await provider.deleteSession(session.id);
      if (context.mounted) {
        Navigator.pop(context);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<FitTrackProvider>();
    final session = provider.sessions
        .where((s) => s.id == widget.sessionId)
        .firstOrNull;

    if (session == null) {
      return Scaffold(
        appBar: AppBar(title: const Text('Chi tiết buổi tập')),
        body: const Center(child: Text('Không tìm thấy buổi tập.')),
      );
    }

    final statusLabel = session.status == WorkoutStatus.incomplete
        ? 'Chưa hoàn thành'
        : 'Hoàn thành';

    return Scaffold(
      appBar: AppBar(
        title: Text(session.title),
        actions: [
          IconButton(
            tooltip: 'Sửa ghi chú',
            icon: const Icon(Icons.edit_note),
            onPressed: () => _editNotes(context, provider, session),
          ),
          IconButton(
            tooltip: 'Xóa buổi tập',
            icon: const Icon(Icons.delete_outline, color: Colors.redAccent),
            onPressed: () => _confirmDelete(context, provider, session),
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
                  Text(
                    DateFormat('dd/MM/yyyy • HH:mm')
                        .format(session.startedAt.toLocal()),
                    style: const TextStyle(color: Colors.black54),
                  ),
                  const SizedBox(height: 8),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: [
                      Chip(label: Text(session.category)),
                      Chip(label: Text('${session.durationMinutes} phút')),
                      Chip(label: Text(statusLabel)),
                    ],
                  ),
                  const SizedBox(height: 12),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      _MetricPill('Hiệp', '${session.totalCompletedSets}'),
                      _MetricPill('Reps', '${session.totalReps}'),
                      _MetricPill(
                        'Volume',
                        '${session.totalVolume.toStringAsFixed(0)} kg',
                      ),
                    ],
                  ),
                  if (session.notes.isNotEmpty) ...[
                    const Divider(height: 20),
                    Text('Ghi chú: ${session.notes}'),
                  ],
                ],
              ),
            ),
          ),
          const SizedBox(height: 16),
          const Text(
            'Chi tiết bài tập',
            style: TextStyle(fontSize: 17, fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 8),
          if (session.exercises.isNotEmpty)
            ...session.exercises.map(
              (ex) => Card(
                margin: const EdgeInsets.only(bottom: 10),
                child: Padding(
                  padding: const EdgeInsets.all(14),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        ex.exerciseName,
                        style: const TextStyle(
                          fontWeight: FontWeight.bold,
                          fontSize: 15,
                        ),
                      ),
                      Text(
                        '${ex.muscleGroup} • ${ex.completedSetsCount}/${ex.sets.length} hiệp',
                        style: const TextStyle(color: Colors.black54, fontSize: 12),
                      ),
                      const SizedBox(height: 8),
                      ...ex.sets.map(
                        (s) => Padding(
                          padding: const EdgeInsets.only(bottom: 4),
                          child: Row(
                            children: [
                              Icon(
                                s.completed
                                    ? Icons.check_circle
                                    : Icons.radio_button_unchecked,
                                size: 16,
                                color: s.completed
                                    ? const Color(0xFF16A36A)
                                    : Colors.black38,
                              ),
                              const SizedBox(width: 8),
                              Text(
                                ex.isCardio
                                    ? 'Hiệp ${s.setNumber}: ${((s.durationSeconds ?? 0) / 60).round()} phút'
                                    : (ex.exerciseType == 'Strength'
                                        ? 'Hiệp ${s.setNumber}: ${s.weightKg} kg × ${s.reps} reps'
                                        : 'Hiệp ${s.setNumber}: ${s.reps} reps'),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            )
          else if (session.sets.isNotEmpty)
            Card(
              child: Padding(
                padding: const EdgeInsets.all(14),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: session.sets
                      .map(
                        (s) => Padding(
                          padding: const EdgeInsets.only(bottom: 6),
                          child: Text(
                            'Hiệp ${s.setNumber}: ${s.weightKg} kg × ${s.reps} reps',
                          ),
                        ),
                      )
                      .toList(),
                ),
              ),
            )
          else
            const Card(
              child: Padding(
                padding: EdgeInsets.all(16),
                child: Text('Không có chi tiết hiệp tập.'),
              ),
            ),
        ],
      ),
    );
  }
}

class _MetricPill extends StatelessWidget {
  final String label;
  final String value;
  const _MetricPill(this.label, this.value);

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label, style: const TextStyle(fontSize: 12, color: Colors.black54)),
        Text(
          value,
          style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
        ),
      ],
    );
  }
}
