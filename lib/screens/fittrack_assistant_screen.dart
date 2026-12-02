import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';
import '../core/date_time_utils.dart';
import '../models/assistant_models.dart';
import '../providers/fittrack_provider.dart';
import '../theme/app_theme.dart';
import '../widgets/app_widgets.dart';
import 'active_workout_screen.dart';
import 'exercise_detail_screen.dart';
import 'exercise_library_screen.dart';
import 'health_metrics_history_screen.dart';
import 'planned_workout_detail_screen.dart';
import 'recovery_dashboard_screen.dart';
import 'sleep_tracking_screen.dart';
import 'training_plan_screen.dart';
import 'training_profile_screen.dart';
import 'wellness_checkin_screen.dart';

class FitTrackAssistantScreen extends StatefulWidget {
  final String? currentScreen;
  final ValueChanged<int>? onSelectTab;

  const FitTrackAssistantScreen({
    super.key,
    this.currentScreen,
    this.onSelectTab,
  });

  @override
  State<FitTrackAssistantScreen> createState() =>
      _FitTrackAssistantScreenState();
}

class _FitTrackAssistantScreenState extends State<FitTrackAssistantScreen> {
  final TextEditingController _controller = TextEditingController();
  final ScrollController _scrollController = ScrollController();

  @override
  void dispose() {
    _controller.dispose();
    _scrollController.dispose();
    super.dispose();
  }

  Future<void> _send(String text) async {
    final clean = text.trim();
    if (clean.isEmpty) return;
    _controller.clear();
    await context.read<FitTrackProvider>().sendAssistantMessage(clean);
    if (!mounted) return;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (_scrollController.hasClients) {
        _scrollController.animateTo(
          _scrollController.position.maxScrollExtent,
          duration: const Duration(milliseconds: 220),
          curve: Curves.easeOut,
        );
      }
    });
  }

  Future<void> _confirmClearHistory() async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Xóa lịch sử hội thoại?'),
        content: const Text(
          'Thao tác này chỉ xóa các tin nhắn trò chuyện với FitTrack Assistant. Dữ liệu tập luyện và sức khỏe của bạn được giữ nguyên.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Hủy'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Xóa lịch sử'),
          ),
        ],
      ),
    );
    if (confirmed == true && mounted) {
      await context.read<FitTrackProvider>().clearAssistantHistory();
    }
  }

  void _handleAction(AssistantAction action, FitTrackProvider p) {
    switch (action.type) {
      case AssistantActionType.openPlannedWorkout:
        final pw = p.todaysPlannedWorkout;
        if (pw != null) {
          Navigator.push(
            context,
            MaterialPageRoute(
              builder: (_) => PlannedWorkoutDetailScreen(plannedWorkoutId: pw.id),
            ),
          );
        } else {
          Navigator.push(
            context,
            MaterialPageRoute(builder: (_) => const TrainingPlanScreen()),
          );
        }
        break;
      case AssistantActionType.openTrainingPlan:
        Navigator.push(
          context,
          MaterialPageRoute(builder: (_) => const TrainingPlanScreen()),
        );
        break;
      case AssistantActionType.openTrainingProfile:
        Navigator.push(
          context,
          MaterialPageRoute(builder: (_) => const TrainingProfileScreen()),
        );
        break;
      case AssistantActionType.openExerciseLibrary:
        Navigator.push(
          context,
          MaterialPageRoute(builder: (_) => const ExerciseLibraryScreen()),
        );
        break;
      case AssistantActionType.openExerciseDetail:
        final ex = p.exercises
            .where((e) => e.id == action.targetId)
            .firstOrNull;
        if (ex != null) {
          Navigator.push(
            context,
            MaterialPageRoute(
              builder: (_) => ExerciseDetailScreen(exercise: ex),
            ),
          );
        } else {
          Navigator.push(
            context,
            MaterialPageRoute(builder: (_) => const ExerciseLibraryScreen()),
          );
        }
        break;
      case AssistantActionType.openActiveWorkout:
        if (p.activeWorkout != null) {
          Navigator.push(
            context,
            MaterialPageRoute(builder: (_) => const ActiveWorkoutScreen()),
          );
        }
        break;
      case AssistantActionType.openSleepTracking:
        Navigator.push(
          context,
          MaterialPageRoute(builder: (_) => const SleepTrackingScreen()),
        );
        break;
      case AssistantActionType.openWellnessCheckIn:
        Navigator.push(
          context,
          MaterialPageRoute(builder: (_) => const WellnessCheckInScreen()),
        );
        break;
      case AssistantActionType.openRecoveryDashboard:
        Navigator.push(
          context,
          MaterialPageRoute(builder: (_) => const RecoveryDashboardScreen()),
        );
        break;
      case AssistantActionType.openHealthMetrics:
        Navigator.push(
          context,
          MaterialPageRoute(
            builder: (_) => const HealthMetricsHistoryScreen(),
          ),
        );
        break;
      case AssistantActionType.openProgressTab:
        widget.onSelectTab?.call(3);
        Navigator.pop(context);
        break;
      case AssistantActionType.openWorkoutTab:
        widget.onSelectTab?.call(1);
        Navigator.pop(context);
        break;
    }
  }

  @override
  Widget build(BuildContext context) {
    final p = context.watch<FitTrackProvider>();
    final ctx = p.buildAssistantContext();
    final hasData = ctx.dataAvailability.hasAnyData;
    final suggestions = p.getAssistantSuggestedQuestions(
      currentScreen: widget.currentScreen,
    );

    return Scaffold(
      resizeToAvoidBottomInset: true,
      appBar: AppBar(
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'FitTrack Assistant',
              style: TextStyle(fontSize: 17, fontWeight: FontWeight.w800),
            ),
            Text(
              'Trợ lý tập luyện cá nhân · ${hasData ? 'Đã cập nhật' : 'Chưa đủ dữ liệu'}',
              style: const TextStyle(
                fontSize: 11,
                fontWeight: FontWeight.w500,
                color: AppColors.textSecondary,
              ),
            ),
          ],
        ),
        actions: [
          if (p.assistantMessages.isNotEmpty)
            IconButton(
              tooltip: 'Xóa lịch sử hội thoại',
              onPressed: _confirmClearHistory,
              icon: const Icon(Icons.delete_outline),
            ),
        ],
      ),
      body: SafeArea(
        child: Column(
          children: [
            Expanded(
              child: p.assistantMessages.isEmpty
                  ? ListView(
                      padding: const EdgeInsets.all(AppSpacing.lg),
                      children: [
                        _WelcomeCard(hasData: hasData),
                        const SizedBox(height: AppSpacing.lg),
                        const AppSectionHeader(title: 'Câu hỏi gợi ý'),
                        Wrap(
                          spacing: 8,
                          runSpacing: 8,
                          children: suggestions
                              .map(
                                (q) => ActionChip(
                                  label: Text(q),
                                  onPressed: () => _send(q),
                                ),
                              )
                              .toList(),
                        ),
                      ],
                    )
                  : ListView.builder(
                      controller: _scrollController,
                      padding: const EdgeInsets.all(AppSpacing.lg),
                      itemCount: p.assistantMessages.length,
                      itemBuilder: (context, index) {
                        final msg = p.assistantMessages[index];
                        if (msg.role == AssistantMessageRole.user) {
                          return _UserBubble(message: msg);
                        }
                        return _AssistantBubble(
                          message: msg,
                          onSuggestionTap: _send,
                          onActionTap: (a) => _handleAction(a, p),
                        );
                      },
                    ),
            ),
            if (p.assistantMessages.isNotEmpty)
              SizedBox(
                height: 44,
                child: ListView.separated(
                  scrollDirection: Axis.horizontal,
                  padding: const EdgeInsets.symmetric(horizontal: AppSpacing.lg),
                  itemCount: suggestions.length,
                  separatorBuilder: (_, __) => const SizedBox(width: 8),
                  itemBuilder: (_, i) => ActionChip(
                    label: Text(
                      suggestions[i],
                      style: const TextStyle(fontSize: 12),
                    ),
                    onPressed: () => _send(suggestions[i]),
                  ),
                ),
              ),
            Container(
              padding: const EdgeInsets.fromLTRB(
                AppSpacing.lg,
                AppSpacing.sm,
                AppSpacing.lg,
                AppSpacing.md,
              ),
              decoration: const BoxDecoration(
                color: AppColors.surface,
                border: Border(top: BorderSide(color: AppColors.border)),
              ),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Expanded(
                    child: TextField(
                      controller: _controller,
                      minLines: 1,
                      maxLines: 4,
                      textInputAction: TextInputAction.send,
                      onSubmitted: _send,
                      decoration: InputDecoration(
                        hintText: 'Hỏi về buổi tập, tiến độ, phục hồi...',
                        filled: true,
                        fillColor: AppColors.background,
                        contentPadding: const EdgeInsets.symmetric(
                          horizontal: AppSpacing.md,
                          vertical: AppSpacing.sm + 2,
                        ),
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(AppRadius.md),
                          borderSide: BorderSide.none,
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: AppSpacing.sm),
                  FilledButton(
                    onPressed: () => _send(_controller.text),
                    style: FilledButton.styleFrom(
                      padding: const EdgeInsets.all(14),
                      minimumSize: const Size(48, 48),
                    ),
                    child: const Icon(Icons.send_rounded, size: 20),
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

class _WelcomeCard extends StatelessWidget {
  final bool hasData;

  const _WelcomeCard({required this.hasData});

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.lg),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                const CircleAvatar(
                  backgroundColor: AppColors.successSoft,
                  child: Icon(Icons.assistant_outlined, color: AppColors.primary),
                ),
                const SizedBox(width: AppSpacing.md),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'FitTrack Assistant',
                        style: TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      Text(
                        hasData
                            ? 'Phân tích từ dữ liệu cục bộ của bạn'
                            : 'Sẵn sàng hỗ trợ offline',
                        style: const TextStyle(
                          fontSize: 12,
                          color: AppColors.textSecondary,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: AppSpacing.md),
            const Text(
              'Xin chào! Mình là FitTrack Assistant.\n\n'
              'Mình có thể giúp bạn hiểu tiến độ tập luyện, gợi ý buổi tập và theo dõi khả năng phục hồi dựa trên dữ liệu của bạn.',
              style: TextStyle(fontSize: 14, height: 1.45),
            ),
          ],
        ),
      ),
    );
  }
}

class _UserBubble extends StatelessWidget {
  final AssistantMessage message;

  const _UserBubble({required this.message});

  @override
  Widget build(BuildContext context) {
    final vn = DateTimeUtils.toVietnamWallClock(message.timestamp);
    final timeStr =
        '${vn.hour.toString().padLeft(2, '0')}:${vn.minute.toString().padLeft(2, '0')}';
    return Align(
      alignment: Alignment.centerRight,
      child: Container(
        margin: const EdgeInsets.only(bottom: AppSpacing.md, left: 48),
        padding: const EdgeInsets.symmetric(
          horizontal: AppSpacing.md,
          vertical: AppSpacing.sm + 2,
        ),
        decoration: BoxDecoration(
          color: AppColors.secondary,
          borderRadius: BorderRadius.circular(AppRadius.md),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.end,
          children: [
            Text(
              message.content,
              style: const TextStyle(color: Colors.white, fontSize: 14),
            ),
            const SizedBox(height: 4),
            Text(
              timeStr,
              style: TextStyle(
                color: Colors.white.withValues(alpha: 0.7),
                fontSize: 10,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _AssistantBubble extends StatelessWidget {
  final AssistantMessage message;
  final ValueChanged<String> onSuggestionTap;
  final ValueChanged<AssistantAction> onActionTap;

  const _AssistantBubble({
    required this.message,
    required this.onSuggestionTap,
    required this.onActionTap,
  });

  @override
  Widget build(BuildContext context) {
    final vn = DateTimeUtils.toVietnamWallClock(message.timestamp);
    final timeStr =
        '${vn.hour.toString().padLeft(2, '0')}:${vn.minute.toString().padLeft(2, '0')}';

    return Align(
      alignment: Alignment.centerLeft,
      child: Container(
        margin: const EdgeInsets.only(bottom: AppSpacing.md, right: 24),
        child: Card(
          color: message.isSafetyBlocked ? AppColors.errorSoft : AppColors.surface,
          child: Padding(
            padding: const EdgeInsets.all(AppSpacing.md),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                if (message.title != null) ...[
                  Text(
                    message.title!,
                    style: TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w800,
                      color: message.isSafetyBlocked
                          ? AppColors.error
                          : AppColors.textPrimary,
                    ),
                  ),
                  const SizedBox(height: 6),
                ],
                Text(
                  message.content,
                  style: const TextStyle(fontSize: 14, height: 1.45),
                ),
                if (message.reason != null) ...[
                  const SizedBox(height: 8),
                  Text(
                    'Lý do: ${message.reason}',
                    style: const TextStyle(
                      fontSize: 12,
                      color: AppColors.textSecondary,
                    ),
                  ),
                ],
                if (message.evidence.isNotEmpty) ...[
                  const SizedBox(height: 6),
                  ...message.evidence.map(
                    (e) => Padding(
                      padding: const EdgeInsets.only(bottom: 2),
                      child: Text(
                        '• $e',
                        style: const TextStyle(
                          fontSize: 12,
                          color: AppColors.textSecondary,
                        ),
                      ),
                    ),
                  ),
                ],
                if (message.actions.isNotEmpty) ...[
                  const SizedBox(height: 10),
                  Wrap(
                    spacing: 8,
                    runSpacing: 6,
                    children: message.actions
                        .map(
                          (a) => OutlinedButton(
                            onPressed: () => onActionTap(a),
                            child: Text(a.label),
                          ),
                        )
                        .toList(),
                  ),
                ],
                if (message.suggestions.isNotEmpty) ...[
                  const SizedBox(height: 10),
                  Wrap(
                    spacing: 6,
                    runSpacing: 6,
                    children: message.suggestions
                        .map(
                          (s) => ActionChip(
                            label: Text(s, style: const TextStyle(fontSize: 11)),
                            onPressed: () => onSuggestionTap(s),
                          ),
                        )
                        .toList(),
                  ),
                ],
                const SizedBox(height: 4),
                Text(
                  timeStr,
                  style: const TextStyle(
                    fontSize: 10,
                    color: AppColors.textMuted,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
