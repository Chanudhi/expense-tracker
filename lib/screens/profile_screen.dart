import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:iconsax/iconsax.dart';
import 'package:provider/provider.dart';
import '../providers/expense_provider.dart';
import '../theme.dart';

class ProfileScreen extends StatelessWidget {
  const ProfileScreen({super.key});

  Future<void> _editName(BuildContext context, ExpenseProvider p) async {
    final controller = TextEditingController(text: p.userName);
    final name = await showDialog<String>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Your name'),
        content: TextField(controller: controller, autofocus: true, textCapitalization: TextCapitalization.words, decoration: const InputDecoration(hintText: 'e.g. Chanudhi')),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Cancel')),
          TextButton(onPressed: () => Navigator.pop(ctx, controller.text), child: const Text('Save')),
        ],
      ),
    );
    if (name != null) p.setUserName(name);
  }

  Future<void> _pickCurrency(BuildContext context, ExpenseProvider p) async {
    final picked = await showDialog<String>(
      context: context,
      builder: (ctx) => SimpleDialog(
        title: const Text('Currency'),
        children: [
          for (final e in kCurrencies.entries)
            SimpleDialogOption(
              onPressed: () => Navigator.pop(ctx, e.key),
              child: Text('${e.key}   ${e.value}', style: TextStyle(fontWeight: e.key == p.currency ? FontWeight.bold : FontWeight.normal)),
            ),
        ],
      ),
    );
    if (picked != null) p.setCurrency(picked);
  }

  Future<void> _export(BuildContext context, ExpenseProvider p) async {
    await Clipboard.setData(ClipboardData(text: p.toCsv()));
    if (context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('CSV copied to clipboard. Paste it into Excel or Notes.')));
    }
  }

  Future<void> _clear(BuildContext context, ExpenseProvider p) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Delete all data?'),
        content: const Text('This permanently removes every transaction on this device.'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Cancel')),
          TextButton(onPressed: () => Navigator.pop(ctx, true), child: const Text('Delete', style: TextStyle(color: AppTheme.expense))),
        ],
      ),
    );
    if (ok == true) p.clearAll();
  }

  @override
  Widget build(BuildContext context) {
    final theme = context.watch<ThemeProvider>();
    final p = context.watch<ExpenseProvider>();
    final name = p.userName.isEmpty ? 'Set your name' : p.userName;

    return Scaffold(
      backgroundColor: Theme.of(context).scaffoldBackgroundColor,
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
                CircleAvatar(
                  radius: 50,
                  backgroundColor: AppTheme.primary.withAlpha(50),
                  child: p.userName.isEmpty
                      ? const Icon(Iconsax.user, size: 40, color: AppTheme.primary)
                      : Text(p.userName[0].toUpperCase(), style: const TextStyle(fontSize: 40, color: AppTheme.primary, fontWeight: FontWeight.bold)),
                ),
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
            _tile(Iconsax.dollar_circle, 'Currency', context, trailing: Text(p.currency, style: const TextStyle(color: Colors.grey)), onTap: () => _pickCurrency(context, p)),
            const SizedBox(height: 30),
            _header('Data (stored only on this device)', context),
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
