import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';
import '../core/date_time_utils.dart';
import '../models/gamification_models.dart';
import '../providers/fittrack_provider.dart';
import '../theme/app_theme.dart';
import '../widgets/app_widgets.dart';

class ChallengesScreen extends StatelessWidget {
  const ChallengesScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final p = context.watch<FitTrackProvider>();
    final all = p.gamificationState.challenges;
    final active =
        all.where((c) => c.status == ChallengeStatus.active).toList();
    final available =
        all.where((c) => c.status == ChallengeStatus.available).toList();
    final completed =
        all.where((c) => c.status == ChallengeStatus.completed).toList();
    final expired =
        all.where((c) => c.status == ChallengeStatus.expired).toList();

    return Scaffold(
      appBar: AppBar(title: const Text('Thử thách tuần')),
      body: ListView(
        padding: const EdgeInsets.all(AppSpacing.lg),
        children: [
          const Text(
            'Chọn thử thách phù hợp với nhịp độ của bạn để nhận thêm XP. Bạn có thể tham gia hoặc rời bất cứ lúc nào.',
            style: TextStyle(fontSize: 13, color: AppColors.textSecondary),
          ),
          const SizedBox(height: AppSpacing.lg),

          AppSectionHeader(title: 'Đang tham gia (${active.length})'),
          if (active.isEmpty)
            const Card(
              child: Padding(
                padding: EdgeInsets.all(AppSpacing.lg),
                child: Text(
                  'Bạn chưa tham gia thử thách nào. Hãy chọn một thử thách phù hợp bên dưới.',
                  style: TextStyle(fontSize: 13, color: AppColors.textSecondary),
                ),
              ),
            )
          else
            ...active.map((c) => _ChallengeCard(challenge: c, provider: p)),
          const SizedBox(height: AppSpacing.lg),

          AppSectionHeader(title: 'Có thể tham gia (${available.length})'),
          if (available.isEmpty)
            const Card(
              child: Padding(
                padding: EdgeInsets.all(AppSpacing.lg),
                child: Text('Không còn thử thách mới trong tuần này.'),
              ),
            )
          else
            ...available.map((c) => _ChallengeCard(challenge: c, provider: p)),

          if (completed.isNotEmpty) ...[
            const SizedBox(height: AppSpacing.lg),
            AppSectionHeader(title: 'Đã hoàn thành (${completed.length})'),
            ...completed.map((c) => _ChallengeCard(challenge: c, provider: p)),
          ],

          if (expired.isNotEmpty) ...[
            const SizedBox(height: AppSpacing.lg),
            AppSectionHeader(title: 'Đã hết hạn (${expired.length})'),
            ...expired.map((c) => _ChallengeCard(challenge: c, provider: p)),
          ],
        ],
      ),
    );
  }
}

class _ChallengeCard extends StatelessWidget {
  final Challenge challenge;
  final FitTrackProvider provider;

  const _ChallengeCard({required this.challenge, required this.provider});

  @override
  Widget build(BuildContext context) {
    final endStr = DateTimeUtils.toVietnamDateString(challenge.endDate);
    final statusColor = switch (challenge.status) {
      ChallengeStatus.active => AppColors.info,
      ChallengeStatus.completed => AppColors.primary,
      ChallengeStatus.expired => AppColors.textMuted,
      ChallengeStatus.available => AppColors.secondary,
    };

    return Card(
      margin: const EdgeInsets.only(bottom: AppSpacing.sm),
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.md),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Wrap(
              spacing: 8,
              runSpacing: 4,
              alignment: WrapAlignment.spaceBetween,
              children: [
                StatusBadge(
                  label: challenge.category.label,
                  foregroundColor: statusColor,
                  backgroundColor: statusColor.withValues(alpha: 0.12),
                ),
                Text(
                  '+${challenge.rewardXp} XP · Hạn $endStr',
                  style: const TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                    color: AppColors.primaryDark,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),
            Text(
              challenge.title,
              style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w700),
            ),
            const SizedBox(height: 2),
            Text(
              challenge.description,
              style: const TextStyle(
                fontSize: 13,
                color: AppColors.textSecondary,
              ),
            ),
            const SizedBox(height: 10),
            ClipRRect(
              borderRadius: BorderRadius.circular(999),
              child: LinearProgressIndicator(
                value: challenge.progressRatio,
                minHeight: 7,
                backgroundColor: AppColors.background,
                color: statusColor,
              ),
            ),
            const SizedBox(height: 8),
            Row(
              children: [
                Expanded(
                  child: Text(
                    'Tiến độ: ${challenge.currentProgress}/${challenge.target} (${challenge.status.label})',
                    style: const TextStyle(
                      fontSize: 12,
                      color: AppColors.textSecondary,
                    ),
                  ),
                ),
                if (challenge.status == ChallengeStatus.available)
                  FilledButton(
                    onPressed: () => provider.joinChallenge(challenge.id),
                    child: const Text('Tham gia'),
                  )
                else if (challenge.status == ChallengeStatus.active)
                  TextButton(
                    onPressed: () => provider.leaveChallenge(challenge.id),
                    child: const Text('Rời thử thách'),
                  ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
