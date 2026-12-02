import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';
import '../models/recovery_models.dart';
import '../providers/fittrack_provider.dart';
import '../services/progress_analytics_service.dart';
import '../services/progress_insight_engine.dart';
import '../theme/app_theme.dart';
import '../widgets/app_widgets.dart';
import '../widgets/progress_charts.dart';
import 'achievements_screen.dart';
import 'challenges_screen.dart';
import 'fittrack_assistant_screen.dart';
import 'recovery_dashboard_screen.dart';
import 'sleep_tracking_screen.dart';
import 'wellness_checkin_screen.dart';

enum _ProgressSection { overview, workout, body, recovery }

class ProgressScreen extends StatefulWidget {
  final ValueChanged<int>? onSelectTab;

  const ProgressScreen({super.key, this.onSelectTab});

  @override
  State<ProgressScreen> createState() => _ProgressScreenState();
}

class _ProgressScreenState extends State<ProgressScreen> {
  _ProgressSection _section = _ProgressSection.overview;
  ProgressTimeRange _overviewRange = ProgressTimeRange.weeks4;
  ProgressTimeRange _workoutRange = ProgressTimeRange.weeks4;
  BodyTimeRange _bodyRange = BodyTimeRange.days30;
  int _recoveryDays = 7;

  @override
  Widget build(BuildContext context) {
    final p = context.watch<FitTrackProvider>();

    return ListView(
      padding: const EdgeInsets.all(AppSpacing.lg),
      children: [
        Row(
          children: [
            const Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Tiến độ',
                    style: TextStyle(
                      fontSize: 22,
                      fontWeight: FontWeight.w800,
                      color: AppColors.textPrimary,
                      letterSpacing: -0.4,
                    ),
                  ),
                  SizedBox(height: 2),
                  Text(
                    'Phân tích tập luyện, cơ thể và phục hồi từ dữ liệu thực tế.',
                    style: TextStyle(fontSize: 13, color: AppColors.textSecondary),
                  ),
                ],
              ),
            ),
            IconButton.filledTonal(
              tooltip: 'Hỏi FitTrack Assistant',
              onPressed: () {
                Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (_) => FitTrackAssistantScreen(
                      currentScreen: 'progress',
                      onSelectTab: widget.onSelectTab,
                    ),
                  ),
                );
              },
              icon: const Icon(Icons.assistant_outlined),
            ),
          ],
        ),
        const SizedBox(height: AppSpacing.md),
        SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          child: Row(
            children: [
              _SectionTabChip(
                label: 'Tổng quan',
                selected: _section == _ProgressSection.overview,
                onTap: () =>
                    setState(() => _section = _ProgressSection.overview),
              ),
              const SizedBox(width: 8),
              _SectionTabChip(
                label: 'Tập luyện',
                selected: _section == _ProgressSection.workout,
                onTap: () =>
                    setState(() => _section = _ProgressSection.workout),
              ),
              const SizedBox(width: 8),
              _SectionTabChip(
                label: 'Cơ thể',
                selected: _section == _ProgressSection.body,
                onTap: () => setState(() => _section = _ProgressSection.body),
              ),
              const SizedBox(width: 8),
              _SectionTabChip(
                label: 'Phục hồi',
                selected: _section == _ProgressSection.recovery,
                onTap: () =>
                    setState(() => _section = _ProgressSection.recovery),
              ),
            ],
          ),
        ),
        const SizedBox(height: AppSpacing.lg),
        switch (_section) {
          _ProgressSection.overview => _buildOverview(p),
          _ProgressSection.workout => _buildWorkoutSection(p),
          _ProgressSection.body => _buildBodySection(p),
          _ProgressSection.recovery => _buildRecoverySection(context, p),
        },
      ],
    );
  }

  Widget _buildOverview(FitTrackProvider p) {
    final analytics = p.progressAnalytics;
    final summary = analytics.summarizeWorkouts(
      p.sessions,
      range: _overviewRange,
    );
    final consistency = analytics.consistencySummary(
      p.sessions,
      weeklyGoal: p.weeklyGoal,
    );
    final weeklyFreq = analytics.currentWeekFrequency(p.sessions);
    final durationPoints = analytics.durationTrend(
      p.sessions,
      range: _overviewRange,
    );
    final typeSlices = analytics.workoutTypeDistribution(
      p.sessions,
      range: _overviewRange,
    );
    final insights = p.progressInsights;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _TimeRangeSelector<ProgressTimeRange>(
          values: ProgressTimeRange.values,
          selected: _overviewRange,
          labelOf: (r) => r.label,
          onChanged: (r) => setState(() => _overviewRange = r),
        ),
        const SizedBox(height: AppSpacing.md),

        // A. Quick Statistics
        Row(
          children: [
            Expanded(
              child: StatCard(
                title: 'Buổi tập hoàn thành',
                value: '${summary.completedSessions}',
                subtitle: _overviewRange.label,
                icon: Icons.fitness_center,
              ),
            ),
            const SizedBox(width: AppSpacing.sm),
            Expanded(
              child: StatCard(
                title: 'Tổng thời gian',
                value: _formatDuration(summary.totalMinutes),
                subtitle: _overviewRange.label,
                icon: Icons.timer_outlined,
              ),
            ),
          ],
        ),
        const SizedBox(height: AppSpacing.sm),
        Row(
          children: [
            Expanded(
              child: StatCard(
                title: 'Ngày tập tuần này',
                value: '${consistency.activeDaysThisWeek} ngày',
                subtitle:
                    '${consistency.sessionsThisWeek}/${p.weeklyGoal} buổi mục tiêu',
                icon: Icons.calendar_month_outlined,
              ),
            ),
            const SizedBox(width: AppSpacing.sm),
            Expanded(
              child: StatCard(
                title: 'Cân nặng mới nhất',
                value: p.latestWeight == null ? '—' : '${p.latestWeight} kg',
                subtitle: p.latestWeight == null ? 'Chưa ghi nhận' : 'Gần nhất',
                icon: Icons.monitor_weight_outlined,
              ),
            ),
          ],
        ),
        const SizedBox(height: AppSpacing.lg),

        // B. Weekly Workout Frequency
        ProgressChartCard(
          title: 'Tần suất tập trong tuần',
          subtitle: 'Số buổi hoàn thành từ Thứ 2 đến Chủ nhật (dấu * là hôm nay)',
          unit: 'buổi',
          periodLabel: 'Tuần này',
          child: WeeklyFrequencyBarChart(points: weeklyFreq),
        ),
        const SizedBox(height: AppSpacing.md),

        // C. Training Duration Trend
        ProgressChartCard(
          title: 'Xu hướng thời lượng tập',
          subtitle: _overviewRange == ProgressTimeRange.days7
              ? 'Tổng thời lượng buổi tập hoàn thành theo ngày'
              : 'Tổng thời lượng buổi tập hoàn thành theo tuần',
          unit: 'phút',
          periodLabel: _overviewRange.label,
          child: DurationLineChart(points: durationPoints),
        ),
        const SizedBox(height: AppSpacing.md),

        // D. Workout Type Distribution
        ProgressChartCard(
          title: 'Phân bổ loại hình tập luyện',
          subtitle: 'Tỷ trọng theo số buổi tập đã hoàn thành',
          unit: '% buổi',
          periodLabel: _overviewRange.label,
          child: WorkoutTypeDonutChart(slices: typeSlices),
        ),
        const SizedBox(height: AppSpacing.xl),

        // E. Personal Insights
        const AppSectionHeader(title: 'Nhận xét từ dữ liệu của bạn'),
        ...insights.map((item) => _InsightCard(insight: item)),
        const SizedBox(height: AppSpacing.md),

        // F. Gamification & PR Quick Summary
        Card(
          child: Padding(
            padding: const EdgeInsets.all(AppSpacing.md),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Thành tích · Level ${p.gamificationState.profile.currentLevel} (${p.gamificationState.profile.totalXp} XP)',
                  style: const TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  '${p.gamificationState.profile.totalAchievements} huy hiệu · ${p.gamificationState.personalRecords.length} kỷ lục cá nhân · Streak ${p.gamificationState.profile.currentStreak} tuần',
                  style: const TextStyle(
                    fontSize: 12,
                    color: AppColors.textSecondary,
                  ),
                ),
                const SizedBox(height: AppSpacing.sm),
                Wrap(
                  spacing: 8,
                  runSpacing: 6,
                  children: [
                    OutlinedButton.icon(
                      onPressed: () => Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (_) => const AchievementsScreen(),
                        ),
                      ),
                      icon: const Icon(Icons.emoji_events_outlined, size: 18),
                      label: const Text('Huy hiệu & XP'),
                    ),
                    OutlinedButton.icon(
                      onPressed: () => Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (_) => const ChallengesScreen(),
                        ),
                      ),
                      icon: const Icon(Icons.flag_outlined, size: 18),
                      label: const Text('Thử thách'),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildWorkoutSection(FitTrackProvider p) {
    final analytics = p.progressAnalytics;
    final summary = analytics.summarizeWorkouts(
      p.sessions,
      range: _workoutRange,
    );
    final volumePoints = analytics.volumeTrend(
      p.sessions,
      range: _workoutRange,
    );
    final muscleCounts = analytics.muscleGroupFrequency(
      p.sessions,
      range: _workoutRange,
    );
    final consistency = analytics.consistencySummary(
      p.sessions,
      weeklyGoal: p.weeklyGoal,
    );

    String? volumeCompare;
    if (volumePoints.length >= 2) {
      final prev = volumePoints[volumePoints.length - 2].value;
      final curr = volumePoints.last.value;
      if (prev > 0) {
        final diffPct = (((curr - prev) / prev) * 100).round();
        final sign = diffPct >= 0 ? '+' : '';
        volumeCompare =
            'So với kỳ trước: $sign$diffPct% (${curr.toStringAsFixed(0)} vs ${prev.toStringAsFixed(0)} kg)';
      }
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _TimeRangeSelector<ProgressTimeRange>(
          values: ProgressTimeRange.values,
          selected: _workoutRange,
          labelOf: (r) => r.label,
          onChanged: (r) => setState(() => _workoutRange = r),
        ),
        const SizedBox(height: AppSpacing.md),

        // Sets & Reps & Exercises
        Row(
          children: [
            Expanded(
              child: StatCard(
                title: 'Hiệp hoàn thành',
                value: '${summary.totalSets}',
                subtitle: '${summary.totalReps} reps · ${summary.uniqueExercisesCount} bài tập',
                icon: Icons.repeat,
              ),
            ),
            const SizedBox(width: AppSpacing.sm),
            Expanded(
              child: StatCard(
                title: 'Tổng volume tạ',
                value: '${summary.totalVolume.toStringAsFixed(0)} kg',
                subtitle: _workoutRange.label,
                icon: Icons.bar_chart,
              ),
            ),
          ],
        ),
        const SizedBox(height: AppSpacing.lg),

        // Training Volume Trend
        ProgressChartCard(
          title: 'Xu hướng khối lượng tạ (Volume)',
          subtitle: volumeCompare ??
              'Chỉ tính các hiệp Strength hoàn thành có mức tạ (không tính Cardio)',
          unit: 'kg',
          periodLabel: _workoutRange.label,
          child: VolumeBarChart(points: volumePoints),
        ),
        const SizedBox(height: AppSpacing.md),

        // Muscle Group Frequency
        ProgressChartCard(
          title: 'Tần suất nhóm cơ chính',
          subtitle: 'Số buổi có bài tập thuộc nhóm cơ chính đã hoàn thành',
          unit: 'buổi',
          periodLabel: _workoutRange.label,
          child: muscleCounts.isEmpty
              ? const Text(
                  'Chưa có dữ liệu bài tập theo nhóm cơ trong khoảng thời gian này.',
                  style: TextStyle(fontSize: 13, color: AppColors.textSecondary),
                )
              : _MuscleFrequencyList(counts: muscleCounts),
        ),
        const SizedBox(height: AppSpacing.md),

        // Workout Consistency
        ProgressChartCard(
          title: 'Độ đều đặn tập luyện',
          subtitle: 'Dựa trên các buổi tập hoàn thành thực tế (không tính kế hoạch dự kiến)',
          periodLabel: 'Tổng hợp',
          child: Column(
            children: [
              _ConsistencyRow(
                label: 'Ngày tập tuần này',
                value: '${consistency.activeDaysThisWeek} ngày',
              ),
              _ConsistencyRow(
                label: 'Mục tiêu tuần này',
                value:
                    '${consistency.sessionsThisWeek}/${consistency.weeklyGoal} buổi (${(consistency.goalCompletionRate * 100).round().clamp(0, 200)}%)',
              ),
              _ConsistencyRow(
                label: 'Số tuần có tập luyện',
                value: '${consistency.activeWeeksCount} tuần',
              ),
              _ConsistencyRow(
                label: 'Chuỗi tuần liên tiếp (≥ 1 buổi/tuần)',
                value: '${consistency.weeklyStreak} tuần',
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildBodySection(FitTrackProvider p) {
    final analytics = p.progressAnalytics;
    final wt = analytics.weightTrend(p.metrics, range: _bodyRange);
    final others = analytics.otherHealthMetrics(p.metrics, range: _bodyRange);

    String trendLabel;
    switch (wt.direction) {
      case TrendDirection.up:
        trendLabel =
            'Tăng ${wt.deltaKg!.toStringAsFixed(1)} kg so với đầu kỳ';
        break;
      case TrendDirection.down:
        trendLabel =
            'Giảm ${wt.deltaKg!.abs().toStringAsFixed(1)} kg so với đầu kỳ';
        break;
      case TrendDirection.stable:
        trendLabel = 'Ổn định so với đầu kỳ';
        break;
      case TrendDirection.insufficient:
        trendLabel = 'Chưa đủ dữ liệu để xác định xu hướng';
        break;
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _TimeRangeSelector<BodyTimeRange>(
          values: BodyTimeRange.values,
          selected: _bodyRange,
          labelOf: (r) => r.label,
          onChanged: (r) => setState(() => _bodyRange = r),
        ),
        const SizedBox(height: AppSpacing.md),
        Row(
          children: [
            Expanded(
              child: StatCard(
                title: 'Cân nặng gần nhất',
                value: wt.latestWeight == null
                    ? '—'
                    : '${wt.latestWeight!.toStringAsFixed(1)} kg',
                subtitle: trendLabel,
                icon: Icons.monitor_weight_outlined,
              ),
            ),
            const SizedBox(width: AppSpacing.sm),
            Expanded(
              child: StatCard(
                title: 'Đầu kỳ (${_bodyRange.label})',
                value: wt.startWeight == null
                    ? '—'
                    : '${wt.startWeight!.toStringAsFixed(1)} kg',
                subtitle: '${wt.points.length} bản ghi',
                icon: Icons.timeline_outlined,
              ),
            ),
          ],
        ),
        const SizedBox(height: AppSpacing.lg),

        ProgressChartCard(
          title: 'Biến động cân nặng',
          subtitle: wt.hasEnoughData
              ? 'Biểu đồ theo ngày ghi nhận thực tế'
              : 'Chất lượng dữ liệu: hiện có ${wt.points.length} bản ghi',
          unit: 'kg',
          periodLabel: _bodyRange.label,
          child: !wt.hasEnoughData
              ? Text(
                  wt.points.isEmpty
                      ? 'Chưa có dữ liệu cân nặng trong khoảng ${_bodyRange.label}. Hãy cập nhật tại tab Cá nhân.'
                      : 'Hiện chỉ có 1 bản ghi (${wt.latestWeight!.toStringAsFixed(1)} kg). Cần ít nhất 2 lần ghi nhận để hiển thị đường xu hướng.',
                  style: const TextStyle(
                    fontSize: 13,
                    color: AppColors.textSecondary,
                  ),
                )
              : MetricTrendLineChart(
                  points: wt.points,
                  unit: 'kg',
                ),
        ),
        const SizedBox(height: AppSpacing.lg),

        const AppSectionHeader(title: 'Các chỉ số sức khỏe khác'),
        if (others.isEmpty)
          const EmptyStateCard(
            icon: Icons.health_and_safety_outlined,
            title: 'Chưa có chỉ số khác',
            message:
                'Chiều cao, nhịp tim nghỉ và huyết áp khi được ghi nhận sẽ hiển thị riêng tại đây.',
          )
        else
          ...others.entries.map((entry) {
            final list = entry.value;
            final latest = list.last;
            return Padding(
              padding: const EdgeInsets.only(bottom: AppSpacing.md),
              child: ProgressChartCard(
                title: entry.key,
                subtitle:
                    'Mới nhất: ${latest.value.toStringAsFixed(latest.value % 1 == 0 ? 0 : 1)} ${latest.unit} · ${list.length} bản ghi',
                unit: latest.unit,
                periodLabel: _bodyRange.label,
                child: list.length >= 2
                    ? MetricTrendLineChart(
                        points: list,
                        unit: latest.unit,
                        color: AppColors.info,
                      )
                    : Text(
                        'Đã ghi nhận 1 lần (${latest.value} ${latest.unit}). Thêm bản ghi mới để xem xu hướng.',
                        style: const TextStyle(
                          fontSize: 13,
                          color: AppColors.textSecondary,
                        ),
                      ),
              ),
            );
          }),
      ],
    );
  }

  Widget _buildRecoverySection(BuildContext context, FitTrackProvider p) {
    final analytics = p.progressAnalytics;
    final assessment = p.todaysRecoveryAssessment;
    final sleepList = analytics.sleepInDays(p.sleepRecords, days: _recoveryDays);
    final checkIns =
        analytics.checkInsInDays(p.wellnessCheckIns, days: _recoveryDays);
    final history = analytics.recoveryHistory(
      p.wellnessCheckIns,
      p.sleepRecords,
      p.recoveryEngine,
      days: 14,
    );

    final avgSleepMin = sleepList.isEmpty
        ? 0
        : (sleepList.fold<int>(0, (s, r) => s + r.durationMinutes) /
                sleepList.length)
            .round();
    final avgQuality = sleepList.isEmpty
        ? 0.0
        : sleepList.fold<int>(0, (s, r) => s + r.quality) / sleepList.length;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Card(
          child: ListTile(
            leading: const CircleAvatar(
              backgroundColor: AppColors.successSoft,
              child: Icon(Icons.favorite_outline, color: AppColors.primary),
            ),
            title: Text(
              'Phục hồi hôm nay: ${assessment.status.label}',
              style: const TextStyle(fontWeight: FontWeight.w700),
            ),
            subtitle: Text(
              assessment.reasons.isNotEmpty
                  ? assessment.reasons.first
                  : assessment.recommendation.content,
            ),
            trailing: const Icon(Icons.chevron_right),
            onTap: () {
              Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (_) => const RecoveryDashboardScreen(),
                ),
              );
            },
          ),
        ),
        const SizedBox(height: AppSpacing.md),

        _TimeRangeSelector<int>(
          values: const [7, 14, 30],
          selected: _recoveryDays,
          labelOf: (d) => '$d ngày',
          onChanged: (d) => setState(() => _recoveryDays = d),
        ),
        const SizedBox(height: AppSpacing.md),

        Row(
          children: [
            Expanded(
              child: StatCard(
                title: 'Giấc ngủ TB $_recoveryDays ngày',
                value: avgSleepMin == 0
                    ? 'Chưa có'
                    : '${(avgSleepMin / 60).toStringAsFixed(1)} giờ',
                subtitle: sleepList.isEmpty
                    ? 'Dữ liệu tự ghi nhận'
                    : 'Chất lượng ${avgQuality.toStringAsFixed(1)}/5 (${sleepList.length} đêm)',
                icon: Icons.bedtime_outlined,
              ),
            ),
            const SizedBox(width: AppSpacing.sm),
            Expanded(
              child: StatCard(
                title: 'Check-in ($_recoveryDays ngày)',
                value: '${checkIns.length} ngày',
                subtitle: 'Theo dõi chủ quan',
                icon: Icons.fact_check_outlined,
              ),
            ),
          ],
        ),
        const SizedBox(height: AppSpacing.md),

        ProgressChartCard(
          title: 'Biểu đồ giấc ngủ',
          subtitle: 'Dựa trên dữ liệu giấc ngủ do bạn tự ghi nhận (không đo tự động)',
          unit: 'giờ',
          periodLabel: '$_recoveryDays ngày',
          child: SleepDurationBarChart(records: sleepList),
        ),
        const SizedBox(height: AppSpacing.md),

        ProgressChartCard(
          title: 'Chỉ số cảm nhận (Wellness)',
          subtitle: 'Hiển thị tách biệt từng thang đo gốc, không gộp điểm tùy tiện',
          periodLabel: '$_recoveryDays ngày',
          child: checkIns.isEmpty
              ? const Text(
                  'Chưa có bản ghi Wellness Check-in trong khoảng thời gian này.',
                  style: TextStyle(fontSize: 13, color: AppColors.textSecondary),
                )
              : _WellnessBreakdown(checkIns: checkIns),
        ),
        const SizedBox(height: AppSpacing.md),

        ProgressChartCard(
          title: 'Lịch sử trạng thái Phục hồi',
          subtitle: 'Tính trực tiếp từ RecoveryEngine (14 ngày gần nhất)',
          periodLabel: '14 ngày',
          child: history.isEmpty
              ? const Text(
                  'Chưa có ngày nào có dữ liệu check-in hoặc giấc ngủ.',
                  style: TextStyle(fontSize: 13, color: AppColors.textSecondary),
                )
              : _RecoveryHistoryList(entries: history),
        ),
        const SizedBox(height: AppSpacing.lg),

        Row(
          children: [
            Expanded(
              child: FilledButton.icon(
                onPressed: () {
                  Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (_) => const WellnessCheckInScreen(),
                    ),
                  );
                },
                icon: const Icon(Icons.fact_check_outlined),
                label: Text(
                  p.todaysCheckIn == null ? 'Check-in hôm nay' : 'Sửa check-in',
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
                      builder: (_) => const SleepTrackingScreen(),
                    ),
                  );
                },
                icon: const Icon(Icons.bedtime_outlined),
                label: const Text('Giấc ngủ'),
              ),
            ),
          ],
        ),
      ],
    );
  }

  String _formatDuration(int minutes) {
    if (minutes < 60) return '$minutes phút';
    final h = minutes ~/ 60;
    final m = minutes % 60;
    return m == 0 ? '$h giờ' : '${h}g ${m}p';
  }
}

class _TimeRangeSelector<T> extends StatelessWidget {
  final List<T> values;
  final T selected;
  final String Function(T) labelOf;
  final ValueChanged<T> onChanged;

  const _TimeRangeSelector({
    required this.values,
    required this.selected,
    required this.labelOf,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      child: Row(
        children: values.map((v) {
          final isSel = v == selected;
          return Padding(
            padding: const EdgeInsets.only(right: 8),
            child: ChoiceChip(
              label: Text(labelOf(v)),
              selected: isSel,
              onSelected: (_) => onChanged(v),
            ),
          );
        }).toList(),
      ),
    );
  }
}

class _InsightCard extends StatelessWidget {
  final ProgressInsight insight;

  const _InsightCard({required this.insight});

  @override
  Widget build(BuildContext context) {
    final badgeColor = insight.isInsufficientData
        ? AppColors.textSecondary
        : switch (insight.priority) {
            InsightPriority.high => AppColors.warning,
            InsightPriority.medium => AppColors.primary,
            InsightPriority.low => AppColors.info,
          };

    return Card(
      margin: const EdgeInsets.only(bottom: AppSpacing.sm),
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.md),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            SizedBox(
              width: double.infinity,
              child: Wrap(
                spacing: 8,
                runSpacing: 4,
                alignment: WrapAlignment.spaceBetween,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: [
                  StatusBadge(
                    label: insight.category.label,
                    foregroundColor: badgeColor,
                    backgroundColor: badgeColor.withValues(alpha: 0.12),
                  ),
                  if (insight.periodLabel.isNotEmpty)
                    Text(
                      insight.periodLabel,
                      style: const TextStyle(
                        fontSize: 11,
                        color: AppColors.textSecondary,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                ],
              ),
            ),
            const SizedBox(height: 8),
            Text(
              insight.title,
              style: const TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.w700,
                color: AppColors.textPrimary,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              insight.description,
              style: const TextStyle(
                fontSize: 13,
                color: AppColors.textSecondary,
              ),
            ),
            const SizedBox(height: 6),
            Text(
              'Căn cứ: ${insight.evidence}',
              style: const TextStyle(
                fontSize: 11,
                color: AppColors.textSecondary,
                fontStyle: FontStyle.italic,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _MuscleFrequencyList extends StatelessWidget {
  final Map<String, int> counts;

  const _MuscleFrequencyList({required this.counts});

  @override
  Widget build(BuildContext context) {
    final maxCount = counts.values.fold<int>(1, (m, v) => v > m ? v : m);
    return Column(
      children: counts.entries.map((e) {
        return Padding(
          padding: const EdgeInsets.symmetric(vertical: 5),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Text(
                      e.key,
                      style: const TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                  Text(
                    '${e.value} buổi',
                    style: const TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w700,
                      color: AppColors.textSecondary,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 4),
              ClipRRect(
                borderRadius: BorderRadius.circular(999),
                child: LinearProgressIndicator(
                  value: (e.value / maxCount).clamp(0.0, 1.0),
                  minHeight: 7,
                  backgroundColor: AppColors.background,
                  color: AppColors.primary,
                ),
              ),
            ],
          ),
        );
      }).toList(),
    );
  }
}

class _ConsistencyRow extends StatelessWidget {
  final String label;
  final String value;

  const _ConsistencyRow({required this.label, required this.value});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 5),
      child: Row(
        children: [
          Expanded(
            child: Text(
              label,
              style: const TextStyle(fontSize: 13, color: AppColors.textSecondary),
            ),
          ),
          Text(
            value,
            style: const TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.w700,
              color: AppColors.textPrimary,
            ),
          ),
        ],
      ),
    );
  }
}

class _WellnessBreakdown extends StatelessWidget {
  final List<WellnessCheckIn> checkIns;

  const _WellnessBreakdown({required this.checkIns});

  @override
  Widget build(BuildContext context) {
    final fatigueVals = checkIns.where((c) => c.fatigue != null).map((c) => c.fatigue!).toList();
    final stressVals = checkIns.where((c) => c.stress != null).map((c) => c.stress!).toList();
    final recVals = checkIns
        .where((c) => c.perceivedRecovery != null)
        .map((c) => c.perceivedRecovery!.index + 1)
        .toList();
    final sorenessVals = checkIns
        .where((c) => c.muscleSoreness.isNotEmpty)
        .map((c) => c.muscleSoreness.values.reduce((a, b) => a > b ? a : b))
        .toList();

    return Column(
      children: [
        _scaleRow('Mệt mỏi (thang 1–5)', fatigueVals, 5),
        _scaleRow('Căng thẳng (thang 1–5)', stressVals, 5),
        _scaleRow('Cảm nhận phục hồi (thang 1–5)', recVals, 5),
        _scaleRow('Đau nhức cơ tối đa (thang 0–10)', sorenessVals, 10),
      ],
    );
  }

  Widget _scaleRow(String label, List<int> vals, int maxScale) {
    final text = vals.isEmpty
        ? 'Chưa có'
        : 'TB ${(vals.reduce((a, b) => a + b) / vals.length).toStringAsFixed(1)}/$maxScale (${vals.length} ngày)';
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 5),
      child: Row(
        children: [
          Expanded(
            child: Text(
              label,
              style: const TextStyle(fontSize: 13, color: AppColors.textSecondary),
            ),
          ),
          Text(
            text,
            style: const TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.w700,
              color: AppColors.textPrimary,
            ),
          ),
        ],
      ),
    );
  }
}

class _RecoveryHistoryList extends StatelessWidget {
  final List<RecoveryHistoryEntry> entries;

  const _RecoveryHistoryList({required this.entries});

  @override
  Widget build(BuildContext context) {
    final counts = <RecoveryStatus, int>{};
    for (final e in entries) {
      counts[e.assessment.status] = (counts[e.assessment.status] ?? 0) + 1;
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Wrap(
          spacing: 8,
          runSpacing: 6,
          children: RecoveryStatus.values.map((status) {
            final c = counts[status] ?? 0;
            final color = _statusColor(status);
            return StatusBadge(
              label: '${status.label}: $c',
              foregroundColor: color,
              backgroundColor: color.withValues(alpha: 0.12),
            );
          }).toList(),
        ),
        const SizedBox(height: AppSpacing.md),
        ...entries.take(7).map((e) {
          final color = _statusColor(e.assessment.status);
          return Padding(
            padding: const EdgeInsets.symmetric(vertical: 4),
            child: Row(
              children: [
                Text(
                  e.date,
                  style: const TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                    color: AppColors.textSecondary,
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    e.assessment.status.label,
                    style: TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w700,
                      color: color,
                    ),
                  ),
                ),
                if (e.assessment.score != null)
                  Text(
                    '${e.assessment.score}/100',
                    style: const TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
              ],
            ),
          );
        }),
      ],
    );
  }

  Color _statusColor(RecoveryStatus status) {
    switch (status) {
      case RecoveryStatus.ready:
        return AppColors.primary;
      case RecoveryStatus.moderate:
        return AppColors.info;
      case RecoveryStatus.recoveryNeeded:
        return AppColors.warning;
      case RecoveryStatus.safetyAlert:
        return AppColors.error;
      case RecoveryStatus.insufficientData:
        return AppColors.textSecondary;
    }
  }
}

class _SectionTabChip extends StatelessWidget {
  final String label;
  final bool selected;
  final VoidCallback onTap;

  const _SectionTabChip({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return ChoiceChip(
      label: Text(label),
      selected: selected,
      onSelected: (_) => onTap(),
    );
  }
}
