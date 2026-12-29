import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../models/insights.dart';
import '../providers/expense_provider.dart';
import '../screens/budgets_screen.dart';
import '../theme.dart';

Color _levelColor(InsightLevel l) => switch (l) {
      InsightLevel.warn => AppTheme.warning,
      InsightLevel.info => AppTheme.primary,
      InsightLevel.good => AppTheme.accent,
    };

/// Month-end forecast, budget progress and personalised tips.
class InsightsSection extends StatelessWidget {
  final ExpenseProvider provider;
  const InsightsSection({super.key, required this.provider});

  @override
  Widget build(BuildContext context) {
    final r = provider.insights;
    final card = Theme.of(context).cardColor;
    final muted = Theme.of(context).textTheme.bodyMedium;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text('Forecast & Tips', style: Theme.of(context).textTheme.titleLarge),
        const SizedBox(height: 4),
        Text('Based on ${DateFormat('MMMM').format(DateTime.now())} so far · estimates only', style: muted?.copyWith(fontSize: 12)),
        const SizedBox(height: 12),
        if (!r.hasData)
          _box(card, Text('Add a few transactions and the fox will predict your month-end and suggest ways to save.', style: muted))
        else ...[
          _box(
            card,
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(children: [
                  Expanded(child: _stat(context, 'Projected spend', provider.money(r.projectedSpend), AppTheme.expense)),
                  Expanded(
                    child: r.projectedBalance != null
                        ? _stat(context, 'Projected balance', provider.money(r.projectedBalance!), r.projectedBalance! < 0 ? AppTheme.expense : AppTheme.accent)
                        : _stat(context, 'Daily average', provider.money(r.dailyAverage), AppTheme.primary),
                  ),
                ]),
                const SizedBox(height: 12),
                ClipRRect(
                  borderRadius: BorderRadius.circular(8),
                  child: LinearProgressIndicator(value: r.daysElapsed / r.daysInMonth, minHeight: 6, color: AppTheme.primary, backgroundColor: AppTheme.primary.withAlpha(40)),
                ),
                const SizedBox(height: 6),
                Text(
                  'Day ${r.daysElapsed} of ${r.daysInMonth}${r.earlyEstimate ? ' · early estimate, will firm up as the month goes on' : ''}',
                  style: muted?.copyWith(fontSize: 12),
                ),
              ],
            ),
          ),
          if (r.tips.isNotEmpty) ...[
            const SizedBox(height: 12),
            _box(
              card,
              Column(children: [
                for (var i = 0; i < r.tips.length; i++) ...[
                  if (i > 0) const SizedBox(height: 14),
                  _tip(context, r.tips[i]),
                ],
              ]),
            ),
          ],
        ],
        const SizedBox(height: 24),
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text('Budgets', style: Theme.of(context).textTheme.titleLarge),
            TextButton(
              onPressed: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const BudgetsScreen())),
              child: Text(r.budgets.isEmpty ? 'Set budgets' : 'Manage', style: const TextStyle(color: AppTheme.primary)),
            ),
          ],
        ),
        const SizedBox(height: 8),
        if (r.budgets.isEmpty)
          _box(card, Text('Set monthly limits for categories like Food or Travel to get alerts before you overspend.', style: muted))
        else
          _box(
            card,
            Column(children: [
              for (var i = 0; i < r.budgets.length; i++) ...[
                if (i > 0) const SizedBox(height: 14),
                _budgetBar(context, r.budgets[i]),
              ],
            ]),
          ),
      ],
    );
  }

  Widget _box(Color color, Widget child) => Container(
        width: double.infinity,
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(color: color, borderRadius: BorderRadius.circular(20)),
        child: child,
      );

  Widget _stat(BuildContext context, String label, String value, Color color) => Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(label, style: Theme.of(context).textTheme.bodyMedium?.copyWith(fontSize: 12)),
          const SizedBox(height: 4),
          FittedBox(fit: BoxFit.scaleDown, child: Text(value, style: TextStyle(color: color, fontSize: 20, fontWeight: FontWeight.bold))),
        ],
      );

  Widget _tip(BuildContext context, Insight tip) {
    final c = _levelColor(tip.level);
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          padding: const EdgeInsets.all(8),
          decoration: BoxDecoration(color: c.withAlpha(30), shape: BoxShape.circle),
          child: Icon(tip.icon, color: c, size: 18),
        ),
        const SizedBox(width: 12),
        Expanded(child: Padding(padding: const EdgeInsets.only(top: 6), child: Text(tip.text, style: Theme.of(context).textTheme.bodyLarge?.copyWith(fontSize: 14)))),
      ],
    );
  }

  Widget _budgetBar(BuildContext context, BudgetStatus b) {
    final color = b.ratio >= 1 ? AppTheme.expense : (b.ratio >= 0.8 ? AppTheme.warning : AppTheme.accent);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(children: [
          Icon(b.category.icon, size: 18, color: AppTheme.primary),
          const SizedBox(width: 8),
          Expanded(child: Text(b.category.label, style: Theme.of(context).textTheme.bodyLarge?.copyWith(fontSize: 14))),
          Text('${provider.money(b.spent)} / ${provider.money(b.limit)}', style: Theme.of(context).textTheme.bodyMedium?.copyWith(fontSize: 12)),
        ]),
        const SizedBox(height: 8),
        ClipRRect(
          borderRadius: BorderRadius.circular(8),
          child: LinearProgressIndicator(value: b.ratio.clamp(0, 1).toDouble(), minHeight: 8, color: color, backgroundColor: color.withAlpha(40)),
        ),
      ],
    );
  }
}
