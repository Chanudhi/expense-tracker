import 'package:flutter/material.dart';
import 'transaction.dart';

enum InsightLevel { warn, info, good }

class Insight {
  final InsightLevel level;
  final IconData icon;
  final String text;
  const Insight(this.level, this.icon, this.text);
}

class BudgetStatus {
  final TransactionCategory category;
  final double limit;
  final double spent;
  const BudgetStatus(this.category, this.limit, this.spent);
  double get ratio => limit <= 0 ? 0 : spent / limit;
}

/// Forecast and tips for the *current calendar month*, computed from your
/// own transactions. Everything here is a simple estimate, not financial advice.
const _fixedCosts = {TransactionCategory.rent, TransactionCategory.loan, TransactionCategory.bills};

class InsightsReport {
  final double income, spent, saved;
  final int daysElapsed, daysInMonth;
  final double projectedSpend;

  /// Income so far − projected spend − saved. Null if no income recorded yet.
  final double? projectedBalance;

  /// What you can spend per remaining day and stay at or above zero.
  final double? safePerDay;
  final List<BudgetStatus> budgets;
  final List<Insight> tips;

  const InsightsReport({
    required this.income,
    required this.spent,
    required this.saved,
    required this.daysElapsed,
    required this.daysInMonth,
    required this.projectedSpend,
    required this.projectedBalance,
    required this.safePerDay,
    required this.budgets,
    required this.tips,
  });

  int get daysLeft => daysInMonth - daysElapsed;
  bool get hasData => income > 0 || spent > 0 || saved > 0;

  /// Too early in the month for the forecast to be trustworthy.
  bool get earlyEstimate => daysElapsed < 5;
  bool get anyOverBudget => budgets.any((b) => b.ratio >= 1);

  double get dailyAverage => daysElapsed == 0 ? 0 : spent / daysElapsed;

  static InsightsReport compute({
    required List<AppTransaction> transactions,
    required Map<TransactionCategory, double> budgets,
    required DateTime now,
    required String Function(double) fmt,
  }) {
    final dim = DateUtils.getDaysInMonth(now.year, now.month);
    final elapsed = now.day;
    final left = dim - elapsed;
    final prev = DateTime(now.year, now.month - 1);

    bool inMonth(AppTransaction t, int y, int m) => t.date.year == y && t.date.month == m;
    final thisMonth = transactions.where((t) => inMonth(t, now.year, now.month)).toList();
    final lastMonth = transactions.where((t) => inMonth(t, prev.year, prev.month)).toList();

    double sum(Iterable<AppTransaction> l, TransactionType type) =>
        l.where((t) => t.type == type).fold(0.0, (a, t) => a + t.amount);
    Map<TransactionCategory, double> byCat(Iterable<AppTransaction> l) {
      final m = <TransactionCategory, double>{};
      for (final t in l.where((t) => t.type == TransactionType.expense)) {
        m[t.category] = (m[t.category] ?? 0) + t.amount;
      }
      return m;
    }

    final income = sum(thisMonth, TransactionType.income);
    final spent = sum(thisMonth, TransactionType.expense);
    final saved = sum(thisMonth, TransactionType.savings);
    final lastSpent = sum(lastMonth, TransactionType.expense);
    final catNow = byCat(thisMonth);
    final catLast = byCat(lastMonth);

    // Fixed monthly costs (rent, loan, bills) are paid once, so they are not
    // scaled up by the daily pace; only everyday spending is.
    final fixedSpent = thisMonth
        .where((t) => t.type == TransactionType.expense && _fixedCosts.contains(t.category))
        .fold(0.0, (a, t) => a + t.amount);
    final projected = elapsed == 0 ? 0.0 : fixedSpent + (spent - fixedSpent) / elapsed * dim;
    final projectedBalance = income > 0 ? income - projected - saved : null;
    final remaining = income - spent - saved;
    final safePerDay = (income > 0 && left > 0 && remaining > 0) ? remaining / left : null;
    final trustPace = elapsed >= 3; // pace-based tips are noise on day 1-2

    final statuses = budgets.entries.map((e) => BudgetStatus(e.key, e.value, catNow[e.key] ?? 0)).toList()
      ..sort((a, b) => b.ratio.compareTo(a.ratio));

    final tips = <Insight>[];

    // --- budgets ---
    var budgetTips = 0;
    for (final b in statuses) {
      if (budgetTips >= 3) break;
      final name = b.category.label;
      if (b.ratio >= 1) {
        tips.add(Insight(InsightLevel.warn, Icons.error_outline,
            '$name is over budget by ${fmt(b.spent - b.limit)} (${fmt(b.spent)} of ${fmt(b.limit)}).'));
        budgetTips++;
      } else if (trustPace && b.spent > 0 && b.spent / elapsed * dim > b.limit) {
        final runOut = (b.limit / (b.spent / elapsed)).floor();
        tips.add(Insight(InsightLevel.warn, Icons.trending_up,
            'At this pace your $name budget runs out around day $runOut.'));
        budgetTips++;
      } else if (b.ratio >= 0.8) {
        tips.add(Insight(InsightLevel.warn, Icons.warning_amber_rounded,
            '$name is at ${(b.ratio * 100).round()}% of its budget.'));
        budgetTips++;
      }
    }

    // --- forecast ---
    if (projectedBalance != null && trustPace && projectedBalance < 0) {
      tips.add(Insight(InsightLevel.warn, Icons.show_chart,
          "At this pace you'll finish the month about ${fmt(-projectedBalance)} short."));
    } else if (income > 0 && remaining <= 0 && left > 0) {
      tips.add(Insight(InsightLevel.warn, Icons.block, "You've used all of this month's income with $left days to go."));
    } else if (safePerDay != null) {
      tips.add(Insight(InsightLevel.info, Icons.calendar_today_outlined,
          'You can spend about ${fmt(safePerDay)} a day for the next $left days and stay positive.'));
    }

    // --- compared with last month ---
    if (elapsed >= 7 && lastSpent > 0) {
      TransactionCategory? worst;
      var worstRise = 0.0;
      catNow.forEach((cat, v) {
        final last = catLast[cat] ?? 0;
        if (last <= 0 || _fixedCosts.contains(cat)) return;
        final rise = v / elapsed * dim / last - 1;
        if (rise > worstRise) {
          worstRise = rise;
          worst = cat;
        }
      });
      if (worst != null && worstRise >= 0.3) {
        tips.add(Insight(InsightLevel.warn, Icons.compare_arrows,
            '${worst!.label} is on track to be ${(worstRise * 100).round()}% higher than last month.'));
      } else if (projected < lastSpent * 0.9) {
        tips.add(Insight(InsightLevel.good, Icons.thumb_up_alt_outlined,
            "You're on track to spend ${fmt(lastSpent - projected)} less than last month."));
      }
    }

    // --- biggest category ---
    if (spent > 0 && catNow.isNotEmpty) {
      final top = catNow.entries.reduce((a, b) => a.value >= b.value ? a : b);
      tips.add(Insight(InsightLevel.info, top.key.icon,
          '${top.key.label} is your biggest expense this month (${(top.value / spent * 100).round()}%).'));
    }

    // --- savings ---
    if (income > 0) {
      final rate = saved / income;
      if (rate >= 0.2) {
        tips.add(Insight(InsightLevel.good, Icons.savings_outlined,
            "You've saved ${(rate * 100).round()}% of your income. Great habit!"));
      } else if (rate >= 0.1) {
        tips.add(Insight(InsightLevel.info, Icons.savings_outlined,
            "You've saved ${(rate * 100).round()}% of your income. Aiming for 20% would add ${fmt(income * 0.2 - saved)} more."));
      } else {
        tips.add(Insight(InsightLevel.info, Icons.savings_outlined,
            'Try putting 10% of your income (${fmt(income * 0.1)}) into savings as soon as you are paid.'));
      }
    }

    tips.sort((a, b) => a.level.index.compareTo(b.level.index));

    return InsightsReport(
      income: income,
      spent: spent,
      saved: saved,
      daysElapsed: elapsed,
      daysInMonth: dim,
      projectedSpend: projected,
      projectedBalance: projectedBalance,
      safePerDay: safePerDay,
      budgets: statuses,
      tips: tips.take(6).toList(),
    );
  }
}
