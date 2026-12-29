import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';
import '../models/transaction.dart';
import '../providers/expense_provider.dart';
import '../theme.dart';
import '../screens/add_transaction_screen.dart';
import 'cute_popups.dart';
import 'fox_mascot.dart';

Color typeColor(TransactionType t) => switch (t) {
      TransactionType.income => AppTheme.accent,
      TransactionType.expense => AppTheme.expense,
      TransactionType.savings => AppTheme.savings,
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
        showFoxSnack(context, 'Deleted "${tx.title}"', mood: FoxMood.worried, actionLabel: 'Undo', onAction: () => provider.addTransaction(tx));
      },
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          borderRadius: BorderRadius.circular(22),
          onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => AddTransactionScreen(editing: tx))),
          child: Ink(
            padding: const EdgeInsets.all(16),
            decoration: AppTheme.soft(context, 22),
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
                      Text(tx.title, maxLines: 1, overflow: TextOverflow.ellipsis, style: Theme.of(context).textTheme.titleLarge?.copyWith(fontSize: 16)),
                      const SizedBox(height: 4),
                      Row(children: [
                        if (tx.recurringId != null) ...[
                          const Icon(Icons.repeat_rounded, size: 14, color: AppTheme.primary),
                          const SizedBox(width: 4),
                        ],
                        Flexible(
                          child: Text('${tx.category.label} · ${DateFormat('d MMM').format(tx.date)}',
                              maxLines: 1, overflow: TextOverflow.ellipsis, style: Theme.of(context).textTheme.bodyMedium),
                        ),
                      ]),
                      if (tx.note.isNotEmpty) ...[
                        const SizedBox(height: 2),
                        Text(tx.note, maxLines: 1, overflow: TextOverflow.ellipsis, style: Theme.of(context).textTheme.bodyMedium?.copyWith(fontSize: 12, fontStyle: FontStyle.italic)),
                      ],
                    ],
                  ),
                ),
                const SizedBox(width: 8),
                Text('$sign${provider.money(tx.amount)}', style: Theme.of(context).textTheme.titleLarge?.copyWith(color: color, fontSize: 16)),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
