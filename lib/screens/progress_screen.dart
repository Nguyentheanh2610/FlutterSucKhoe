import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../providers/fittrack_provider.dart';

class ProgressScreen extends StatelessWidget {
  const ProgressScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final p = context.watch<FitTrackProvider>();
    final now = DateTime.now();
    final days = List<DateTime>.generate(
        7,
        (i) => DateTime(now.year, now.month, now.day)
            .subtract(Duration(days: 6 - i)));
    final minutes = days
        .map((day) => p.sessions
            .where((s) =>
                s.startedAt.year == day.year &&
                s.startedAt.month == day.month &&
                s.startedAt.day == day.day)
            .fold<int>(0, (sum, s) => sum + s.durationMinutes))
        .toList();
    final totalWeek = minutes.fold<int>(0, (a, b) => a + b);
    final weekdayNames = ['T2', 'T3', 'T4', 'T5', 'T6', 'T7', 'CN'];
    final dayLabels = days.map((d) => weekdayNames[d.weekday - 1]).toList();
    final categories = <String, int>{};
    for (final session in p.sessions) {
      categories[session.category] = (categories[session.category] ?? 0) + 1;
    }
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
            child: _StatCard('Tuần này', '${p.sessionsThisWeek} buổi',
                Icons.calendar_month)),
        const SizedBox(width: 10),
        Expanded(
            child: _StatCard(
                'Cân nặng mới nhất',
                p.latestWeight == null ? 'Chưa có' : '${p.latestWeight} kg',
                Icons.monitor_weight)),
      ]),
      const SizedBox(height: 22),
      const Text('Thời lượng vận động – 7 ngày gần đây',
          style: TextStyle(fontWeight: FontWeight.bold, fontSize: 17)),
      const SizedBox(height: 10),
      Card(
          child: Padding(
              padding: const EdgeInsets.fromLTRB(12, 20, 18, 12),
              child: SizedBox(
                  height: 220,
                  child: BarChart(BarChartData(
                    maxY: (minutes.reduce((a, b) => a > b ? a : b).toDouble() +
                            10)
                        .clamp(10, 180)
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
                              SideTitles(showTitles: true, reservedSize: 30)),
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
      const Text('Phân bổ buổi tập theo loại',
          style: TextStyle(fontWeight: FontWeight.bold, fontSize: 17)),
      const SizedBox(height: 10),
      Card(
          child: Padding(
              padding: const EdgeInsets.all(16),
              child: categories.isEmpty
                  ? const Text('Chưa có dữ liệu để phân loại.')
                  : Column(children: [
                      SizedBox(
                          height: 190,
                          child: PieChart(PieChartData(
                              sections: categories.entries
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
                      ...categories.entries.map((e) => Padding(
                          padding: const EdgeInsets.symmetric(vertical: 3),
                          child: Row(children: [
                            Expanded(child: Text(e.key)),
                            Text('${e.value} buổi',
                                style: const TextStyle(
                                    fontWeight: FontWeight.w600))
                          ]))),
                    ]))),
      const SizedBox(height: 22),
      const Text('Biến động cân nặng',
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
                                      return Text(
                                          i >= 0 && i < recentWeights.length
                                              ? '${recentWeights[i].recordedAt.day}/${recentWeights[i].recordedAt.month}'
                                              : '',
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
                subtitle: Text('${s.category} • ${s.durationMinutes} phút')))),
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
                    const TextStyle(fontSize: 21, fontWeight: FontWeight.bold)),
            Text(title, style: const TextStyle(color: Colors.black54))
          ])));
}
