import 'package:material_ui/material_ui.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';
import '../core/date_time_utils.dart';
import '../models/fitness_models.dart';
import '../models/training_plan_models.dart';
import '../providers/fittrack_provider.dart';
import '../theme/app_theme.dart';
import '../widgets/app_widgets.dart';
import 'planned_workout_detail_screen.dart';
import 'recovery_check_dialog.dart';
import 'training_plan_screen.dart';
import 'training_profile_screen.dart';
import 'workout_detail_screen.dart';

enum _HistoryFilter { today, days7, days30, all }

class CalendarScreen extends StatefulWidget {
  const CalendarScreen({super.key});

  @override
  State<CalendarScreen> createState() => _CalendarScreenState();
}

class _CalendarScreenState extends State<CalendarScreen> {
  static const _shortDayLabels = ['T2', 'T3', 'T4', 'T5', 'T6', 'T7', 'CN'];
  static const _fullDayLabels = [
    'Thứ 2',
    'Thứ 3',
    'Thứ 4',
    'Thứ 5',
    'Thứ 6',
    'Thứ 7',
    'Chủ nhật',
  ];

  late int _selectedWeekday =
      DateTimeUtils.toVietnamWallClock(DateTime.now()).weekday;
  _HistoryFilter _filter = _HistoryFilter.all;

  List<WorkoutSession> _applyFilter(List<WorkoutSession> sessions) {
    final now = DateTime.now();
    switch (_filter) {
      case _HistoryFilter.today:
        return sessions
            .where((s) => DateTimeUtils.isSameVietnamDay(s.startedAt, now))
            .toList();
      case _HistoryFilter.days7:
        final cutoff = DateTimeUtils.startOfVietnamDay(now)
            .subtract(const Duration(days: 6));
        return sessions.where((s) => !s.startedAt.isBefore(cutoff)).toList();
      case _HistoryFilter.days30:
        final cutoff = DateTimeUtils.startOfVietnamDay(now)
            .subtract(const Duration(days: 29));
        return sessions.where((s) => !s.startedAt.isBefore(cutoff)).toList();
      case _HistoryFilter.all:
        return sessions;
    }
  }

  @override
  Widget build(BuildContext context) {
    final p = context.watch<FitTrackProvider>();
    final vnNow = DateTimeUtils.toVietnamWallClock(DateTime.now());
    final plan = p.currentPlan;
    final statuses = p.getWeeklyPlanStatuses();
    final filtered = _applyFilter(p.sessions);

    final selectedPlanWorkouts = plan == null
        ? const <PlannedWorkout>[]
        : plan.workouts.where((w) => w.weekday == _selectedWeekday).toList();

    final weekStart = DateTimeUtils.startOfVietnamWeek(DateTime.now());
    final selectedDateUtc =
        weekStart.add(Duration(days: _selectedWeekday - 1));
    final actualSessionsOnSelectedDay = p.sessions
        .where(
            (s) => DateTimeUtils.isSameVietnamDay(s.startedAt, selectedDateUtc))
        .toList();

    return ListView(
      padding: const EdgeInsets.all(AppSpacing.lg),
      children: [
        Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'Lịch tập',
                    style: TextStyle(
                      fontSize: 22,
                      fontWeight: FontWeight.w800,
                      color: AppColors.textPrimary,
                      letterSpacing: -0.4,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    'Hôm nay ${vnNow.day.toString().padLeft(2, '0')}/${vnNow.month.toString().padLeft(2, '0')}/${vnNow.year}',
                    style: const TextStyle(
                      fontSize: 13,
                      color: AppColors.textSecondary,
                    ),
                  ),
                ],
              ),
            ),
            FilledButton.tonalIcon(
              onPressed: () {
                Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (_) => plan == null
                        ? const TrainingProfileScreen()
                        : const TrainingPlanScreen(),
                  ),
                );
              },
              icon: const Icon(Icons.auto_awesome, size: 18),
              label: Text(plan == null ? 'Tạo kế hoạch' : 'Kế hoạch'),
            ),
          ],
        ),
        const SizedBox(height: AppSpacing.lg),

        // A. Weekly Strip (7 days)
        const AppSectionHeader(title: 'Lịch tuần này'),
        Card(
          child: Padding(
            padding: const EdgeInsets.all(AppSpacing.md),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: List.generate(7, (idx) {
                final weekday = idx + 1;
                final isSelected = weekday == _selectedWeekday;
                final isToday = weekday == vnNow.weekday;
                final dayWorkout = plan?.workouts
                    .where((w) => w.weekday == weekday)
                    .firstOrNull;
                final st =
                    dayWorkout == null ? null : statuses[dayWorkout.id];

                Color dotColor = Colors.transparent;
                if (st == PlannedSessionStatus.completed) {
                  dotColor = AppColors.success;
                } else if (st == PlannedSessionStatus.missed) {
                  dotColor = AppColors.error;
                } else if (dayWorkout != null) {
                  dotColor = AppColors.primary;
                }

                return Expanded(
                  child: GestureDetector(
                    onTap: () => setState(() => _selectedWeekday = weekday),
                    child: Container(
                      margin: const EdgeInsets.symmetric(horizontal: 2),
                      padding: const EdgeInsets.symmetric(vertical: 10),
                      decoration: BoxDecoration(
                        color: isSelected
                            ? AppColors.secondary
                            : (isToday
                                ? AppColors.successSoft
                                : Colors.transparent),
                        borderRadius: BorderRadius.circular(AppRadius.md),
                      ),
                      child: Column(
                        children: [
                          Text(
                            _shortDayLabels[idx],
                            style: TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w700,
                              color: isSelected
                                  ? Colors.white
                                  : (isToday
                                      ? AppColors.primaryDark
                                      : AppColors.textSecondary),
                            ),
                          ),
                          const SizedBox(height: 6),
                          Container(
                            width: 7,
                            height: 7,
                            decoration: BoxDecoration(
                              color: dotColor,
                              shape: BoxShape.circle,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                );
              }),
            ),
          ),
        ),
        const SizedBox(height: AppSpacing.md),

        // B. Selected Day Details
        Card(
          child: Padding(
            padding: const EdgeInsets.all(AppSpacing.lg),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Text(
                      _fullDayLabels[_selectedWeekday - 1],
                      style: const TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w700,
                        color: AppColors.textPrimary,
                      ),
                    ),
                    const Spacer(),
                    if (_selectedWeekday == vnNow.weekday)
                      const StatusBadge(
                        label: 'Hôm nay',
                        backgroundColor: AppColors.infoSoft,
                        foregroundColor: AppColors.info,
                      ),
                  ],
                ),
                const SizedBox(height: AppSpacing.sm),
                if (plan == null)
                  const Text(
                    'Bạn chưa có kế hoạch tập luyện. Nhấn "Tạo kế hoạch" để nhận lịch tập tự động.',
                    style: TextStyle(color: AppColors.textSecondary),
                  )
                else if (selectedPlanWorkouts.isEmpty)
                  const Text(
                    'Ngày nghỉ phục hồi trong kế hoạch hiện tại.',
                    style: TextStyle(color: AppColors.textSecondary),
                  )
                else
                  ...selectedPlanWorkouts.map((pw) {
                    final st = statuses[pw.id] ?? PlannedSessionStatus.upcoming;
                    return Padding(
                      padding: const EdgeInsets.only(top: 6),
                      child: Row(
                        children: [
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  pw.title,
                                  style: const TextStyle(
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                                Text(
                                  '${pw.primaryMuscleGroup} • ~${pw.estimatedMinutes} phút • ${st.label}',
                                  style: const TextStyle(
                                    fontSize: 12,
                                    color: AppColors.textSecondary,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          TextButton(
                            onPressed: () {
                              Navigator.push(
                                context,
                                MaterialPageRoute(
                                  builder: (_) => PlannedWorkoutDetailScreen(
                                    plannedWorkoutId: pw.id,
                                  ),
                                ),
                              );
                            },
                            child: const Text('Chi tiết'),
                          ),
                          if (st != PlannedSessionStatus.completed &&
                              st != PlannedSessionStatus.skipped)
                            FilledButton.tonal(
                              onPressed: () =>
                                  confirmStartPlannedWorkoutWithRecovery(
                                context,
                                p,
                                pw,
                              ),
                              child: const Text('Tập'),
                            ),
                        ],
                      ),
                    );
                  }),
                if (actualSessionsOnSelectedDay.isNotEmpty) ...[
                  const Divider(height: 20),
                  const Text(
                    'Đã hoàn thành trong ngày:',
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w700,
                      color: AppColors.primary,
                    ),
                  ),
                  const SizedBox(height: 4),
                  ...actualSessionsOnSelectedDay.map(
                    (s) => Text(
                      '• ${s.title} (${s.durationMinutes} phút)',
                      style: const TextStyle(fontSize: 13),
                    ),
                  ),
                ],
              ],
            ),
          ),
        ),
        const SizedBox(height: AppSpacing.xl),

        // C. Weekly Goal
        const AppSectionHeader(title: 'Mục tiêu mỗi tuần'),
        Card(
          child: Padding(
            padding: const EdgeInsets.all(AppSpacing.lg),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Text(
                      '${p.sessionsThisWeek} / ${p.weeklyGoal} buổi hoàn thành',
                      style: const TextStyle(fontWeight: FontWeight.w700),
                    ),
                    const Spacer(),
                    Text(
                      '${p.weeklyGoal} buổi/tuần',
                      style: const TextStyle(
                        color: AppColors.primary,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ],
                ),
                Slider(
                  value: p.weeklyGoal.toDouble(),
                  min: 1,
                  max: 7,
                  divisions: 6,
                  label: '${p.weeklyGoal} buổi',
                  onChanged: (v) => p.updateGoal(v.round()),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: AppSpacing.xl),

        // D. Workout History
        const AppSectionHeader(title: 'Lịch sử buổi tập'),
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
              onSelected: (_) =>
                  setState(() => _filter = _HistoryFilter.days30),
            ),
            ChoiceChip(
              label: const Text('Tất cả'),
              selected: _filter == _HistoryFilter.all,
              onSelected: (_) => setState(() => _filter = _HistoryFilter.all),
            ),
          ],
        ),
        const SizedBox(height: AppSpacing.md),
        if (filtered.isEmpty)
          const EmptyStateCard(
            icon: Icons.event_note_outlined,
            title: 'Chưa có lịch sử tập luyện',
            message:
                'Các buổi tập bạn hoàn thành hoặc ghi nhận sẽ hiển thị tại đây.',
          )
        else
          ...filtered.map((s) {
            final vol = s.totalVolume;
            final volText =
                vol > 0 ? ' • ${vol.toStringAsFixed(0)} kg vol' : '';
            return Padding(
              padding: const EdgeInsets.only(bottom: AppSpacing.sm),
              child: Card(
                child: ListTile(
                  leading: const CircleAvatar(
                    backgroundColor: AppColors.successSoft,
                    child: Icon(
                      Icons.event_available,
                      color: AppColors.primaryDark,
                      size: 18,
                    ),
                  ),
                  title: Text(
                    s.title,
                    style: const TextStyle(fontWeight: FontWeight.w600),
                  ),
                  subtitle: Text(
                    '${DateFormat('dd/MM/yyyy • HH:mm').format(s.startedAt.toLocal())}\n${s.category} • ${s.durationMinutes} phút$volText',
                  ),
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
              ),
            );
          }),
      ],
    );
  }
}

Future<void> _editWorkout(
  BuildContext context,
  FitTrackProvider provider,
  WorkoutSession session,
) async {
  final updated = await showDialog<WorkoutSession>(
    context: context,
    builder: (_) => _EditSessionDialog(session: session),
  );
  if (updated != null) await provider.updateSession(updated);
}

class _EditSessionDialog extends StatefulWidget {
  final WorkoutSession session;

  const _EditSessionDialog({required this.session});

  @override
  State<_EditSessionDialog> createState() => _EditSessionDialogState();
}

class _EditSessionDialogState extends State<_EditSessionDialog> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _titleController =
      TextEditingController(text: widget.session.title);
  late final TextEditingController _durationController =
      TextEditingController(text: '${widget.session.durationMinutes}');
  late String _category = widget.session.category;

  static const _knownCategories = [
    'Gym',
    'Tập tại nhà',
    'Chạy bộ',
    'Đạp xe',
    'HIIT',
    'Mobility',
  ];

  @override
  void dispose() {
    _titleController.dispose();
    _durationController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final categories = {..._knownCategories, widget.session.category}.toList();
    return AlertDialog(
      title: const Text('Sửa buổi tập'),
      content: Form(
        key: _formKey,
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextFormField(
                controller: _titleController,
                decoration: const InputDecoration(labelText: 'Tên buổi tập'),
                validator: (value) => value == null || value.trim().isEmpty
                    ? 'Nhập tên buổi tập'
                    : null,
              ),
              const SizedBox(height: 12),
              DropdownButtonFormField<String>(
                initialValue: _category,
                decoration: const InputDecoration(labelText: 'Loại hình'),
                items: categories
                    .map((value) => DropdownMenuItem(
                          value: value,
                          child: Text(value),
                        ))
                    .toList(),
                onChanged: (value) {
                  if (value != null) setState(() => _category = value);
                },
              ),
              const SizedBox(height: 12),
              TextFormField(
                controller: _durationController,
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
            ],
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('Hủy'),
        ),
        FilledButton(
          onPressed: () {
            if (!_formKey.currentState!.validate()) return;
            final duration = int.parse(_durationController.text);
            final endedAt = widget.session.endedAt ??
                widget.session.startedAt
                    .add(Duration(minutes: widget.session.durationMinutes));
            Navigator.pop(
              context,
              widget.session.copyWith(
                title: _titleController.text.trim(),
                category: _category,
                startedAt: endedAt.subtract(Duration(minutes: duration)),
                endedAt: endedAt,
                durationMinutes: duration,
              ),
            );
          },
          child: const Text('Lưu'),
        ),
      ],
    );
  }
}
