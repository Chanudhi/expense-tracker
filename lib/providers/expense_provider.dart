import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_core/firebase_core.dart';
import '../models/transaction.dart';

enum TimePeriod { weekly, monthly, annual }

class ExpenseProvider with ChangeNotifier {
  final List<AppTransaction> _transactions = [
    AppTransaction(id: '1', title: 'Salary', amount: 5000, date: DateTime.now().subtract(const Duration(days: 2)), type: TransactionType.income, category: TransactionCategory.job),
    AppTransaction(id: '2', title: 'Tuition Classes', amount: 800, date: DateTime.now().subtract(const Duration(days: 4)), type: TransactionType.income, category: TransactionCategory.tuition),
    AppTransaction(id: '3', title: 'Groceries', amount: 300, date: DateTime.now().subtract(const Duration(days: 1)), type: TransactionType.expense, category: TransactionCategory.food),
    AppTransaction(id: '4', title: 'Bus Pass', amount: 50, date: DateTime.now().subtract(const Duration(days: 3)), type: TransactionType.expense, category: TransactionCategory.travel),
    AppTransaction(id: '5', title: 'Student Loan', amount: 1200, date: DateTime.now().subtract(const Duration(days: 5)), type: TransactionType.expense, category: TransactionCategory.loan),
    AppTransaction(id: '6', title: 'Emergency Fund', amount: 1000, date: DateTime.now().subtract(const Duration(days: 10)), type: TransactionType.income, category: TransactionCategory.savings),
    AppTransaction(id: '7', title: 'Salary', amount: 5000, date: DateTime.now().subtract(const Duration(days: 35)), type: TransactionType.income, category: TransactionCategory.job),
    AppTransaction(id: '8', title: 'Rent', amount: 1500, date: DateTime.now().subtract(const Duration(days: 32)), type: TransactionType.expense, category: TransactionCategory.other),
  ];

  TimePeriod _selectedPeriod = TimePeriod.monthly;

  List<AppTransaction> get transactions => _transactions;
  TimePeriod get selectedPeriod => _selectedPeriod;

  void setPeriod(TimePeriod period) {
    _selectedPeriod = period;
    notifyListeners();
  }

  void addTransaction(AppTransaction tx) async {
    _transactions.add(tx);
    notifyListeners();
    
    try {
      if (Firebase.apps.isNotEmpty) {
        await FirebaseFirestore.instance.collection('transactions').doc(tx.id).set({
          'title': tx.title,
          'amount': tx.amount,
          'date': tx.date.toIso8601String(),
          'type': tx.type.name,
          'category': tx.category.name,
        });
      }
    } catch (e) {
      debugPrint('Failed to save to Firestore: $e');
    }
  }

  List<AppTransaction> get _filteredTransactions {
    final now = DateTime.now();
    return _transactions.where((tx) {
      if (_selectedPeriod == TimePeriod.weekly) {
        return now.difference(tx.date).inDays <= 7;
      } else if (_selectedPeriod == TimePeriod.monthly) {
        return now.difference(tx.date).inDays <= 30;
      } else {
        return now.difference(tx.date).inDays <= 365;
      }
    }).toList();
  }

  double get totalIncome {
    return _filteredTransactions
        .where((tx) => tx.type == TransactionType.income && tx.category != TransactionCategory.savings)
        .fold(0.0, (acc, tx) => acc + tx.amount);
  }

  double get totalExpense {
    return _filteredTransactions
        .where((tx) => tx.type == TransactionType.expense)
        .fold(0.0, (acc, tx) => acc + tx.amount);
  }

  double get totalSavings {
    return _filteredTransactions
        .where((tx) => tx.category == TransactionCategory.savings)
        .fold(0.0, (acc, tx) => acc + tx.amount);
  }
}
