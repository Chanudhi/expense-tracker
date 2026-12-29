import 'package:flutter/material.dart';

/// income  = money you earned
/// expense = money you spent
/// savings = money you moved into savings (neither earned nor spent)
enum TransactionType { income, expense, savings }

enum TransactionCategory {
  // income
  salary('Salary', TransactionType.income, Icons.work_outline),
  tuition('Tuition', TransactionType.income, Icons.school_outlined),
  otherIncome('Other income', TransactionType.income, Icons.add_card),
  // expense
  food('Food', TransactionType.expense, Icons.restaurant),
  travel('Travel', TransactionType.expense, Icons.directions_bus_outlined),
  rent('Rent', TransactionType.expense, Icons.home_outlined),
  loan('Loan', TransactionType.expense, Icons.account_balance_outlined),
  bills('Bills', TransactionType.expense, Icons.receipt_long_outlined),
  shopping('Shopping', TransactionType.expense, Icons.shopping_bag_outlined),
  other('Other', TransactionType.expense, Icons.more_horiz),
  // savings
  savings('Savings', TransactionType.savings, Icons.savings_outlined);

  const TransactionCategory(this.label, this.type, this.icon);

  final String label;
  final TransactionType type;
  final IconData icon;

  static List<TransactionCategory> forType(TransactionType type) =>
      values.where((c) => c.type == type).toList();
}

class AppTransaction {
  final String id;
  final String title;
  final double amount;
  final DateTime date;
  final TransactionType type;
  final TransactionCategory category;

  /// Optional free text ("lunch with Sam", "bus pass for March").
  final String note;

  /// Set when a repeating rule created this transaction.
  final String? recurringId;

  const AppTransaction({
    required this.id,
    required this.title,
    required this.amount,
    required this.date,
    required this.type,
    required this.category,
    this.note = '',
    this.recurringId,
  });

  AppTransaction copyWith({
    String? title,
    double? amount,
    DateTime? date,
    TransactionCategory? category,
    String? note,
  }) =>
      AppTransaction(
        id: id,
        title: title ?? this.title,
        amount: amount ?? this.amount,
        date: date ?? this.date,
        type: (category ?? this.category).type,
        category: category ?? this.category,
        note: note ?? this.note,
        recurringId: recurringId,
      );

  Map<String, dynamic> toJson() => {
        'id': id,
        'title': title,
        'amount': amount,
        'date': date.toIso8601String(),
        'type': type.name,
        'category': category.name,
        if (note.isNotEmpty) 'note': note,
        if (recurringId != null) 'recurringId': recurringId,
      };

  /// Returns null if the stored record is unreadable, so one bad record
  /// can't make the whole list disappear.
  static AppTransaction? tryFromJson(Object? raw) {
    try {
      final m = raw as Map<String, dynamic>;
      final category = TransactionCategory.values.byName(m['category'] as String);
      final amount = (m['amount'] as num).toDouble();
      if (amount.isNaN || amount.isInfinite) return null;
      return AppTransaction(
        id: m['id'] as String,
        title: m['title'] as String,
        amount: amount,
        date: DateTime.parse(m['date'] as String),
        type: category.type,
        category: category,
        note: (m['note'] as String?) ?? '',
        recurringId: m['recurringId'] as String?,
      );
    } catch (_) {
      return null;
    }
  }
}
