import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';
import '../models/fitness_models.dart';
import '../providers/fittrack_provider.dart';
import '../services/auth_service.dart';
import '../theme/app_theme.dart';
import '../widgets/app_widgets.dart';
import 'achievements_screen.dart';
import 'challenges_screen.dart';
import 'health_metrics_history_screen.dart';
import 'notification_settings_screen.dart';
import 'recovery_dashboard_screen.dart';
import 'sleep_tracking_screen.dart';
import 'wellness_checkin_screen.dart';

class ProfileScreen extends StatelessWidget {
  final VoidCallback onLogout;
  const ProfileScreen({super.key, required this.onLogout});

  HealthMetric? _latestOf(FitTrackProvider p, String type) {
    for (final m in p.metrics) {
      if (m.type == type) return m;
    }
    return null;
  }

  Future<void> _editName(BuildContext context, FitTrackProvider p) async {
    final nextName = await showDialog<String>(
      context: context,
      builder: (_) => _SingleTextInputDialog(
        title: 'Cập nhật tên',
        label: 'Tên hiển thị',
        initialValue: p.userName,
      ),
    );
    if (nextName != null) {
      await p.updateName(nextName);
    }
  }

  Future<void> _addSingleMetric(
    BuildContext context,
    FitTrackProvider p, {
    required String title,
    required String unit,
    String initialValue = '',
    HealthMetric? updateTarget,
  }) async {
    final result = await showDialog<double>(
      context: context,
      builder: (_) => _MetricInputDialog(
        title: updateTarget == null ? 'Cập nhật $title' : 'Sửa $title',
        unit: unit,
        metricType: title,
        initialValue: initialValue,
      ),
    );
    if (result == null) return;
    if (updateTarget != null) {
      await p.updateMetric(updateTarget.copyWith(value: result));
    } else {
      await p.addMetric(title, result, unit);
    }
  }

  Future<void> _addBloodPressure(
    BuildContext context,
    FitTrackProvider p,
  ) async {
    final result = await showDialog<(double, double)>(
      context: context,
      builder: (_) => const _BloodPressureDialog(),
    );
    if (result == null) return;
    await p.addMetric('Huyết áp tâm thu', result.$1, 'mmHg');
    await p.addMetric('Huyết áp tâm trương', result.$2, 'mmHg');
  }

  @override
  Widget build(BuildContext context) {
    final p = context.watch<FitTrackProvider>();
    AuthService? auth;
    try {
      auth = context.read<AuthService>();
    } catch (_) {}
    final email = auth?.user?['email']?.toString();

    final latestWeight = _latestOf(p, 'Cân nặng');
    final latestHeight = _latestOf(p, 'Chiều cao');
    final latestHr = _latestOf(p, 'Nhịp tim nghỉ');
    final latestSys = _latestOf(p, 'Huyết áp tâm thu');
    final latestDia = _latestOf(p, 'Huyết áp tâm trương');
    final latestSleep = p.latestSleepRecord;
    final assessment = p.todaysRecoveryAssessment;

    return ListView(
      padding: const EdgeInsets.all(AppSpacing.lg),
      children: [
        const Text(
          'Cá nhân & Sức khỏe',
          style: TextStyle(
            fontSize: 22,
            fontWeight: FontWeight.w800,
            color: AppColors.textPrimary,
            letterSpacing: -0.4,
          ),
        ),
        const SizedBox(height: AppSpacing.md),

        // A. Account Header
        Card(
          child: ListTile(
            leading: const CircleAvatar(
              radius: 22,
              backgroundColor: AppColors.secondary,
              child: Icon(Icons.person, color: Colors.white),
            ),
            title: Text(
              p.userName,
              style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 16),
            ),
            subtitle: Text(
              email != null && email.isNotEmpty
                  ? email
                  : 'Hồ sơ tập luyện FitTrack VN',
            ),
            trailing: IconButton(
              tooltip: 'Đổi tên hiển thị',
              icon: const Icon(Icons.edit_outlined),
              onPressed: () => _editName(context, p),
            ),
          ),
        ),
        const SizedBox(height: AppSpacing.xl),

        // B. Hồ sơ cơ thể (Cân nặng hiện tại + Chiều cao hiện tại)
        AppSectionHeader(
          title: 'Hồ sơ cơ thể',
          actionLabel: 'Lịch sử cân nặng',
          onAction: () => Navigator.push(
            context,
            MaterialPageRoute(
              builder: (_) => const HealthMetricsHistoryScreen(
                initialTypeFilter: 'Cân nặng',
              ),
            ),
          ),
        ),
        Card(
          child: Column(
            children: [
              ListTile(
                leading: const CircleAvatar(
                  backgroundColor: AppColors.successSoft,
                  child: Icon(
                    Icons.monitor_weight_outlined,
                    color: AppColors.primaryDark,
                    size: 18,
                  ),
                ),
                title: Text(
                  latestWeight == null
                      ? 'Cân nặng: Chưa cập nhật'
                      : 'Cân nặng: ${latestWeight.value} kg',
                  style: const TextStyle(fontWeight: FontWeight.w600),
                ),
                subtitle: const Text('Cập nhật cân nặng hiện tại của bạn'),
                trailing: IconButton(
                  tooltip: 'Cập nhật cân nặng',
                  icon: const Icon(
                    Icons.add_circle_outline,
                    color: AppColors.primary,
                  ),
                  onPressed: () => _addSingleMetric(
                    context,
                    p,
                    title: 'Cân nặng',
                    unit: 'kg',
                    initialValue:
                        latestWeight == null ? '' : '${latestWeight.value}',
                  ),
                ),
              ),
              const Divider(),
              ListTile(
                leading: const CircleAvatar(
                  backgroundColor: AppColors.successSoft,
                  child: Icon(
                    Icons.height,
                    color: AppColors.primaryDark,
                    size: 18,
                  ),
                ),
                title: Text(
                  latestHeight == null
                      ? 'Chiều cao: Chưa cập nhật'
                      : 'Chiều cao: ${latestHeight.value} cm',
                  style: const TextStyle(fontWeight: FontWeight.w600),
                ),
                subtitle: const Text('Thông tin chiều cao cơ thể hiện tại'),
                trailing: IconButton(
                  tooltip: 'Chỉnh sửa chiều cao',
                  icon: const Icon(Icons.edit_outlined),
                  onPressed: () => _addSingleMetric(
                    context,
                    p,
                    title: 'Chiều cao',
                    unit: 'cm',
                    initialValue:
                        latestHeight == null ? '' : '${latestHeight.value}',
                    updateTarget: latestHeight,
                  ),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: AppSpacing.xl),

        // C. Chỉ số sức khỏe (Nhịp tim nghỉ + Huyết áp tổng hợp)
        AppSectionHeader(
          title: 'Chỉ số sức khỏe',
          actionLabel: 'Lịch sử chỉ số',
          onAction: () => Navigator.push(
            context,
            MaterialPageRoute(
              builder: (_) => const HealthMetricsHistoryScreen(),
            ),
          ),
        ),
        Card(
          child: Column(
            children: [
              ListTile(
                leading: const CircleAvatar(
                  backgroundColor: AppColors.infoSoft,
                  child: Icon(
                    Icons.favorite_outline,
                    color: AppColors.info,
                    size: 18,
                  ),
                ),
                title: Text(
                  latestHr == null
                      ? 'Nhịp tim nghỉ: Chưa có'
                      : 'Nhịp tim nghỉ: ${latestHr.value.round()} bpm',
                  style: const TextStyle(fontWeight: FontWeight.w600),
                ),
                subtitle: const Text('Ghi nhận khi bạn tự đo lúc nghỉ ngơi'),
                trailing: TextButton(
                  onPressed: () => _addSingleMetric(
                    context,
                    p,
                    title: 'Nhịp tim nghỉ',
                    unit: 'bpm',
                  ),
                  child: const Text('Ghi nhận'),
                ),
              ),
              const Divider(),
              ListTile(
                leading: const CircleAvatar(
                  backgroundColor: AppColors.infoSoft,
                  child: Icon(
                    Icons.monitor_heart_outlined,
                    color: AppColors.info,
                    size: 18,
                  ),
                ),
                title: Text(
                  (latestSys == null || latestDia == null)
                      ? 'Huyết áp: Chưa có'
                      : 'Huyết áp: ${latestSys.value.round()} / ${latestDia.value.round()} mmHg',
                  style: const TextStyle(fontWeight: FontWeight.w600),
                ),
                subtitle: const Text('Tâm thu / Tâm trương (tùy chọn)'),
                trailing: TextButton(
                  onPressed: () => _addBloodPressure(context, p),
                  child: const Text('Ghi nhận'),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: AppSpacing.xl),

        // D. Sức khỏe & Phục hồi (Nhóm điều hướng rõ chức năng)
        const AppSectionHeader(title: 'Sức khỏe & Phục hồi'),
        Card(
          child: Column(
            children: [
              ListTile(
                leading: const CircleAvatar(
                  backgroundColor: AppColors.infoSoft,
                  child: Icon(Icons.bedtime_outlined, color: AppColors.info),
                ),
                title: const Text(
                  'Theo dõi giấc ngủ',
                  style: TextStyle(fontWeight: FontWeight.w600),
                ),
                subtitle: Text(
                  latestSleep == null
                      ? 'Ghi nhận giờ đi ngủ, thức dậy và chất lượng giấc ngủ'
                      : 'Gần nhất: ${(latestSleep.durationMinutes / 60).toStringAsFixed(1)} giờ • Chất lượng ${latestSleep.quality}/5',
                ),
                trailing: const Icon(Icons.chevron_right),
                onTap: () => Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (_) => const SleepTrackingScreen(),
                  ),
                ),
              ),
              const Divider(),
              ListTile(
                leading: const CircleAvatar(
                  backgroundColor: AppColors.successSoft,
                  child: Icon(
                    Icons.fact_check_outlined,
                    color: AppColors.primaryDark,
                  ),
                ),
                title: const Text(
                  'Daily Wellness Check-in',
                  style: TextStyle(fontWeight: FontWeight.w600),
                ),
                subtitle: Text(
                  p.todaysCheckIn == null
                      ? 'Đánh giá mệt mỏi, đau nhức cơ trước khi tập hôm nay'
                      : 'Đã check-in hôm nay • Chạm để xem hoặc cập nhật',
                ),
                trailing: const Icon(Icons.chevron_right),
                onTap: () => Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (_) => const WellnessCheckInScreen(),
                  ),
                ),
              ),
              const Divider(),
              ListTile(
                leading: const CircleAvatar(
                  backgroundColor: AppColors.successSoft,
                  child: Icon(
                    Icons.health_and_safety_outlined,
                    color: AppColors.primaryDark,
                  ),
                ),
                title: const Text(
                  'Bảng điều khiển Phục hồi',
                  style: TextStyle(fontWeight: FontWeight.w600),
                ),
                subtitle: Text(
                  'Hôm nay: ${assessment.status.label} • Xem lý do & xu hướng 7 ngày',
                ),
                trailing: const Icon(Icons.chevron_right),
                onTap: () => Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (_) => const RecoveryDashboardScreen(),
                  ),
                ),
              ),
              const Divider(),
              ListTile(
                leading: const CircleAvatar(
                  backgroundColor: AppColors.background,
                  child: Icon(Icons.history, color: AppColors.textSecondary),
                ),
                title: const Text(
                  'Lịch sử chỉ số sức khỏe',
                  style: TextStyle(fontWeight: FontWeight.w600),
                ),
                subtitle: Text(
                  'Xem, chỉnh sửa hoặc xóa ${p.metrics.length} bản ghi đã lưu',
                ),
                trailing: const Icon(Icons.chevron_right),
                onTap: () => Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (_) => const HealthMetricsHistoryScreen(),
                  ),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: AppSpacing.lg),
        const Card(
          color: AppColors.surfaceAlt,
          child: Padding(
            padding: EdgeInsets.all(AppSpacing.md),
            child: Text(
              'Lưu ý: FitTrack VN chỉ ghi nhận và tổng hợp dữ liệu bạn tự cung cấp, không thay thế tư vấn hoặc chẩn đoán y tế.',
              style: TextStyle(fontSize: 12, color: AppColors.textSecondary),
            ),
          ),
        ),
        const SizedBox(height: AppSpacing.xl),

        // E. Cài đặt & Tài khoản
        const AppSectionHeader(title: 'Thành tích & Cài đặt'),
        Card(
          child: Column(
            children: [
              ListTile(
                leading: const Icon(Icons.emoji_events_outlined),
                title: const Text('Thành tích & Huy hiệu'),
                subtitle: Text(
                  'Level ${p.gamificationState.profile.currentLevel} · ${p.gamificationState.profile.totalXp} XP · ${p.gamificationState.profile.totalAchievements} huy hiệu',
                ),
                trailing: const Icon(Icons.chevron_right),
                onTap: () => Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (_) => const AchievementsScreen(),
                  ),
                ),
              ),
              const Divider(),
              ListTile(
                leading: const Icon(Icons.flag_outlined),
                title: const Text('Thử thách tuần'),
                subtitle: const Text('Tham gia mục tiêu ngắn hạn để nhận thêm XP'),
                trailing: const Icon(Icons.chevron_right),
                onTap: () => Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (_) => const ChallengesScreen(),
                  ),
                ),
              ),
              const Divider(),
              ListTile(
                leading: const Icon(Icons.notifications_active_outlined),
                title: const Text('Cài đặt thông báo thông minh'),
                subtitle: Text(
                  p.notificationPrefs.masterEnabled
                      ? 'Đang bật · Giới hạn ${p.notificationPrefs.dailyLimit}/ngày'
                      : 'Đang tắt · Tùy chỉnh nhắc tập, ngủ và giờ yên tĩnh',
                ),
                trailing: const Icon(Icons.chevron_right),
                onTap: () => Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (_) => const NotificationSettingsScreen(),
                  ),
                ),
              ),
              const Divider(),
              ListTile(
                leading: const Icon(Icons.sync),
                title: const Text('Đồng bộ dữ liệu'),
                subtitle: Text(p.syncMessage),
                trailing: p.isSyncing
                    ? const SizedBox(
                        width: 22,
                        height: 22,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    : IconButton(
                        tooltip: 'Đồng bộ ngay',
                        icon: const Icon(Icons.cloud_sync_outlined),
                        onPressed: () => p.syncNow(),
                      ),
              ),
              const Divider(),
              const ListTile(
                leading: Icon(Icons.language),
                title: Text('Ngôn ngữ'),
                subtitle: Text('Tiếng Việt'),
              ),
            ],
          ),
        ),
        const SizedBox(height: AppSpacing.lg),
        OutlinedButton.icon(
          onPressed: onLogout,
          icon: const Icon(Icons.logout, color: AppColors.error),
          label: const Text(
            'Đăng xuất',
            style: TextStyle(color: AppColors.error),
          ),
        ),
        const SizedBox(height: AppSpacing.sm),
        const Text(
          'Phiên bản 1.1.0 • Dữ liệu lưu trên thiết bị trước khi đồng bộ.',
          textAlign: TextAlign.center,
          style: TextStyle(fontSize: 12, color: AppColors.textMuted),
        ),
      ],
    );
  }
}

class _SingleTextInputDialog extends StatefulWidget {
  final String title;
  final String label;
  final String initialValue;

  const _SingleTextInputDialog({
    required this.title,
    required this.label,
    required this.initialValue,
  });

  @override
  State<_SingleTextInputDialog> createState() => _SingleTextInputDialogState();
}

class _SingleTextInputDialogState extends State<_SingleTextInputDialog> {
  late final TextEditingController _controller =
      TextEditingController(text: widget.initialValue);

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: Text(widget.title),
      content: TextField(
        controller: _controller,
        autofocus: true,
        decoration: InputDecoration(labelText: widget.label),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('Hủy'),
        ),
        FilledButton(
          onPressed: () => Navigator.pop(context, _controller.text),
          child: const Text('Lưu'),
        ),
      ],
    );
  }
}

class _MetricInputDialog extends StatefulWidget {
  final String title;
  final String unit;
  final String metricType;
  final String initialValue;

  const _MetricInputDialog({
    required this.title,
    required this.unit,
    required this.metricType,
    this.initialValue = '',
  });

  @override
  State<_MetricInputDialog> createState() => _MetricInputDialogState();
}

class _MetricInputDialogState extends State<_MetricInputDialog> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _controller =
      TextEditingController(text: widget.initialValue);

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: Text(widget.title),
      content: Form(
        key: _formKey,
        child: TextFormField(
          controller: _controller,
          autofocus: true,
          keyboardType: const TextInputType.numberWithOptions(decimal: true),
          decoration: InputDecoration(labelText: widget.unit),
          validator: (value) => _metricValueError(value, widget.metricType),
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
            final v = double.tryParse(_controller.text.replaceAll(',', '.'));
            if (v != null && v > 0) {
              Navigator.pop(context, v);
            }
          },
          child: const Text('Lưu'),
        ),
      ],
    );
  }
}

class _BloodPressureDialog extends StatefulWidget {
  const _BloodPressureDialog();

  @override
  State<_BloodPressureDialog> createState() => _BloodPressureDialogState();
}

class _BloodPressureDialogState extends State<_BloodPressureDialog> {
  final _formKey = GlobalKey<FormState>();
  final _sysCtrl = TextEditingController();
  final _diaCtrl = TextEditingController();

  @override
  void dispose() {
    _sysCtrl.dispose();
    _diaCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text('Ghi nhận huyết áp'),
      content: Form(
        key: _formKey,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextFormField(
              controller: _sysCtrl,
              autofocus: true,
              keyboardType: TextInputType.number,
              decoration:
                  const InputDecoration(labelText: 'Tâm thu (mmHg, vd 120)'),
              validator: (v) => _metricValueError(v, 'Huyết áp tâm thu'),
            ),
            const SizedBox(height: 12),
            TextFormField(
              controller: _diaCtrl,
              keyboardType: TextInputType.number,
              decoration:
                  const InputDecoration(labelText: 'Tâm trương (mmHg, vd 80)'),
              validator: (v) => _metricValueError(v, 'Huyết áp tâm trương'),
            ),
          ],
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
            final sys = double.tryParse(_sysCtrl.text.replaceAll(',', '.'));
            final dia = double.tryParse(_diaCtrl.text.replaceAll(',', '.'));
            if (sys != null && dia != null) {
              Navigator.pop(context, (sys, dia));
            }
          },
          child: const Text('Lưu'),
        ),
      ],
    );
  }
}

String? _metricValueError(String? rawValue, String type) {
  final value = double.tryParse((rawValue ?? '').replaceAll(',', '.'));
  if (value == null) return 'Nhập một con số hợp lệ';
  final (min, max) = switch (type) {
    'Cân nặng' => (1.0, 500.0),
    'Chiều cao' => (30.0, 300.0),
    'Nhịp tim nghỉ' => (20.0, 250.0),
    'Huyết áp tâm thu' => (50.0, 260.0),
    'Huyết áp tâm trương' => (30.0, 180.0),
    _ => (0.01, 100000.0),
  };
  if (value < min || value > max) {
    return 'Giá trị cần nằm trong khoảng $min–$max';
  }
  return null;
}
