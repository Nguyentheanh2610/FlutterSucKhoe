import 'package:fl_chart/fl_chart.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';
import '../core/date_time_utils.dart';
import '../models/recovery_models.dart';
import '../providers/fittrack_provider.dart';

class SleepTrackingScreen extends StatelessWidget {
  const SleepTrackingScreen({super.key});

  String _formatMinutes(int minutes) {
    final h = minutes ~/ 60;
    final m = minutes % 60;
    return '${h}g ${m.toString().padLeft(2, '0')}p';
  }

  Future<void> _showAddSleepDialog(
    BuildContext context,
    FitTrackProvider provider,
  ) async {
    var bedHour = 23;
    var bedMin = 0;
    var wakeHour = 6;
    var wakeMin = 30;
    var quality = 4;
    final notesCtrl = TextEditingController();

    try {
      final saved = await showDialog<bool>(
        context: context,
        builder: (dialogCtx) => StatefulBuilder(
          builder: (dialogCtx, setDialogState) {
            final nowVn = DateTimeUtils.toVietnamWallClock(DateTime.now());
            final bedLocal = DateTime(nowVn.year, nowVn.month, nowVn.day, bedHour, bedMin)
                .subtract(const Duration(days: 1));
            var wakeLocal = DateTime(nowVn.year, nowVn.month, nowVn.day, wakeHour, wakeMin);
            if (!wakeLocal.isAfter(bedLocal)) {
              wakeLocal = wakeLocal.add(const Duration(days: 1));
            }
            final previewMin = SleepRecord.calculateDurationMinutes(bedLocal, wakeLocal);

            return AlertDialog(
              title: const Text('Ghi nhận giấc ngủ'),
              content: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    ListTile(
                      contentPadding: EdgeInsets.zero,
                      title: const Text('Giờ đi ngủ'),
                      trailing: Text(
                        '${bedHour.toString().padLeft(2, '0')}:${bedMin.toString().padLeft(2, '0')}',
                        style: const TextStyle(fontWeight: FontWeight.bold),
                      ),
                      onTap: () async {
                        final picked = await showTimePicker(
                          context: dialogCtx,
                          initialTime: TimeOfDay(hour: bedHour, minute: bedMin),
                        );
                        if (picked != null) {
                          setDialogState(() {
                            bedHour = picked.hour;
                            bedMin = picked.minute;
                          });
                        }
                      },
                    ),
                    ListTile(
                      contentPadding: EdgeInsets.zero,
                      title: const Text('Giờ thức dậy'),
                      trailing: Text(
                        '${wakeHour.toString().padLeft(2, '0')}:${wakeMin.toString().padLeft(2, '0')}',
                        style: const TextStyle(fontWeight: FontWeight.bold),
                      ),
                      onTap: () async {
                        final picked = await showTimePicker(
                          context: dialogCtx,
                          initialTime: TimeOfDay(hour: wakeHour, minute: wakeMin),
                        );
                        if (picked != null) {
                          setDialogState(() {
                            wakeHour = picked.hour;
                            wakeMin = picked.minute;
                          });
                        }
                      },
                    ),
                    Text(
                      'Tổng thời lượng: ${_formatMinutes(previewMin)}',
                      style: const TextStyle(
                        fontWeight: FontWeight.w600,
                        color: Color(0xFF133F32),
                      ),
                    ),
                    const SizedBox(height: 12),
                    Text('Chất lượng giấc ngủ: $quality/5'),
                    Slider(
                      value: quality.toDouble(),
                      min: 1,
                      max: 5,
                      divisions: 4,
                      label: '$quality/5',
                      onChanged: (v) => setDialogState(() => quality = v.round()),
                    ),
                    TextField(
                      controller: notesCtrl,
                      decoration: const InputDecoration(
                        labelText: 'Ghi chú (tùy chọn)',
                      ),
                    ),
                  ],
                ),
              ),
              actions: [
                TextButton(
                  onPressed: () => Navigator.pop(dialogCtx, false),
                  child: const Text('Hủy'),
                ),
                FilledButton(
                  onPressed: () async {
                    try {
                      await provider.addSleepRecord(
                        bedTime: bedLocal.subtract(DateTimeUtils.vietnamOffset),
                        wakeTime: wakeLocal.subtract(DateTimeUtils.vietnamOffset),
                        quality: quality,
                        notes: notesCtrl.text.trim(),
                      );
                      if (dialogCtx.mounted) Navigator.pop(dialogCtx, true);
                    } catch (e) {
                      if (dialogCtx.mounted) {
                        ScaffoldMessenger.of(dialogCtx).showSnackBar(
                          SnackBar(content: Text(e.toString())),
                        );
                      }
                    }
                  },
                  child: const Text('Lưu'),
                ),
              ],
            );
          },
        ),
      );
      if (saved == true && context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Đã lưu dữ liệu giấc ngủ.')),
        );
      }
    } finally {
      notesCtrl.dispose();
    }
  }

  Future<void> _confirmDelete(
    BuildContext context,
    FitTrackProvider provider,
    SleepRecord record,
  ) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Xóa bản ghi giấc ngủ?'),
        content: Text('Xóa dữ liệu giấc ngủ ngày ${record.date}?'),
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
    if (ok == true) {
      await provider.deleteSleepRecord(record.id);
    }
  }

  @override
  Widget build(BuildContext context) {
    final p = context.watch<FitTrackProvider>();
    final latest = p.latestSleepRecord;
    final avgMin = p.averageSleepMinutes7Days;
    final todayVn = DateTimeUtils.startOfVietnamDay(DateTime.now());
    final days = List<DateTime>.generate(
      7,
      (i) => todayVn.subtract(Duration(days: 6 - i)),
    );
    final dayHours = days.map((d) {
      final dateStr = DateTimeUtils.toVietnamDateString(d);
      final match = p.sleepRecords.where((r) => r.date == dateStr).firstOrNull;
      return match == null ? 0.0 : (match.durationMinutes / 60.0);
    }).toList();

    return Scaffold(
      appBar: AppBar(title: const Text('Theo dõi giấc ngủ')),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => _showAddSleepDialog(context, p),
        icon: const Icon(Icons.bedtime_outlined),
        label: const Text('Ghi giấc ngủ'),
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 90),
        children: [
          Row(
            children: [
              Expanded(
                child: Card(
                  child: Padding(
                    padding: const EdgeInsets.all(14),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text('Gần nhất', style: TextStyle(color: Colors.black54)),
                        const SizedBox(height: 6),
                        Text(
                          latest == null
                              ? 'Chưa có'
                              : _formatMinutes(latest.durationMinutes),
                          style: const TextStyle(
                            fontSize: 20,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        if (latest != null)
                          Text('Chất lượng: ${latest.quality}/5',
                              style: const TextStyle(fontSize: 12)),
                      ],
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Card(
                  child: Padding(
                    padding: const EdgeInsets.all(14),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text('Trung bình 7 ngày',
                            style: TextStyle(color: Colors.black54)),
                        const SizedBox(height: 6),
                        Text(
                          avgMin == 0 ? 'Chưa có' : _formatMinutes(avgMin),
                          style: const TextStyle(
                            fontSize: 20,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        const Text('Dữ liệu tự ghi nhận',
                            style: TextStyle(fontSize: 12, color: Colors.black54)),
                      ],
                    ),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 18),
          const Text(
            'Biểu đồ giấc ngủ 7 ngày (giờ)',
            style: TextStyle(fontSize: 17, fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 8),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: p.sleepRecords.isEmpty
                  ? const Text(
                      'Chưa có dữ liệu giấc ngủ. Nhấn "Ghi giấc ngủ" để bắt đầu theo dõi.',
                    )
                  : SizedBox(
                      height: 190,
                      child: BarChart(
                        BarChartData(
                          maxY: 12,
                          gridData: const FlGridData(
                            show: true,
                            drawVerticalLine: false,
                          ),
                          borderData: FlBorderData(show: false),
                          titlesData: FlTitlesData(
                            topTitles: const AxisTitles(
                              sideTitles: SideTitles(showTitles: false),
                            ),
                            rightTitles: const AxisTitles(
                              sideTitles: SideTitles(showTitles: false),
                            ),
                            leftTitles: const AxisTitles(
                              sideTitles: SideTitles(
                                showTitles: true,
                                reservedSize: 28,
                              ),
                            ),
                            bottomTitles: AxisTitles(
                              sideTitles: SideTitles(
                                showTitles: true,
                                getTitlesWidget: (v, _) {
                                  final i = v.toInt();
                                  if (i < 0 || i >= 7) return const Text('');
                                  final vn = DateTimeUtils.toVietnamWallClock(
                                    days[i],
                                  );
                                  return Text('${vn.day}/${vn.month}',
                                      style: const TextStyle(fontSize: 10));
                                },
                              ),
                            ),
                          ),
                          barGroups: List.generate(
                            7,
                            (i) => BarChartGroupData(
                              x: i,
                              barRods: [
                                BarChartRodData(
                                  toY: dayHours[i],
                                  width: 16,
                                  borderRadius: BorderRadius.circular(5),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
                    ),
            ),
          ),
          const SizedBox(height: 18),
          const Text(
            'Lịch sử giấc ngủ',
            style: TextStyle(fontSize: 17, fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 8),
          if (p.sleepRecords.isEmpty)
            const Card(
              child: Padding(
                padding: EdgeInsets.all(16),
                child: Text('Chưa có bản ghi nào.'),
              ),
            )
          else
            ...p.sleepRecords.map(
              (r) => Card(
                margin: const EdgeInsets.only(bottom: 8),
                child: ListTile(
                  leading: const CircleAvatar(
                    backgroundColor: Color(0xFFE6EEFF),
                    child: Icon(Icons.bedtime, color: Color(0xFF1D4ED8)),
                  ),
                  title: Text(
                    '${r.date} • ${_formatMinutes(r.durationMinutes)}',
                    style: const TextStyle(fontWeight: FontWeight.w600),
                  ),
                  subtitle: Text(
                    'Chất lượng: ${r.quality}/5${r.notes.isNotEmpty ? ' • ${r.notes}' : ''}',
                  ),
                  trailing: IconButton(
                    icon: const Icon(Icons.delete_outline, color: Colors.redAccent),
                    onPressed: () => _confirmDelete(context, p, r),
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}
