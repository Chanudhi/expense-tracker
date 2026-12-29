import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../providers/expense_provider.dart';
import '../providers/nav_controller.dart';
import '../theme.dart';
import '../widgets/anim.dart';
import '../widgets/dashboard_chart.dart';
import '../widgets/fox_mascot.dart';
import '../widgets/transaction_tile.dart';

class DashboardScreen extends StatelessWidget {
  const DashboardScreen({super.key});

  String _greeting(String name) {
    final h = DateTime.now().hour;
    final part = h < 12 ? 'Good morning' : (h < 18 ? 'Good afternoon' : 'Good evening');
    return name.isEmpty ? part : '$part, $name';
  }

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<ExpenseProvider>();
    final dark = Theme.of(context).brightness == Brightness.dark;
    final main = dark ? AppTheme.textMainDark : AppTheme.textMainLight;
    final recent = provider.transactions.take(5).toList();
    var i = 0;

    return Scaffold(
      backgroundColor: Colors.transparent,
      body: SafeArea(
        bottom: false,
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(20, 16, 20, 24),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              FadeSlideIn(
                index: i++,
                child: Row(children: [
                  Expanded(child: Text(_greeting(provider.userName), style: AppTheme.heading(main, 26, 600))),
                  IconButton(
                    tooltip: provider.hideAmounts ? 'Show amounts' : 'Hide amounts',
                    onPressed: () => provider.setHideAmounts(!provider.hideAmounts),
                    icon: AnimatedSwitcher(
                      duration: const Duration(milliseconds: 250),
                      child: Icon(provider.hideAmounts ? Icons.visibility_off_rounded : Icons.visibility_rounded, key: ValueKey(provider.hideAmounts), color: AppTheme.primary),
                    ),
                  ),
                ]),
              ),
              const SizedBox(height: 12),
              FadeSlideIn(index: i++, child: _FoxCard(provider: provider)),
              const SizedBox(height: 18),
              FadeSlideIn(index: i++, child: _PeriodSelector(provider: provider)),
              const SizedBox(height: 8),
              Center(child: Text(provider.periodLabel, style: Theme.of(context).textTheme.bodyMedium)),
              const SizedBox(height: 14),
              FadeSlideIn(index: i++, child: _BalanceCard(provider: provider)),
              const SizedBox(height: 14),
              FadeSlideIn(
                index: i++,
                child: Row(children: [
                  Expanded(child: _StatCard(title: 'Income', value: provider.totalIncome, provider: provider, icon: Icons.south_west_rounded, color: AppTheme.accent)),
                  const SizedBox(width: 10),
                  Expanded(child: _StatCard(title: 'Spent', value: provider.totalExpense, provider: provider, icon: Icons.north_east_rounded, color: AppTheme.expense)),
                  const SizedBox(width: 10),
                  Expanded(child: _StatCard(title: 'Saved', value: provider.totalSavings, provider: provider, icon: Icons.savings_rounded, color: AppTheme.savings)),
                ]),
              ),
              const SizedBox(height: 28),
              FadeSlideIn(index: i++, child: Text('Analytics', style: Theme.of(context).textTheme.titleLarge)),
              const SizedBox(height: 12),
              FadeSlideIn(
                index: i++,
                child: Container(
                  padding: const EdgeInsets.all(20),
                  decoration: AppTheme.soft(context, 28),
                  child: Column(
                    children: [
                      const FlowLineChart(),
                      const SizedBox(height: 8),
                      Row(mainAxisAlignment: MainAxisAlignment.center, children: [
                        _legend(context, AppTheme.accent, 'Income'),
                        const SizedBox(width: 16),
                        _legend(context, AppTheme.expense, 'Spent'),
                      ]),
                      const SizedBox(height: 28),
                      Text('Where it went', style: Theme.of(context).textTheme.titleLarge),
                      const SizedBox(height: 16),
                      const CategoryPieChart(),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 28),
              FadeSlideIn(
                index: i++,
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text('Recent', style: Theme.of(context).textTheme.titleLarge),
                    TextButton(onPressed: () => context.read<NavController>().go(NavController.activity), child: const Text('See all')),
                  ],
                ),
              ),
              if (recent.isEmpty)
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 24),
                  child: Center(child: Text('Nothing here yet. Tap Add to record your first transaction.', textAlign: TextAlign.center, style: Theme.of(context).textTheme.bodyMedium)),
                )
              else
                for (final tx in recent) ...[
                  FadeSlideIn(index: i++, child: TransactionTile(tx: tx)),
                  const SizedBox(height: 12),
                ],
            ],
          ),
        ),
      ),
    );
  }

  Widget _legend(BuildContext context, Color c, String t) => Row(children: [
        Container(width: 10, height: 10, decoration: BoxDecoration(color: c, shape: BoxShape.circle)),
        const SizedBox(width: 6),
        Text(t, style: Theme.of(context).textTheme.bodyMedium),
      ]);
}

class _PeriodSelector extends StatelessWidget {
  final ExpenseProvider provider;
  const _PeriodSelector({required this.provider});

  @override
  Widget build(BuildContext context) {
    final dark = Theme.of(context).brightness == Brightness.dark;
    const names = {TimePeriod.weekly: 'Week', TimePeriod.monthly: 'Month', TimePeriod.annual: 'Year'};
    return Container(
      padding: const EdgeInsets.all(5),
      decoration: AppTheme.soft(context, 30),
      child: Row(
        children: TimePeriod.values.map((period) {
          final selected = provider.selectedPeriod == period;
          return Expanded(
            child: Bounce(
              onTap: () => provider.setPeriod(period),
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 280),
                curve: Curves.easeOutBack,
                padding: const EdgeInsets.symmetric(vertical: 11),
                decoration: BoxDecoration(color: selected ? AppTheme.primary : Colors.transparent, borderRadius: BorderRadius.circular(24)),
                alignment: Alignment.center,
                child: Text(
                  names[period]!,
                  style: AppTheme.heading(selected ? Colors.white : (dark ? AppTheme.textSecondaryDark : AppTheme.textSecondaryLight), 15, selected ? 600 : 500),
                ),
              ),
            ),
          );
        }).toList(),
      ),
    );
  }
}

class _BalanceCard extends StatelessWidget {
  final ExpenseProvider provider;
  const _BalanceCard({required this.provider});

  @override
  Widget build(BuildContext context) {
    final negative = provider.balance < 0;
    return ClipRRect(
      borderRadius: BorderRadius.circular(30),
      child: Container(
        width: double.infinity,
        padding: const EdgeInsets.all(24),
        decoration: const BoxDecoration(
          gradient: LinearGradient(colors: [Color(0xFFFFA45C), Color(0xFFFF7A33)], begin: Alignment.topLeft, end: Alignment.bottomRight),
        ),
        child: Stack(
          clipBehavior: Clip.none,
          children: [
            Positioned(right: -30, top: -34, child: _bubble(120, 40)),
            Positioned(right: 40, bottom: -50, child: _bubble(90, 30)),
            Positioned(right: 18, bottom: 4, child: Icon(Icons.pets, size: 44, color: Colors.white.withAlpha(70))),
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('Balance this period', style: AppTheme.body(Colors.white.withAlpha(220), 15, 700)),
                const SizedBox(height: 6),
                FittedBox(
                  fit: BoxFit.scaleDown,
                  child: CountUpText(
                    value: provider.balance,
                    format: provider.money,
                    style: AppTheme.heading(negative ? const Color(0xFFFFE3E3) : Colors.white, 38, 700),
                  ),
                ),
                const SizedBox(height: 2),
                Text('income − spent − saved', style: AppTheme.body(Colors.white.withAlpha(170), 12, 600)),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _bubble(double size, int alpha) => Container(width: size, height: size, decoration: BoxDecoration(shape: BoxShape.circle, color: Colors.white.withAlpha(alpha)));
}

class _StatCard extends StatelessWidget {
  final String title;
  final double value;
  final ExpenseProvider provider;
  final IconData icon;
  final Color color;
  const _StatCard({required this.title, required this.value, required this.provider, required this.icon, required this.color});

  @override
  Widget build(BuildContext context) {
    final dark = Theme.of(context).brightness == Brightness.dark;
    final main = dark ? AppTheme.textMainDark : AppTheme.textMainLight;
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: AppTheme.soft(context, 24, color: Color.alphaBlend(color.withAlpha(dark ? 40 : 34), Theme.of(context).cardColor)),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(children: [
            Container(
              padding: const EdgeInsets.all(5),
              decoration: BoxDecoration(color: color.withAlpha(50), shape: BoxShape.circle),
              child: Icon(icon, color: color, size: 15),
            ),
            const SizedBox(width: 6),
            Text(title, style: Theme.of(context).textTheme.bodyMedium),
          ]),
          const SizedBox(height: 10),
          FittedBox(
            fit: BoxFit.scaleDown,
            alignment: Alignment.centerLeft,
            child: CountUpText(value: value, format: provider.money, style: AppTheme.heading(main, 16, 600)),
          ),
        ],
      ),
    );
  }
}

/// The fox greets you and reacts to how the period is going.
class _FoxCard extends StatelessWidget {
  final ExpenseProvider provider;
  const _FoxCard({required this.provider});

  (FoxMood, String) _message() {
    final name = provider.userName.isEmpty ? '' : ' ${provider.userName}';
    final income = provider.totalIncome;
    final spent = provider.totalExpense;
    final word = switch (provider.selectedPeriod) {
      TimePeriod.weekly => 'week',
      TimePeriod.monthly => 'month',
      TimePeriod.annual => 'year',
    };
    if (provider.transactions.isEmpty) {
      return (FoxMood.happy, 'Hi$name! Tap Add to record your first transaction.');
    }
    final over = provider.insights.budgets.where((b) => b.ratio >= 1).toList();
    if (over.isNotEmpty) {
      return (FoxMood.worried, 'Oh no$name, your ${over.first.category.label} budget is used up this month.');
    }
    if (provider.balance < 0) {
      return (FoxMood.worried, 'Careful$name, you are over by ${provider.money(-provider.balance)} this $word.');
    }
    if (income > 0 && spent > income * 0.8) {
      return (FoxMood.worried, "You've already spent ${(spent / income * 100).round()}% of your income this $word.");
    }
    if (income == 0 && spent == 0) {
      return (FoxMood.happy, 'A fresh $word$name! Nothing recorded yet.');
    }
    return (FoxMood.happy, 'Nice$name! You still have ${provider.money(provider.balance)} this $word.');
  }

  @override
  Widget build(BuildContext context) {
    final (mood, text) = _message();
    final dark = Theme.of(context).brightness == Brightness.dark;
    final bubbleColor = Theme.of(context).cardColor;
    return Row(
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        FoxMascot(size: 124, mood: mood),
        Expanded(
          child: Stack(
            clipBehavior: Clip.none,
            children: [
              Container(
                margin: const EdgeInsets.only(left: 10),
                padding: const EdgeInsets.all(16),
                decoration: AppTheme.soft(context, 24),
                child: AnimatedSwitcher(
                  duration: const Duration(milliseconds: 350),
                  child: Text(text, key: ValueKey(text), style: AppTheme.body(dark ? AppTheme.textMainDark : AppTheme.textMainLight, 15, 700)),
                ),
              ),
              // little speech-bubble tail pointing at the fox
              Positioned(
                left: 4,
                top: 30,
                child: Transform.rotate(angle: 0.785, child: Container(width: 14, height: 14, color: bubbleColor)),
              ),
            ],
          ),
        ),
      ],
    );
  }
}
