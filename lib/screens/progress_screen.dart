import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../core/date_time_utils.dart';
import '../providers/fittrack_provider.dart';
import 'recovery_dashboard_screen.dart';
import 'workout_detail_screen.dart';

class ProgressScreen extends StatelessWidget {
  const ProgressScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final p = context.watch<FitTrackProvider>();
    final now = DateTime.now();
    final todayVn = DateTimeUtils.startOfVietnamDay(now);
    final days = List<DateTime>.generate(
        7, (i) => todayVn.subtract(Duration(days: 6 - i)));
    final minutes = days
        .map((day) => p.sessions
            .where((s) => DateTimeUtils.isSameVietnamDay(s.startedAt, day))
            .fold<int>(0, (sum, s) => sum + s.durationMinutes))
        .toList();
    final totalWeek = minutes.fold<int>(0, (a, b) => a + b);
    final weekdayNames = ['T2', 'T3', 'T4', 'T5', 'T6', 'T7', 'CN'];
    final dayLabels = days
        .map((d) => weekdayNames[DateTimeUtils.toVietnamWallClock(d).weekday - 1])
        .toList();

    // 4-week volume & session count series
    final currentWeekStart = DateTimeUtils.startOfVietnamWeek(now);
    final weekStarts = List<DateTime>.generate(
        4, (i) => currentWeekStart.subtract(Duration(days: (3 - i) * 7)));
    final weeklyVolumes = weekStarts.map((ws) {
      final we = ws.add(const Duration(days: 7));
      return p.sessions
          .where((s) => !s.startedAt.isBefore(ws) && s.startedAt.isBefore(we))
          .fold<double>(0.0, (sum, s) => sum + s.totalVolume);
    }).toList();
    final maxWeeklyVol = weeklyVolumes.reduce((a, b) => a > b ? a : b);

    final muscleCounts = p.muscleGroupFrequency;
    final weights = p.metrics.where((m) => m.type == 'Cân nặng').toList()
      ..sort((a, b) => a.recordedAt.compareTo(b.recordedAt));
    final recentWeights =
        weights.length > 7 ? weights.sublist(weights.length - 7) : weights;

    return ListView(padding: const EdgeInsets.all(20), children: [
      Text('Tiến bộ',
          style: Theme.of(context)
              .textTheme
              .headlineSmall
              ?.copyWith(fontWeight: FontWeight.bold)),
      const SizedBox(height: 6),
      const Text(
          'Thống kê dựa trên dữ liệu tập luyện và chỉ số bạn đã ghi nhận.'),
      const SizedBox(height: 14),
      Card(
        color: const Color(0xFFE4F4EC),
        child: ListTile(
          leading: const CircleAvatar(
            backgroundColor: Color(0xFF16A36A),
            child: Icon(Icons.favorite_outline, color: Colors.white),
          ),
          title: Text(
            'Phục hồi hôm nay: ${p.todaysRecoveryAssessment.status.label}',
            style: const TextStyle(fontWeight: FontWeight.bold),
          ),
          subtitle: Text(
            p.todaysRecoveryAssessment.reasons.first,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
          ),
          trailing: const Icon(Icons.chevron_right),
          onTap: () {
            Navigator.push(
              context,
              MaterialPageRoute(
                builder: (_) => const RecoveryDashboardScreen(),
              ),
            );
          },
        ),
      ),
      const SizedBox(height: 18),
      Row(children: [
        Expanded(
            child: _StatCard(
                'Tổng buổi tập', '${p.sessions.length}', Icons.fitness_center)),
        const SizedBox(width: 10),
        Expanded(
            child:
                _StatCard('Tổng phút tập', '${p.totalMinutes}', Icons.timer)),
      ]),
      const SizedBox(height: 10),
      Row(children: [
        Expanded(
            child: _StatCard('Tổng hiệp / Reps',
                '${p.totalSetsCount} / ${p.totalRepsCount}', Icons.repeat)),
        const SizedBox(width: 10),
        Expanded(
            child: _StatCard(
                'Tổng volume tạ',
                '${p.totalVolume.toStringAsFixed(0)} kg',
                Icons.bar_chart)),
      ]),
      const SizedBox(height: 10),
      Row(children: [
        Expanded(
            child: _StatCard('Ngày tập tuần này',
                '${p.activeDaysThisWeek} ngày', Icons.calendar_month)),
        const SizedBox(width: 10),
        Expanded(
            child: _StatCard(
                'Cân nặng mới nhất',
                p.latestWeight == null ? 'Chưa có' : '${p.latestWeight} kg',
                Icons.monitor_weight)),
      ]),
      const SizedBox(height: 22),
      const Text('Thời lượng vận động – 7 ngày gần đây (phút)',
          style: TextStyle(fontWeight: FontWeight.bold, fontSize: 17)),
      const SizedBox(height: 10),
      Card(
          child: Padding(
              padding: const EdgeInsets.fromLTRB(12, 20, 18, 12),
              child: SizedBox(
                  height: 210,
                  child: BarChart(BarChartData(
                    maxY: (minutes.reduce((a, b) => a > b ? a : b).toDouble() +
                            10)
                        .clamp(10, 240)
                        .toDouble(),
                    gridData:
                        const FlGridData(show: true, drawVerticalLine: false),
                    borderData: FlBorderData(show: false),
                    titlesData: FlTitlesData(
                      topTitles: const AxisTitles(
                          sideTitles: SideTitles(showTitles: false)),
                      rightTitles: const AxisTitles(
                          sideTitles: SideTitles(showTitles: false)),
                      leftTitles: const AxisTitles(
                          sideTitles:
                              SideTitles(showTitles: true, reservedSize: 32)),
                      bottomTitles: AxisTitles(
                          sideTitles: SideTitles(
                              showTitles: true,
                              getTitlesWidget: (v, meta) {
                                final i = v.toInt();
                                return Padding(
                                    padding: const EdgeInsets.only(top: 8),
                                    child: Text(
                                        i >= 0 && i < 7 ? dayLabels[i] : '',
                                        style: const TextStyle(fontSize: 11)));
                              })),
                    ),
                    barGroups: List.generate(
                        7,
                        (i) => BarChartGroupData(x: i, barRods: [
                              BarChartRodData(
                                  toY: minutes[i].toDouble(),
                                  width: 16,
                                  borderRadius: BorderRadius.circular(5))
                            ])),
                  ))))),
      Padding(
          padding: const EdgeInsets.only(top: 8),
          child: Text('Tổng 7 ngày: $totalWeek phút',
              style: const TextStyle(fontWeight: FontWeight.w600))),
      const SizedBox(height: 22),
      const Text('Volume tạ theo tuần – 4 tuần gần đây (kg)',
          style: TextStyle(fontWeight: FontWeight.bold, fontSize: 17)),
      const SizedBox(height: 10),
      Card(
          child: Padding(
              padding: const EdgeInsets.all(16),
              child: maxWeeklyVol <= 0
                  ? const Text(
                      'Chưa có dữ liệu volume tạ. Hoàn thành các hiệp tập có mức tạ để xem biểu đồ.')
                  : SizedBox(
                      height: 190,
                      child: BarChart(BarChartData(
                        maxY: (maxWeeklyVol * 1.2).clamp(10, 1000000).toDouble(),
                        gridData: const FlGridData(
                            show: true, drawVerticalLine: false),
                        borderData: FlBorderData(show: false),
                        titlesData: FlTitlesData(
                          topTitles: const AxisTitles(
                              sideTitles: SideTitles(showTitles: false)),
                          rightTitles: const AxisTitles(
                              sideTitles: SideTitles(showTitles: false)),
                          leftTitles: const AxisTitles(
                              sideTitles: SideTitles(
                                  showTitles: true, reservedSize: 42)),
                          bottomTitles: AxisTitles(
                              sideTitles: SideTitles(
                                  showTitles: true,
                                  getTitlesWidget: (v, meta) {
                                    final i = v.toInt();
                                    const labels = ['3T trước', '2T trước', 'Tuần trước', 'Tuần này'];
                                    return Padding(
                                        padding: const EdgeInsets.only(top: 6),
                                        child: Text(
                                            i >= 0 && i < 4 ? labels[i] : '',
                                            style: const TextStyle(fontSize: 10)));
                                  })),
                        ),
                        barGroups: List.generate(
                            4,
                            (i) => BarChartGroupData(x: i, barRods: [
                                  BarChartRodData(
                                      toY: weeklyVolumes[i],
                                      width: 22,
                                      borderRadius: BorderRadius.circular(5))
                                ])),
                      ))))),
      const SizedBox(height: 22),
      const Text('Tần suất tập theo nhóm cơ / loại hình',
          style: TextStyle(fontWeight: FontWeight.bold, fontSize: 17)),
      const SizedBox(height: 10),
      Card(
          child: Padding(
              padding: const EdgeInsets.all(16),
              child: muscleCounts.isEmpty
                  ? const Text('Chưa có dữ liệu để phân loại.')
                  : Column(children: [
                      SizedBox(
                          height: 190,
                          child: PieChart(PieChartData(
                              sections: muscleCounts.entries
                                  .map((e) => PieChartSectionData(
                                      value: e.value.toDouble(),
                                      title: '${e.key}\n${e.value}',
                                      radius: 65,
                                      titleStyle: const TextStyle(
                                          fontSize: 10,
                                          fontWeight: FontWeight.bold,
                                          color: Colors.white)))
                                  .toList(),
                              sectionsSpace: 3,
                              centerSpaceRadius: 28))),
                      const SizedBox(height: 8),
                      ...muscleCounts.entries.map((e) => Padding(
                          padding: const EdgeInsets.symmetric(vertical: 3),
                          child: Row(children: [
                            Expanded(child: Text(e.key)),
                            Text('${e.value} buổi',
                                style: const TextStyle(
                                    fontWeight: FontWeight.w600))
                          ]))),
                    ]))),
      const SizedBox(height: 22),
      const Text('Biến động cân nặng (kg)',
          style: TextStyle(fontWeight: FontWeight.bold, fontSize: 17)),
      const SizedBox(height: 10),
      Card(
          child: Padding(
              padding: const EdgeInsets.all(16),
              child: recentWeights.length < 2
                  ? const Text(
                      'Cần ít nhất 2 lần ghi nhận cân nặng để hiển thị biểu đồ.')
                  : SizedBox(
                      height: 200,
                      child: LineChart(LineChartData(
                        gridData: const FlGridData(
                            show: true, drawVerticalLine: false),
                        borderData: FlBorderData(show: false),
                        minX: 0,
                        maxX: (recentWeights.length - 1).toDouble(),
                        minY: recentWeights
                                .map((e) => e.value)
                                .reduce((a, b) => a < b ? a : b) -
                            1,
                        maxY: recentWeights
                                .map((e) => e.value)
                                .reduce((a, b) => a > b ? a : b) +
                            1,
                        titlesData: FlTitlesData(
                            topTitles: const AxisTitles(
                                sideTitles: SideTitles(showTitles: false)),
                            rightTitles: const AxisTitles(
                                sideTitles: SideTitles(showTitles: false)),
                            bottomTitles: AxisTitles(
                                sideTitles: SideTitles(
                                    showTitles: true,
                                    getTitlesWidget: (v, meta) {
                                      final i = v.toInt();
                                      if (i < 0 || i >= recentWeights.length) {
                                        return const Text('',
                                            style: TextStyle(fontSize: 10));
                                      }
                                      final vnDate =
                                          DateTimeUtils.toVietnamWallClock(
                                              recentWeights[i].recordedAt);
                                      return Text(
                                          '${vnDate.day}/${vnDate.month}',
                                          style: const TextStyle(fontSize: 10));
                                    }))),
                        lineBarsData: [
                          LineChartBarData(
                              isCurved: true,
                              barWidth: 3,
                              dotData: const FlDotData(show: true),
                              spots: List.generate(
                                  recentWeights.length,
                                  (i) => FlSpot(
                                      i.toDouble(), recentWeights[i].value)))
                        ],
                      ))))),
      const SizedBox(height: 22),
      const Text('Lịch sử hoạt động',
          style: TextStyle(fontWeight: FontWeight.bold, fontSize: 17)),
      if (p.sessions.isEmpty)
        const Card(
            child: Padding(
                padding: EdgeInsets.all(18),
                child: Text('Hãy ghi buổi tập để xem thống kê.')))
      else
        ...p.sessions.map((s) => Card(
            child: ListTile(
                leading:
                    const Icon(Icons.check_circle, color: Color(0xFF16A36A)),
                title: Text(s.title),
                subtitle: Text(
                    '${s.category} • ${s.durationMinutes} phút${s.totalVolume > 0 ? ' • ${s.totalVolume.toStringAsFixed(0)} kg vol' : ''}'),
                onTap: () {
                  Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (_) => WorkoutDetailScreen(sessionId: s.id),
                    ),
                  );
                }))),
    ]);
  }
}

class _StatCard extends StatelessWidget {
  final String title, value;
  final IconData icon;
  const _StatCard(this.title, this.value, this.icon);
  @override
  Widget build(BuildContext context) => Card(
      child: Padding(
          padding: const EdgeInsets.all(15),
          child:
              Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Icon(icon, color: const Color(0xFF16A36A)),
            const SizedBox(height: 8),
            Text(value,
                style:
                    const TextStyle(fontSize: 19, fontWeight: FontWeight.bold)),
            Text(title, style: const TextStyle(color: Colors.black54))
          ])));
}
