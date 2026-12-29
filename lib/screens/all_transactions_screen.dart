import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../models/transaction.dart';
import '../providers/expense_provider.dart';
import '../theme.dart';
import '../widgets/transaction_tile.dart';

class AllTransactionsScreen extends StatefulWidget {
  const AllTransactionsScreen({super.key});

  @override
  State<AllTransactionsScreen> createState() => _AllTransactionsScreenState();
}

class _AllTransactionsScreenState extends State<AllTransactionsScreen> {
  String _query = '';
  TransactionType? _type;

  @override
  Widget build(BuildContext context) {
    final all = context.watch<ExpenseProvider>().transactions;
    final q = _query.toLowerCase();
    final list = all.where((t) {
      if (_type != null && t.type != _type) return false;
      return q.isEmpty || t.title.toLowerCase().contains(q) || t.category.label.toLowerCase().contains(q) || t.note.toLowerCase().contains(q);
    }).toList();

    return Scaffold(
      backgroundColor: Colors.transparent,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        title: Text('All Transactions', style: Theme.of(context).textTheme.titleLarge),
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 20),
            child: TextField(
              onChanged: (v) => setState(() => _query = v),
              decoration: InputDecoration(
                hintText: 'Search title, note or category',
                prefixIcon: const Icon(Icons.search),
                filled: true,
                fillColor: Theme.of(context).cardColor,
                border: OutlineInputBorder(borderRadius: BorderRadius.circular(16), borderSide: BorderSide.none),
              ),
            ),
          ),
          const SizedBox(height: 12),
          SizedBox(
            height: 40,
            child: ListView(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(horizontal: 20),
              children: [
                _chip('All', null),
                _chip('Income', TransactionType.income),
                _chip('Expenses', TransactionType.expense),
                _chip('Savings', TransactionType.savings),
              ],
            ),
          ),
          const SizedBox(height: 12),
          Expanded(
            child: list.isEmpty
                ? Center(child: Text('No transactions found.', style: Theme.of(context).textTheme.bodyMedium))
                : ListView.separated(
                    padding: const EdgeInsets.fromLTRB(20, 0, 20, 24),
                    itemCount: list.length,
                    separatorBuilder: (_, _) => const SizedBox(height: 12),
                    itemBuilder: (_, i) => TransactionTile(tx: list[i]),
                  ),
          ),
        ],
      ),
    );
  }

  Widget _chip(String label, TransactionType? type) => Padding(
        padding: const EdgeInsets.only(right: 8),
        child: ChoiceChip(
          label: Text(label),
          selected: _type == type,
          selectedColor: AppTheme.primary,
          labelStyle: TextStyle(color: _type == type ? Colors.white : null),
          onSelected: (_) => setState(() => _type = type),
        ),
      );
}
