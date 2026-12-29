import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../providers/expense_provider.dart';
import '../theme.dart';
import '../widgets/dashboard_chart.dart';
import '../widgets/fox_mascot.dart';
import '../widgets/insights_section.dart';
import '../widgets/transaction_tile.dart';
import 'all_transactions_screen.dart';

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
    final recent = provider.transactions.take(5).toList();

    return Scaffold(
      backgroundColor: Theme.of(context).scaffoldBackgroundColor,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        title: Text(_greeting(provider.userName), style: Theme.of(context).textTheme.titleLarge),
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.symmetric(horizontal: 20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _FoxCard(provider: provider),
              const SizedBox(height: 16),
              _PeriodSelector(provider: provider),
              const SizedBox(height: 8),
              Center(child: Text(provider.periodLabel, style: Theme.of(context).textTheme.bodyMedium)),
              const SizedBox(height: 16),
              _BalanceCard(provider: provider),
              const SizedBox(height: 16),
              Row(children: [
                Expanded(child: _StatCard(title: 'Income', amount: provider.money(provider.totalIncome), icon: Icons.arrow_downward_rounded, color: AppTheme.accent)),
                const SizedBox(width: 12),
                Expanded(child: _StatCard(title: 'Spent', amount: provider.money(provider.totalExpense), icon: Icons.arrow_upward_rounded, color: AppTheme.expense)),
                const SizedBox(width: 12),
                Expanded(child: _StatCard(title: 'Saved', amount: provider.money(provider.totalSavings), icon: Icons.savings_outlined, color: AppTheme.primary)),
              ]),
              const SizedBox(height: 30),
              InsightsSection(provider: provider),
              const SizedBox(height: 30),
              Text('Analytics', style: Theme.of(context).textTheme.titleLarge),
              const SizedBox(height: 16),
              Container(
                padding: const EdgeInsets.all(20),
                decoration: BoxDecoration(color: Theme.of(context).cardColor, borderRadius: BorderRadius.circular(24)),
                child: Column(
                  children: [
                    const FlowLineChart(),
                    const SizedBox(height: 8),
                    Row(mainAxisAlignment: MainAxisAlignment.center, children: [
                      _legend(context, AppTheme.accent, 'Income'),
                      const SizedBox(width: 16),
                      _legend(context, AppTheme.expense, 'Spent'),
                    ]),
                    const SizedBox(height: 30),
                    Text('Where it went', style: Theme.of(context).textTheme.titleLarge),
                    const SizedBox(height: 16),
                    const CategoryPieChart(),
                  ],
                ),
              ),
              const SizedBox(height: 30),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text('Recent Transactions', style: Theme.of(context).textTheme.titleLarge),
                  TextButton(
                    onPressed: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const AllTransactionsScreen())),
                    child: const Text('See All', style: TextStyle(color: AppTheme.primary)),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              if (recent.isEmpty)
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 24),
                  child: Center(child: Text('Nothing here yet. Tap Add to record your first transaction.', textAlign: TextAlign.center, style: Theme.of(context).textTheme.bodyMedium)),
                )
              else
                for (final tx in recent) ...[
                  TransactionTile(tx: tx),
                  const SizedBox(height: 12),
                ],
              const SizedBox(height: 30),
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
    final isDark = Theme.of(context).brightness == Brightness.dark;
    const names = {TimePeriod.weekly: 'THIS WEEK', TimePeriod.monthly: 'THIS MONTH', TimePeriod.annual: 'THIS YEAR'};
    return Container(
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(color: Theme.of(context).cardColor, borderRadius: BorderRadius.circular(16)),
      child: Row(
        children: TimePeriod.values.map((period) {
          final selected = provider.selectedPeriod == period;
          return Expanded(
            child: GestureDetector(
              onTap: () => provider.setPeriod(period),
              child: Container(
                padding: const EdgeInsets.symmetric(vertical: 12),
                decoration: BoxDecoration(color: selected ? AppTheme.primary : Colors.transparent, borderRadius: BorderRadius.circular(12)),
                alignment: Alignment.center,
                child: Text(
                  names[period]!,
                  style: TextStyle(
                    fontSize: 12,
                    color: selected ? Colors.white : (isDark ? AppTheme.textSecondaryDark : AppTheme.textSecondaryLight),
                    fontWeight: selected ? FontWeight.bold : FontWeight.normal,
                  ),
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
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        gradient: const LinearGradient(colors: [AppTheme.primary, Color(0xFF8E7BFF)], begin: Alignment.topLeft, end: Alignment.bottomRight),
        borderRadius: BorderRadius.circular(24),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text('Balance this period', style: TextStyle(color: Colors.white70)),
          const SizedBox(height: 8),
          FittedBox(
            fit: BoxFit.scaleDown,
            child: Text(provider.money(provider.balance),
                style: TextStyle(color: negative ? const Color(0xFFFFD0D0) : Colors.white, fontSize: 34, fontWeight: FontWeight.bold)),
          ),
          const SizedBox(height: 4),
          const Text('income − spent − saved', style: TextStyle(color: Colors.white54, fontSize: 12)),
        ],
      ),
    );
  }
}

class _StatCard extends StatelessWidget {
  final String title, amount;
  final IconData icon;
  final Color color;
  const _StatCard({required this.title, required this.amount, required this.icon, required this.color});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(color: Theme.of(context).cardColor, borderRadius: BorderRadius.circular(20)),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(children: [
            Icon(icon, color: color, size: 18),
            const SizedBox(width: 6),
            Text(title, style: Theme.of(context).textTheme.bodyMedium),
          ]),
          const SizedBox(height: 10),
          FittedBox(
            fit: BoxFit.scaleDown,
            alignment: Alignment.centerLeft,
            child: Text(amount, style: Theme.of(context).textTheme.displayLarge?.copyWith(fontSize: 16)),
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
    return Row(
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        FoxMascot(size: 120, mood: mood),
        const SizedBox(width: 8),
        Expanded(
          child: Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: Theme.of(context).cardColor,
              borderRadius: const BorderRadius.only(
                topLeft: Radius.circular(6),
                topRight: Radius.circular(20),
                bottomLeft: Radius.circular(20),
                bottomRight: Radius.circular(20),
              ),
            ),
            child: Text(text, style: Theme.of(context).textTheme.bodyLarge?.copyWith(fontSize: 15)),
          ),
        ),
      ],
    );
  }
}
