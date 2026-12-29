import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';
import '../models/transaction.dart';
import '../providers/expense_provider.dart';
import '../theme.dart';

Color typeColor(TransactionType t) => switch (t) {
      TransactionType.income => AppTheme.accent,
      TransactionType.expense => AppTheme.expense,
      TransactionType.savings => AppTheme.primary,
    };

/// A transaction row. Swipe left to delete, with undo.
class TransactionTile extends StatelessWidget {
  final AppTransaction tx;
  const TransactionTile({super.key, required this.tx});

  @override
  Widget build(BuildContext context) {
    final provider = context.read<ExpenseProvider>();
    final color = typeColor(tx.type);
    final sign = switch (tx.type) {
      TransactionType.income => '+',
      TransactionType.expense => '-',
      TransactionType.savings => '→ ',
    };

    return Dismissible(
      key: ValueKey(tx.id),
      direction: DismissDirection.endToStart,
      background: Container(
        alignment: Alignment.centerRight,
        padding: const EdgeInsets.only(right: 24),
        decoration: BoxDecoration(
          color: AppTheme.expense,
          borderRadius: BorderRadius.circular(16),
        ),
        child: const Icon(Icons.delete_outline, color: Colors.white),
      ),
      onDismissed: (_) {
        provider.deleteTransaction(tx.id);
        ScaffoldMessenger.of(context)
          ..hideCurrentSnackBar()
          ..showSnackBar(SnackBar(
            content: Text('Deleted "${tx.title}"'),
            action: SnackBarAction(label: 'Undo', onPressed: () => provider.addTransaction(tx)),
          ));
      },
      child: Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: Theme.of(context).cardColor,
          borderRadius: BorderRadius.circular(16),
        ),
        child: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(color: color.withAlpha(25), shape: BoxShape.circle),
              child: Icon(tx.category.icon, color: color),
            ),
            const SizedBox(width: 16),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(tx.title,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: Theme.of(context).textTheme.titleLarge?.copyWith(fontSize: 16)),
                  const SizedBox(height: 4),
                  Text('${tx.category.label} · ${DateFormat('d MMM').format(tx.date)}',
                      style: Theme.of(context).textTheme.bodyMedium),
                ],
              ),
            ),
            const SizedBox(width: 8),
            Text(
              '$sign${provider.money(tx.amount)}',
              style: Theme.of(context).textTheme.titleLarge?.copyWith(color: color, fontSize: 16),
            ),
          ],
        ),
      ),
    );
  }
}
