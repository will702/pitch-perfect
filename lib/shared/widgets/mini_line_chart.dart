import 'dart:math' as math;

import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';

class MiniLineChart extends StatelessWidget {
  const MiniLineChart({super.key, required this.title, required this.points, this.unit = ''});
  final String title;
  final List<FlSpot> points;
  final String unit;

  @override
  Widget build(BuildContext context) {
    final color = Theme.of(context).colorScheme.primary;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(title, style: Theme.of(context).textTheme.titleSmall),
        const SizedBox(height: 8),
        SizedBox(
          height: 140,
          child: points.length < 2
              ? const Center(child: Text('Not enough data'))
              : LineChart(
                  LineChartData(
                    gridData: FlGridData(
                      drawVerticalLine: false,
                      getDrawingHorizontalLine: (_) => FlLine(
                        color: Theme.of(context).colorScheme.outlineVariant,
                        strokeWidth: 1,
                      ),
                    ),
                    borderData: FlBorderData(show: false),
                    titlesData: FlTitlesData(
                      topTitles: const AxisTitles(),
                      rightTitles: const AxisTitles(),
                      leftTitles: const AxisTitles(
                        sideTitles: SideTitles(
                          showTitles: true,
                          reservedSize: 52,
                          minIncluded: false,
                          maxIncluded: false,
                        ),
                      ),
                      bottomTitles: AxisTitles(
                        sideTitles: SideTitles(
                          showTitles: true,
                          reservedSize: 30,
                          minIncluded: false,
                          maxIncluded: false,
                          interval: math.max(
                            1,
                            ((points.last.x - points.first.x) / 4).ceilToDouble(),
                          ),
                          getTitlesWidget: (seconds, _) => Text(
                            '${seconds.round()}s',
                            style: Theme.of(context).textTheme.labelSmall,
                          ),
                        ),
                      ),
                    ),
                    lineBarsData: [
                      LineChartBarData(
                        spots: points,
                        isCurved: false,
                        dotData: const FlDotData(show: false),
                        color: color,
                        barWidth: 2.5,
                      ),
                    ],
                  ),
                ),
        ),
      ],
    );
  }
}
