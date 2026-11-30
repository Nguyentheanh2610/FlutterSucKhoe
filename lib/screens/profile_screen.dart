import 'package:flutter/material.dart';
import 'package:flutter/foundation.dart';
import 'package:provider/provider.dart';
import 'package:intl/intl.dart';
import '../models/fitness_models.dart';
import '../providers/fittrack_provider.dart';
import 'recovery_dashboard_screen.dart';
import 'sleep_tracking_screen.dart';
import 'wellness_checkin_screen.dart';

class ProfileScreen extends StatelessWidget {
  final VoidCallback onLogout;
  const ProfileScreen({super.key, required this.onLogout});
  @override
  Widget build(BuildContext context) {
    final p = context.watch<FitTrackProvider>();
    return ListView(padding: const EdgeInsets.all(20), children: [
      Text('Cá nhân & sức khỏe',
          style: Theme.of(context)
              .textTheme
              .headlineSmall
              ?.copyWith(fontWeight: FontWeight.bold)),
      const SizedBox(height: 18),
      Card(
          child: ListTile(
              leading: const CircleAvatar(child: Icon(Icons.person)),
              title: Text(p.userName),
              subtitle: const Text('Hồ sơ FitTrack VN'),
              trailing: IconButton(
                  icon: const Icon(Icons.edit_outlined),
                  onPressed: () => _editName(context, p)))),
      const SizedBox(height: 18),
      Card(
        color: const Color(0xFFE4F4EC),
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  const Icon(Icons.favorite_outline, color: Color(0xFF133F32)),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      'Phục hồi hôm nay: ${p.todaysRecoveryAssessment.status.label}',
                      style: const TextStyle(fontWeight: FontWeight.bold),
                    ),
                  ),
                  TextButton(
                    onPressed: () {
                      Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (_) => const RecoveryDashboardScreen(),
                        ),
                      );
                    },
                    child: const Text('Chi tiết'),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              Row(
                children: [
                  Expanded(
                    child: FilledButton.tonalIcon(
                      onPressed: () {
                        Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (_) => const WellnessCheckInScreen(),
                          ),
                        );
                      },
                      icon: const Icon(Icons.fact_check_outlined, size: 18),
                      label: Text(p.todaysCheckIn == null ? 'Check-in' : 'Sửa check-in'),
                    ),
                  ),
                  const SizedBox(width: 8),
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
                      icon: const Icon(Icons.bedtime_outlined, size: 18),
                      label: const Text('Giấc ngủ'),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
      const SizedBox(height: 18),
      const Text('Hồ sơ sức khỏe',
          style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
      const SizedBox(height: 10),
      _MetricEntry(
          title: 'Cân nặng',
          unit: 'kg',
          onSave: (v) => p.addMetric('Cân nặng', v, 'kg')),
      _MetricEntry(
          title: 'Chiều cao',
          unit: 'cm',
          onSave: (v) => p.addMetric('Chiều cao', v, 'cm')),
      _MetricEntry(
          title: 'Nhịp tim nghỉ',
          unit: 'bpm',
          onSave: (v) => p.addMetric('Nhịp tim nghỉ', v, 'bpm')),
      _MetricEntry(
          title: 'Huyết áp tâm thu',
          unit: 'mmHg',
          onSave: (v) => p.addMetric('Huyết áp tâm thu', v, 'mmHg')),
      _MetricEntry(
          title: 'Huyết áp tâm trương',
          unit: 'mmHg',
          onSave: (v) => p.addMetric('Huyết áp tâm trương', v, 'mmHg')),
      const SizedBox(height: 12),
      const Text('Chỉ số đã ghi',
          style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
      const SizedBox(height: 8),
      if (p.metrics.isEmpty)
        const Card(
            child: Padding(
          padding: EdgeInsets.all(16),
          child: Text('Chưa ghi nhận chỉ số sức khỏe nào.'),
        ))
      else
        ...p.metrics.take(10).map((metric) {
          final sameType = p.metrics.where((m) => m.type == metric.type).toList();
          final idx = sameType.indexWhere((m) => m.id == metric.id);
          final prev = (idx >= 0 && idx + 1 < sameType.length)
              ? sameType[idx + 1]
              : null;
          final deltaText = prev == null
              ? ''
              : ' (${metric.value >= prev.value ? '+' : ''}${(metric.value - prev.value).toStringAsFixed(1)} ${metric.unit})';
          return Card(
                child: ListTile(
              leading: const Icon(Icons.monitor_heart_outlined),
              title: Text('${metric.type}: ${metric.value} ${metric.unit}$deltaText'),
              subtitle: Text(
                  DateFormat('dd/MM/yyyy • HH:mm').format(metric.recordedAt.toLocal())),
              trailing: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  IconButton(
                    tooltip: 'Sửa chỉ số',
                    icon: const Icon(Icons.edit_outlined),
                    onPressed: () => _editMetric(context, p, metric),
                  ),
                  IconButton(
                    tooltip: 'Xóa chỉ số',
                    icon: const Icon(Icons.delete_outline, color: Colors.redAccent),
                    onPressed: () => _deleteMetric(context, p, metric),
                  ),
                ],
              ),
            ));
        }),
      const SizedBox(height: 16),
      const Card(
          child: Padding(
              padding: EdgeInsets.all(16),
              child: Text(
                  'Lưu ý: FitTrack VN chỉ ghi nhận và hiển thị dữ liệu do bạn cung cấp, không chẩn đoán bệnh. Nếu có triệu chứng bất thường hoặc lo ngại về sức khỏe, hãy ngừng tập phù hợp và tham khảo chuyên gia y tế.'))),
      const SizedBox(height: 18),
      const Text('Cài đặt',
          style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
      Card(
          child: Column(children: [
        SwitchListTile(
          value: !kIsWeb && p.reminderEnabled,
          onChanged: kIsWeb ? null : (v) => p.setDailyReminder(v),
          secondary: const Icon(Icons.notifications_active_outlined),
          title: const Text('Nhắc lịch tập mỗi ngày'),
          subtitle: const Text(kIsWeb
              ? 'Thông báo nhắc tập cần chạy ứng dụng trên điện thoại.'
              : 'Thông báo lúc 18:00 (giờ Việt Nam)'),
        ),
        const Divider(height: 1),
        ListTile(
            leading: const Icon(Icons.sync),
            title: const Text('Đồng bộ dữ liệu'),
            subtitle: Text(p.syncMessage),
            trailing: p.isSyncing
                ? const SizedBox(
                    width: 22,
                    height: 22,
                    child: CircularProgressIndicator(strokeWidth: 2))
                : IconButton(
                    icon: const Icon(Icons.cloud_sync),
                    onPressed: () => p.syncNow())),
        const Divider(height: 1),
        const ListTile(
            leading: Icon(Icons.language),
            title: Text('Ngôn ngữ'),
            subtitle: Text('Tiếng Việt')),
      ])),
      const SizedBox(height: 16),
      OutlinedButton.icon(
          onPressed: onLogout,
          icon: const Icon(Icons.logout),
          label: const Text('Đăng xuất')),
      const SizedBox(height: 10),
      const Text(
          'Phiên bản 1.1.0 • Dữ liệu tập luyện được lưu trên thiết bị trước khi đồng bộ.',
          textAlign: TextAlign.center,
          style: TextStyle(fontSize: 12, color: Colors.black54)),
    ]);
  }

  Future<void> _editName(BuildContext context, FitTrackProvider p) async {
    final c = TextEditingController(text: p.userName);
    await showDialog<void>(
        context: context,
        builder: (ctx) => AlertDialog(
                title: const Text('Cập nhật tên'),
                content: TextField(
                    controller: c,
                    decoration:
                        const InputDecoration(labelText: 'Tên hiển thị')),
                actions: [
                  TextButton(
                      onPressed: () => Navigator.pop(ctx),
                      child: const Text('Hủy')),
                  FilledButton(
                      onPressed: () async {
                        await p.updateName(c.text);
                        if (ctx.mounted) Navigator.pop(ctx);
                      },
                      child: const Text('Lưu'))
                ]));
    c.dispose();
  }

  Future<void> _editMetric(
      BuildContext context, FitTrackProvider p, HealthMetric metric) async {
    final value = await showDialog<double>(
      context: context,
      builder: (_) => _MetricInputDialog(
        title: 'Sửa ${metric.type.toLowerCase()}',
        unit: metric.unit,
        metricType: metric.type,
        initialValue: '${metric.value}',
      ),
    );
    if (value != null) {
      await p.updateMetric(metric.copyWith(value: value));
    }
  }

  Future<void> _deleteMetric(
    BuildContext context,
    FitTrackProvider p,
    HealthMetric metric,
  ) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Xóa chỉ số sức khỏe?'),
        content: Text('Xóa ${metric.type}: ${metric.value} ${metric.unit}?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Hủy'),
          ),
          FilledButton(
            style: FilledButton.styleFrom(backgroundColor: Colors.red),
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Xóa'),
          ),
        ],
      ),
    );
    if (confirmed == true) {
      await p.deleteMetric(metric.id);
    }
  }
}

class _MetricEntry extends StatelessWidget {
  final String title, unit;
  final Future<void> Function(double) onSave;
  const _MetricEntry(
      {required this.title, required this.unit, required this.onSave});
  @override
  Widget build(BuildContext context) => Card(
      child: ListTile(
          title: Text(title),
          subtitle: Text('Nhập giá trị ($unit)'),
          trailing: IconButton(
              icon: const Icon(Icons.add_circle_outline,
                  color: Color(0xFF16A36A)),
              onPressed: () async {
                final result = await showDialog<double>(
                  context: context,
                  builder: (_) => _MetricInputDialog(
                    title: 'Thêm $title',
                    unit: unit,
                    metricType: title,
                  ),
                );
                if (result != null) await onSave(result);
              })));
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
  late final TextEditingController _controller;

  @override
  void initState() {
    super.initState();
    _controller = TextEditingController(text: widget.initialValue);
  }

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
