import 'package:expense_tracker/models/transaction.dart';
import 'package:expense_tracker/providers/expense_provider.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

AppTransaction tx(String id, double amt, TransactionCategory c, DateTime d) =>
    AppTransaction(id: id, title: id, amount: amt, date: d, type: c.type, category: c);

void main() {
  // Wednesday 15 Jul 2026
  final now = DateTime(2026, 7, 15, 12);

  Future<ExpenseProvider> make() async {
    SharedPreferences.setMockInitialValues({});
    return ExpenseProvider(await SharedPreferences.getInstance(), clock: () => now);
  }

  test('calendar month totals, balance and ordering', () async {
    final p = await make();
    await p.addTransaction(tx('a', 5000, TransactionCategory.salary, DateTime(2026, 7, 1)));
    await p.addTransaction(tx('b', 300, TransactionCategory.food, DateTime(2026, 7, 14)));
    await p.addTransaction(tx('c', 1000, TransactionCategory.savings, DateTime(2026, 7, 10)));
    await p.addTransaction(tx('old', 999, TransactionCategory.rent, DateTime(2026, 6, 30)));

    expect(p.totalIncome, 5000);
    expect(p.totalExpense, 300);
    expect(p.totalSavings, 1000);
    expect(p.balance, 3700);
    expect(p.transactions.first.id, 'b'); // newest first
    expect(p.chartBuckets.length, 31);
  });

  test('weekly period starts on Monday', () async {
    final p = await make();
    p.setPeriod(TimePeriod.weekly);
    expect(p.periodStart, DateTime(2026, 7, 13));
    await p.addTransaction(tx('sun', 10, TransactionCategory.food, DateTime(2026, 7, 12)));
    await p.addTransaction(tx('mon', 20, TransactionCategory.food, DateTime(2026, 7, 13)));
    expect(p.totalExpense, 20);
  });

  test('data survives a restart', () async {
    SharedPreferences.setMockInitialValues({});
    final prefs = await SharedPreferences.getInstance();
    final p1 = ExpenseProvider(prefs, clock: () => now);
    await p1.addTransaction(tx('a', 42.5, TransactionCategory.food, DateTime(2026, 7, 2)));
    await p1.setUserName('Sam');

    final p2 = ExpenseProvider(prefs, clock: () => now);
    expect(p2.transactions.single.amount, 42.5);
    expect(p2.userName, 'Sam');
  });
}
