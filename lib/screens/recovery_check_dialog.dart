import 'package:material_ui/material_ui.dart';
import '../models/recovery_models.dart';
import '../models/training_plan_models.dart';
import '../providers/fittrack_provider.dart';
import 'active_workout_screen.dart';
import 'wellness_checkin_screen.dart';

/// Checks today's [RecoveryAssessment] before starting a planned workout.
/// Never mutates the underlying [TrainingPlan] automatically.
Future<void> confirmStartPlannedWorkoutWithRecovery(
  BuildContext context,
  FitTrackProvider provider,
  PlannedWorkout pw,
) async {
  final assessment = provider.todaysRecoveryAssessment;

  if (assessment.status == RecoveryStatus.safetyAlert) {
    await showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Cảnh báo an toàn'),
        content: Text(
          assessment.safetyWarning ??
              'Bạn đang có dấu hiệu cảnh báo. Không nên bắt đầu buổi tập.',
        ),
        actions: [
          FilledButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Đã hiểu'),
          ),
        ],
      ),
    );
    return;
  }

  if (assessment.status == RecoveryStatus.moderate ||
      assessment.status == RecoveryStatus.recoveryNeeded) {
    final choice = await showDialog<String>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text('Gợi ý phục hồi: ${assessment.status.label}'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(assessment.recommendation.content),
            const SizedBox(height: 8),
            Text(
              assessment.reasons.join(' '),
              style: const TextStyle(fontSize: 12, color: Colors.black54),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, 'rest'),
            child: const Text('Nghỉ hôm nay'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(ctx, 'normal'),
            child: const Text('Tập bình thường'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(ctx, 'light'),
            child: const Text('Tập nhẹ (-1 hiệp)'),
          ),
        ],
      ),
    );

    if (choice == null || choice == 'rest' || !context.mounted) return;
    await provider.startPlannedWorkoutWithRecoveryAdjustment(
      pw,
      reduceSets: choice == 'light',
    );
    if (!context.mounted) return;
    await Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => const ActiveWorkoutScreen()),
    );
    return;
  }

  if (assessment.status == RecoveryStatus.insufficientData &&
      provider.todaysCheckIn == null) {
    final goCheckIn = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Chưa check-in hôm nay'),
        content: const Text(
          'Bạn có muốn thực hiện check-in sức khỏe nhanh trước khi tập không?',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Bỏ qua & Tập ngay'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Check-in nhanh'),
          ),
        ],
      ),
    );
    if (!context.mounted) return;
    if (goCheckIn == true) {
      await Navigator.push(
        context,
        MaterialPageRoute(builder: (_) => const WellnessCheckInScreen()),
      );
      return;
    }
  }

  await provider.startPlannedWorkoutWithRecoveryAdjustment(pw);
  if (!context.mounted) return;
  await Navigator.push(
    context,
    MaterialPageRoute(builder: (_) => const ActiveWorkoutScreen()),
  );
}
