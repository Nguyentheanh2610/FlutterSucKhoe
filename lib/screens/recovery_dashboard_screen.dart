import 'package:fl_chart/fl_chart.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';
import '../models/recovery_models.dart';
import '../providers/fittrack_provider.dart';
import 'sleep_tracking_screen.dart';
import 'wellness_checkin_screen.dart';

class RecoveryDashboardScreen extends StatelessWidget {
  const RecoveryDashboardScreen({super.key});

  Color _statusBgColor(RecoveryStatus status) {
    return switch (status) {
      RecoveryStatus.ready => const Color(0xFF133F32),
      RecoveryStatus.moderate => const Color(0xFF92400E),
      RecoveryStatus.recoveryNeeded => const Color(0xFF9A3412),
      RecoveryStatus.safetyAlert => const Color(0xFF991B1B),
      RecoveryStatus.insufficientData => const Color(0xFF374151),
    };
  }

  @override
  Widget build(BuildContext context) {
    final p = context.watch<FitTrackProvider>();
    final assessment = p.todaysRecoveryAssessment;
    final recent7 = p.recentCheckIns7Days.reversed.toList();
    final fatiguePoints = <FlSpot>[];
    for (var i = 0; i < recent7.length; i++) {
      final f = recent7[i].fatigue;
      if (f != null) fatiguePoints.add(FlSpot(i.toDouble(), f.toDouble()));
    }

    final soreCounts = <String, int>{};
    for (final c in recent7) {
      for (final entry in c.muscleSoreness.entries) {
        if (entry.value >= 3) {
          soreCounts[entry.key] = (soreCounts[entry.key] ?? 0) + 1;
        }
      }
    }

    return Scaffold(
      appBar: AppBar(title: const Text('Phục hồi & Sức khỏe')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Card(
            color: _statusBgColor(assessment.status),
            child: Padding(
              padding: const EdgeInsets.all(18),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          'Trạng thái hôm nay: ${assessment.status.label}',
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 18,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ),
                      if (assessment.score != null)
                        Chip(
                          label: Text('${assessment.score}/100'),
                          backgroundColor: Colors.white24,
                          labelStyle: const TextStyle(
                            color: Colors.white,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  ...assessment.reasons.map(
                    (r) => Padding(
                      padding: const EdgeInsets.only(bottom: 4),
                      child: Text('• $r', style: const TextStyle(color: Colors.white)),
                    ),
                  ),
                  const SizedBox(height: 10),
                  Text(
                    assessment.recommendation.content,
                    style: const TextStyle(color: Colors.white70),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 12),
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
              const SizedBox(width: 10),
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
          const SizedBox(height: 20),
          const Text(
            'Xu hướng mệt mỏi – 7 ngày gần đây (1–5)',
            style: TextStyle(fontSize: 17, fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 8),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: fatiguePoints.length < 2
                  ? const Text(
                      'Cần ít nhất 2 ngày ghi nhận mức độ mệt mỏi để hiển thị xu hướng.',
                    )
                  : SizedBox(
                      height: 180,
                      child: LineChart(
                        LineChartData(
                          minY: 1,
                          maxY: 5,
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
                            bottomTitles: AxisTitles(
                              sideTitles: SideTitles(
                                showTitles: true,
                                getTitlesWidget: (v, _) {
                                  final i = v.toInt();
                                  if (i < 0 || i >= recent7.length) {
                                    return const Text('');
                                  }
                                  return Text(
                                    recent7[i].date.substring(5),
                                    style: const TextStyle(fontSize: 10),
                                  );
                                },
                              ),
                            ),
                          ),
                          lineBarsData: [
                            LineChartBarData(
                              isCurved: true,
                              barWidth: 3,
                              dotData: const FlDotData(show: true),
                              spots: fatiguePoints,
                            ),
                          ],
                        ),
                      ),
                    ),
            ),
          ),
          const SizedBox(height: 18),
          const Text(
            'Nhóm cơ thường xuyên đau nhức (7 ngày)',
            style: TextStyle(fontSize: 17, fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 8),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: soreCounts.isEmpty
                  ? const Text('Chưa ghi nhận nhóm cơ đau nhức đáng kể.')
                  : Wrap(
                      spacing: 8,
                      runSpacing: 6,
                      children: soreCounts.entries
                          .map((e) => Chip(label: Text('${e.key}: ${e.value} lần')))
                          .toList(),
                    ),
            ),
          ),
          const SizedBox(height: 18),
          const Text(
            'Lịch sử Check-in',
            style: TextStyle(fontSize: 17, fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 8),
          if (p.wellnessCheckIns.isEmpty)
            const Card(
              child: Padding(
                padding: EdgeInsets.all(16),
                child: Text('Chưa có lịch sử check-in nào.'),
              ),
            )
          else
            ...p.wellnessCheckIns.take(14).map((c) {
              final dayEval = p.assessCheckIn(c);
              return Card(
                margin: const EdgeInsets.only(bottom: 8),
                child: ListTile(
                  title: Text(
                    '${c.date} • ${dayEval.status.label}${dayEval.score != null ? ' (${dayEval.score}/100)' : ''}',
                    style: const TextStyle(fontWeight: FontWeight.w600),
                  ),
                  subtitle: Text(dayEval.reasons.join(' ')),
                ),
              );
            }),
        ],
      ),
    );
  }
}
