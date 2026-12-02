import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';
import '../core/date_time_utils.dart';
import '../models/gamification_models.dart';
import '../providers/fittrack_provider.dart';
import '../theme/app_theme.dart';
import '../widgets/app_widgets.dart';

class AchievementsScreen extends StatelessWidget {
  const AchievementsScreen({super.key});

  IconData _iconFor(String name) {
    switch (name) {
      case 'fitness_center':
        return Icons.fitness_center;
      case 'looks_5':
        return Icons.looks_5_outlined;
      case 'military_tech':
        return Icons.military_tech_outlined;
      case 'workspace_premium':
        return Icons.workspace_premium_outlined;
      case 'emoji_events':
        return Icons.emoji_events_outlined;
      case 'event_available':
        return Icons.event_available_outlined;
      case 'local_fire_department':
        return Icons.local_fire_department_outlined;
      case 'verified':
        return Icons.verified_outlined;
      case 'directions_run':
        return Icons.directions_run;
      case 'accessibility_new':
        return Icons.accessibility_new;
      case 'trending_up':
        return Icons.trending_up;
      default:
        return Icons.star_outline;
    }
  }

  @override
  Widget build(BuildContext context) {
    final p = context.watch<FitTrackProvider>();
    final state = p.gamificationState;
    final profile = state.profile;
    final achievements = p.achievementProgressList;
    final unlocked = achievements.where((a) => a.isUnlocked).toList();
    final locked = achievements.where((a) => !a.isUnlocked).toList();

    return Scaffold(
      appBar: AppBar(title: const Text('Thành tích & Huy hiệu')),
      body: ListView(
        padding: const EdgeInsets.all(AppSpacing.lg),
        children: [
          // Level & XP Summary
          Container(
            padding: const EdgeInsets.all(AppSpacing.lg),
            decoration: BoxDecoration(
              color: AppColors.secondary,
              borderRadius: BorderRadius.circular(AppRadius.lg),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    CircleAvatar(
                      radius: 22,
                      backgroundColor: AppColors.primary,
                      child: Text(
                        'Lv${profile.currentLevel}',
                        style: const TextStyle(
                          color: Colors.white,
                          fontWeight: FontWeight.w800,
                          fontSize: 13,
                        ),
                      ),
                    ),
                    const SizedBox(width: AppSpacing.md),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Level ${profile.currentLevel} · ${profile.levelTitle}',
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 17,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                          Text(
                            'Tổng ${profile.totalXp} XP · Streak ${profile.currentStreak} tuần',
                            style: TextStyle(
                              color: Colors.white.withValues(alpha: 0.78),
                              fontSize: 12,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: AppSpacing.md),
                ClipRRect(
                  borderRadius: BorderRadius.circular(999),
                  child: LinearProgressIndicator(
                    value: profile.levelProgress,
                    minHeight: 8,
                    backgroundColor: Colors.white.withValues(alpha: 0.18),
                    color: AppColors.accent,
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  '${profile.currentLevelXp} / ${profile.nextLevelXp} XP để lên Level ${profile.currentLevel + 1}',
                  style: TextStyle(
                    color: Colors.white.withValues(alpha: 0.78),
                    fontSize: 12,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: AppSpacing.xl),

          // Unlocked Achievements
          AppSectionHeader(
            title: 'Đã mở khóa (${unlocked.length}/${achievements.length})',
          ),
          if (unlocked.isEmpty)
            const EmptyStateCard(
              icon: Icons.emoji_events_outlined,
              title: 'Chưa mở khóa huy hiệu nào',
              message:
                  'Hoàn thành buổi tập hợp lệ đầu tiên để nhận huy hiệu và XP đầu tiên.',
            )
          else
            ...unlocked.map((a) => _AchievementCard(item: a, icon: _iconFor(a.definition.iconName))),
          const SizedBox(height: AppSpacing.lg),

          // Locked Achievements
          if (locked.isNotEmpty) ...[
            AppSectionHeader(title: 'Đang chinh phục (${locked.length})'),
            ...locked.map((a) => _AchievementCard(item: a, icon: _iconFor(a.definition.iconName))),
            const SizedBox(height: AppSpacing.lg),
          ],

          // Personal Records
          AppSectionHeader(
            title: 'Kỷ lục cá nhân (${state.personalRecords.length})',
          ),
          if (state.personalRecords.isEmpty)
            const Card(
              child: Padding(
                padding: EdgeInsets.all(AppSpacing.lg),
                child: Text(
                  'Hoàn thành các bài tập có mức tạ hoặc reps hợp lệ để ghi nhận kỷ lục cá nhân.',
                  style: TextStyle(fontSize: 13, color: AppColors.textSecondary),
                ),
              ),
            )
          else
            Card(
              child: Column(
                children: state.personalRecords.take(10).map((pr) {
                  final vn = DateTimeUtils.toVietnamWallClock(pr.achievedAt);
                  final valText = pr.value % 1 == 0
                      ? '${pr.value.round()} ${pr.type.unit}'
                      : '${pr.value.toStringAsFixed(1)} ${pr.type.unit}';
                  return ListTile(
                    leading: const Icon(Icons.trending_up, color: AppColors.primary),
                    title: Text(pr.exerciseName,
                        style: const TextStyle(fontWeight: FontWeight.w700)),
                    subtitle: Text('${pr.type.label} · ${vn.day}/${vn.month}/${vn.year}'),
                    trailing: Text(
                      valText,
                      style: const TextStyle(
                        fontWeight: FontWeight.w800,
                        color: AppColors.primaryDark,
                      ),
                    ),
                  );
                }).toList(),
              ),
            ),
          const SizedBox(height: AppSpacing.lg),

          // XP History
          const AppSectionHeader(title: 'Lịch sử XP gần đây'),
          if (state.transactions.isEmpty)
            const Card(
              child: Padding(
                padding: EdgeInsets.all(AppSpacing.lg),
                child: Text(
                  'Chưa có giao dịch XP nào.',
                  style: TextStyle(fontSize: 13, color: AppColors.textSecondary),
                ),
              ),
            )
          else
            Card(
              child: Column(
                children: state.transactions.take(15).map((tx) {
                  final vn = DateTimeUtils.toVietnamWallClock(tx.createdAt);
                  return ListTile(
                    dense: true,
                    title: Text(tx.description),
                    subtitle: Text('${vn.day}/${vn.month}/${vn.year}'),
                    trailing: Text(
                      '+${tx.xpAmount} XP',
                      style: const TextStyle(
                        fontWeight: FontWeight.w800,
                        color: AppColors.primary,
                      ),
                    ),
                  );
                }).toList(),
              ),
            ),
        ],
      ),
    );
  }
}

class _AchievementCard extends StatelessWidget {
  final AchievementProgress item;
  final IconData icon;

  const _AchievementCard({required this.item, required this.icon});

  @override
  Widget build(BuildContext context) {
    final unlocked = item.isUnlocked;
    final dateText = item.unlockedAt == null
        ? null
        : DateTimeUtils.toVietnamDateString(item.unlockedAt!);
    return Card(
      margin: const EdgeInsets.only(bottom: AppSpacing.sm),
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.md),
        child: Row(
          children: [
            CircleAvatar(
              backgroundColor:
                  unlocked ? AppColors.successSoft : AppColors.background,
              child: Icon(
                icon,
                color: unlocked ? AppColors.primary : AppColors.textMuted,
              ),
            ),
            const SizedBox(width: AppSpacing.md),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          item.definition.title,
                          style: const TextStyle(
                            fontSize: 14,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                      Text(
                        '+${item.definition.rewardXp} XP',
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w700,
                          color: unlocked
                              ? AppColors.primary
                              : AppColors.textSecondary,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 2),
                  Text(
                    item.definition.description,
                    style: const TextStyle(
                      fontSize: 12,
                      color: AppColors.textSecondary,
                    ),
                  ),
                  const SizedBox(height: 6),
                  ClipRRect(
                    borderRadius: BorderRadius.circular(999),
                    child: LinearProgressIndicator(
                      value: item.progressRatio,
                      minHeight: 6,
                      backgroundColor: AppColors.background,
                      color: unlocked ? AppColors.primary : AppColors.info,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    unlocked
                        ? 'Đã mở khóa ($dateText)'
                        : 'Tiến độ: ${item.currentProgress}/${item.definition.target}',
                    style: const TextStyle(
                      fontSize: 11,
                      color: AppColors.textSecondary,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
