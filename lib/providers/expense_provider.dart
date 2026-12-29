import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../models/goal.dart';
import '../models/insights.dart';
import '../models/recurring.dart';
import '../models/transaction.dart';

enum TimePeriod { weekly, monthly, annual }

const Map<String, String> kCurrencies = {
  'Rs': 'Sri Lankan Rupee',
  '\$': 'US Dollar',
  '€': 'Euro',
  '£': 'British Pound',
  '₹': 'Indian Rupee',
  'A\$': 'Australian Dollar',
};

/// Income/expense totals for one point on the chart.
class ChartBucket {
  final String label;
  final double income;
  final double expense;
  const ChartBucket(this.label, this.income, this.expense);
}

class ExpenseProvider with ChangeNotifier {
  ExpenseProvider(this._prefs, {DateTime Function()? clock})
      : _clock = clock ?? DateTime.now {
    _load();
  }

  static const _txKey = 'transactions_v1';
  static const _nameKey = 'user_name';
  static const _currencyKey = 'currency';
  static const _budgetsKey = 'budgets_v1';
  static const _hideKey = 'hide_amounts';
  static const _recurringKey = 'recurring_v1';
  static const _onboardedKey = 'onboarded';
  static const _goalsKey = 'goals_v1';
  static const _customKey = 'custom_categories_v1';

  final SharedPreferences _prefs;
  final DateTime Function() _clock;

  List<AppTransaction> _transactions = [];
  TimePeriod _selectedPeriod = TimePeriod.monthly;
  String _userName = '';
  String _currency = 'Rs';
  Map<TransactionCategory, double> _budgets = {};
  List<RecurringRule> _rules = [];
  List<SavingsGoal> _goals = [];
  List<CustomCategory> _custom = [];

  // ---------- state ----------

  /// All transactions, newest first.
  List<AppTransaction> get transactions => List.unmodifiable(_transactions);
  TimePeriod get selectedPeriod => _selectedPeriod;
  String get userName => _userName;
  String get currency => _currency;

  /// Privacy mode: amounts show as dots.
  bool get hideAmounts => _prefs.getBool(_hideKey) ?? false;

  Future<void> setHideAmounts(bool on) async {
    await _prefs.setBool(_hideKey, on);
    notifyListeners();
  }

  /// Monthly spending limits by expense category.
  Map<TransactionCategory, double> get budgets => Map.unmodifiable(_budgets);

  /// Forecast, budget status and tips for the current calendar month.
  InsightsReport get insights => InsightsReport.compute(
        transactions: _transactions,
        budgets: _budgets,
        now: _clock(),
        fmt: money,
      );

  void _load() {
    _userName = _prefs.getString(_nameKey) ?? '';
    _currency = _prefs.getString(_currencyKey) ?? 'Rs';
    try {
      final b = _prefs.getString(_budgetsKey);
      if (b != null) {
        _budgets = {
          for (final e in (jsonDecode(b) as Map<String, dynamic>).entries)
            TransactionCategory.values.byName(e.key): (e.value as num).toDouble(),
        };
      }
    } catch (e) {
      debugPrint('Could not read budgets: $e');
    }
    try {
      final r = _prefs.getString(_recurringKey);
      if (r != null) {
        _rules = (jsonDecode(r) as List).map(RecurringRule.tryFromJson).whereType<RecurringRule>().toList();
      }
    } catch (e) {
      debugPrint('Could not read repeating payments: $e');
    }
    try {
      final g = _prefs.getString(_goalsKey);
      if (g != null) {
        _goals = (jsonDecode(g) as List).map(SavingsGoal.tryFromJson).whereType<SavingsGoal>().toList();
      }
    } catch (e) {
      debugPrint('Could not read goals: $e');
    }
    try {
      final c = _prefs.getString(_customKey);
      if (c != null) {
        _custom = (jsonDecode(c) as List).map(CustomCategory.tryFromJson).whereType<CustomCategory>().toList();
      }
    } catch (e) {
      debugPrint('Could not read custom categories: $e');
    }
    final raw = _prefs.getString(_txKey);
    if (raw != null) {
      try {
        _transactions = (jsonDecode(raw) as List)
            .map(AppTransaction.tryFromJson)
            .whereType<AppTransaction>()
            .toList();
        _sort();
      } catch (e) {
        debugPrint('Could not read saved transactions: $e');
      }
    }
    _generateRecurring();
  }

  void _sort() => _transactions.sort((a, b) => b.date.compareTo(a.date));

  Future<void> _saveTransactions() => _prefs.setString(
      _txKey, jsonEncode(_transactions.map((t) => t.toJson()).toList()));

  // ---------- changes ----------

  void setPeriod(TimePeriod period) {
    _selectedPeriod = period;
    notifyListeners();
  }

  Future<void> addTransaction(AppTransaction tx) async {
    _transactions.add(tx);
    _sort();
    notifyListeners();
    await _saveTransactions();
  }

  Future<void> deleteTransaction(String id) async {
    _transactions.removeWhere((t) => t.id == id);
    notifyListeners();
    await _saveTransactions();
  }

  Future<void> updateTransaction(AppTransaction tx) async {
    final i = _transactions.indexWhere((t) => t.id == tx.id);
    if (i < 0) return;
    _transactions[i] = tx;
    _sort();
    notifyListeners();
    await _saveTransactions();
  }

  // ---------- repeating payments ----------

  List<RecurringRule> get recurringRules => List.unmodifiable(_rules);

  Future<void> addRecurring(RecurringRule rule) async {
    _rules.add(rule);
    notifyListeners();
    await _saveRules();
  }

  /// Stops a rule. Transactions it already made stay.
  Future<void> removeRecurring(String id) async {
    _rules.removeWhere((r) => r.id == id);
    notifyListeners();
    await _saveRules();
  }

  Future<void> _saveRules() => _prefs.setString(_recurringKey, jsonEncode(_rules.map((r) => r.toJson()).toList()));

  /// Creates the transactions for every repeating payment that came due since
  /// last time (catches up if the app was closed for months). Returns how many.
  int _generateRecurring() {
    final today = _today;
    final nowIndex = RecurringRule.monthIndex(today);
    var created = 0;
    for (var i = 0; i < _rules.length; i++) {
      var rule = _rules[i];
      // At most 36 months of catch-up, so a bad value can't flood the list.
      for (var m = rule.lastMonth + 1; m <= nowIndex && m <= rule.lastMonth + 36; m++) {
        final due = rule.dueIn(m);
        if (due.isAfter(today)) break;
        final id = 'r_${rule.id}_$m';
        if (!_transactions.any((t) => t.id == id)) {
          _transactions.add(AppTransaction(
            id: id,
            title: rule.title,
            amount: rule.amount,
            date: due,
            type: rule.category.type,
            category: rule.category,
            recurringId: rule.id,
            customLabel: rule.customLabel,
            customIcon: rule.customIcon,
          ));
          created++;
        }
        rule = rule.withLastMonth(m);
      }
      _rules[i] = rule;
    }
    if (created > 0) {
      _sort();
      _saveTransactions();
    }
    _saveRules();
    return created;
  }

  /// Call when the app comes back to the front.
  int processRecurring() {
    final n = _generateRecurring();
    if (n > 0) notifyListeners();
    return n;
  }

  // ---------- savings goals ----------

  List<SavingsGoal> get goals => List.unmodifiable(_goals);

  Future<void> _saveGoals() => _prefs.setString(_goalsKey, jsonEncode(_goals.map((g) => g.toJson()).toList()));

  Future<void> addGoal(String name, double target) async {
    final n = name.trim();
    if (n.isEmpty || target <= 0 || target.isNaN || target.isInfinite) return;
    _goals.add(SavingsGoal(id: 'g${_clock().microsecondsSinceEpoch}', name: n, target: double.parse(target.toStringAsFixed(2))));
    notifyListeners();
    await _saveGoals();
  }

  /// Puts money towards a goal and records it as a Savings transaction, so
  /// the balance on Home stays honest. Returns the updated goal, or null if
  /// the goal or amount is invalid.
  Future<SavingsGoal?> contributeToGoal(String goalId, double amount) async {
    final i = _goals.indexWhere((g) => g.id == goalId);
    if (i < 0 || amount <= 0 || amount.isNaN || amount.isInfinite) return null;
    final clean = double.parse(amount.toStringAsFixed(2));
    final goal = _goals[i].withSaved(double.parse((_goals[i].saved + clean).toStringAsFixed(2)));
    _goals[i] = goal;
    final now = _clock();
    _transactions.add(AppTransaction(
      id: 'gc_${goal.id}_${now.microsecondsSinceEpoch}',
      title: 'Saving for ${goal.name}',
      amount: clean,
      date: now,
      type: TransactionType.savings,
      category: TransactionCategory.savings,
    ));
    _sort();
    notifyListeners();
    await Future.wait([_saveGoals(), _saveTransactions()]);
    return goal;
  }

  /// Removes the goal. The savings transactions you made for it stay.
  Future<void> deleteGoal(String id) async {
    _goals.removeWhere((g) => g.id == id);
    notifyListeners();
    await _saveGoals();
  }

  // ---------- custom categories ----------

  List<CustomCategory> get customCategories => List.unmodifiable(_custom);

  List<CustomCategory> customFor(TransactionType type) => _custom.where((c) => c.type == type).toList();

  Future<void> _saveCustom() => _prefs.setString(_customKey, jsonEncode(_custom.map((c) => c.toJson()).toList()));

  /// Returns the new category, or null if the name is empty or already used
  /// (by a built-in or one of yours) for that type.
  Future<CustomCategory?> addCustomCategory(String name, TransactionType type, int iconIndex) async {
    final n = name.trim();
    if (n.isEmpty || n.length > 24) return null;
    final lower = n.toLowerCase();
    final taken = TransactionCategory.forType(type).any((c) => c.label.toLowerCase() == lower) ||
        _custom.any((c) => c.type == type && c.name.toLowerCase() == lower);
    if (taken) return null;
    final cat = CustomCategory(name: n, type: type, iconIndex: iconIndex);
    _custom.add(cat);
    notifyListeners();
    await _saveCustom();
    return cat;
  }

  /// Existing transactions keep their label; it just stops being offered.
  Future<void> removeCustomCategory(CustomCategory c) async {
    _custom.removeWhere((x) => x.type == c.type && x.name == c.name);
    notifyListeners();
    await _saveCustom();
  }

  // ---------- backup & restore ----------

  static const _backupApp = 'pennyfox';

  /// Everything the app knows, as text you can keep anywhere.
  String toBackupJson() => const JsonEncoder.withIndent('  ').convert({
        'app': _backupApp,
        'version': 1,
        'exportedAt': _clock().toIso8601String(),
        'name': _userName,
        'currency': _currency,
        'budgets': {for (final e in _budgets.entries) e.key.name: e.value},
        'recurring': _rules.map((r) => r.toJson()).toList(),
        'goals': _goals.map((g) => g.toJson()).toList(),
        'customCategories': _custom.map((c) => c.toJson()).toList(),
        'transactions': _transactions.map((t) => t.toJson()).toList(),
      });

  /// Replaces all data with a backup. Throws [FormatException] if the text is
  /// not a valid backup, and changes nothing in that case. Returns the number
  /// of transactions restored.
  Future<int> restoreFromBackup(String text) async {
    final Map<String, dynamic> data;
    try {
      final decoded = jsonDecode(text.trim());
      if (decoded is! Map<String, dynamic> || decoded['app'] != _backupApp || decoded['transactions'] is! List) {
        throw const FormatException('not a backup');
      }
      data = decoded;
    } on FormatException {
      throw const FormatException('That does not look like a Pennyfox backup.');
    }

    final rawTx = data['transactions'] as List;
    final txs = rawTx.map(AppTransaction.tryFromJson).whereType<AppTransaction>().toList();
    if (rawTx.isNotEmpty && txs.isEmpty) {
      throw const FormatException('No readable transactions in that backup.');
    }
    final rules = ((data['recurring'] as List?) ?? const []).map(RecurringRule.tryFromJson).whereType<RecurringRule>().toList();
    final goals = ((data['goals'] as List?) ?? const []).map(SavingsGoal.tryFromJson).whereType<SavingsGoal>().toList();
    final custom = ((data['customCategories'] as List?) ?? const []).map(CustomCategory.tryFromJson).whereType<CustomCategory>().toList();
    final budgets = <TransactionCategory, double>{};
    try {
      for (final e in ((data['budgets'] as Map?) ?? const {}).entries) {
        final c = TransactionCategory.values.byName(e.key as String);
        final v = (e.value as num).toDouble();
        if (v > 0 && c.type == TransactionType.expense) budgets[c] = v;
      }
    } catch (_) {
      // Ignore unreadable budgets rather than refusing the whole backup.
    }

    _transactions = txs;
    _sort();
    _rules = rules;
    _goals = goals;
    _custom = custom;
    _budgets = budgets;
    final name = data['name'];
    if (name is String) _userName = name.trim();
    final cur = data['currency'];
    if (cur is String && kCurrencies.containsKey(cur)) _currency = cur;
    notifyListeners();
    await Future.wait([
      _saveTransactions(),
      _saveRules(),
      _saveGoals(),
      _saveCustom(),
      _prefs.setString(_budgetsKey, jsonEncode({for (final e in _budgets.entries) e.key.name: e.value})),
      _prefs.setString(_nameKey, _userName),
      _prefs.setString(_currencyKey, _currency),
      _prefs.setBool(_onboardedKey, true),
    ]);
    return txs.length;
  }

  // ---------- first run ----------

  /// People who already have data skip the welcome tour.
  bool get needsOnboarding =>
      !(_prefs.getBool(_onboardedKey) ?? false) && _transactions.isEmpty && _userName.isEmpty;

  Future<void> completeOnboarding({String? name, String? currency}) async {
    if (name != null) await setUserName(name);
    if (currency != null) await setCurrency(currency);
    await _prefs.setBool(_onboardedKey, true);
    notifyListeners();
  }

  Future<void> clearAll() async {
    _transactions.clear();
    _budgets.clear();
    await _prefs.remove(_budgetsKey);
    _rules.clear();
    await _prefs.remove(_recurringKey);
    _goals.clear();
    await _prefs.remove(_goalsKey);
    _custom.clear();
    await _prefs.remove(_customKey);
    notifyListeners();
    await _saveTransactions();
  }

  /// Set a monthly limit for an expense category. null or 0 removes it.
  Future<void> setBudget(TransactionCategory category, double? limit) async {
    if (limit == null || limit <= 0) {
      _budgets.remove(category);
    } else {
      _budgets[category] = double.parse(limit.toStringAsFixed(2));
    }
    notifyListeners();
    await _prefs.setString(_budgetsKey, jsonEncode({for (final e in _budgets.entries) e.key.name: e.value}));
  }

  Future<void> setUserName(String name) async {
    _userName = name.trim();
    notifyListeners();
    await _prefs.setString(_nameKey, _userName);
  }

  Future<void> setCurrency(String symbol) async {
    _currency = symbol;
    notifyListeners();
    await _prefs.setString(_currencyKey, symbol);
  }

  // ---------- formatting ----------

  String money(double amount) => hideAmounts
      ? '$_currency ••••'
      :
      NumberFormat.currency(symbol: '$_currency ', decimalDigits: 2).format(amount);

  // ---------- periods (calendar based) ----------

  DateTime get _today {
    final n = _clock();
    return DateTime(n.year, n.month, n.day);
  }

  /// Start (inclusive) of the selected period: this week (Mon), month or year.
  DateTime get periodStart {
    final t = _today;
    switch (_selectedPeriod) {
      case TimePeriod.weekly:
        return t.subtract(Duration(days: t.weekday - 1));
      case TimePeriod.monthly:
        return DateTime(t.year, t.month);
      case TimePeriod.annual:
        return DateTime(t.year);
    }
  }

  /// End (exclusive) of the selected period.
  DateTime get periodEnd {
    final s = periodStart;
    switch (_selectedPeriod) {
      case TimePeriod.weekly:
        return DateTime(s.year, s.month, s.day + 7);
      case TimePeriod.monthly:
        return DateTime(s.year, s.month + 1);
      case TimePeriod.annual:
        return DateTime(s.year + 1);
    }
  }

  String get periodLabel {
    final s = periodStart;
    switch (_selectedPeriod) {
      case TimePeriod.weekly:
        final e = periodEnd.subtract(const Duration(days: 1));
        return '${DateFormat('d MMM').format(s)} – ${DateFormat('d MMM').format(e)}';
      case TimePeriod.monthly:
        return DateFormat('MMMM yyyy').format(s);
      case TimePeriod.annual:
        return '${s.year}';
    }
  }

  List<AppTransaction> get periodTransactions {
    final s = periodStart, e = periodEnd;
    return _transactions
        .where((t) => !t.date.isBefore(s) && t.date.isBefore(e))
        .toList();
  }

  double _sum(TransactionType type) => periodTransactions
      .where((t) => t.type == type)
      .fold(0.0, (a, t) => a + t.amount);

  double get totalIncome => _sum(TransactionType.income);
  double get totalExpense => _sum(TransactionType.expense);
  double get totalSavings => _sum(TransactionType.savings);

  /// Cash left over this period: earned − spent − moved to savings.
  double get balance => totalIncome - totalExpense - totalSavings;

  // ---------- chart data ----------

  List<ChartBucket> get chartBuckets {
    final s = periodStart;
    late int count;
    late int Function(DateTime) indexOf;
    late String Function(int) label;
    switch (_selectedPeriod) {
      case TimePeriod.weekly:
        count = 7;
        indexOf = (d) => d.weekday - 1;
        label = (i) => DateFormat('E').format(s.add(Duration(days: i)));
      case TimePeriod.monthly:
        count = DateUtils.getDaysInMonth(s.year, s.month);
        indexOf = (d) => d.day - 1;
        label = (i) => '${i + 1}';
      case TimePeriod.annual:
        count = 12;
        indexOf = (d) => d.month - 1;
        label = (i) => DateFormat('MMM').format(DateTime(s.year, i + 1));
    }
    final income = List<double>.filled(count, 0);
    final expense = List<double>.filled(count, 0);
    for (final t in periodTransactions) {
      final i = indexOf(t.date);
      if (t.type == TransactionType.income) income[i] += t.amount;
      if (t.type == TransactionType.expense) expense[i] += t.amount;
    }
    return List.generate(count, (i) => ChartBucket(label(i), income[i], expense[i]));
  }

  /// Expense total per category for the selected period, largest first.
  /// Spending per category name (your own categories get their own slice).
  List<MapEntry<String, double>> get expenseByCategory {
    final map = <String, double>{};
    for (final t in periodTransactions.where((t) => t.type == TransactionType.expense)) {
      map[t.categoryLabel] = (map[t.categoryLabel] ?? 0) + t.amount;
    }
    return map.entries.toList()..sort((a, b) => b.value.compareTo(a.value));
  }

  // ---------- export ----------

  String toCsv() {
    String esc(String v) => '"${v.replaceAll('"', '""')}"';
    final rows = ['date,type,category,title,amount'];
    for (final t in _transactions) {
      rows.add([
        DateFormat('yyyy-MM-dd').format(t.date),
        t.type.name,
        t.categoryLabel,
        esc(t.title),
        t.amount.toStringAsFixed(2),
      ].join(','));
    }
    return rows.join('\n');
  }
}
