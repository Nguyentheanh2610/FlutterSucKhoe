import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';
import '../models/training_plan_models.dart';
import '../providers/fittrack_provider.dart';
import 'planned_workout_detail_screen.dart';
import 'recovery_check_dialog.dart';
import 'training_profile_screen.dart';

class TrainingPlanScreen extends StatelessWidget {
  const TrainingPlanScreen({super.key});

  static const _weekdayNames = [
    'Thứ 2',
    'Thứ 3',
    'Thứ 4',
    'Thứ 5',
    'Thứ 6',
    'Thứ 7',
    'Chủ nhật',
  ];

  Future<void> _handleMissedWorkout(
    BuildContext context,
    FitTrackProvider provider,
    PlannedWorkout pw,
    List<int> restDays,
  ) async {
    final choice = await showModalBottomSheet<String>(
      context: context,
      builder: (sheetCtx) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ListTile(
              title: Text(
                'Xử lý buổi bị bỏ lỡ: ${pw.title}',
                style: const TextStyle(fontWeight: FontWeight.bold),
              ),
            ),
            ListTile(
              leading: const Icon(Icons.skip_next_outlined),
              title: const Text('Bỏ qua buổi này trong tuần'),
              onTap: () => Navigator.pop(sheetCtx, 'skip'),
            ),
            if (restDays.isNotEmpty)
              ListTile(
                leading: const Icon(Icons.event_repeat),
                title: Text('Chuyển sang ${_weekdayNames[restDays.first - 1]} (ngày nghỉ)'),
                onTap: () => Navigator.pop(sheetCtx, 'shift'),
              ),
            ListTile(
              leading: const Icon(Icons.check_circle_outline),
              title: const Text('Giữ nguyên lịch hiện tại'),
              onTap: () => Navigator.pop(sheetCtx, 'keep'),
            ),
          ],
        ),
      ),
    );

    if (choice == 'skip') {
      await provider.skipPlannedWorkout(pw.id, skipped: true);
    } else if (choice == 'shift' && restDays.isNotEmpty) {
      await provider.reschedulePlannedWorkout(pw.id, restDays.first);
    }
  }

  void _showPlanHistory(BuildContext context, FitTrackProvider provider) {
    showModalBottomSheet(
      context: context,
      builder: (_) => SafeArea(
        child: ListView(
          padding: const EdgeInsets.all(16),
          shrinkWrap: true,
          children: [
            const Text(
              'Lịch sử kế hoạch',
              style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 12),
            if (provider.trainingPlans.isEmpty)
              const Text('Chưa có kế hoạch nào được lưu.')
            else
              ...provider.trainingPlans.map(
                (p) => Card(
                  child: ListTile(
                    title: Text(p.name),
                    subtitle: Text('${p.goal.label} • ${p.level.label} • ${p.status.label}'),
                    trailing: Text('${p.daysPerWeek} buổi/tuần'),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<FitTrackProvider>();
    final plan = provider.currentPlan;
    final progress = provider.getPlanProgress();
    final statuses = provider.getWeeklyPlanStatuses();
    final unreadRecs = provider.recommendations
        .where((r) => r.planId == plan?.id && r.status == RecommendationStatus.unread)
        .toList();

    return Scaffold(
      appBar: AppBar(
        title: const Text('Kế hoạch tập thông minh'),
        actions: [
          IconButton(
            tooltip: 'Lịch sử kế hoạch',
            icon: const Icon(Icons.history),
            onPressed: () => _showPlanHistory(context, provider),
          ),
          IconButton(
            tooltip: 'Hồ sơ & Tạo kế hoạch mới',
            icon: const Icon(Icons.tune),
            onPressed: () {
              Navigator.push(
                context,
                MaterialPageRoute(builder: (_) => const TrainingProfileScreen()),
              );
            },
          ),
        ],
      ),
      body: plan == null
          ? Center(
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Icon(Icons.auto_awesome, size: 64, color: Color(0xFF16A36A)),
                    const SizedBox(height: 14),
                    const Text(
                      'Bạn chưa có kế hoạch tập luyện',
                      style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                    ),
                    const SizedBox(height: 8),
                    const Text(
                      'Hãy cho FitTrack VN biết mục tiêu, thời gian rảnh và thiết bị để hệ thống tạo lịch tập phù hợp cho bạn.',
                      textAlign: TextAlign.center,
                    ),
                    const SizedBox(height: 20),
                    FilledButton.icon(
                      onPressed: () {
                        Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (_) => const TrainingProfileScreen(),
                          ),
                        );
                      },
                      icon: const Icon(Icons.add),
                      label: const Text('Tạo kế hoạch thông minh'),
                    ),
                  ],
                ),
              ),
            )
          : ListView(
              padding: const EdgeInsets.all(16),
              children: [
                Card(
                  color: const Color(0xFF133F32),
                  child: Padding(
                    padding: const EdgeInsets.all(18),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Expanded(
                              child: Text(
                                plan.name,
                                style: const TextStyle(
                                  color: Colors.white,
                                  fontSize: 18,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                            ),
                            Chip(
                              label: Text(plan.status.label),
                              backgroundColor: Colors.white24,
                              labelStyle: const TextStyle(color: Colors.white),
                            ),
                          ],
                        ),
                        const SizedBox(height: 6),
                        Text(
                          '${plan.goal.label} • ${plan.level.label} • ${plan.daysPerWeek} buổi/tuần',
                          style: const TextStyle(color: Colors.white70),
                        ),
                        if (progress != null) ...[
                          const SizedBox(height: 12),
                          ClipRRect(
                            borderRadius: BorderRadius.circular(8),
                            child: LinearProgressIndicator(
                              value: progress.weeklyCompletionRate,
                              minHeight: 8,
                              backgroundColor: Colors.white24,
                              color: const Color(0xFF67D7A5),
                            ),
                          ),
                          const SizedBox(height: 8),
                          Text(
                            progress.evaluationMessage,
                            style: const TextStyle(color: Colors.white),
                          ),
                          const SizedBox(height: 8),
                          Text(
                            'Tổng: ${progress.totalCompletedInPlan} buổi • ${progress.totalMinutesInPlan} phút • ${progress.totalVolumeInPlan.toStringAsFixed(0)} kg vol • Chuỗi ${progress.streakWeeks} tuần',
                            style: const TextStyle(color: Colors.white70, fontSize: 12),
                          ),
                        ],
                        const SizedBox(height: 12),
                        Wrap(
                          spacing: 8,
                          children: [
                            if (plan.status == TrainingPlanStatus.active)
                              OutlinedButton(
                                style: OutlinedButton.styleFrom(
                                  foregroundColor: Colors.white,
                                  side: const BorderSide(color: Colors.white54),
                                ),
                                onPressed: () => provider.setPlanStatus(TrainingPlanStatus.paused),
                                child: const Text('Tạm dừng'),
                              )
                            else if (plan.status == TrainingPlanStatus.paused)
                              FilledButton(
                                style: FilledButton.styleFrom(
                                  backgroundColor: const Color(0xFF67D7A5),
                                  foregroundColor: const Color(0xFF133F32),
                                ),
                                onPressed: () => provider.setPlanStatus(TrainingPlanStatus.active),
                                child: const Text('Tiếp tục'),
                              ),
                            OutlinedButton(
                              style: OutlinedButton.styleFrom(
                                foregroundColor: Colors.white,
                                side: const BorderSide(color: Colors.white54),
                              ),
                              onPressed: () => provider.setPlanStatus(TrainingPlanStatus.completed),
                              child: const Text('Kết thúc'),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ),
                if (unreadRecs.isNotEmpty) ...[
                  const SizedBox(height: 18),
                  const Text(
                    'Đề xuất điều chỉnh thông minh',
                    style: TextStyle(fontSize: 17, fontWeight: FontWeight.bold),
                  ),
                  const SizedBox(height: 8),
                  ...unreadRecs.map(
                    (rec) => Card(
                      color: const Color(0xFFFFF8EC),
                      margin: const EdgeInsets.only(bottom: 10),
                      child: Padding(
                        padding: const EdgeInsets.all(14),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              rec.title,
                              style: const TextStyle(fontWeight: FontWeight.bold),
                            ),
                            const SizedBox(height: 4),
                            Text(rec.content),
                            const SizedBox(height: 4),
                            Text(
                              'Lý do: ${rec.reason}',
                              style: const TextStyle(fontSize: 12, color: Colors.black54),
                            ),
                            const SizedBox(height: 8),
                            Row(
                              mainAxisAlignment: MainAxisAlignment.end,
                              children: [
                                TextButton(
                                  onPressed: () => provider.dismissRecommendation(rec.id),
                                  child: const Text('Bỏ qua'),
                                ),
                                const SizedBox(width: 8),
                                FilledButton.tonal(
                                  onPressed: () => provider.applyRecommendation(rec),
                                  child: const Text('Áp dụng'),
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ],
                const SizedBox(height: 18),
                const Text(
                  'Lịch tập 7 ngày trong tuần',
                  style: TextStyle(fontSize: 17, fontWeight: FontWeight.bold),
                ),
                const SizedBox(height: 8),
                ...List.generate(7, (idx) {
                  final weekday = idx + 1;
                  final dayWorkouts =
                      plan.workouts.where((w) => w.weekday == weekday).toList();
                  final restDays = List.generate(7, (i) => i + 1)
                      .where((d) => !plan.workouts.any((w) => w.weekday == d))
                      .toList();

                  if (dayWorkouts.isEmpty) {
                    return Card(
                      margin: const EdgeInsets.only(bottom: 8),
                      child: ListTile(
                        leading: CircleAvatar(
                          backgroundColor: Colors.black12,
                          child: Text(_weekdayNames[idx].substring(0, 2)),
                        ),
                        title: Text(_weekdayNames[idx]),
                        subtitle: const Text('Ngày nghỉ phục hồi'),
                      ),
                    );
                  }

                  return Column(
                    children: dayWorkouts.map((pw) {
                      final st = statuses[pw.id] ?? PlannedSessionStatus.upcoming;
                      final badgeColor = switch (st) {
                        PlannedSessionStatus.completed => const Color(0xFFE4F4EC),
                        PlannedSessionStatus.today => const Color(0xFFE6EEFF),
                        PlannedSessionStatus.missed => const Color(0xFFFFE9E7),
                        _ => Colors.black12,
                      };
                      return Card(
                        margin: const EdgeInsets.only(bottom: 10),
                        child: ListTile(
                          leading: CircleAvatar(
                            backgroundColor: badgeColor,
                            child: Text(_weekdayNames[idx].substring(0, 2)),
                          ),
                          title: Text(
                            pw.title,
                            style: const TextStyle(fontWeight: FontWeight.w600),
                          ),
                          subtitle: Text(
                            '${_weekdayNames[idx]} • ~${pw.estimatedMinutes} phút • ${st.label}',
                          ),
                          onTap: () {
                            if (st == PlannedSessionStatus.missed) {
                              _handleMissedWorkout(context, provider, pw, restDays);
                            } else {
                              Navigator.push(
                                context,
                                MaterialPageRoute(
                                  builder: (_) => PlannedWorkoutDetailScreen(
                                    plannedWorkoutId: pw.id,
                                  ),
                                ),
                              );
                            }
                          },
                          trailing: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              if (st == PlannedSessionStatus.missed)
                                TextButton(
                                  onPressed: () => _handleMissedWorkout(
                                    context,
                                    provider,
                                    pw,
                                    restDays,
                                  ),
                                  child: const Text('Xử lý'),
                                )
                              else if (st != PlannedSessionStatus.completed)
                                FilledButton.tonal(
                                  onPressed: () =>
                                      confirmStartPlannedWorkoutWithRecovery(
                                    context,
                                    provider,
                                    pw,
                                  ),
                                  child: const Text('Tập'),
                                ),
                            ],
                          ),
                        ),
                      );
                    }).toList(),
                  );
                }),
              ],
            ),
    );
  }
}
