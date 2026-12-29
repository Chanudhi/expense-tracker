import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../providers/expense_provider.dart';
import '../theme.dart';
import 'fox_mascot.dart';

Widget _transition(BuildContext context, Animation<double> a, Animation<double> _, Widget child) {
  return FadeTransition(
    opacity: CurvedAnimation(parent: a, curve: Curves.easeOut),
    child: ScaleTransition(scale: CurvedAnimation(parent: a, curve: Curves.easeOutBack), child: child),
  );
}

Future<T?> _show<T>(BuildContext context, Widget Function(BuildContext) builder) {
  return showGeneralDialog<T>(
    context: context,
    barrierDismissible: true,
    barrierLabel: 'Close',
    barrierColor: Colors.black.withAlpha(110),
    transitionDuration: const Duration(milliseconds: 380),
    transitionBuilder: _transition,
    pageBuilder: (ctx, _, _) => SafeArea(
      child: Center(
        child: SingleChildScrollView(
          padding: EdgeInsets.fromLTRB(28, 110, 28, 24 + MediaQuery.of(ctx).viewInsets.bottom),
          child: Material(type: MaterialType.transparency, child: builder(ctx)),
        ),
      ),
    ),
  );
}

/// The fox peeks over the top edge of the card.
class _CuteCard extends StatelessWidget {
  final FoxMood mood;
  final String title;
  final String? message;
  final Widget? body;
  final List<Widget> actions;
  const _CuteCard({required this.mood, required this.title, this.message, this.body, required this.actions});

  @override
  Widget build(BuildContext context) {
    final dark = Theme.of(context).brightness == Brightness.dark;
    final main = dark ? AppTheme.textMainDark : AppTheme.textMainLight;
    final secondary = dark ? AppTheme.textSecondaryDark : AppTheme.textSecondaryLight;
    return Stack(
      clipBehavior: Clip.none,
      alignment: Alignment.topCenter,
      children: [
        Container(
          width: double.infinity,
          margin: const EdgeInsets.only(top: 2),
          padding: const EdgeInsets.fromLTRB(24, 28, 24, 20),
          decoration: AppTheme.soft(context, 32),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(title, textAlign: TextAlign.center, style: AppTheme.heading(main, 22, 600)),
              if (message != null) ...[
                const SizedBox(height: 8),
                Text(message!, textAlign: TextAlign.center, style: AppTheme.body(secondary, 15, 600)),
              ],
              if (body != null) ...[const SizedBox(height: 16), body!],
              const SizedBox(height: 22),
              Row(children: [
                for (var i = 0; i < actions.length; i++) ...[
                  if (i > 0) const SizedBox(width: 12),
                  Expanded(child: actions[i]),
                ],
              ]),
            ],
          ),
        ),
        // Fox sits so its "ledge" lines up with the card's top edge.
        Positioned(top: -97, child: IgnorePointer(child: FoxMascot(size: 118, mood: mood))),
      ],
    );
  }
}

Widget _pillButton(String label, VoidCallback onTap, {bool filled = true, Color? color}) {
  final c = color ?? AppTheme.primary;
  return SizedBox(
    height: 48,
    child: filled
        ? ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: c, elevation: 0, textStyle: AppTheme.heading(Colors.white, 16, 600)),
            onPressed: onTap,
            child: Text(label),
          )
        : TextButton(
            style: TextButton.styleFrom(shape: const StadiumBorder(), foregroundColor: AppTheme.textSecondaryLight, backgroundColor: c.withAlpha(24)),
            onPressed: onTap,
            child: Text(label, style: AppTheme.heading(c, 16, 600)),
          ),
  );
}

/// Yes/no question. Returns true if confirmed.
Future<bool> showCuteConfirm(
  BuildContext context, {
  required String title,
  required String message,
  String confirmText = 'OK',
  String cancelText = 'Cancel',
  bool destructive = false,
}) async {
  final result = await _show<bool>(
    context,
    (ctx) => _CuteCard(
      mood: destructive ? FoxMood.worried : FoxMood.happy,
      title: title,
      message: message,
      actions: [
        _pillButton(cancelText, () => Navigator.pop(ctx, false), filled: false, color: AppTheme.textSecondaryLight),
        _pillButton(confirmText, () => Navigator.pop(ctx, true), color: destructive ? AppTheme.expense : AppTheme.primary),
      ],
    ),
  );
  return result ?? false;
}

/// Asks for a line of text. Returns null if cancelled.
Future<String?> showCuteInput(
  BuildContext context, {
  required String title,
  String? message,
  required String label,
  String initial = '',
  bool numeric = false,
  TextCapitalization capitalization = TextCapitalization.none,
  String confirmText = 'Save',
}) {
  final controller = TextEditingController(text: initial);
  return _show<String>(
    context,
    (ctx) {
      final dark = Theme.of(ctx).brightness == Brightness.dark;
      return _CuteCard(
        mood: FoxMood.happy,
        title: title,
        message: message,
        body: TextField(
          controller: controller,
          autofocus: true,
          textCapitalization: capitalization,
          keyboardType: numeric ? const TextInputType.numberWithOptions(decimal: true) : TextInputType.text,
          inputFormatters: numeric ? [FilteringTextInputFormatter.allow(RegExp(r'[0-9.,]'))] : null,
          style: AppTheme.body(dark ? AppTheme.textMainDark : AppTheme.textMainLight, 17, 700),
          decoration: InputDecoration(
            labelText: label,
            filled: true,
            fillColor: AppTheme.primary.withAlpha(20),
            border: OutlineInputBorder(borderRadius: BorderRadius.circular(20), borderSide: BorderSide.none),
            focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(20), borderSide: const BorderSide(color: AppTheme.primary, width: 1.5)),
          ),
          onSubmitted: (v) => Navigator.pop(ctx, v),
        ),
        actions: [
          _pillButton('Cancel', () => Navigator.pop(ctx), filled: false, color: AppTheme.textSecondaryLight),
          _pillButton(confirmText, () => Navigator.pop(ctx, controller.text)),
        ],
      );
    },
  );
}

/// Currency chooser as a rounded bottom sheet. Returns the symbol.
Future<String?> showCurrencySheet(BuildContext context, String current) {
  final dark = Theme.of(context).brightness == Brightness.dark;
  final main = dark ? AppTheme.textMainDark : AppTheme.textMainLight;
  return showModalBottomSheet<String>(
    context: context,
    backgroundColor: Theme.of(context).cardColor,
    shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(32))),
    builder: (ctx) => SafeArea(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(24, 12, 24, 24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Center(child: Container(width: 44, height: 5, decoration: BoxDecoration(color: AppTheme.primary.withAlpha(70), borderRadius: BorderRadius.circular(8)))),
            const SizedBox(height: 18),
            Text('Pick your currency', style: AppTheme.heading(main, 20, 600)),
            const SizedBox(height: 16),
            Wrap(
              spacing: 10,
              runSpacing: 10,
              children: [
                for (final e in kCurrencies.entries)
                  ChoiceChip(
                    selected: e.key == current,
                    showCheckmark: false,
                    selectedColor: AppTheme.primary,
                    backgroundColor: AppTheme.primary.withAlpha(24),
                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
                    label: Text('${e.key}  ${e.value}', style: AppTheme.body(e.key == current ? Colors.white : main, 14, 700)),
                    onSelected: (_) => Navigator.pop(ctx, e.key),
                  ),
              ],
            ),
          ],
        ),
      ),
    ),
  );
}

/// A small floating toast with the fox. Sits above the nav bar.
void showFoxSnack(
  BuildContext context,
  String message, {
  FoxMood mood = FoxMood.happy,
  String? actionLabel,
  VoidCallback? onAction,
}) {
  final m = ScaffoldMessenger.of(context);
  m.hideCurrentSnackBar();
  m.showSnackBar(
    SnackBar(
      behavior: SnackBarBehavior.floating,
      backgroundColor: Colors.transparent,
      elevation: 0,
      padding: EdgeInsets.zero,
      margin: const EdgeInsets.fromLTRB(20, 0, 20, 100),
      duration: const Duration(seconds: 3),
      content: Container(
        padding: const EdgeInsets.fromLTRB(10, 8, 16, 8),
        decoration: BoxDecoration(
          color: const Color(0xFF3B2A25),
          borderRadius: BorderRadius.circular(26),
          boxShadow: [BoxShadow(color: Colors.black.withAlpha(60), blurRadius: 18, offset: const Offset(0, 6))],
        ),
        child: Row(
          children: [
            Container(
              width: 44,
              height: 44,
              decoration: BoxDecoration(color: AppTheme.primary.withAlpha(50), shape: BoxShape.circle),
              child: ClipOval(child: Transform.scale(scale: 1.7, child: Transform.translate(offset: const Offset(0, 6), child: FoxMascot(size: 44, mood: mood)))),
            ),
            const SizedBox(width: 12),
            Expanded(child: Text(message, style: AppTheme.body(Colors.white, 14, 700))),
            if (actionLabel != null)
              TextButton(
                onPressed: () {
                  m.hideCurrentSnackBar();
                  onAction?.call();
                },
                child: Text(actionLabel, style: AppTheme.heading(AppTheme.primary, 15, 600)),
              ),
          ],
        ),
      ),
    ),
  );
}
