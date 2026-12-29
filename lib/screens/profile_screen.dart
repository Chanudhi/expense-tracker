import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:iconsax/iconsax.dart';
import 'package:provider/provider.dart';
import '../providers/expense_provider.dart';
import '../providers/lock_controller.dart';
import '../providers/reminder_controller.dart';
import '../theme.dart';
import '../widgets/cute_popups.dart';
import '../widgets/fox_mascot.dart';
import 'budgets_screen.dart';
import 'goals_screen.dart';
import 'lock_settings_screen.dart';
import 'recurring_screen.dart';

class ProfileScreen extends StatelessWidget {
  const ProfileScreen({super.key});
  Future<void> _editName(BuildContext context, ExpenseProvider p) async {
    final name = await showCuteInput(
      context,
      title: 'What should I call you?',
      message: 'The fox likes to say hi by name.',
      label: 'Your name',
      initial: p.userName,
      capitalization: TextCapitalization.words,
    );
    if (name != null) {
      p.setUserName(name);
      if (context.mounted && name.trim().isNotEmpty) showFoxSnack(context, 'Nice to meet you, ${name.trim()}!');
    }
  }

  Future<void> _pickCurrency(BuildContext context, ExpenseProvider p) async {
    final picked = await showCurrencySheet(context, p.currency);
    if (picked != null) p.setCurrency(picked);
  }

  Future<void> _export(BuildContext context, ExpenseProvider p) async {
    await Clipboard.setData(ClipboardData(text: p.toCsv()));
    if (context.mounted) showFoxSnack(context, 'CSV copied! Paste it into Excel or Notes.');
  }

  Future<void> _toggleReminder(BuildContext context, bool on) async {
    final r = context.read<ReminderController>();
    if (!on) {
      await r.disable();
      return;
    }
    final at = await showTimePicker(context: context, initialTime: r.time, helpText: 'REMIND ME AT');
    if (at == null || !context.mounted) return;
    final ok = await r.enable(at);
    if (!context.mounted) return;
    if (ok) {
      showFoxSnack(context, "Done! I'll nudge you every day at ${at.format(context)}.");
    } else {
      showFoxSnack(context, 'Notifications are blocked. Allow them for Pennyfox in phone settings.', mood: FoxMood.worried);
    }
  }

  Future<void> _changeReminderTime(BuildContext context) async {
    final r = context.read<ReminderController>();
    final at = await showTimePicker(context: context, initialTime: r.time, helpText: 'REMIND ME AT');
    if (at != null) await r.setTime(at);
  }

  Future<void> _backup(BuildContext context, ExpenseProvider p) async {
    await Clipboard.setData(ClipboardData(text: p.toBackupJson()));
    if (context.mounted) showFoxSnack(context, 'Backup copied! Paste it into Notes, email or a chat to yourself and keep it safe.');
  }

  Future<void> _restore(BuildContext context, ExpenseProvider p) async {
    final text = await showDialog<String>(context: context, builder: (_) => const _RestoreDialog());
    if (text == null || !context.mounted) return;
    final ok = await showCuteConfirm(
      context,
      title: 'Replace everything?',
      message: 'Restoring swaps all your current transactions, budgets and repeating payments for the ones in the backup.',
      confirmText: 'Restore',
      cancelText: 'Cancel',
      destructive: true,
    );
    if (!ok || !context.mounted) return;
    try {
      final n = await p.restoreFromBackup(text);
      if (context.mounted) showFoxSnack(context, 'Welcome back! Restored $n transactions.');
    } on FormatException catch (e) {
      if (context.mounted) showFoxSnack(context, e.message, mood: FoxMood.worried);
    }
  }

  Future<void> _clear(BuildContext context, ExpenseProvider p) async {
    final ok = await showCuteConfirm(
      context,
      title: 'Delete everything?',
      message: 'This removes every transaction and budget on this device. It cannot be undone.',
      confirmText: 'Delete',
      cancelText: 'Keep it',
      destructive: true,
    );
    if (ok) {
      await p.clearAll();
      if (context.mounted) showFoxSnack(context, 'All clean! Fresh start.');
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = context.watch<ThemeProvider>();
    final p = context.watch<ExpenseProvider>();
    final name = p.userName.isEmpty ? 'Set your name' : p.userName;

    return Scaffold(
      backgroundColor: Colors.transparent,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        title: Text('Profile & Settings', style: Theme.of(context).textTheme.titleLarge),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.symmetric(horizontal: 20),
        child: Column(
          children: [
            const SizedBox(height: 20),
            GestureDetector(
              onTap: () => _editName(context, p),
              child: Column(children: [
                const FoxMascot(size: 160),
                const SizedBox(height: 16),
                Text(name, style: Theme.of(context).textTheme.displayLarge?.copyWith(fontSize: 24)),
                const SizedBox(height: 4),
                Text('Tap to edit', style: Theme.of(context).textTheme.bodyMedium),
              ]),
            ),
            const SizedBox(height: 40),
            _header('Preferences', context),
            _tile(Iconsax.moon, 'Dark Mode', context,
                trailing: Switch(value: theme.isDarkMode, onChanged: (_) => theme.toggleTheme(), activeThumbColor: AppTheme.primary)),
            _tile(Iconsax.chart, 'Monthly budgets', context, onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const BudgetsScreen()))),
            _tile(Iconsax.dollar_circle, 'Currency', context, trailing: Text(p.currency, style: const TextStyle(color: Colors.grey)), onTap: () => _pickCurrency(context, p)),
            const SizedBox(height: 30),
            _header('Privacy & security', context),
            _tile(Icons.lock_outline_rounded, 'App lock & biometrics', context,
                trailing: Text(context.watch<LockController>().enabled ? 'On' : 'Off',
                    style: TextStyle(color: context.watch<LockController>().enabled ? AppTheme.accent : Colors.grey, fontWeight: FontWeight.w700)),
                onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const LockSettingsScreen()))),
            _tile(Icons.visibility_off_outlined, 'Hide amounts', context,
                trailing: Switch(value: p.hideAmounts, onChanged: p.setHideAmounts)),
            const SizedBox(height: 30),
            _header('Data (stored only on this device)', context),
            _tile(Icons.notifications_none_rounded, 'Daily reminder', context,
                trailing: Row(mainAxisSize: MainAxisSize.min, children: [
                  if (context.watch<ReminderController>().enabled)
                    Text(context.watch<ReminderController>().time.format(context), style: const TextStyle(color: Colors.grey, fontWeight: FontWeight.w700)),
                  Switch(value: context.watch<ReminderController>().enabled, onChanged: (v) => _toggleReminder(context, v)),
                ]),
                onTap: context.watch<ReminderController>().enabled ? () => _changeReminderTime(context) : null),
            _tile(Icons.flag_outlined, 'Savings goals', context,
                trailing: Text('${p.goals.length}', style: const TextStyle(color: Colors.grey, fontWeight: FontWeight.w700)),
                onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const GoalsScreen()))),
            _tile(Icons.repeat_rounded, 'Repeating payments', context,
                trailing: Text('${p.recurringRules.length}', style: const TextStyle(color: Colors.grey, fontWeight: FontWeight.w700)),
                onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const RecurringScreen()))),
            _tile(Icons.cloud_upload_outlined, 'Copy a backup', context, onTap: () => _backup(context, p)),
            _tile(Icons.cloud_download_outlined, 'Restore from backup', context, onTap: () => _restore(context, p)),
            _tile(Iconsax.document_download, 'Export as CSV', context, onTap: () => _export(context, p)),
            _tile(Iconsax.trash, 'Delete all data', context, onTap: () => _clear(context, p)),
            const SizedBox(height: 40),
          ],
        ),
      ),
    );
  }

  Widget _header(String title, BuildContext context) => Padding(
        padding: const EdgeInsets.only(bottom: 16),
        child: Align(
          alignment: Alignment.centerLeft,
          child: Text(title, style: Theme.of(context).textTheme.titleLarge?.copyWith(color: Theme.of(context).textTheme.bodyMedium?.color, fontSize: 16)),
        ),
      );

  Widget _tile(IconData icon, String title, BuildContext context, {Widget? trailing, VoidCallback? onTap}) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Material(
        color: Theme.of(context).cardColor,
        borderRadius: BorderRadius.circular(16),
        child: InkWell(
          borderRadius: BorderRadius.circular(16),
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
            child: Row(children: [
              Container(
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(color: AppTheme.primary.withAlpha(25), borderRadius: BorderRadius.circular(12)),
                child: Icon(icon, color: AppTheme.primary, size: 20),
              ),
              const SizedBox(width: 16),
              Expanded(child: Text(title, style: TextStyle(color: isDark ? Colors.white : Colors.black87, fontSize: 16))),
              trailing ?? Icon(Icons.arrow_forward_ios, color: isDark ? AppTheme.textSecondaryDark : AppTheme.textSecondaryLight, size: 16),
            ]),
          ),
        ),
      ),
    );
  }
}

/// Paste a backup in here to restore it.
class _RestoreDialog extends StatefulWidget {
  const _RestoreDialog();

  @override
  State<_RestoreDialog> createState() => _RestoreDialogState();
}

class _RestoreDialogState extends State<_RestoreDialog> {
  final _c = TextEditingController();

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(28)),
      title: const Text('Restore a backup'),
      content: Column(mainAxisSize: MainAxisSize.min, children: [
        const Text('Paste the backup text you copied earlier.'),
        const SizedBox(height: 12),
        TextField(controller: _c, minLines: 4, maxLines: 6, decoration: const InputDecoration(hintText: '{ "app": "pennyfox", ... }')),
        Align(
          alignment: Alignment.centerLeft,
          child: TextButton.icon(
            icon: const Icon(Icons.paste_rounded, size: 18),
            label: const Text('Paste from clipboard'),
            onPressed: () async {
              final d = await Clipboard.getData(Clipboard.kTextPlain);
              if (d?.text != null) setState(() => _c.text = d!.text!);
            },
          ),
        ),
      ]),
      actions: [
        TextButton(onPressed: () => Navigator.pop(context), child: const Text('Cancel')),
        ElevatedButton(onPressed: () => Navigator.pop(context, _c.text), child: const Text('Continue')),
      ],
    );
  }
}
