import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';
import '../theme.dart';

class FlowLineChart extends StatelessWidget {
  const FlowLineChart({super.key});

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final gridColor = isDark ? Colors.white12 : Colors.black12;
    final textColor = isDark ? AppTheme.textSecondaryDark : AppTheme.textSecondaryLight;

    return AspectRatio(
      aspectRatio: 1.5,
      child: LineChart(
        LineChartData(
          gridData: FlGridData(
            show: true,
            drawVerticalLine: false,
            horizontalInterval: 1000,
            getDrawingHorizontalLine: (value) => FlLine(color: gridColor, strokeWidth: 1),
          ),
          titlesData: FlTitlesData(
            show: true,
            rightTitles: AxisTitles(sideTitles: SideTitles(showTitles: false)),
            topTitles: AxisTitles(sideTitles: SideTitles(showTitles: false)),
            bottomTitles: AxisTitles(
              sideTitles: SideTitles(
                showTitles: true,
                getTitlesWidget: (value, meta) {
                  return Padding(
                    padding: const EdgeInsets.only(top: 8.0),
                    child: Text(
                      'Day ${value.toInt()}',
                      style: TextStyle(color: textColor, fontSize: 10),
                    ),
                  );
                },
                interval: 2,
              ),
            ),
            leftTitles: AxisTitles(
              sideTitles: SideTitles(
                showTitles: true,
                getTitlesWidget: (value, meta) {
                  return Text(
                    '${(value / 1000).toInt()}k',
                    style: TextStyle(color: textColor, fontSize: 10),
                  );
                },
                interval: 1000,
                reservedSize: 30,
              ),
            ),
          ),
          borderData: FlBorderData(show: false),
          minX: 0,
          maxX: 6,
          minY: 0,
          maxY: 4000,
          lineBarsData: [
            LineChartBarData(
              spots: const [
                FlSpot(0, 1000),
                FlSpot(1, 1500),
                FlSpot(2, 1400),
                FlSpot(3, 3400),
                FlSpot(4, 2000),
                FlSpot(5, 2200),
                FlSpot(6, 3100),
              ],
              isCurved: true,
              color: AppTheme.accent,
              barWidth: 4,
              isStrokeCapRound: true,
              dotData: FlDotData(show: false),
              belowBarData: BarAreaData(
                show: true,
                color: AppTheme.accent.withAlpha(50),
              ),
            ),
            LineChartBarData(
              spots: const [
                FlSpot(0, 500),
                FlSpot(1, 1200),
                FlSpot(2, 1000),
                FlSpot(3, 2800),
                FlSpot(4, 1500),
                FlSpot(5, 1800),
                FlSpot(6, 2600),
              ],
              isCurved: true,
              color: AppTheme.expense,
              barWidth: 4,
              isStrokeCapRound: true,
              dotData: FlDotData(show: false),
              belowBarData: BarAreaData(
                show: true,
                color: AppTheme.expense.withAlpha(50),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class CategoryPieChart extends StatelessWidget {
  const CategoryPieChart({super.key});

  @override
  Widget build(BuildContext context) {
    return AspectRatio(
      aspectRatio: 1.5,
      child: PieChart(
        PieChartData(
          sectionsSpace: 4,
          centerSpaceRadius: 40,
          sections: [
            PieChartSectionData(
              color: AppTheme.primary,
              value: 40,
              title: 'Food',
              radius: 50,
              titleStyle: const TextStyle(fontSize: 12, fontWeight: FontWeight.bold, color: Colors.white),
            ),
            PieChartSectionData(
              color: AppTheme.accent,
              value: 30,
              title: 'Savings',
              radius: 50,
              titleStyle: const TextStyle(fontSize: 12, fontWeight: FontWeight.bold, color: Colors.white),
            ),
            PieChartSectionData(
              color: AppTheme.expense,
              value: 15,
              title: 'Loan',
              radius: 50,
              titleStyle: const TextStyle(fontSize: 12, fontWeight: FontWeight.bold, color: Colors.white),
            ),
            PieChartSectionData(
              color: AppTheme.warning,
              value: 15,
              title: 'Travel',
              radius: 50,
              titleStyle: const TextStyle(fontSize: 12, fontWeight: FontWeight.bold, color: Colors.white),
            ),
          ],
        ),
      ),
    );
  }
}
