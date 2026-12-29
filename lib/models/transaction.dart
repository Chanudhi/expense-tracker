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

/// Icons a custom category can use.
const List<IconData> kCategoryIcons = [
  Icons.coffee_outlined,
  Icons.fitness_center,
  Icons.pets_outlined,
  Icons.medical_services_outlined,
  Icons.movie_outlined,
  Icons.card_giftcard,
  Icons.flight_takeoff,
  Icons.phone_android,
  Icons.child_care,
  Icons.local_gas_station_outlined,
  Icons.menu_book_outlined,
  Icons.spa_outlined,
  Icons.volunteer_activism_outlined,
  Icons.sports_esports_outlined,
  Icons.build_outlined,
  Icons.star_outline_rounded,
];

/// A category you made yourself, e.g. "Coffee" or "Gym".
class CustomCategory {
  final String name;
  final TransactionType type;
  final int iconIndex;
  const CustomCategory({required this.name, required this.type, required this.iconIndex});

  IconData get icon => kCategoryIcons[iconIndex.clamp(0, kCategoryIcons.length - 1)];

  /// Totals, budgets and tips group these under the built-in "Other".
  TransactionCategory get base => switch (type) {
        TransactionType.income => TransactionCategory.otherIncome,
        TransactionType.expense => TransactionCategory.other,
        TransactionType.savings => TransactionCategory.savings,
      };

  Map<String, dynamic> toJson() => {'name': name, 'type': type.name, 'icon': iconIndex};

  static CustomCategory? tryFromJson(Object? raw) {
    try {
      final m = raw as Map<String, dynamic>;
      final name = (m['name'] as String).trim();
      if (name.isEmpty) return null;
      return CustomCategory(name: name, type: TransactionType.values.byName(m['type'] as String), iconIndex: (m['icon'] as int?) ?? 0);
    } catch (_) {
      return null;
    }
  }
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

  /// Set when the user picked one of their own categories. [category] is then
  /// the built-in "Other" of the same type, so totals still add up.
  final String? customLabel;
  final int? customIcon;

  const AppTransaction({
    required this.id,
    required this.title,
    required this.amount,
    required this.date,
    required this.type,
    required this.category,
    this.note = '',
    this.recurringId,
    this.customLabel,
    this.customIcon,
  });

  String get categoryLabel => customLabel ?? category.label;
  IconData get categoryIcon =>
      customLabel != null && customIcon != null ? kCategoryIcons[customIcon!.clamp(0, kCategoryIcons.length - 1)] : category.icon;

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
        // Choosing a built-in category replaces a custom one.
        customLabel: category == null ? customLabel : null,
        customIcon: category == null ? customIcon : null,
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
        if (customLabel != null) 'customLabel': customLabel,
        if (customIcon != null) 'customIcon': customIcon,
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
        customLabel: m['customLabel'] as String?,
        customIcon: m['customIcon'] as int?,
      );
    } catch (_) {
      return null;
    }
  }
}
