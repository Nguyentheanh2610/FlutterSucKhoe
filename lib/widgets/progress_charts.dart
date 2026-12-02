import 'package:fl_chart/fl_chart.dart';
import 'package:material_ui/material_ui.dart';
import '../core/date_time_utils.dart';
import '../models/fitness_models.dart';
import '../models/recovery_models.dart';
import '../services/progress_analytics_service.dart';
import '../theme/app_theme.dart';

class ProgressChartCard extends StatelessWidget {
  final String title;
  final String subtitle;
  final String? unit;
  final String? periodLabel;
  final Widget child;

  const ProgressChartCard({
    super.key,
    required this.title,
    required this.subtitle,
    this.unit,
    this.periodLabel,
    required this.child,
  });

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.lg),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        title,
                        style: const TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.w700,
                          color: AppColors.textPrimary,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        subtitle,
                        style: const TextStyle(
                          fontSize: 12,
                          color: AppColors.textSecondary,
                        ),
                      ),
                    ],
                  ),
                ),
                if (unit != null || periodLabel != null)
                  Wrap(
                    spacing: 6,
                    runSpacing: 4,
                    children: [
                      if (periodLabel != null)
                        _MetaTag(label: periodLabel!),
                      if (unit != null)
                        _MetaTag(label: unit!, isAccent: true),
                    ],
                  ),
              ],
            ),
            const SizedBox(height: AppSpacing.md),
            child,
          ],
        ),
      ),
    );
  }
}

class _MetaTag extends StatelessWidget {
  final String label;
  final bool isAccent;

  const _MetaTag({required this.label, this.isAccent = false});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: isAccent ? AppColors.successSoft : AppColors.background,
        borderRadius: BorderRadius.circular(AppRadius.sm),
        border: Border.all(
          color: isAccent ? AppColors.primary.withValues(alpha: 0.3) : AppColors.border,
        ),
      ),
      child: Text(
        label,
        style: TextStyle(
          fontSize: 11,
          fontWeight: FontWeight.w600,
          color: isAccent ? AppColors.primaryDark : AppColors.textSecondary,
        ),
      ),
    );
  }
}

class WeeklyFrequencyBarChart extends StatelessWidget {
  final List<DailyFrequencyPoint> points;

  const WeeklyFrequencyBarChart({super.key, required this.points});

  @override
  Widget build(BuildContext context) {
    final maxCount = points.fold<int>(
      0,
      (maxVal, p) => p.completedCount > maxVal ? p.completedCount : maxVal,
    );
    final maxY = (maxCount + 1).clamp(2, 10).toDouble();

    return SizedBox(
      height: 190,
      child: BarChart(
        BarChartData(
          maxY: maxY,
          gridData: const FlGridData(show: true, drawVerticalLine: false),
          borderData: FlBorderData(show: false),
          barTouchData: BarTouchData(
            touchTooltipData: BarTouchTooltipData(
              getTooltipItem: (group, groupIndex, rod, rodIndex) {
                final pt = points[group.x];
                final vn = DateTimeUtils.toVietnamWallClock(pt.date);
                return BarTooltipItem(
                  '${pt.weekdayLabel} (${vn.day}/${vn.month})\n'
                  '${pt.completedCount} buổi · ${pt.durationMinutes} phút',
                  const TextStyle(
                    color: Colors.white,
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                  ),
                );
              },
            ),
          ),
          titlesData: FlTitlesData(
            topTitles: const AxisTitles(
              sideTitles: SideTitles(showTitles: false),
            ),
            rightTitles: const AxisTitles(
              sideTitles: SideTitles(showTitles: false),
            ),
            leftTitles: AxisTitles(
              sideTitles: SideTitles(
                showTitles: true,
                reservedSize: 28,
                interval: 1,
                getTitlesWidget: (v, _) {
                  if (v % 1 != 0) return const SizedBox.shrink();
                  return Text(
                    '${v.toInt()}',
                    style: const TextStyle(
                      fontSize: 11,
                      color: AppColors.textSecondary,
                    ),
                  );
                },
              ),
            ),
            bottomTitles: AxisTitles(
              sideTitles: SideTitles(
                showTitles: true,
                getTitlesWidget: (v, _) {
                  final i = v.toInt();
                  if (i < 0 || i >= points.length) return const SizedBox.shrink();
                  final pt = points[i];
                  return Padding(
                    padding: const EdgeInsets.only(top: 6),
                    child: Text(
                      pt.isToday ? '${pt.weekdayLabel}*' : pt.weekdayLabel,
                      style: TextStyle(
                        fontSize: 11,
                        fontWeight: pt.isToday ? FontWeight.w800 : FontWeight.w500,
                        color: pt.isToday
                            ? AppColors.secondary
                            : AppColors.textSecondary,
                      ),
                    ),
                  );
                },
              ),
            ),
          ),
          barGroups: List.generate(points.length, (i) {
            final pt = points[i];
            return BarChartGroupData(
              x: i,
              barRods: [
                BarChartRodData(
                  toY: pt.completedCount.toDouble(),
                  color: pt.isToday ? AppColors.secondary : AppColors.primary,
                  width: 18,
                  borderRadius: BorderRadius.circular(5),
                ),
              ],
            );
          }),
        ),
      ),
    );
  }
}

class DurationLineChart extends StatelessWidget {
  final List<TimeBucketValue> points;

  const DurationLineChart({super.key, required this.points});

  @override
  Widget build(BuildContext context) {
    final maxVal = points.fold<double>(
      0.0,
      (m, p) => p.value > m ? p.value : m,
    );
    if (maxVal <= 0) {
      return const Padding(
        padding: EdgeInsets.symmetric(vertical: 12),
        child: Text(
          'Chưa có buổi tập hoàn thành trong khoảng thời gian này.',
          style: TextStyle(fontSize: 13, color: AppColors.textSecondary),
        ),
      );
    }

    final maxY = (maxVal * 1.2).clamp(30.0, 100000.0);
    final labelStep = points.length <= 6 ? 1 : (points.length / 4).ceil();

    return SizedBox(
      height: 195,
      child: LineChart(
        LineChartData(
          minX: 0,
          maxX: (points.length - 1).toDouble(),
          minY: 0,
          maxY: maxY,
          gridData: const FlGridData(show: true, drawVerticalLine: false),
          borderData: FlBorderData(show: false),
          lineTouchData: LineTouchData(
            touchTooltipData: LineTouchTooltipData(
              getTooltipItems: (touchedSpots) => touchedSpots.map((spot) {
                final idx = spot.x.toInt();
                final pt = points[idx];
                final mins = pt.value.round();
                final hrs = (mins / 60).toStringAsFixed(1);
                final durText = mins >= 60 ? '$mins phút ($hrs giờ)' : '$mins phút';
                return LineTooltipItem(
                  '${pt.label}\n$durText · ${pt.sessionCount} buổi',
                  const TextStyle(
                    color: Colors.white,
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                  ),
                );
              }).toList(),
            ),
          ),
          titlesData: FlTitlesData(
            topTitles: const AxisTitles(
              sideTitles: SideTitles(showTitles: false),
            ),
            rightTitles: const AxisTitles(
              sideTitles: SideTitles(showTitles: false),
            ),
            leftTitles: AxisTitles(
              sideTitles: SideTitles(
                showTitles: true,
                reservedSize: 38,
                getTitlesWidget: (v, _) => Text(
                  '${v.round()}p',
                  style: const TextStyle(
                    fontSize: 10,
                    color: AppColors.textSecondary,
                  ),
                ),
              ),
            ),
            bottomTitles: AxisTitles(
              sideTitles: SideTitles(
                showTitles: true,
                interval: 1,
                getTitlesWidget: (v, _) {
                  final i = v.toInt();
                  if (i < 0 || i >= points.length) return const SizedBox.shrink();
                  if (i % labelStep != 0 && i != points.length - 1) {
                    return const SizedBox.shrink();
                  }
                  return Padding(
                    padding: const EdgeInsets.only(top: 6),
                    child: Text(
                      points[i].label,
                      style: const TextStyle(
                        fontSize: 10,
                        color: AppColors.textSecondary,
                      ),
                    ),
                  );
                },
              ),
            ),
          ),
          lineBarsData: [
            LineChartBarData(
              isCurved: true,
              preventCurveOverShooting: true,
              color: AppColors.primary,
              barWidth: 3,
              dotData: const FlDotData(show: true),
              belowBarData: BarAreaData(
                show: true,
                color: AppColors.primary.withValues(alpha: 0.12),
              ),
              spots: List.generate(
                points.length,
                (i) => FlSpot(i.toDouble(), points[i].value),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class WorkoutTypeDonutChart extends StatelessWidget {
  final List<WorkoutTypeSlice> slices;

  const WorkoutTypeDonutChart({super.key, required this.slices});

  static const List<Color> _palette = [
    AppColors.primary,
    AppColors.secondary,
    AppColors.info,
    AppColors.warning,
    AppColors.textSecondary,
  ];

  @override
  Widget build(BuildContext context) {
    if (slices.isEmpty) {
      return const Padding(
        padding: EdgeInsets.symmetric(vertical: 12),
        child: Text(
          'Chưa có buổi tập hoàn thành để phân bổ loại hình.',
          style: TextStyle(fontSize: 13, color: AppColors.textSecondary),
        ),
      );
    }

    return LayoutBuilder(
      builder: (context, constraints) {
        final isNarrow = constraints.maxWidth < 340;
        final chart = SizedBox(
          width: 140,
          height: 140,
          child: PieChart(
            PieChartData(
              centerSpaceRadius: 34,
              sectionsSpace: 2,
              sections: List.generate(slices.length, (i) {
                final s = slices[i];
                final color = _palette[i % _palette.length];
                return PieChartSectionData(
                  value: s.count.toDouble(),
                  color: color,
                  radius: 30,
                  title: '${s.percentage.round()}%',
                  titleStyle: const TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w700,
                    color: Colors.white,
                  ),
                );
              }),
            ),
          ),
        );

        final legend = Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: List.generate(slices.length, (i) {
            final s = slices[i];
            final color = _palette[i % _palette.length];
            return Padding(
              padding: const EdgeInsets.symmetric(vertical: 4),
              child: Row(
                children: [
                  Container(
                    width: 10,
                    height: 10,
                    decoration: BoxDecoration(
                      color: color,
                      shape: BoxShape.circle,
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      s.type,
                      style: const TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                  Text(
                    '${s.count} buổi (${s.percentage.toStringAsFixed(0)}%)',
                    style: const TextStyle(
                      fontSize: 12,
                      color: AppColors.textSecondary,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ],
              ),
            );
          }),
        );

        if (isNarrow) {
          return Column(
            children: [
              Center(child: chart),
              const SizedBox(height: AppSpacing.md),
              legend,
            ],
          );
        }

        return Row(
          children: [
            chart,
            const SizedBox(width: AppSpacing.lg),
            Expanded(child: legend),
          ],
        );
      },
    );
  }
}

class VolumeBarChart extends StatelessWidget {
  final List<TimeBucketValue> points;

  const VolumeBarChart({super.key, required this.points});

  @override
  Widget build(BuildContext context) {
    final maxVol = points.fold<double>(0.0, (m, p) => p.value > m ? p.value : m);
    if (maxVol <= 0) {
      return const Padding(
        padding: EdgeInsets.symmetric(vertical: 12),
        child: Text(
          'Chưa có dữ liệu volume tạ. Hoàn thành các hiệp Strength có mức tạ để xem biểu đồ.',
          style: TextStyle(fontSize: 13, color: AppColors.textSecondary),
        ),
      );
    }

    final labelStep = points.length <= 6 ? 1 : (points.length / 4).ceil();

    return SizedBox(
      height: 190,
      child: BarChart(
        BarChartData(
          maxY: (maxVol * 1.2).clamp(10.0, 10000000.0),
          gridData: const FlGridData(show: true, drawVerticalLine: false),
          borderData: FlBorderData(show: false),
          barTouchData: BarTouchData(
            touchTooltipData: BarTouchTooltipData(
              getTooltipItem: (group, groupIndex, rod, rodIndex) {
                final pt = points[group.x];
                return BarTooltipItem(
                  '${pt.label}\n${pt.value.toStringAsFixed(0)} kg',
                  const TextStyle(
                    color: Colors.white,
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                  ),
                );
              },
            ),
          ),
          titlesData: FlTitlesData(
            topTitles: const AxisTitles(
              sideTitles: SideTitles(showTitles: false),
            ),
            rightTitles: const AxisTitles(
              sideTitles: SideTitles(showTitles: false),
            ),
            leftTitles: AxisTitles(
              sideTitles: SideTitles(
                showTitles: true,
                reservedSize: 44,
                getTitlesWidget: (v, _) => Text(
                  v >= 1000 ? '${(v / 1000).toStringAsFixed(1)}k' : '${v.round()}',
                  style: const TextStyle(
                    fontSize: 10,
                    color: AppColors.textSecondary,
                  ),
                ),
              ),
            ),
            bottomTitles: AxisTitles(
              sideTitles: SideTitles(
                showTitles: true,
                getTitlesWidget: (v, _) {
                  final i = v.toInt();
                  if (i < 0 || i >= points.length) return const SizedBox.shrink();
                  if (i % labelStep != 0 && i != points.length - 1) {
                    return const SizedBox.shrink();
                  }
                  return Padding(
                    padding: const EdgeInsets.only(top: 6),
                    child: Text(
                      points[i].label,
                      style: const TextStyle(
                        fontSize: 10,
                        color: AppColors.textSecondary,
                      ),
                    ),
                  );
                },
              ),
            ),
          ),
          barGroups: List.generate(
            points.length,
            (i) => BarChartGroupData(
              x: i,
              barRods: [
                BarChartRodData(
                  toY: points[i].value,
                  color: AppColors.secondary,
                  width: points.length > 8 ? 10 : 20,
                  borderRadius: BorderRadius.circular(5),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class MetricTrendLineChart extends StatelessWidget {
  final List<HealthMetric> points;
  final String unit;
  final Color color;

  const MetricTrendLineChart({
    super.key,
    required this.points,
    required this.unit,
    this.color = AppColors.primary,
  });

  @override
  Widget build(BuildContext context) {
    final minVal = points.map((e) => e.value).reduce((a, b) => a < b ? a : b);
    final maxVal = points.map((e) => e.value).reduce((a, b) => a > b ? a : b);
    final padding = (maxVal - minVal) < 1 ? 1.5 : (maxVal - minVal) * 0.2;
    final labelStep = points.length <= 5 ? 1 : (points.length / 4).ceil();

    return SizedBox(
      height: 195,
      child: LineChart(
        LineChartData(
          minX: 0,
          maxX: (points.length - 1).toDouble(),
          minY: minVal - padding,
          maxY: maxVal + padding,
          gridData: const FlGridData(show: true, drawVerticalLine: false),
          borderData: FlBorderData(show: false),
          lineTouchData: LineTouchData(
            touchTooltipData: LineTouchTooltipData(
              getTooltipItems: (spots) => spots.map((spot) {
                final m = points[spot.x.toInt()];
                final vn = DateTimeUtils.toVietnamWallClock(m.recordedAt);
                return LineTooltipItem(
                  '${vn.day}/${vn.month}/${vn.year}\n${m.value.toStringAsFixed(1)} $unit',
                  const TextStyle(
                    color: Colors.white,
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                  ),
                );
              }).toList(),
            ),
          ),
          titlesData: FlTitlesData(
            topTitles: const AxisTitles(
              sideTitles: SideTitles(showTitles: false),
            ),
            rightTitles: const AxisTitles(
              sideTitles: SideTitles(showTitles: false),
            ),
            leftTitles: AxisTitles(
              sideTitles: SideTitles(
                showTitles: true,
                reservedSize: 40,
                getTitlesWidget: (v, _) => Text(
                  v.toStringAsFixed(0),
                  style: const TextStyle(
                    fontSize: 10,
                    color: AppColors.textSecondary,
                  ),
                ),
              ),
            ),
            bottomTitles: AxisTitles(
              sideTitles: SideTitles(
                showTitles: true,
                interval: 1,
                getTitlesWidget: (v, _) {
                  final i = v.toInt();
                  if (i < 0 || i >= points.length) return const SizedBox.shrink();
                  if (i % labelStep != 0 && i != points.length - 1) {
                    return const SizedBox.shrink();
                  }
                  final vn = DateTimeUtils.toVietnamWallClock(points[i].recordedAt);
                  return Padding(
                    padding: const EdgeInsets.only(top: 6),
                    child: Text(
                      '${vn.day}/${vn.month}',
                      style: const TextStyle(
                        fontSize: 10,
                        color: AppColors.textSecondary,
                      ),
                    ),
                  );
                },
              ),
            ),
          ),
          lineBarsData: [
            LineChartBarData(
              isCurved: true,
              preventCurveOverShooting: true,
              color: color,
              barWidth: 3,
              dotData: const FlDotData(show: true),
              spots: List.generate(
                points.length,
                (i) => FlSpot(i.toDouble(), points[i].value),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class SleepDurationBarChart extends StatelessWidget {
  final List<SleepRecord> records;

  const SleepDurationBarChart({super.key, required this.records});

  @override
  Widget build(BuildContext context) {
    if (records.isEmpty) {
      return const Padding(
        padding: EdgeInsets.symmetric(vertical: 12),
        child: Text(
          'Chưa có dữ liệu giấc ngủ do bạn ghi nhận trong 7 ngày qua.',
          style: TextStyle(fontSize: 13, color: AppColors.textSecondary),
        ),
      );
    }

    final maxHours = records
        .map((r) => r.durationMinutes / 60.0)
        .reduce((a, b) => a > b ? a : b);

    return SizedBox(
      height: 185,
      child: BarChart(
        BarChartData(
          maxY: (maxHours + 1.5).clamp(8.0, 14.0),
          gridData: const FlGridData(show: true, drawVerticalLine: false),
          borderData: FlBorderData(show: false),
          barTouchData: BarTouchData(
            touchTooltipData: BarTouchTooltipData(
              getTooltipItem: (group, groupIndex, rod, rodIndex) {
                final r = records[group.x];
                final hrs = (r.durationMinutes / 60.0).toStringAsFixed(1);
                return BarTooltipItem(
                  '${r.date}\n$hrs giờ · Chất lượng ${r.quality}/5',
                  const TextStyle(
                    color: Colors.white,
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                  ),
                );
              },
            ),
          ),
          titlesData: FlTitlesData(
            topTitles: const AxisTitles(
              sideTitles: SideTitles(showTitles: false),
            ),
            rightTitles: const AxisTitles(
              sideTitles: SideTitles(showTitles: false),
            ),
            leftTitles: AxisTitles(
              sideTitles: SideTitles(
                showTitles: true,
                reservedSize: 32,
                getTitlesWidget: (v, _) => Text(
                  '${v.round()}g',
                  style: const TextStyle(
                    fontSize: 10,
                    color: AppColors.textSecondary,
                  ),
                ),
              ),
            ),
            bottomTitles: AxisTitles(
              sideTitles: SideTitles(
                showTitles: true,
                getTitlesWidget: (v, _) {
                  final i = v.toInt();
                  if (i < 0 || i >= records.length) return const SizedBox.shrink();
                  final parts = records[i].date.split('-');
                  final label = parts.length == 3 ? '${parts[2]}/${parts[1]}' : records[i].date;
                  return Padding(
                    padding: const EdgeInsets.only(top: 6),
                    child: Text(
                      label,
                      style: const TextStyle(
                        fontSize: 10,
                        color: AppColors.textSecondary,
                      ),
                    ),
                  );
                },
              ),
            ),
          ),
          barGroups: List.generate(
            records.length,
            (i) => BarChartGroupData(
              x: i,
              barRods: [
                BarChartRodData(
                  toY: records[i].durationMinutes / 60.0,
                  color: AppColors.info,
                  width: 18,
                  borderRadius: BorderRadius.circular(5),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
