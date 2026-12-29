import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import '../models/transaction.dart';
import '../providers/expense_provider.dart';
import '../theme.dart';

class BudgetsScreen extends StatelessWidget {
  const BudgetsScreen({super.key});

  Future<void> _edit(BuildContext context, ExpenseProvider p, TransactionCategory cat) async {
    final current = p.budgets[cat];
    final controller = TextEditingController(text: current == null ? '' : current.toStringAsFixed(current % 1 == 0 ? 0 : 2));
    final result = await showDialog<String>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text('${cat.label} budget'),
        content: TextField(
          controller: controller,
          autofocus: true,
          keyboardType: const TextInputType.numberWithOptions(decimal: true),
          inputFormatters: [FilteringTextInputFormatter.allow(RegExp(r'[0-9.,]'))],
          decoration: InputDecoration(labelText: 'Monthly limit (${p.currency})', helperText: 'Leave empty to remove'),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Cancel')),
          TextButton(onPressed: () => Navigator.pop(ctx, controller.text), child: const Text('Save')),
        ],
      ),
    );
    if (result != null) p.setBudget(cat, double.tryParse(result.trim().replaceAll(',', '.')));
  }

  @override
  Widget build(BuildContext context) {
    final p = context.watch<ExpenseProvider>();
    final report = p.insights;
    final spentBy = {for (final b in report.budgets) b.category: b.spent};
    // Spending in categories without a budget still shown for reference.
    final now = DateTime.now();
    final monthSpent = <TransactionCategory, double>{};
    for (final t in p.transactions.where((t) => t.type == TransactionType.expense && t.date.year == now.year && t.date.month == now.month)) {
      monthSpent[t.category] = (monthSpent[t.category] ?? 0) + t.amount;
    }

    return Scaffold(
      backgroundColor: Theme.of(context).scaffoldBackgroundColor,
      appBar: AppBar(backgroundColor: Colors.transparent, elevation: 0, title: Text('Monthly Budgets', style: Theme.of(context).textTheme.titleLarge)),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(20, 0, 20, 24),
        children: [
          Text('Set a limit per category. The fox warns you before you go over.', style: Theme.of(context).textTheme.bodyMedium),
          const SizedBox(height: 16),
          for (final cat in TransactionCategory.forType(TransactionType.expense)) ...[
            _BudgetRow(
              category: cat,
              limit: p.budgets[cat],
              spent: spentBy[cat] ?? monthSpent[cat] ?? 0,
              money: p.money,
              onTap: () => _edit(context, p, cat),
            ),
            const SizedBox(height: 12),
          ],
        ],
      ),
    );
  }
}

class _BudgetRow extends StatelessWidget {
  final TransactionCategory category;
  final double? limit;
  final double spent;
  final String Function(double) money;
  final VoidCallback onTap;
  const _BudgetRow({required this.category, required this.limit, required this.spent, required this.money, required this.onTap});

  @override
  Widget build(BuildContext context) {
    final ratio = limit == null ? 0.0 : spent / limit!;
    final color = ratio >= 1 ? AppTheme.expense : (ratio >= 0.8 ? AppTheme.warning : AppTheme.accent);
    return Material(
      color: Theme.of(context).cardColor,
      borderRadius: BorderRadius.circular(16),
      child: InkWell(
        borderRadius: BorderRadius.circular(16),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(children: [
                Icon(category.icon, color: AppTheme.primary, size: 22),
                const SizedBox(width: 12),
                Expanded(child: Text(category.label, style: Theme.of(context).textTheme.titleLarge?.copyWith(fontSize: 16))),
                Text(limit == null ? 'Set limit' : money(limit!), style: TextStyle(color: limit == null ? AppTheme.primary : null, fontWeight: FontWeight.w600)),
              ]),
              if (limit != null) ...[
                const SizedBox(height: 12),
                ClipRRect(
                  borderRadius: BorderRadius.circular(8),
                  child: LinearProgressIndicator(value: ratio.clamp(0, 1).toDouble(), minHeight: 8, color: color, backgroundColor: color.withAlpha(40)),
                ),
                const SizedBox(height: 6),
                Text('${money(spent)} spent this month · ${(ratio * 100).round()}%', style: Theme.of(context).textTheme.bodyMedium?.copyWith(fontSize: 12)),
              ] else if (spent > 0) ...[
                const SizedBox(height: 4),
                Text('${money(spent)} spent this month', style: Theme.of(context).textTheme.bodyMedium?.copyWith(fontSize: 12)),
              ],
            ],
          ),
        ),
      ),
    );
  }
}
