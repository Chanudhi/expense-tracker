import 'transaction.dart';

/// "Rent, 15,000, on the 1st of every month." Turns into real transactions as
/// each due date passes.
class RecurringRule {
  final String id;
  final String title;
  final double amount;
  final TransactionCategory category;

  /// Day of the month (1-31). Short months use their last day.
  final int day;

  /// The last month (as year*12+month) that already has its transaction.
  final int lastMonth;

  /// Custom category tag, if the original transaction used one.
  final String? customLabel;
  final int? customIcon;

  const RecurringRule({
    required this.id,
    required this.title,
    required this.amount,
    required this.category,
    required this.day,
    required this.lastMonth,
    this.customLabel,
    this.customIcon,
  });

  static int monthIndex(DateTime d) => d.year * 12 + (d.month - 1);

  RecurringRule withLastMonth(int m) =>
      RecurringRule(id: id, title: title, amount: amount, category: category, day: day, lastMonth: m, customLabel: customLabel, customIcon: customIcon);

  /// Due date inside month index [m].
  DateTime dueIn(int m) {
    final y = m ~/ 12, mo = m % 12 + 1;
    final last = DateTime(y, mo + 1, 0).day;
    return DateTime(y, mo, day > last ? last : day);
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'title': title,
        'amount': amount,
        'category': category.name,
        'day': day,
        'lastMonth': lastMonth,
        if (customLabel != null) 'customLabel': customLabel,
        if (customIcon != null) 'customIcon': customIcon,
      };

  static RecurringRule? tryFromJson(Object? raw) {
    try {
      final m = raw as Map<String, dynamic>;
      final amount = (m['amount'] as num).toDouble();
      final day = m['day'] as int;
      if (amount <= 0 || amount.isNaN || amount.isInfinite || day < 1 || day > 31) return null;
      return RecurringRule(
        id: m['id'] as String,
        title: m['title'] as String,
        amount: amount,
        category: TransactionCategory.values.byName(m['category'] as String),
        day: day,
        lastMonth: m['lastMonth'] as int,
        customLabel: m['customLabel'] as String?,
        customIcon: m['customIcon'] as int?,
      );
    } catch (_) {
      return null;
    }
  }
}
