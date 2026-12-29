import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../models/transaction.dart';
import '../providers/expense_provider.dart';
import '../theme.dart';
import '../widgets/anim.dart';
import '../widgets/cute_popups.dart';
import '../widgets/fox_mascot.dart';
import '../widgets/transaction_tile.dart' show typeColor;

String _ordinal(int n) {
  if (n >= 11 && n <= 13) return '${n}th';
  return '$n${switch (n % 10) { 1 => 'st', 2 => 'nd', 3 => 'rd', _ => 'th' }}';
}

/// Everything set to repeat monthly, with a way to stop each one.
class RecurringScreen extends StatelessWidget {
  const RecurringScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final p = context.watch<ExpenseProvider>();
    final rules = p.recurringRules;
    final dark = Theme.of(context).brightness == Brightness.dark;
    final main = dark ? AppTheme.textMainDark : AppTheme.textMainLight;

    return Container(
      decoration: BoxDecoration(gradient: AppTheme.backgroundGradient(dark)),
      child: Scaffold(
        backgroundColor: Colors.transparent,
        appBar: AppBar(title: const Text('Repeating payments')),
        body: rules.isEmpty
            ? Center(
                child: Padding(
                  padding: const EdgeInsets.all(32),
                  child: Column(mainAxisSize: MainAxisSize.min, children: [
                    const FoxMascot(size: 120),
                    const SizedBox(height: 12),
                    Text('Nothing repeats yet', style: AppTheme.heading(main, 22, 600)),
                    const SizedBox(height: 8),
                    Text(
                      'When you add a transaction, switch on "Repeat every month" and rent, salary or a bus pass will log itself.',
                      textAlign: TextAlign.center,
                      style: Theme.of(context).textTheme.bodyMedium,
                    ),
                  ]),
                ),
              )
            : ListView.separated(
                padding: const EdgeInsets.fromLTRB(20, 8, 20, 32),
                itemCount: rules.length,
                separatorBuilder: (_, _) => const SizedBox(height: 12),
                itemBuilder: (_, i) {
                  final r = rules[i];
                  final color = typeColor(r.category.type);
                  return FadeSlideIn(
                    index: i,
                    child: Container(
                      padding: const EdgeInsets.all(16),
                      decoration: AppTheme.soft(context, 22),
                      child: Row(children: [
                        Container(
                          padding: const EdgeInsets.all(12),
                          decoration: BoxDecoration(color: color.withAlpha(25), shape: BoxShape.circle),
                          child: Icon(r.customLabel != null && r.customIcon != null ? kCategoryIcons[r.customIcon!.clamp(0, kCategoryIcons.length - 1)] : r.category.icon, color: color),
                        ),
                        const SizedBox(width: 16),
                        Expanded(
                          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                            Text(r.title, maxLines: 1, overflow: TextOverflow.ellipsis, style: Theme.of(context).textTheme.titleLarge?.copyWith(fontSize: 16)),
                            const SizedBox(height: 4),
                            Text('${p.money(r.amount)} on the ${_ordinal(r.day)} of every month', style: Theme.of(context).textTheme.bodyMedium),
                          ]),
                        ),
                        IconButton(
                          tooltip: 'Stop repeating',
                          icon: const Icon(Icons.stop_circle_outlined, color: AppTheme.expense),
                          onPressed: () async {
                            final ok = await showCuteConfirm(
                              context,
                              title: 'Stop repeating?',
                              message: '"${r.title}" will no longer be added each month. Past entries stay.',
                              confirmText: 'Stop it',
                              cancelText: 'Keep',
                              destructive: true,
                            );
                            if (ok) await p.removeRecurring(r.id);
                          },
                        ),
                      ]),
                    ),
                  );
                },
              ),
      ),
    );
  }
}
