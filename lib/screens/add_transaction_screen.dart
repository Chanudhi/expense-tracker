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
  CustomCategory? _custom;
  int _people = 1;

  bool get _isEdit => widget.editing != null;

  @override
  void initState() {
    super.initState();
    _amountController.addListener(() {
      if (mounted && _people > 1) setState(() {});
    });
    final e = widget.editing;
    if (e != null) {
      _type = e.type;
      _category = e.category;
      _date = e.date;
      if (e.customLabel != null) {
        _custom = CustomCategory(name: e.customLabel!, type: e.type, iconIndex: e.customIcon ?? 0);
      }
      _titleController.text = e.title == e.categoryLabel ? '' : e.title;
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
    var note = _noteController.text.trim();
    final provider = context.read<ExpenseProvider>();
    final nav = context.read<NavController>();
    final category = _category;
    final custom = _custom;
    final total = double.parse(amount.toStringAsFixed(2));
    // Splitting a bill: only your share is recorded as spent.
    final splitting = !_isEdit && _type == TransactionType.expense && _people > 1;
    final cleanAmount = splitting ? double.parse((total / _people).toStringAsFixed(2)) : total;
    if (splitting) {
      final tag = 'Split $_people ways, total ${provider.money(total)}';
      note = note.isEmpty ? tag : '$tag. $note';
    }
    final shown = provider.money(cleanAmount);
    final fixedTitle = title.isEmpty ? (custom?.name ?? category.label) : title; // title is optional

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
          customLabel: custom?.name,
          customIcon: custom?.iconIndex,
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
        customLabel: custom?.name,
        customIcon: custom?.iconIndex,
      )),
      if (ruleId != null)
        provider.addRecurring(RecurringRule(
          id: ruleId,
          title: fixedTitle,
          amount: cleanAmount,
          category: category,
          day: date.day,
          lastMonth: RecurringRule.monthIndex(date),
          customLabel: custom?.name,
          customIcon: custom?.iconIndex,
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
      _people = 1;
    });
    nav.go(NavController.home);
    _snack(repeated
        ? 'Saved! It will repeat on day ${date.day} each month.'
        : splitting
            ? 'Saved! Your share is $shown.'
            : 'Saved! $shown added to ${custom?.name ?? category.label}.');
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
            if (!_isEdit && _type == TransactionType.expense) ...[
              const SizedBox(height: 20),
              _splitCard(secondary, currency),
            ],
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
              children: [
                for (final cat in TransactionCategory.forType(_type))
                  _chip(cat.icon, cat.label, _custom == null && _category == cat, secondary,
                      onTap: () => setState(() {
                            _category = cat;
                            _custom = null;
                          })),
                for (final c in _customChoices())
                  _chip(c.icon, c.name, _custom?.name == c.name, secondary,
                      onTap: () => setState(() {
                            _category = c.base;
                            _custom = c;
                          }),
                      onLongPress: () => _removeCustom(c)),
                _chip(Icons.add_rounded, 'New', false, AppTheme.primary, onTap: _newCategory, dashed: true),
              ],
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

  /// Your own categories for this type (plus the one being edited, if it was since removed).
  List<CustomCategory> _customChoices() {
    final list = context.watch<ExpenseProvider>().customFor(_type);
    final cur = _custom;
    if (cur != null && cur.type == _type && !list.any((c) => c.name == cur.name)) return [...list, cur];
    return list;
  }

  Widget _chip(IconData icon, String label, bool selected, Color secondary, {required VoidCallback onTap, VoidCallback? onLongPress, bool dashed = false}) {
    return GestureDetector(
      onTap: onTap,
      onLongPress: onLongPress,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 250),
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
        decoration: BoxDecoration(
          color: selected ? AppTheme.primary : Theme.of(context).cardColor,
          borderRadius: BorderRadius.circular(16),
          border: dashed ? Border.all(color: AppTheme.primary.withAlpha(140), width: 1.5) : null,
        ),
        child: Row(mainAxisSize: MainAxisSize.min, children: [
          Icon(icon, size: 18, color: selected ? Colors.white : secondary),
          const SizedBox(width: 8),
          Text(label, style: TextStyle(color: selected ? Colors.white : secondary, fontWeight: selected || dashed ? FontWeight.bold : FontWeight.normal)),
        ]),
      ),
    );
  }

  Future<void> _newCategory() async {
    final provider = context.read<ExpenseProvider>();
    final type = _type;
    final name = await showCuteInput(context,
        title: 'New category', message: 'Something just for you, like Coffee or Gym.', label: 'Name', capitalization: TextCapitalization.words, confirmText: 'Next');
    if (name == null || name.trim().isEmpty || !mounted) return;
    final icon = await showModalBottomSheet<int>(
      context: context,
      backgroundColor: Theme.of(context).cardColor,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(32))),
      builder: (ctx) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            Text('Pick an icon', style: AppTheme.heading(Theme.of(ctx).textTheme.titleLarge?.color ?? Colors.black, 20, 600)),
            const SizedBox(height: 16),
            Wrap(spacing: 12, runSpacing: 12, children: [
              for (var i = 0; i < kCategoryIcons.length; i++)
                InkWell(
                  borderRadius: BorderRadius.circular(16),
                  onTap: () => Navigator.pop(ctx, i),
                  child: Container(
                    padding: const EdgeInsets.all(14),
                    decoration: BoxDecoration(color: AppTheme.primary.withAlpha(25), borderRadius: BorderRadius.circular(16)),
                    child: Icon(kCategoryIcons[i], color: AppTheme.primary),
                  ),
                ),
            ]),
          ]),
        ),
      ),
    );
    if (icon == null || !mounted) return;
    final made = await provider.addCustomCategory(name, type, icon);
    if (!mounted) return;
    if (made == null) {
      _snack('That name is empty, too long or already used.', mood: FoxMood.worried);
      return;
    }
    setState(() {
      _category = made.base;
      _custom = made;
    });
  }

  Future<void> _removeCustom(CustomCategory c) async {
    final provider = context.read<ExpenseProvider>();
    final ok = await showCuteConfirm(context,
        title: 'Remove "${c.name}"?',
        message: 'Past transactions keep the name. You just will not see it here any more.',
        confirmText: 'Remove',
        cancelText: 'Keep',
        destructive: true);
    if (!ok || !mounted) return;
    await provider.removeCustomCategory(c);
    if (mounted && _custom?.name == c.name) {
      setState(() {
        _custom = null;
        _category = TransactionCategory.forType(_type).first;
      });
    }
  }

  Widget _splitCard(Color secondary, String currency) {
    final total = double.tryParse(_amountController.text.trim().replaceAll(',', '.'));
    final share = total != null && total > 0 && _people > 1 ? total / _people : null;
    final money = context.read<ExpenseProvider>().money;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
      decoration: AppTheme.soft(context, 16),
      child: Row(children: [
        Icon(Icons.call_split_rounded, color: secondary),
        const SizedBox(width: 12),
        Expanded(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(_people == 1 ? 'Split the bill' : 'Split between $_people people'),
            Text(share != null ? 'Your share: ${money(double.parse(share.toStringAsFixed(2)))}' : 'Records only your share',
                style: const TextStyle(fontSize: 12)),
          ]),
        ),
        IconButton(
          tooltip: 'Fewer people',
          icon: const Icon(Icons.remove_circle_outline),
          onPressed: _people > 1 ? () => setState(() => _people--) : null,
        ),
        IconButton(
          tooltip: 'More people',
          icon: const Icon(Icons.add_circle_outline),
          color: AppTheme.primary,
          onPressed: _people < 20 ? () => setState(() => _people++) : null,
        ),
      ]),
    );
  }

  Widget _typeTab(String title, TransactionType type) {
    final selected = _type == type;
    final color = typeColor(type);
    return Expanded(
      child: GestureDetector(
        onTap: () => setState(() {
          _type = type;
          if (_category.type != type) _category = TransactionCategory.forType(type).first;
          if (_custom != null && _custom!.type != type) _custom = null;
          if (type != TransactionType.expense) _people = 1;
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
