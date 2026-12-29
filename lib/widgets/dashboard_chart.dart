import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../providers/expense_provider.dart';
import '../theme.dart';

Color _categoryColor(int i) {
  const palette = [
    AppTheme.primary,
    AppTheme.accent,
    AppTheme.expense,
    AppTheme.warning,
    Color(0xFF3DB5FF),
    Color(0xFFFF8AD8),
    Color(0xFF9AE66E),
    Color(0xFFB0A4FF),
  ];
  return palette[i % palette.length];
}

class FlowLineChart extends StatelessWidget {
  const FlowLineChart({super.key});

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<ExpenseProvider>();
    final buckets = provider.chartBuckets;
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final gridColor = isDark ? Colors.white12 : Colors.black12;
    final textColor = isDark ? AppTheme.textSecondaryDark : AppTheme.textSecondaryLight;

    final peak = buckets.fold<double>(0, (m, b) => [m, b.income, b.expense].reduce((a, c) => a > c ? a : c));
    final maxY = peak <= 0 ? 100.0 : peak * 1.2;
    final labelEvery = switch (provider.selectedPeriod) {
      TimePeriod.weekly => 1,
      TimePeriod.monthly => 5,
      TimePeriod.annual => 2,
    };

    LineChartBarData line(List<double> ys, Color color) => LineChartBarData(
          spots: [for (var i = 0; i < ys.length; i++) FlSpot(i.toDouble(), ys[i])],
          isCurved: true,
          preventCurveOverShooting: true,
          color: color,
          barWidth: 3,
          isStrokeCapRound: true,
          dotData: const FlDotData(show: false),
          belowBarData: BarAreaData(show: true, color: color.withAlpha(40)),
        );

    String compact(double v) => v >= 1000 ? '${(v / 1000).toStringAsFixed(v % 1000 == 0 ? 0 : 1)}k' : v.toStringAsFixed(0);

    return AspectRatio(
      aspectRatio: 1.5,
      child: LineChart(
        LineChartData(
          minX: 0,
          maxX: (buckets.length - 1).toDouble(),
          minY: 0,
          maxY: maxY,
          gridData: FlGridData(
            drawVerticalLine: false,
            horizontalInterval: maxY / 4,
            getDrawingHorizontalLine: (_) => FlLine(color: gridColor, strokeWidth: 1),
          ),
          borderData: FlBorderData(show: false),
          titlesData: FlTitlesData(
            rightTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
            topTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
            bottomTitles: AxisTitles(
              sideTitles: SideTitles(
                showTitles: true,
                interval: labelEvery.toDouble(),
                getTitlesWidget: (value, meta) {
                  final i = value.toInt();
                  if (i < 0 || i >= buckets.length) return const SizedBox.shrink();
                  return Padding(
                    padding: const EdgeInsets.only(top: 8),
                    child: Text(buckets[i].label, style: TextStyle(color: textColor, fontSize: 10)),
                  );
                },
              ),
            ),
            leftTitles: AxisTitles(
              sideTitles: SideTitles(
                showTitles: true,
                reservedSize: 36,
                interval: maxY / 4,
                getTitlesWidget: (value, meta) => (value == meta.max || provider.hideAmounts)
                    ? const SizedBox.shrink()
                    : Text(compact(value), style: TextStyle(color: textColor, fontSize: 10)),
              ),
            ),
          ),
          lineTouchData: LineTouchData(
            touchTooltipData: LineTouchTooltipData(
              getTooltipItems: (spots) => spots
                  .map((s) => LineTooltipItem(
                        provider.money(s.y),
                        TextStyle(color: s.bar.color, fontWeight: FontWeight.bold, fontSize: 12),
                      ))
                  .toList(),
            ),
          ),
          lineBarsData: [
            line(buckets.map((b) => b.income).toList(), AppTheme.accent),
            line(buckets.map((b) => b.expense).toList(), AppTheme.expense),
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
    final provider = context.watch<ExpenseProvider>();
    final data = provider.expenseByCategory;
    final textColor = Theme.of(context).textTheme.bodyMedium?.color;

    if (data.isEmpty) {
      return Padding(
        padding: const EdgeInsets.symmetric(vertical: 24),
        child: Text('No expenses in this period yet.', style: Theme.of(context).textTheme.bodyMedium),
      );
    }

    final total = data.fold<double>(0, (a, e) => a + e.value);
    return Column(
      children: [
        AspectRatio(
          aspectRatio: 1.6,
          child: PieChart(
            PieChartData(
              sectionsSpace: 3,
              centerSpaceRadius: 40,
              sections: [
                for (var i = 0; i < data.length; i++)
                  PieChartSectionData(
                    color: _categoryColor(i),
                    value: data[i].value,
                    title: data[i].value / total >= 0.08 ? '${(data[i].value / total * 100).round()}%' : '',
                    radius: 50,
                    titleStyle: const TextStyle(fontSize: 12, fontWeight: FontWeight.bold, color: Colors.white),
                  ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 12),
        Wrap(
          spacing: 16,
          runSpacing: 8,
          children: [
            for (var i = 0; i < data.length; i++)
              Row(mainAxisSize: MainAxisSize.min, children: [
                Container(width: 10, height: 10, decoration: BoxDecoration(color: _categoryColor(i), shape: BoxShape.circle)),
                const SizedBox(width: 6),
                Text('${data[i].key.label} · ${provider.money(data[i].value)}',
                    style: TextStyle(color: textColor, fontSize: 12)),
              ]),
          ],
        ),
      ],
    );
  }
}
