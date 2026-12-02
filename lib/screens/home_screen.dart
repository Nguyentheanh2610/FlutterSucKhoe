import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';
import '../core/date_time_utils.dart';
import '../models/recovery_models.dart';
import '../providers/fittrack_provider.dart';
import '../theme/app_theme.dart';
import '../widgets/app_widgets.dart';
import 'achievements_screen.dart';
import 'active_workout_screen.dart';
import 'challenges_screen.dart';
import 'exercise_library_screen.dart';
import 'fittrack_assistant_screen.dart';
import 'recovery_check_dialog.dart';
import 'recovery_dashboard_screen.dart';
import 'training_plan_screen.dart';
import 'training_profile_screen.dart';
import 'workout_builder_screen.dart';
import 'workout_detail_screen.dart';

class HomeScreen extends StatelessWidget {
  final ValueChanged<String> onStartWorkout;
  final ValueChanged<int>? onSelectTab;

  const HomeScreen({
    super.key,
    required this.onStartWorkout,
    this.onSelectTab,
  });

  @override
  Widget build(BuildContext context) {
    final p = context.watch<FitTrackProvider>();
    final vnNow = DateTimeUtils.toVietnamWallClock(DateTime.now());
    final dateLabel =
        '${vnNow.day.toString().padLeft(2, '0')}/${vnNow.month.toString().padLeft(2, '0')}/${vnNow.year}';
    final recovery = p.todaysRecoveryAssessment;

    return ListView(
      padding: const EdgeInsets.all(AppSpacing.lg),
      children: [
        // A. Compact Sport Header
        Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Xin chào, ${p.userName}',
                    style: const TextStyle(
                      fontSize: 22,
                      fontWeight: FontWeight.w800,
                      color: AppColors.textPrimary,
                      letterSpacing: -0.4,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    'Hôm nay $dateLabel • Sẵn sàng vận động',
                    style: const TextStyle(
                      fontSize: 13,
                      color: AppColors.textSecondary,
                    ),
                  ),
                ],
              ),
            ),
            InkWell(
              borderRadius: BorderRadius.circular(999),
              onTap: () {
                Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (_) => const RecoveryDashboardScreen(),
                  ),
                );
              },
              child: StatusBadge(
                label: recovery.status.label,
                backgroundColor: recovery.status == RecoveryStatus.safetyAlert
                    ? AppColors.errorSoft
                    : AppColors.successSoft,
                foregroundColor: recovery.status == RecoveryStatus.safetyAlert
                    ? AppColors.error
                    : AppColors.primaryDark,
                icon: Icons.favorite_outline,
              ),
            ),
          ],
        ),
        const SizedBox(height: AppSpacing.lg),

        // B. Active Workout Resume Banner (if any)
        if (p.activeWorkout != null) ...[
          Container(
            padding: const EdgeInsets.all(AppSpacing.lg),
            decoration: BoxDecoration(
              color: AppColors.secondary,
              borderRadius: BorderRadius.circular(AppRadius.lg),
            ),
            child: Row(
              children: [
                const CircleAvatar(
                  backgroundColor: AppColors.primary,
                  child: Icon(Icons.play_arrow, color: Colors.white),
                ),
                const SizedBox(width: AppSpacing.md),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'BUỔI TẬP ĐANG DIỄN RA',
                        style: TextStyle(
                          color: Colors.white70,
                          fontSize: 11,
                          fontWeight: FontWeight.w700,
                          letterSpacing: 0.6,
                        ),
                      ),
                      Text(
                        p.activeWorkout!.title,
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 16,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      Text(
                        '${p.activeWorkout!.totalCompletedSets}/${p.activeWorkout!.totalTargetSets} hiệp hoàn thành',
                        style: const TextStyle(
                          color: Colors.white70,
                          fontSize: 12,
                        ),
                      ),
                    ],
                  ),
                ),
                FilledButton(
                  onPressed: () {
                    Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (_) => const ActiveWorkoutScreen(),
                      ),
                    );
                  },
                  child: const Text('Tiếp tục'),
                ),
              ],
            ),
          ),
          const SizedBox(height: AppSpacing.lg),
        ],

        // C. Today's Workout (Primary Focus)
        _TodaysWorkoutHero(p: p),
        const SizedBox(height: AppSpacing.md),

        // C2. FitTrack Assistant Entry Point
        Card(
          child: ListTile(
            leading: const CircleAvatar(
              backgroundColor: AppColors.successSoft,
              child: Icon(Icons.assistant_outlined, color: AppColors.primary),
            ),
            title: const Text(
              'FitTrack Assistant',
              style: TextStyle(fontWeight: FontWeight.w700),
            ),
            subtitle: const Text(
              'Hỏi về buổi tập hôm nay, tiến độ và phục hồi',
              style: TextStyle(fontSize: 12),
            ),
            trailing: const Icon(Icons.chevron_right),
            onTap: () {
              Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (_) => FitTrackAssistantScreen(
                    currentScreen: 'home',
                    onSelectTab: onSelectTab,
                  ),
                ),
              );
            },
          ),
        ),
        const SizedBox(height: AppSpacing.sm),

        // C3. Compact Gamification Motivation Strip
        _MotivationStrip(p: p),
        const SizedBox(height: AppSpacing.lg),

        // D. Weekly Goal Progress
        Card(
          child: Padding(
            padding: const EdgeInsets.all(AppSpacing.lg),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    const Expanded(
                      child: Text(
                        'Mục tiêu tuần này',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.w700,
                          color: AppColors.textPrimary,
                        ),
                      ),
                    ),
                    const SizedBox(width: AppSpacing.sm),
                    Text(
                      '${p.sessionsThisWeek} / ${p.weeklyGoal} buổi',
                      style: const TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w800,
                        color: AppColors.primary,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: AppSpacing.sm),
                ClipRRect(
                  borderRadius: BorderRadius.circular(999),
                  child: LinearProgressIndicator(
                    value: p.weeklyGoal <= 0
                        ? 0
                        : (p.sessionsThisWeek / p.weeklyGoal).clamp(0.0, 1.0),
                    minHeight: 8,
                    backgroundColor: AppColors.background,
                    color: AppColors.primary,
                  ),
                ),
                const SizedBox(height: AppSpacing.sm),
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        p.sessionsThisWeek >= p.weeklyGoal
                            ? 'Bạn đã hoàn thành mục tiêu tuần!'
                            : 'Còn ${(p.weeklyGoal - p.sessionsThisWeek).clamp(0, 7)} buổi nữa để đạt mục tiêu tuần.',
                        style: const TextStyle(
                          fontSize: 12,
                          color: AppColors.textSecondary,
                        ),
                      ),
                    ),
                    Text(
                      '${p.totalMinutes} phút tổng',
                      style: const TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                        color: AppColors.textMuted,
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: AppSpacing.xl),

        // E. Quick Actions
        const AppSectionHeader(title: 'Thao tác nhanh'),
        LayoutBuilder(
          builder: (context, constraints) {
            final isWide = constraints.maxWidth >= 600;
            return GridView.count(
              crossAxisCount: isWide ? 4 : 2,
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              crossAxisSpacing: AppSpacing.sm,
              mainAxisSpacing: AppSpacing.sm,
              childAspectRatio: isWide ? 2.1 : 2.3,
              children: [
                _QuickNavTile(
                  label: 'Tạo buổi tập',
                  icon: Icons.add_circle_outline,
                  onTap: () => Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (_) => const WorkoutBuilderScreen(),
                    ),
                  ),
                ),
                _QuickNavTile(
                  label: 'Thư viện bài',
                  icon: Icons.menu_book_outlined,
                  onTap: () => Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (_) => const ExerciseLibraryScreen(),
                    ),
                  ),
                ),
                _QuickNavTile(
                  label: 'Kế hoạch tập',
                  icon: Icons.auto_awesome_outlined,
                  onTap: () => Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (_) => const TrainingPlanScreen(),
                    ),
                  ),
                ),
                _QuickNavTile(
                  label: 'Phục hồi',
                  icon: Icons.favorite_outline,
                  onTap: () => Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (_) => const RecoveryDashboardScreen(),
                    ),
                  ),
                ),
              ],
            );
          },
        ),
        const SizedBox(height: AppSpacing.xl),

        // F. Quick Start by Category (Preserves existing quick-start workflow & test)
        const AppSectionHeader(title: 'Bắt đầu nhanh theo bộ môn'),
        LayoutBuilder(
          builder: (context, constraints) {
            final cols = constraints.maxWidth >= 640 ? 3 : 2;
            return GridView.count(
              crossAxisCount: cols,
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              crossAxisSpacing: AppSpacing.sm,
              mainAxisSpacing: AppSpacing.sm,
              childAspectRatio: 2.3,
              children: [
                _ActivityTile('Gym', Icons.fitness_center,
                    onTap: () => onStartWorkout('Gym')),
                _ActivityTile('Tập tại nhà', Icons.home_work_outlined,
                    onTap: () => onStartWorkout('Tập tại nhà')),
                _ActivityTile('Chạy bộ', Icons.directions_run,
                    onTap: () => onStartWorkout('Chạy bộ')),
                _ActivityTile('Đạp xe', Icons.directions_bike,
                    onTap: () => onStartWorkout('Đạp xe')),
                _ActivityTile('HIIT', Icons.bolt,
                    onTap: () => onStartWorkout('HIIT')),
                _ActivityTile('Mobility', Icons.accessibility_new,
                    onTap: () => onStartWorkout('Mobility')),
              ],
            );
          },
        ),
        const SizedBox(height: AppSpacing.xl),

        // G. Recent Activity
        const AppSectionHeader(title: 'Hoạt động gần đây'),
        if (p.sessions.isEmpty)
          EmptyStateCard(
            icon: Icons.directions_run,
            title: 'Chưa có buổi tập nào',
            message: 'Hãy bắt đầu buổi tập đầu tiên hoặc tạo kế hoạch tập luyện phù hợp với bạn.',
            actionLabel: 'Bắt đầu tập ngay',
            onAction: () => onStartWorkout('Gym'),
          )
        else
          ...p.sessions.take(3).map(
                (s) => Padding(
                  padding: const EdgeInsets.only(bottom: AppSpacing.sm),
                  child: Card(
                    child: ListTile(
                      leading: const CircleAvatar(
                        backgroundColor: AppColors.successSoft,
                        child: Icon(
                          Icons.fitness_center,
                          color: AppColors.primaryDark,
                          size: 18,
                        ),
                      ),
                      title: Text(
                        s.title,
                        style: const TextStyle(fontWeight: FontWeight.w600),
                      ),
                      subtitle: Text(
                        '${s.category} • ${s.durationMinutes} phút${s.totalVolume > 0 ? ' • ${s.totalVolume.toStringAsFixed(0)} kg vol' : ''}',
                      ),
                      trailing: const Icon(Icons.chevron_right),
                      onTap: () {
                        Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (_) =>
                                WorkoutDetailScreen(sessionId: s.id),
                          ),
                        );
                      },
                    ),
                  ),
                ),
              ),
      ],
    );
  }
}

class _TodaysWorkoutHero extends StatelessWidget {
  final FitTrackProvider p;
  const _TodaysWorkoutHero({required this.p});

  @override
  Widget build(BuildContext context) {
    final plan = p.currentPlan;
    final todayWorkout = p.todaysPlannedWorkout;

    if (plan == null) {
      return Container(
        padding: const EdgeInsets.all(AppSpacing.lg),
        decoration: BoxDecoration(
          color: AppColors.primaryDark,
          borderRadius: BorderRadius.circular(AppRadius.xl),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const StatusBadge(
              label: 'CHƯA CÓ KẾ HOẠCH',
              backgroundColor: Colors.white12,
              foregroundColor: Colors.white,
              icon: Icons.auto_awesome,
            ),
            const SizedBox(height: AppSpacing.md),
            const Text(
              'Thiết lập lịch tập cá nhân hóa',
              style: TextStyle(
                color: Colors.white,
                fontSize: 19,
                fontWeight: FontWeight.w800,
              ),
            ),
            const SizedBox(height: AppSpacing.xs),
            const Text(
              'Chọn mục tiêu, thiết bị và ngày rảnh để FitTrack VN gợi ý buổi tập phù hợp cho từng ngày.',
              style: TextStyle(color: Colors.white70, fontSize: 13),
            ),
            const SizedBox(height: AppSpacing.lg),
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
              label: const Text('Tạo kế hoạch ngay'),
            ),
          ],
        ),
      );
    }

    if (todayWorkout == null) {
      return Card(
        child: Padding(
          padding: const EdgeInsets.all(AppSpacing.lg),
          child: Row(
            children: [
              const CircleAvatar(
                radius: 24,
                backgroundColor: AppColors.successSoft,
                child: Icon(Icons.self_improvement, color: AppColors.primary),
              ),
              const SizedBox(width: AppSpacing.md),
              const Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Ngày nghỉ phục hồi',
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    SizedBox(height: 2),
                    Text(
                      'Cơ thể cần thời gian phục hồi. Bạn có thể giãn cơ nhẹ hoặc ghi nhận giấc ngủ.',
                      style: TextStyle(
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
                      builder: (_) => const TrainingPlanScreen(),
                    ),
                  );
                },
                child: const Text('Lịch tuần'),
              ),
            ],
          ),
        ),
      );
    }

    return Container(
      padding: const EdgeInsets.all(AppSpacing.lg),
      decoration: BoxDecoration(
        color: AppColors.primaryDark,
        borderRadius: BorderRadius.circular(AppRadius.xl),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const StatusBadge(
                label: 'BUỔI TẬP HÔM NAY',
                backgroundColor: Colors.white12,
                foregroundColor: AppColors.accent,
                icon: Icons.bolt,
              ),
              const Spacer(),
              TextButton(
                onPressed: () {
                  Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (_) => const TrainingPlanScreen(),
                    ),
                  );
                },
                child: const Text(
                  'Xem lịch tuần',
                  style: TextStyle(color: Colors.white70),
                ),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.sm),
          Text(
            todayWorkout.title,
            style: const TextStyle(
              color: Colors.white,
              fontSize: 20,
              fontWeight: FontWeight.w800,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            '${todayWorkout.primaryMuscleGroup} • ${todayWorkout.exercises.length} bài tập • ~${todayWorkout.estimatedMinutes} phút',
            style: const TextStyle(color: Colors.white70, fontSize: 13),
          ),
          const SizedBox(height: AppSpacing.lg),
          SizedBox(
            width: double.infinity,
            child: FilledButton.icon(
              onPressed: () => confirmStartPlannedWorkoutWithRecovery(
                context,
                p,
                todayWorkout,
              ),
              icon: const Icon(Icons.play_arrow),
              label: const Text('Bắt đầu buổi tập hôm nay'),
              style: FilledButton.styleFrom(
                minimumSize: const Size.fromHeight(48),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _QuickNavTile extends StatelessWidget {
  final String label;
  final IconData icon;
  final VoidCallback onTap;

  const _QuickNavTile({
    required this.label,
    required this.icon,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Card(
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(AppRadius.lg),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
          child: Row(
            children: [
              Icon(icon, color: AppColors.primary, size: 20),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontWeight: FontWeight.w600,
                    fontSize: 13,
                    color: AppColors.textPrimary,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _ActivityTile extends StatelessWidget {
  final String title;
  final IconData icon;
  final VoidCallback onTap;
  const _ActivityTile(this.title, this.icon, {required this.onTap});

  @override
  Widget build(BuildContext context) => Card(
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(AppRadius.lg),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
            child: Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(6),
                  decoration: BoxDecoration(
                    color: AppColors.successSoft,
                    borderRadius: BorderRadius.circular(AppRadius.sm),
                  ),
                  child: Icon(icon, size: 18, color: AppColors.primaryDark),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    title,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontWeight: FontWeight.w600,
                      color: AppColors.textPrimary,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      );
}

class _MotivationStrip extends StatelessWidget {
  final FitTrackProvider p;

  const _MotivationStrip({required this.p});

  @override
  Widget build(BuildContext context) {
    final gp = p.gamificationState.profile;
    final activeChallenges = p.gamificationState.challenges
        .where((c) => c.status.name == 'active')
        .length;
    return Card(
      child: InkWell(
        borderRadius: BorderRadius.circular(AppRadius.md),
        onTap: () => Navigator.push(
          context,
          MaterialPageRoute(builder: (_) => const AchievementsScreen()),
        ),
        child: Padding(
          padding: const EdgeInsets.all(AppSpacing.md),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  CircleAvatar(
                    radius: 16,
                    backgroundColor: AppColors.primary.withValues(alpha: 0.14),
                    child: Text(
                      'Lv${gp.currentLevel}',
                      style: const TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.w800,
                        color: AppColors.primaryDark,
                      ),
                    ),
                  ),
                  const SizedBox(width: AppSpacing.sm),
                  Expanded(
                    child: Text(
                      '${gp.levelTitle} · ${gp.totalXp} XP · Streak ${gp.currentStreak} tuần',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                  TextButton(
                    onPressed: () => Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (_) => const ChallengesScreen(),
                      ),
                    ),
                    style: TextButton.styleFrom(
                      padding: const EdgeInsets.symmetric(horizontal: 8),
                      minimumSize: Size.zero,
                      tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                    ),
                    child: Text(
                      activeChallenges > 0
                          ? '$activeChallenges thử thách'
                          : 'Thử thách',
                      style: const TextStyle(fontSize: 12),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              ClipRRect(
                borderRadius: BorderRadius.circular(999),
                child: LinearProgressIndicator(
                  value: gp.levelProgress,
                  minHeight: 6,
                  backgroundColor: AppColors.background,
                  color: AppColors.primary,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
