import 'package:expense_tracker/models/recurring.dart';
import 'package:expense_tracker/models/transaction.dart';
import 'package:expense_tracker/providers/expense_provider.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

AppTransaction tx(String id, double amt, DateTime d, {TransactionCategory c = TransactionCategory.food, String note = ''}) =>
    AppTransaction(id: id, title: c.label, amount: amt, date: d, type: c.type, category: c, note: note);

void main() {
  late DateTime now;
  late SharedPreferences prefs;
  ExpenseProvider make() => ExpenseProvider(prefs, clock: () => now);

  setUp(() async {
    now = DateTime(2026, 7, 15, 12);
    SharedPreferences.setMockInitialValues({});
    prefs = await SharedPreferences.getInstance();
  });

  test('editing changes amount, category, type, date and note, and survives restart', () async {
    final p = make();
    await p.addTransaction(tx('a', 100, DateTime(2026, 7, 10)));
    await p.updateTransaction(p.transactions.first.copyWith(
      amount: 250,
      category: TransactionCategory.salary, // food -> salary flips expense to income
      note: 'july pay',
      date: DateTime(2026, 7, 12),
    ));
    final t = make().transactions.single;
    expect(t.amount, 250);
    expect(t.type, TransactionType.income);
    expect(t.note, 'july pay');
    expect(t.date.day, 12);
    expect(p.totalIncome, 250);
    expect(p.totalExpense, 0);
  });

  test('editing an unknown id changes nothing', () async {
    final p = make();
    await p.addTransaction(tx('a', 100, now));
    await p.updateTransaction(tx('zzz', 5, now));
    expect(p.transactions.single.amount, 100);
  });

  test('old saved data without notes still loads', () async {
    SharedPreferences.setMockInitialValues({
      'transactions_v1': '[{"id":"1","title":"Old","amount":5.0,"date":"2026-07-01T00:00:00.000","type":"expense","category":"food"}]'
    });
    prefs = await SharedPreferences.getInstance();
    final t = make().transactions.single;
    expect(t.note, '');
    expect(t.recurringId, isNull);
  });

  test('a monthly rule adds each due month once, and not before its day', () async {
    final p = make();
    await p.addRecurring(RecurringRule(
        id: 'rent', title: 'Rent', amount: 15000, category: TransactionCategory.rent, day: 20, lastMonth: RecurringRule.monthIndex(DateTime(2026, 4, 20))));
    // Today is 15 July: May, June are due; July's 20th has not come yet.
    expect(p.processRecurring(), 2);
    expect(p.transactions.map((t) => t.date.month).toSet(), {5, 6});
    expect(p.processRecurring(), 0); // nothing twice

    now = DateTime(2026, 7, 20, 8);
    expect(p.processRecurring(), 1);
    expect(p.transactions.length, 3);
    expect(p.transactions.every((t) => t.recurringId == 'rent'), true);
  });

  test('day 31 falls back to the last day of short months', () {
    final r = RecurringRule(id: 'x', title: 't', amount: 1, category: TransactionCategory.bills, day: 31, lastMonth: 0);
    expect(r.dueIn(RecurringRule.monthIndex(DateTime(2026, 2, 1))).day, 28);
    expect(r.dueIn(RecurringRule.monthIndex(DateTime(2026, 4, 1))).day, 30);
    expect(r.dueIn(RecurringRule.monthIndex(DateTime(2028, 2, 1))).day, 29);
  });

  test('stopping a rule keeps past entries but adds no more; rules survive restart', () async {
    final p = make();
    await p.addRecurring(RecurringRule(
        id: 'r1', title: 'Bus pass', amount: 900, category: TransactionCategory.travel, day: 1, lastMonth: RecurringRule.monthIndex(DateTime(2026, 6, 1))));
    expect(make().recurringRules.length, 1);
    p.processRecurring();
    expect(p.transactions.length, 1); // July 1
    await p.removeRecurring('r1');
    now = DateTime(2026, 9, 5);
    p.processRecurring();
    expect(p.transactions.length, 1);
    expect(make().recurringRules, isEmpty);
  });

  test('backup round trip restores everything', () async {
    final p = make();
    await p.setUserName('Sam');
    await p.setCurrency('\$');
    await p.setBudget(TransactionCategory.food, 5000);
    await p.addTransaction(tx('a', 120.5, DateTime(2026, 7, 3), note: 'lunch "special"\nline 2'));
    await p.addRecurring(RecurringRule(
        id: 'r', title: 'Rent', amount: 1, category: TransactionCategory.rent, day: 1, lastMonth: RecurringRule.monthIndex(now)));
    final backup = p.toBackupJson();

    SharedPreferences.setMockInitialValues({});
    prefs = await SharedPreferences.getInstance();
    final q = make();
    expect(await q.restoreFromBackup(backup), 1);
    expect(q.userName, 'Sam');
    expect(q.currency, '\$');
    expect(q.budgets[TransactionCategory.food], 5000);
    expect(q.transactions.single.note, 'lunch "special"\nline 2');
    expect(q.recurringRules.length, 1);
    expect(make().transactions.length, 1); // persisted
  });

  test('a bad backup is refused and leaves data untouched', () async {
    final p = make();
    await p.addTransaction(tx('a', 10, now));
    for (final bad in ['', 'hello', '[]', '{"app":"other","transactions":[]}', '{"app":"pennyfox","transactions":[{"x":1}]}']) {
      await expectLater(p.restoreFromBackup(bad), throwsFormatException, reason: bad);
    }
    expect(p.transactions.length, 1);
  });

  test('onboarding shows once for new users, never for people with data', () async {
    final fresh = make();
    expect(fresh.needsOnboarding, true);
    await fresh.completeOnboarding(name: ' Sam ', currency: '\$');
    expect(fresh.needsOnboarding, false);
    expect(make().userName, 'Sam');
    expect(make().needsOnboarding, false);

    SharedPreferences.setMockInitialValues({});
    prefs = await SharedPreferences.getInstance();
    final existing = make();
    await existing.addTransaction(tx('a', 1, now));
    expect(make().needsOnboarding, false); // existing user, no tour
  });
}
