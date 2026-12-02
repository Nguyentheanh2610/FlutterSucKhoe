import 'package:material_ui/material_ui.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';
import '../models/fitness_models.dart';
import '../providers/fittrack_provider.dart';
import '../theme/app_theme.dart';
import '../widgets/app_widgets.dart';

class HealthMetricsHistoryScreen extends StatefulWidget {
  final String? initialTypeFilter;

  const HealthMetricsHistoryScreen({super.key, this.initialTypeFilter});

  @override
  State<HealthMetricsHistoryScreen> createState() =>
      _HealthMetricsHistoryScreenState();
}

class _HealthMetricsHistoryScreenState
    extends State<HealthMetricsHistoryScreen> {
  late String? _filterType = widget.initialTypeFilter;

  static const _filterOptions = [
    null,
    'Cân nặng',
    'Nhịp tim nghỉ',
    'Huyết áp tâm thu',
    'Huyết áp tâm trương',
    'Chiều cao',
  ];

  Future<void> _editMetric(
    BuildContext context,
    FitTrackProvider p,
    HealthMetric metric,
  ) async {
    final value = await showDialog<double>(
      context: context,
      builder: (_) => _EditMetricValueDialog(metric: metric),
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
            style: FilledButton.styleFrom(backgroundColor: AppColors.error),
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

  @override
  Widget build(BuildContext context) {
    final p = context.watch<FitTrackProvider>();
    final items = _filterType == null
        ? p.metrics
        : p.metrics.where((m) => m.type == _filterType).toList();

    return Scaffold(
      appBar: AppBar(title: const Text('Lịch sử chỉ số sức khỏe')),
      body: Column(
        children: [
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.symmetric(
              horizontal: AppSpacing.lg,
              vertical: AppSpacing.sm,
            ),
            child: Row(
              children: _filterOptions.map((opt) {
                final selected = _filterType == opt;
                return Padding(
                  padding: const EdgeInsets.only(right: 8),
                  child: ChoiceChip(
                    label: Text(opt ?? 'Tất cả'),
                    selected: selected,
                    onSelected: (_) => setState(() => _filterType = opt),
                  ),
                );
              }).toList(),
            ),
          ),
          Expanded(
            child: items.isEmpty
                ? const Center(
                    child: Padding(
                      padding: EdgeInsets.all(AppSpacing.xl),
                      child: EmptyStateCard(
                        icon: Icons.monitor_heart_outlined,
                        title: 'Chưa có bản ghi nào',
                        message:
                            'Các chỉ số bạn ghi nhận tại trang Cá nhân sẽ được lưu tại đây.',
                      ),
                    ),
                  )
                : ListView.builder(
                    padding: const EdgeInsets.all(AppSpacing.lg),
                    itemCount: items.length,
                    itemBuilder: (context, index) {
                      final metric = items[index];
                      final sameType =
                          p.metrics.where((m) => m.type == metric.type).toList();
                      final idx = sameType.indexWhere((m) => m.id == metric.id);
                      final prev = (idx >= 0 && idx + 1 < sameType.length)
                          ? sameType[idx + 1]
                          : null;
                      final deltaText = prev == null
                          ? ''
                          : ' (${metric.value >= prev.value ? '+' : ''}${(metric.value - prev.value).toStringAsFixed(1)} ${metric.unit})';

                      return Padding(
                        padding: const EdgeInsets.only(bottom: AppSpacing.sm),
                        child: Card(
                          child: ListTile(
                            leading: const CircleAvatar(
                              backgroundColor: AppColors.successSoft,
                              child: Icon(
                                Icons.monitor_heart_outlined,
                                color: AppColors.primaryDark,
                                size: 18,
                              ),
                            ),
                            title: Text(
                              '${metric.type}: ${metric.value} ${metric.unit}$deltaText',
                              style:
                                  const TextStyle(fontWeight: FontWeight.w600),
                            ),
                            subtitle: Text(
                              DateFormat('dd/MM/yyyy • HH:mm')
                                  .format(metric.recordedAt.toLocal()),
                            ),
                            trailing: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                IconButton(
                                  tooltip: 'Sửa chỉ số',
                                  icon: const Icon(Icons.edit_outlined),
                                  onPressed: () =>
                                      _editMetric(context, p, metric),
                                ),
                                IconButton(
                                  tooltip: 'Xóa chỉ số',
                                  icon: const Icon(
                                    Icons.delete_outline,
                                    color: AppColors.error,
                                  ),
                                  onPressed: () =>
                                      _deleteMetric(context, p, metric),
                                ),
                              ],
                            ),
                          ),
                        ),
                      );
                    },
                  ),
          ),
        ],
      ),
    );
  }
}

class _EditMetricValueDialog extends StatefulWidget {
  final HealthMetric metric;
  const _EditMetricValueDialog({required this.metric});

  @override
  State<_EditMetricValueDialog> createState() => _EditMetricValueDialogState();
}

class _EditMetricValueDialogState extends State<_EditMetricValueDialog> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _controller =
      TextEditingController(text: '${widget.metric.value}');

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: Text('Sửa ${widget.metric.type.toLowerCase()}'),
      content: Form(
        key: _formKey,
        child: TextFormField(
          controller: _controller,
          autofocus: true,
          keyboardType: const TextInputType.numberWithOptions(decimal: true),
          decoration:
              InputDecoration(labelText: 'Giá trị (${widget.metric.unit})'),
          validator: (raw) {
            final v = double.tryParse((raw ?? '').replaceAll(',', '.'));
            if (v == null || v <= 0 || v > 100000) {
              return 'Nhập số hợp lệ';
            }
            return null;
          },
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
            if (v != null && v > 0) Navigator.pop(context, v);
          },
          child: const Text('Lưu'),
        ),
      ],
    );
  }
}
