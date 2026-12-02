import 'dart:async';
import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import 'package:uuid/uuid.dart';
import '../models/fitness_models.dart';
import '../providers/fittrack_provider.dart';
import '../theme/app_theme.dart';
import 'exercise_library_screen.dart';

class ActiveWorkoutScreen extends StatefulWidget {
  const ActiveWorkoutScreen({super.key});

  @override
  State<ActiveWorkoutScreen> createState() => _ActiveWorkoutScreenState();
}

class _ActiveWorkoutScreenState extends State<ActiveWorkoutScreen> {
  final _uuid = const Uuid();
  Timer? _ticker;
  bool _restFinishedNotified = false;

  @override
  void initState() {
    super.initState();
    // UI refresh ticker only; elapsed & rest times are computed from UTC timestamps.
    _ticker = Timer.periodic(const Duration(seconds: 1), (_) {
      if (!mounted) return;
      final active = context.read<FitTrackProvider>().activeWorkout;
      if (active != null &&
          active.restEndAt != null &&
          active.restPausedRemainingSeconds == null) {
        final remaining =
            active.restEndAt!.difference(DateTime.now().toUtc()).inSeconds;
        if (remaining <= 0 && !_restFinishedNotified) {
          _restFinishedNotified = true;
          HapticFeedback.mediumImpact();
        }
      }
      setState(() {});
    });
  }

  @override
  void dispose() {
    _ticker?.cancel();
    super.dispose();
  }

  String _formatDuration(int totalSeconds) {
    final safe = totalSeconds < 0 ? 0 : totalSeconds;
    final h = safe ~/ 3600;
    final m = (safe % 3600) ~/ 60;
    final s = safe % 60;
    if (h > 0) {
      return '${h.toString().padLeft(2, '0')}:${m.toString().padLeft(2, '0')}:${s.toString().padLeft(2, '0')}';
    }
    return '${m.toString().padLeft(2, '0')}:${s.toString().padLeft(2, '0')}';
  }

  int _remainingRestSeconds(ActiveWorkoutState active) {
    if (active.restPausedRemainingSeconds != null) {
      return active.restPausedRemainingSeconds!;
    }
    if (active.restEndAt == null) return 0;
    final diff = active.restEndAt!.difference(DateTime.now().toUtc()).inSeconds;
    return diff > 0 ? diff : 0;
  }

  Future<void> _toggleSetComplete(
    FitTrackProvider provider,
    ActiveWorkoutState active,
    int exIndex,
    int setIndex,
  ) async {
    final exercises = [...active.exercises];
    final ex = exercises[exIndex];
    final sets = [...ex.sets];
    final target = sets[setIndex];
    final nextCompleted = !target.completed;
    sets[setIndex] = target.copyWith(
      completed: nextCompleted,
      completedAt: nextCompleted ? DateTime.now().toUtc() : null,
      clearCompletedAt: !nextCompleted,
    );
    exercises[exIndex] = ex.copyWith(sets: sets);

    var nextState = active.copyWith(exercises: exercises);
    if (nextCompleted && active.autoStartRest) {
      final restSeconds = ex.restSeconds > 0 ? ex.restSeconds : active.defaultRestSeconds;
      _restFinishedNotified = false;
      nextState = nextState.copyWith(
        restEndAt: DateTime.now().toUtc().add(Duration(seconds: restSeconds)),
        restTotalSeconds: restSeconds,
        clearRestPaused: true,
      );
    }
    await provider.updateActiveWorkout(nextState);
  }

  Future<void> _editSetDialog(
    FitTrackProvider provider,
    ActiveWorkoutState active,
    int exIndex,
    int setIndex,
  ) async {
    final ex = active.exercises[exIndex];
    final set = ex.sets[setIndex];
    final weightCtrl = TextEditingController(text: '${set.weightKg}');
    final repsCtrl = TextEditingController(text: '${set.reps}');
    final durationMinCtrl = TextEditingController(
      text: '${((set.durationSeconds ?? 600) / 60).round()}',
    );
    final distanceCtrl = TextEditingController(
      text: ((set.distanceMeters ?? 0) / 1000).toStringAsFixed(1),
    );

    try {
      final updatedSet = await showDialog<SetLog>(
        context: context,
        builder: (dialogCtx) => AlertDialog(
          title: Text('${ex.exerciseName} • Hiệp ${set.setNumber}'),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                if (ex.exerciseType == 'Strength') ...[
                  TextField(
                    controller: weightCtrl,
                    keyboardType:
                        const TextInputType.numberWithOptions(decimal: true),
                    decoration: const InputDecoration(labelText: 'Mức tạ (kg)'),
                  ),
                  const SizedBox(height: 10),
                ],
                if (!ex.isCardio)
                  TextField(
                    controller: repsCtrl,
                    keyboardType: TextInputType.number,
                    decoration: const InputDecoration(labelText: 'Số lần lặp (reps)'),
                  ),
                if (ex.isCardio) ...[
                  TextField(
                    controller: durationMinCtrl,
                    keyboardType: TextInputType.number,
                    decoration: const InputDecoration(labelText: 'Thời gian (phút)'),
                  ),
                  const SizedBox(height: 10),
                  TextField(
                    controller: distanceCtrl,
                    keyboardType:
                        const TextInputType.numberWithOptions(decimal: true),
                    decoration: const InputDecoration(labelText: 'Quãng đường (km, tùy chọn)'),
                  ),
                ],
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
                final weight = double.tryParse(weightCtrl.text) ?? -1;
                final reps = int.tryParse(repsCtrl.text) ?? -1;
                final durMin = int.tryParse(durationMinCtrl.text) ?? 0;
                final distKm = double.tryParse(distanceCtrl.text) ?? 0;
                if ((ex.exerciseType == 'Strength' && weight < 0) ||
                    (!ex.isCardio && reps < 0) ||
                    durMin < 0 ||
                    distKm < 0) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(content: Text('Giá trị không được âm.')),
                  );
                  return;
                }
                Navigator.pop(
                  dialogCtx,
                  set.copyWith(
                    weightKg: ex.exerciseType == 'Strength' ? weight : 0.0,
                    reps: ex.isCardio ? 1 : reps,
                    durationSeconds: ex.isCardio ? durMin * 60 : set.durationSeconds,
                    distanceMeters: ex.isCardio ? distKm * 1000 : set.distanceMeters,
                  ),
                );
              },
              child: const Text('Lưu'),
            ),
          ],
        ),
      );

      if (updatedSet != null) {
        final exercises = [...active.exercises];
        final sets = [...ex.sets];
        sets[setIndex] = updatedSet;
        exercises[exIndex] = ex.copyWith(sets: sets);
        await provider.updateActiveWorkout(active.copyWith(exercises: exercises));
      }
    } finally {
      weightCtrl.dispose();
      repsCtrl.dispose();
      durationMinCtrl.dispose();
      distanceCtrl.dispose();
    }
  }

  Future<void> _addSet(
    FitTrackProvider provider,
    ActiveWorkoutState active,
    int exIndex,
  ) async {
    final exercises = [...active.exercises];
    final ex = exercises[exIndex];
    final last = ex.sets.isNotEmpty ? ex.sets.last : null;
    final nextSet = SetLog(
      setId: _uuid.v4(),
      exerciseId: ex.exerciseId,
      exerciseName: ex.exerciseName,
      setNumber: ex.sets.length + 1,
      weightKg: last?.weightKg ?? ex.targetWeightKg,
      reps: last?.reps ?? ex.targetReps,
      durationSeconds: last?.durationSeconds ?? (ex.isCardio ? 600 : null),
      completed: false,
    );
    exercises[exIndex] = ex.copyWith(sets: [...ex.sets, nextSet]);
    await provider.updateActiveWorkout(active.copyWith(exercises: exercises));
  }

  Future<void> _removeUncompletedSet(
    FitTrackProvider provider,
    ActiveWorkoutState active,
    int exIndex,
    int setIndex,
  ) async {
    final exercises = [...active.exercises];
    final ex = exercises[exIndex];
    if (ex.sets[setIndex].completed || ex.sets.length <= 1) return;
    final sets = [...ex.sets]..removeAt(setIndex);
    final renumbered = sets
        .asMap()
        .entries
        .map((e) => e.value.copyWith(setNumber: e.key + 1))
        .toList();
    exercises[exIndex] = ex.copyWith(sets: renumbered);
    await provider.updateActiveWorkout(active.copyWith(exercises: exercises));
  }

  Future<void> _addExerciseMidWorkout(FitTrackProvider provider) async {
    final picked = await Navigator.push<Exercise>(
      context,
      MaterialPageRoute(
        builder: (_) => const ExerciseLibraryScreen(selectionMode: true),
      ),
    );
    if (picked == null) return;
    await provider.addExerciseToActiveWorkout(picked);
  }

  Future<void> _showFinishDialog(
    FitTrackProvider provider,
    ActiveWorkoutState active,
  ) async {
    final notesCtrl = TextEditingController(text: active.notes);
    final elapsedMin =
        DateTime.now().toUtc().difference(active.startedAt).inMinutes.clamp(1, 1440);
    try {
      final action = await showDialog<WorkoutStatus>(
        context: context,
        builder: (dialogCtx) => AlertDialog(
          title: const Text('Kết thúc buổi tập'),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('Bài tập: ${active.exercises.length}'),
                Text('Hiệp hoàn thành: ${active.totalCompletedSets} / ${active.totalTargetSets}'),
                Text('Tổng reps: ${active.totalCompletedReps}'),
                Text('Tổng volume tạ: ${active.totalVolume.toStringAsFixed(0)} kg'),
                Text('Thời lượng: $elapsedMin phút'),
                const SizedBox(height: 12),
                TextField(
                  controller: notesCtrl,
                  maxLines: 2,
                  decoration: const InputDecoration(labelText: 'Ghi chú buổi tập'),
                ),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialogCtx, WorkoutStatus.cancelled),
              style: TextButton.styleFrom(foregroundColor: Colors.red),
              child: const Text('Hủy buổi tập'),
            ),
            TextButton(
              onPressed: () => Navigator.pop(dialogCtx, WorkoutStatus.incomplete),
              child: const Text('Lưu chưa xong'),
            ),
            FilledButton(
              onPressed: () => Navigator.pop(dialogCtx, WorkoutStatus.completed),
              child: const Text('Hoàn thành'),
            ),
          ],
        ),
      );
      if (action == null || !mounted) return;
      await provider.finishActiveWorkout(
        status: action,
        notesOverride: notesCtrl.text.trim(),
      );
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            action == WorkoutStatus.cancelled
                ? 'Đã hủy buổi tập.'
                : 'Đã lưu buổi tập vào lịch sử.',
          ),
        ),
      );
      Navigator.pop(context);
    } finally {
      notesCtrl.dispose();
    }
  }

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<FitTrackProvider>();
    final active = provider.activeWorkout;
    if (active == null) {
      return Scaffold(
        appBar: AppBar(title: const Text('Buổi tập')),
        body: const Center(child: Text('Không có buổi tập đang diễn ra.')),
      );
    }

    final elapsedSec =
        DateTime.now().toUtc().difference(active.startedAt).inSeconds;
    final restRemaining = _remainingRestSeconds(active);
    final isRestActive =
        active.restEndAt != null || active.restPausedRemainingSeconds != null;
    final isRestPaused = active.restPausedRemainingSeconds != null;
    final progress = active.totalTargetSets == 0
        ? 0.0
        : (active.totalCompletedSets / active.totalTargetSets).clamp(0.0, 1.0);

    final safeIdx = active.exercises.isEmpty
        ? 0
        : active.currentExerciseIndex.clamp(0, active.exercises.length - 1);

    return Scaffold(
      appBar: AppBar(
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(active.title, style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
            Text(
              'Đã tập ${_formatDuration(elapsedSec)} • ${active.totalCompletedSets}/${active.totalTargetSets} hiệp',
              style: const TextStyle(fontSize: 12, color: Colors.black54),
            ),
          ],
        ),
        actions: [
          IconButton(
            tooltip: 'Thêm bài tập',
            icon: const Icon(Icons.add_circle_outline),
            onPressed: () => _addExerciseMidWorkout(provider),
          ),
          TextButton(
            onPressed: () => _showFinishDialog(provider, active),
            child: const Text('Kết thúc', style: TextStyle(fontWeight: FontWeight.bold)),
          ),
        ],
      ),
      body: Column(
        children: [
          LinearProgressIndicator(value: progress, minHeight: 5),
          if (isRestActive)
            Container(
              width: double.infinity,
              color: AppColors.secondary,
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
              child: Row(
                children: [
                  const Icon(Icons.timer, color: AppColors.accent),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      restRemaining > 0
                          ? 'Nghỉ giữa hiệp: ${_formatDuration(restRemaining)}'
                          : 'Hết giờ nghỉ! Sẵn sàng hiệp tiếp theo.',
                      style: const TextStyle(
                        color: Colors.white,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                  IconButton(
                    icon: Icon(
                      isRestPaused ? Icons.play_arrow : Icons.pause,
                      color: Colors.white,
                    ),
                    onPressed: () async {
                      if (isRestPaused) {
                        final rem = active.restPausedRemainingSeconds ?? 0;
                        await provider.updateActiveWorkout(
                          active.copyWith(
                            restEndAt:
                                DateTime.now().toUtc().add(Duration(seconds: rem)),
                            clearRestPaused: true,
                          ),
                        );
                      } else {
                        await provider.updateActiveWorkout(
                          active.copyWith(
                            restPausedRemainingSeconds: restRemaining,
                            clearRestEndAt: true,
                          ),
                        );
                      }
                    },
                  ),
                  TextButton(
                    onPressed: () async {
                      final next = restRemaining + 15;
                      await provider.updateActiveWorkout(
                        active.copyWith(
                          restEndAt:
                              DateTime.now().toUtc().add(Duration(seconds: next)),
                          clearRestPaused: true,
                        ),
                      );
                    },
                    child: const Text('+15s', style: TextStyle(color: Color(0xFF67D7A5))),
                  ),
                  TextButton(
                    onPressed: () async {
                      await provider.updateActiveWorkout(
                        active.copyWith(
                          clearRestEndAt: true,
                          clearRestPaused: true,
                        ),
                      );
                    },
                    child: const Text('Bỏ qua', style: TextStyle(color: Colors.white70)),
                  ),
                ],
              ),
            ),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
            child: Row(
              children: [
                const Text('Tự động đếm nghỉ khi xong hiệp'),
                const Spacer(),
                Switch(
                  value: active.autoStartRest,
                  onChanged: (v) => provider.updateActiveWorkout(
                    active.copyWith(autoStartRest: v),
                  ),
                ),
              ],
            ),
          ),
          Expanded(
            child: active.exercises.isEmpty
                ? Center(
                    child: FilledButton.icon(
                      onPressed: () => _addExerciseMidWorkout(provider),
                      icon: const Icon(Icons.add),
                      label: const Text('Thêm bài tập đầu tiên'),
                    ),
                  )
                : ListView.builder(
                    padding: const EdgeInsets.fromLTRB(16, 4, 16, 90),
                    itemCount: active.exercises.length,
                    itemBuilder: (context, exIdx) {
                      final ex = active.exercises[exIdx];
                      final isCurrent = exIdx == safeIdx;
                      return Card(
                        margin: const EdgeInsets.only(bottom: 14),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(18),
                          side: isCurrent
                              ? const BorderSide(color: Color(0xFF16A36A), width: 1.5)
                              : BorderSide.none,
                        ),
                        child: Padding(
                          padding: const EdgeInsets.all(14),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                children: [
                                  Expanded(
                                    child: GestureDetector(
                                      onTap: () => provider.updateActiveWorkout(
                                        active.copyWith(currentExerciseIndex: exIdx),
                                      ),
                                      child: Column(
                                        crossAxisAlignment: CrossAxisAlignment.start,
                                        children: [
                                          Text(
                                            '${exIdx + 1}. ${ex.exerciseName}',
                                            style: const TextStyle(
                                              fontSize: 16,
                                              fontWeight: FontWeight.bold,
                                            ),
                                          ),
                                          Text(
                                            '${ex.muscleGroup} • Mục tiêu ${ex.targetSets}×${ex.targetReps} • Nghỉ ${ex.restSeconds}s',
                                            style: const TextStyle(
                                              fontSize: 12,
                                              color: Colors.black54,
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                  ),
                                  if (exIdx < active.exercises.length - 1)
                                    TextButton(
                                      onPressed: () => provider.updateActiveWorkout(
                                        active.copyWith(currentExerciseIndex: exIdx + 1),
                                      ),
                                      child: const Text('Bài kế'),
                                    ),
                                ],
                              ),
                              const SizedBox(height: 10),
                              ...ex.sets.asMap().entries.map((setEntry) {
                                final sIdx = setEntry.key;
                                final s = setEntry.value;
                                final summaryText = ex.isCardio
                                    ? '${((s.durationSeconds ?? 600) / 60).round()} phút${(s.distanceMeters ?? 0) > 0 ? ' • ${(s.distanceMeters! / 1000).toStringAsFixed(1)} km' : ''}'
                                    : (ex.exerciseType == 'Strength'
                                        ? '${s.weightKg} kg × ${s.reps} reps'
                                        : '${s.reps} reps');
                                return Container(
                                  margin: const EdgeInsets.only(bottom: 6),
                                  decoration: BoxDecoration(
                                    color: s.completed
                                        ? const Color(0xFFE4F4EC)
                                        : const Color(0xFFF6F8F7),
                                    borderRadius: BorderRadius.circular(12),
                                  ),
                                  child: ListTile(
                                    dense: true,
                                    leading: CircleAvatar(
                                      radius: 14,
                                      backgroundColor: s.completed
                                          ? const Color(0xFF16A36A)
                                          : Colors.black12,
                                      child: Text(
                                        '${s.setNumber}',
                                        style: TextStyle(
                                          fontSize: 12,
                                          color: s.completed
                                              ? Colors.white
                                              : Colors.black87,
                                        ),
                                      ),
                                    ),
                                    title: Text(
                                      summaryText,
                                      style: const TextStyle(fontWeight: FontWeight.w600),
                                    ),
                                    onTap: () => _editSetDialog(
                                      provider,
                                      active,
                                      exIdx,
                                      sIdx,
                                    ),
                                    trailing: Row(
                                      mainAxisSize: MainAxisSize.min,
                                      children: [
                                        if (!s.completed && ex.sets.length > 1)
                                          IconButton(
                                            icon: const Icon(Icons.close, size: 18),
                                            onPressed: () => _removeUncompletedSet(
                                              provider,
                                              active,
                                              exIdx,
                                              sIdx,
                                            ),
                                          ),
                                        IconButton(
                                          icon: Icon(
                                            s.completed
                                                ? Icons.check_circle
                                                : Icons.radio_button_unchecked,
                                            color: s.completed
                                                ? const Color(0xFF16A36A)
                                                : Colors.black45,
                                          ),
                                          onPressed: () => _toggleSetComplete(
                                            provider,
                                            active,
                                            exIdx,
                                            sIdx,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                );
                              }),
                              Align(
                                alignment: Alignment.centerLeft,
                                child: TextButton.icon(
                                  onPressed: () => _addSet(provider, active, exIdx),
                                  icon: const Icon(Icons.add, size: 18),
                                  label: const Text('Thêm hiệp'),
                                ),
                              ),
                            ],
                          ),
                        ),
                      );
                    },
                  ),
          ),
        ],
      ),
      bottomNavigationBar: SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 12),
          child: FilledButton.icon(
            onPressed: () => _showFinishDialog(provider, active),
            icon: const Icon(Icons.flag_outlined),
            label: const Text('Hoàn tất & Lưu buổi tập'),
            style: FilledButton.styleFrom(minimumSize: const Size.fromHeight(50)),
          ),
        ),
      ),
    );
  }
}
