import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../providers/expense_provider.dart';
import '../theme.dart';
import '../models/transaction.dart';

class DashboardChart extends StatelessWidget {
  const DashboardChart({super.key});

  @override
  Widget build(BuildContext context) {
    final provider = Provider.of<ExpenseProvider>(context);
    final transactions = provider.transactions;
    final period = provider.selectedPeriod;

    // A simplified chart logic grouping by some period.
    // Real implementation would group properly by days/months based on period.
    return AspectRatio(
      aspectRatio: 1.5,
      child: BarChart(
        BarChartData(
          alignment: BarChartAlignment.spaceAround,
          maxY: _getMaxY(transactions, period),
          barTouchData: BarTouchData(enabled: false),
          titlesData: FlTitlesData(
            show: true,
            bottomTitles: AxisTitles(
              sideTitles: SideTitles(
                showTitles: true,
                getTitlesWidget: (value, meta) {
                  return Padding(
                    padding: const EdgeInsets.only(top: 8.0),
                    child: Text(
                      _getBottomTitle(value.toInt(), period),
                      style: TextStyle(color: AppTheme.textSecondary, fontSize: 12),
                    ),
                  );
                },
              ),
            ),
            leftTitles: AxisTitles(sideTitles: SideTitles(showTitles: false)),
            topTitles: AxisTitles(sideTitles: SideTitles(showTitles: false)),
            rightTitles: AxisTitles(sideTitles: SideTitles(showTitles: false)),
          ),
          gridData: FlGridData(show: false),
          borderData: FlBorderData(show: false),
          barGroups: _getBarGroups(transactions, period),
        ),
      ),
    );
  }

  double _getMaxY(List<AppTransaction> txs, TimePeriod period) {
    // simplified max finder
    return 10000;
  }

  String _getBottomTitle(int value, TimePeriod period) {
    if (period == TimePeriod.weekly) {
      final days = ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'];
      if (value >= 0 && value < 7) return days[value];
    } else if (period == TimePeriod.monthly) {
      if (value % 5 == 0) return 'Day $value';
    } else {
      final months = ['Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun', 'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec'];
      if (value >= 0 && value < 12) return months[value];
    }
    return '';
  }

  List<BarChartGroupData> _getBarGroups(List<AppTransaction> txs, TimePeriod period) {
    // Generate dummy bars for visualization
    int count = period == TimePeriod.weekly ? 7 : (period == TimePeriod.monthly ? 30 : 12);
    
    return List.generate(count, (index) {
      return BarChartGroupData(
        x: index,
        barRods: [
          BarChartRodData(
            toY: (index * 100 + 500).toDouble() % 4000 + 500,
            color: AppTheme.primary,
            width: 12,
            borderRadius: BorderRadius.circular(4),
          ),
          BarChartRodData(
            toY: (index * 50 + 200).toDouble() % 2000 + 200,
            color: AppTheme.expense,
            width: 12,
            borderRadius: BorderRadius.circular(4),
          ),
        ],
      );
    });
  }
}
