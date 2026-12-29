import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../models/goal.dart';
import '../providers/expense_provider.dart';
import '../theme.dart';
import '../widgets/anim.dart';
import '../widgets/cute_popups.dart';
import '../widgets/fox_mascot.dart';

double? _parse(String? s) => s == null ? null : double.tryParse(s.trim().replaceAll(',', '.'));

/// Things you are saving up for, with progress.
class GoalsScreen extends StatelessWidget {
  const GoalsScreen({super.key});

  Future<void> _newGoal(BuildContext context) async {
    final p = context.read<ExpenseProvider>();
    final name = await showCuteInput(context,
        title: 'What are you saving for?', message: 'A phone, a trip, an emergency fund...', label: 'Goal name', capitalization: TextCapitalization.sentences, confirmText: 'Next');
    if (name == null || name.trim().isEmpty || !context.mounted) return;
    final raw = await showCuteInput(context, title: 'How much do you need?', label: 'Target (${p.currency})', numeric: true, confirmText: 'Create');
    final target = _parse(raw);
    if (!context.mounted) return;
    if (target == null || target <= 0) {
      if (raw != null) showFoxSnack(context, 'That target does not look right.', mood: FoxMood.worried);
      return;
    }
    await p.addGoal(name, target);
    if (context.mounted) showFoxSnack(context, 'Goal added. Let us get saving!');
  }

  Future<void> _addMoney(BuildContext context, SavingsGoal g) async {
    final p = context.read<ExpenseProvider>();
    final raw = await showCuteInput(context,
        title: 'Add to "${g.name}"', message: '${p.money(g.remaining)} to go.', label: 'Amount (${p.currency})', numeric: true, confirmText: 'Add');
    final amount = _parse(raw);
    if (!context.mounted) return;
    if (amount == null || amount <= 0) {
      if (raw != null) showFoxSnack(context, 'That amount does not look right.', mood: FoxMood.worried);
      return;
    }
    final wasReached = g.reached;
    final updated = await p.contributeToGoal(g.id, amount);
    if (!context.mounted || updated == null) return;
    if (updated.reached && !wasReached) {
      showFoxSnack(context, 'You did it! "${updated.name}" is fully saved!');
    } else {
      showFoxSnack(context, 'Nice! ${p.money(amount)} saved for ${updated.name}.');
    }
  }

  Future<void> _delete(BuildContext context, SavingsGoal g) async {
    final ok = await showCuteConfirm(context,
        title: 'Remove this goal?', message: '"${g.name}" will be removed. The savings you already logged stay in your history.', confirmText: 'Remove', cancelText: 'Keep', destructive: true);
    if (ok && context.mounted) await context.read<ExpenseProvider>().deleteGoal(g.id);
  }

  @override
  Widget build(BuildContext context) {
    final p = context.watch<ExpenseProvider>();
    final goals = p.goals;
    final dark = Theme.of(context).brightness == Brightness.dark;
    final main = dark ? AppTheme.textMainDark : AppTheme.textMainLight;

    return Container(
      decoration: BoxDecoration(gradient: AppTheme.backgroundGradient(dark)),
      child: Scaffold(
        backgroundColor: Colors.transparent,
        appBar: AppBar(title: const Text('Savings goals')),
        floatingActionButton: FloatingActionButton.extended(
          backgroundColor: AppTheme.primary,
          foregroundColor: Colors.white,
          onPressed: () => _newGoal(context),
          icon: const Icon(Icons.add_rounded),
          label: const Text('New goal'),
        ),
        body: goals.isEmpty
            ? Center(
                child: Padding(
                  padding: const EdgeInsets.all(32),
                  child: Column(mainAxisSize: MainAxisSize.min, children: [
                    const FoxMascot(size: 120),
                    const SizedBox(height: 12),
                    Text('No goals yet', style: AppTheme.heading(main, 22, 600)),
                    const SizedBox(height: 8),
                    Text('Pick something to save for and watch the bar fill up.', textAlign: TextAlign.center, style: Theme.of(context).textTheme.bodyMedium),
                  ]),
                ),
              )
            : ListView.separated(
                padding: const EdgeInsets.fromLTRB(20, 8, 20, 100),
                itemCount: goals.length,
                separatorBuilder: (_, _) => const SizedBox(height: 14),
                itemBuilder: (_, i) {
                  final g = goals[i];
                  return FadeSlideIn(
                    index: i,
                    child: Container(
                      padding: const EdgeInsets.all(18),
                      decoration: AppTheme.soft(context, 24),
                      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                        Row(children: [
                          Container(
                            padding: const EdgeInsets.all(10),
                            decoration: BoxDecoration(color: AppTheme.savings.withAlpha(30), shape: BoxShape.circle),
                            child: Icon(g.reached ? Icons.emoji_events_rounded : Icons.savings_outlined, color: AppTheme.savings),
                          ),
                          const SizedBox(width: 12),
                          Expanded(child: Text(g.name, maxLines: 1, overflow: TextOverflow.ellipsis, style: AppTheme.heading(main, 18, 600))),
                          IconButton(tooltip: 'Remove goal', icon: const Icon(Icons.delete_outline_rounded), onPressed: () => _delete(context, g)),
                        ]),
                        const SizedBox(height: 12),
                        ClipRRect(
                          borderRadius: BorderRadius.circular(8),
                          child: TweenAnimationBuilder<double>(
                            tween: Tween(begin: 0, end: g.progress),
                            duration: const Duration(milliseconds: 700),
                            curve: Curves.easeOutCubic,
                            builder: (_, v, _) => LinearProgressIndicator(
                              value: v,
                              minHeight: 12,
                              backgroundColor: AppTheme.savings.withAlpha(35),
                              valueColor: AlwaysStoppedAnimation(g.reached ? AppTheme.accent : AppTheme.savings),
                            ),
                          ),
                        ),
                        const SizedBox(height: 10),
                        Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
                          Text('${p.money(g.saved)} of ${p.money(g.target)}', style: Theme.of(context).textTheme.bodyMedium),
                          Text('${(g.progress * 100).round()}%', style: AppTheme.heading(g.reached ? AppTheme.accent : AppTheme.savings, 16, 600)),
                        ]),
                        const SizedBox(height: 12),
                        Align(
                          alignment: Alignment.centerRight,
                          child: FilledButton.tonalIcon(
                            onPressed: () => _addMoney(context, g),
                            icon: const Icon(Icons.add_rounded, size: 18),
                            label: Text(g.reached ? 'Add more' : 'Add money'),
                          ),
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
