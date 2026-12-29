import 'package:expense_tracker/models/insights.dart';
import 'package:expense_tracker/models/transaction.dart';
import 'package:flutter_test/flutter_test.dart';

AppTransaction tx(String id, double amt, TransactionCategory c, DateTime d) =>
    AppTransaction(id: id, title: id, amount: amt, date: d, type: c.type, category: c);

InsightsReport report(List<AppTransaction> txs, Map<TransactionCategory, double> budgets, DateTime now) =>
    InsightsReport.compute(transactions: txs, budgets: budgets, now: now, fmt: (v) => v.toStringAsFixed(0));

void main() {
  rentTest();
  final now = DateTime(2026, 7, 15); // 31-day month, day 15

  test('projects month-end spend from the daily pace', () {
    final r = report([
      tx('inc', 5000, TransactionCategory.salary, DateTime(2026, 7, 1)),
      tx('food', 600, TransactionCategory.food, DateTime(2026, 7, 10)),
    ], {}, now);
    expect(r.projectedSpend, closeTo(600 / 15 * 31, 0.01)); // 1240
    expect(r.projectedBalance, closeTo(5000 - 1240, 0.01));
    expect(r.safePerDay, closeTo((5000 - 600) / 16, 0.01));
  });

  test('warns when a budget will run out before month-end', () {
    final r = report([
      tx('food', 600, TransactionCategory.food, DateTime(2026, 7, 10)),
    ], {TransactionCategory.food: 800}, now);
    final warn = r.tips.firstWhere((t) => t.level == InsightLevel.warn);
    expect(warn.text, contains('day 20')); // 800 / (600/15) = 20
    expect(r.anyOverBudget, false);
  });

  test('flags an exceeded budget and a negative forecast', () {
    final r = report([
      tx('inc', 1000, TransactionCategory.salary, DateTime(2026, 7, 1)),
      tx('food', 900, TransactionCategory.food, DateTime(2026, 7, 10)),
    ], {TransactionCategory.food: 500}, now);
    expect(r.anyOverBudget, true);
    expect(r.tips.first.text, contains('over budget'));
    expect(r.tips.any((t) => t.text.contains('short')), true);
  });

  test('ignores other months and handles empty data', () {
    final r = report([tx('old', 999, TransactionCategory.rent, DateTime(2026, 5, 3))], {}, now);
    expect(r.hasData, false);
    expect(r.tips, isEmpty);
  });

  test('does not make pace-based predictions in the first two days', () {
    final r = report([tx('food', 100, TransactionCategory.food, DateTime(2026, 7, 2))],
        {TransactionCategory.food: 120}, DateTime(2026, 7, 2));
    expect(r.tips.where((t) => t.text.contains('runs out')), isEmpty);
  });
}

void rentTest() {
  test('fixed costs like rent are not scaled up by the daily pace', () {
    final now = DateTime(2026, 7, 15);
    final r = InsightsReport.compute(
      transactions: [
        AppTransaction(id: 'r', title: 'r', amount: 1000, date: DateTime(2026, 7, 1), type: TransactionType.expense, category: TransactionCategory.rent),
        AppTransaction(id: 'f', title: 'f', amount: 150, date: DateTime(2026, 7, 5), type: TransactionType.expense, category: TransactionCategory.food),
      ],
      budgets: {},
      now: now,
      fmt: (v) => v.toStringAsFixed(0),
    );
    expect(r.projectedSpend, closeTo(1000 + 150 / 15 * 31, 0.01)); // 1310, not 2383
  });
}
