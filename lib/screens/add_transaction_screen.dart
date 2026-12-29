import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';
import 'package:iconsax/iconsax.dart';
import '../models/recurring.dart';
import '../providers/expense_provider.dart';
import '../providers/nav_controller.dart';
import '../theme.dart';
import '../models/transaction.dart';
import '../widgets/transaction_tile.dart' show typeColor;
import '../widgets/anim.dart';
import '../widgets/cute_popups.dart';
import '../widgets/fox_mascot.dart';

/// Adds a transaction, or edits [editing] when given (opened as its own page).
class AddTransactionScreen extends StatefulWidget {
  final AppTransaction? editing;
  const AddTransactionScreen({super.key, this.editing});

  @override
  State<AddTransactionScreen> createState() => _AddTransactionScreenState();
}

class _AddTransactionScreenState extends State<AddTransactionScreen> {
  final _titleController = TextEditingController();
  final _amountController = TextEditingController();
  final _noteController = TextEditingController();
  TransactionType _type = TransactionType.expense;
  TransactionCategory _category = TransactionCategory.food;
  DateTime _date = DateTime.now();
  bool _repeat = false;
  bool _saving = false;

  bool get _isEdit => widget.editing != null;

  @override
  void initState() {
    super.initState();
    final e = widget.editing;
    if (e != null) {
      _type = e.type;
      _category = e.category;
      _date = e.date;
      _titleController.text = e.title == e.category.label ? '' : e.title;
      _amountController.text = e.amount.toStringAsFixed(2);
      _noteController.text = e.note;
    }
  }

  @override
  void dispose() {
    _titleController.dispose();
    _amountController.dispose();
    _noteController.dispose();
    super.dispose();
  }

  void _snack(String msg, {FoxMood mood = FoxMood.happy}) => showFoxSnack(context, msg, mood: mood);

  Future<void> _pickDate() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: _date,
      firstDate: DateTime(2000),
      lastDate: DateTime.now(),
    );
    if (picked != null) setState(() => _date = picked);
  }

  Future<void> _submit() async {
    final amount = double.tryParse(_amountController.text.trim().replaceAll(',', '.'));
    if (amount == null || amount <= 0 || amount.isInfinite) {
      _snack('Hmm, that amount does not look right.', mood: FoxMood.worried);
      return;
    }
    final title = _titleController.text.trim();
    final note = _noteController.text.trim();
    final provider = context.read<ExpenseProvider>();
    final nav = context.read<NavController>();
    final category = _category;
    final cleanAmount = double.parse(amount.toStringAsFixed(2));
    final shown = provider.money(cleanAmount);
    final fixedTitle = title.isEmpty ? category.label : title; // title is optional

    setState(() => _saving = true);
    final editing = widget.editing;
    if (editing != null) {
      await Future.wait([
        provider.updateTransaction(AppTransaction(
          id: editing.id,
          title: fixedTitle,
          amount: cleanAmount,
          date: DateTime(_date.year, _date.month, _date.day, editing.date.hour, editing.date.minute),
          type: category.type,
          category: category,
          note: note,
          recurringId: editing.recurringId,
        )),
        Future.delayed(const Duration(milliseconds: 500)),
      ]);
      if (!mounted) return;
      Navigator.pop(context);
      showFoxSnack(context, 'Updated!');
      return;
    }

    final now = DateTime.now();
    final date = DateTime(_date.year, _date.month, _date.day, now.hour, now.minute);
    final repeated = _repeat;
    final ruleId = repeated ? 'u${now.microsecondsSinceEpoch}' : null;
    await Future.wait([
      provider.addTransaction(AppTransaction(
        id: now.microsecondsSinceEpoch.toString(),
        title: fixedTitle,
        amount: cleanAmount,
        date: date,
        type: _type,
        category: category,
        note: note,
        recurringId: ruleId,
      )),
      if (ruleId != null)
        provider.addRecurring(RecurringRule(
          id: ruleId,
          title: fixedTitle,
          amount: cleanAmount,
          category: category,
          day: date.day,
          lastMonth: RecurringRule.monthIndex(date),
        )),
      Future.delayed(const Duration(milliseconds: 700)), // lets the paw loader hop
    ]);
    if (!mounted) return;
    _titleController.clear();
    _amountController.clear();
    _noteController.clear();
    setState(() {
      _saving = false;
      _repeat = false;
    });
    nav.go(NavController.home);
    _snack(repeated ? 'Saved! It will repeat on day ${date.day} each month.' : 'Saved! $shown added to ${category.label}.');
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final currency = context.watch<ExpenseProvider>().currency;
    final secondary = isDark ? AppTheme.textSecondaryDark : AppTheme.textSecondaryLight;

    final page = Scaffold(
      backgroundColor: Colors.transparent,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        title: Text(_isEdit ? 'Edit Transaction' : 'Add Transaction', style: Theme.of(context).textTheme.titleLarge),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              padding: const EdgeInsets.all(4),
              decoration: AppTheme.soft(context, 16),
              child: Row(children: [
                _typeTab('Expense', TransactionType.expense),
                _typeTab('Income', TransactionType.income),
                _typeTab('Savings', TransactionType.savings),
              ]),
            ),
            const SizedBox(height: 30),
            _field(controller: _amountController, label: 'Amount ($currency)', icon: Iconsax.wallet_money, isNumber: true),
            const SizedBox(height: 20),
            _field(controller: _titleController, label: 'Title (optional)', icon: Iconsax.text),
            const SizedBox(height: 20),
            _field(controller: _noteController, label: 'Note (optional)', icon: Icons.sticky_note_2_outlined, maxLines: 2),
            const SizedBox(height: 20),
            InkWell(
              onTap: _pickDate,
              borderRadius: BorderRadius.circular(16),
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 18),
                decoration: AppTheme.soft(context, 16),
                child: Row(children: [
                  Icon(Icons.calendar_today_outlined, color: secondary, size: 22),
                  const SizedBox(width: 12),
                  Text(DateFormat('EEE, d MMM yyyy').format(_date), style: TextStyle(color: isDark ? Colors.white : Colors.black87, fontSize: 16)),
                ]),
              ),
            ),
            if (!_isEdit) ...[
              const SizedBox(height: 20),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
                decoration: AppTheme.soft(context, 16),
                child: SwitchListTile(
                  contentPadding: EdgeInsets.zero,
                  secondary: Icon(Icons.repeat_rounded, color: secondary),
                  title: const Text('Repeat every month'),
                  subtitle: Text('On day ${_date.day}, added for you automatically', style: const TextStyle(fontSize: 12)),
                  value: _repeat,
                  onChanged: (v) => setState(() => _repeat = v),
                ),
              ),
            ],
            const SizedBox(height: 30),
            Text('Category', style: Theme.of(context).textTheme.titleLarge?.copyWith(fontSize: 18)),
            const SizedBox(height: 16),
            Wrap(
              spacing: 12,
              runSpacing: 12,
              children: TransactionCategory.forType(_type).map((cat) {
                final selected = _category == cat;
                return GestureDetector(
                  onTap: () => setState(() => _category = cat),
                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 250),
                    padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                    decoration: BoxDecoration(
                      color: selected ? AppTheme.primary : Theme.of(context).cardColor,
                      borderRadius: BorderRadius.circular(16),
                    ),
                    child: Row(mainAxisSize: MainAxisSize.min, children: [
                      Icon(cat.icon, size: 18, color: selected ? Colors.white : secondary),
                      const SizedBox(width: 8),
                      Text(cat.label, style: TextStyle(color: selected ? Colors.white : secondary, fontWeight: selected ? FontWeight.bold : FontWeight.normal)),
                    ]),
                  ),
                );
              }).toList(),
            ),
            const SizedBox(height: 50),
            SizedBox(
              width: double.infinity,
              height: 60,
              child: ElevatedButton(
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppTheme.primary,
                  disabledBackgroundColor: AppTheme.primary.withAlpha(200),
                  elevation: 6,
                  shadowColor: AppTheme.primary.withAlpha(110),
                ),
                onPressed: _saving ? null : _submit,
                child: AnimatedSwitcher(
                  duration: const Duration(milliseconds: 250),
                  child: _saving
                      ? const PawLoader(key: ValueKey('l'), size: 18, color: Colors.white)
                      : Text(_isEdit ? 'Save changes' : 'Save it!', key: const ValueKey('t'), style: AppTheme.heading(Colors.white, 19, 600)),
                ),
              ),
            ),
            if (_isEdit) const SizedBox(height: 24),
          ],
        ),
      ),
    );

    // As a tab the background comes from MainScreen; as its own page it needs one.
    if (!_isEdit) return page;
    return Container(decoration: BoxDecoration(gradient: AppTheme.backgroundGradient(isDark)), child: page);
  }

  Widget _typeTab(String title, TransactionType type) {
    final selected = _type == type;
    final color = typeColor(type);
    return Expanded(
      child: GestureDetector(
        onTap: () => setState(() {
          _type = type;
          if (_category.type != type) _category = TransactionCategory.forType(type).first;
        }),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 250),
          padding: const EdgeInsets.symmetric(vertical: 16),
          decoration: BoxDecoration(color: selected ? color.withAlpha(25) : Colors.transparent, borderRadius: BorderRadius.circular(12)),
          alignment: Alignment.center,
          child: Text(
            title,
            style: TextStyle(
              color: selected ? color : (Theme.of(context).brightness == Brightness.dark ? AppTheme.textSecondaryDark : AppTheme.textSecondaryLight),
              fontWeight: selected ? FontWeight.bold : FontWeight.normal,
            ),
          ),
        ),
      ),
    );
  }

  Widget _field({required TextEditingController controller, required String label, required IconData icon, bool isNumber = false, int maxLines = 1}) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final secondary = isDark ? AppTheme.textSecondaryDark : AppTheme.textSecondaryLight;
    return Container(
      decoration: AppTheme.soft(context, 16),
      child: TextField(
        controller: controller,
        maxLines: maxLines,
        textCapitalization: isNumber ? TextCapitalization.none : TextCapitalization.sentences,
        keyboardType: isNumber ? const TextInputType.numberWithOptions(decimal: true) : TextInputType.text,
        inputFormatters: isNumber ? [FilteringTextInputFormatter.allow(RegExp(r'[0-9.,]'))] : null,
        style: TextStyle(color: isDark ? Colors.white : Colors.black87),
        decoration: InputDecoration(
          labelText: label,
          labelStyle: TextStyle(color: secondary),
          prefixIcon: Icon(icon, color: secondary),
          border: OutlineInputBorder(borderRadius: BorderRadius.circular(16), borderSide: BorderSide.none),
          focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(16), borderSide: const BorderSide(color: AppTheme.primary, width: 1.5)),
        ),
      ),
    );
  }
}
