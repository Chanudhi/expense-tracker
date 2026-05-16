
enum TransactionType { income, expense }
enum TransactionCategory { job, tuition, food, travel, loan, savings, other }

class AppTransaction {
  final String id;
  final String title;
  final double amount;
  final DateTime date;
  final TransactionType type;
  final TransactionCategory category;

  AppTransaction({
    required this.id,
    required this.title,
    required this.amount,
    required this.date,
    required this.type,
    required this.category,
  });
}
