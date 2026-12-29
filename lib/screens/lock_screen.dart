import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../providers/expense_provider.dart';
import '../providers/lock_controller.dart';
import '../theme.dart';
import '../widgets/cute_popups.dart';
import '../widgets/pin_entry.dart';

/// Covers the whole app while it is locked.
class LockScreen extends StatefulWidget {
  const LockScreen({super.key});

  @override
  State<LockScreen> createState() => _LockScreenState();
}

class _LockScreenState extends State<LockScreen> {
  @override
  void initState() {
    super.initState();
    // Offer fingerprint / face straight away.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) context.read<LockController>().tryBiometric();
    });
  }

  Future<String?> _check(String pin) async {
    final lock = context.read<LockController>();
    switch (lock.verifyPin(pin)) {
      case PinResult.ok:
        lock.unlock();
        return null;
      case PinResult.coolingDown:
        return 'Too many tries. Please wait ${lock.cooldownLeft.inSeconds + 1}s.';
      case PinResult.wrong:
        final left = lock.triesLeft;
        if (lock.cooldownLeft > Duration.zero) return 'Too many tries. Please wait ${lock.cooldownLeft.inSeconds + 1}s.';
        return left == 1 ? 'Not quite. 1 try left before a pause.' : 'Not quite. $left tries left before a pause.';
    }
  }

  Future<void> _forgot() async {
    final ok = await showCuteConfirm(
      context,
      title: 'Forgot your PIN?',
      message: 'Your data is only on this phone, so the only way back in is a fresh start. This erases every transaction and budget.',
      confirmText: 'Erase & reset',
      cancelText: 'Back',
      destructive: true,
    );
    if (!ok || !mounted) return;
    final lock = context.read<LockController>();
    await context.read<ExpenseProvider>().clearAll();
    await lock.disable();
  }

  @override
  Widget build(BuildContext context) {
    final lock = context.watch<LockController>();
    final dark = Theme.of(context).brightness == Brightness.dark;

    return PopScope(
      canPop: false,
      child: Material(
        child: Container(
          decoration: BoxDecoration(gradient: AppTheme.backgroundGradient(dark)),
          child: SafeArea(
            child: Column(
              children: [
                Expanded(
                  child: PinEntryView(
                    title: 'Welcome back',
                    subtitle: lock.cooldownLeft > Duration.zero ? 'Taking a short pause...' : 'Enter your PIN to open $kAppName',
                    onComplete: _check,
                    leading: lock.biometricEnabled
                        ? IconButton(
                            iconSize: 34,
                            color: AppTheme.primary,
                            tooltip: 'Use fingerprint or face',
                            icon: const Icon(Icons.fingerprint_rounded),
                            onPressed: lock.tryBiometric,
                          )
                        : null,
                  ),
                ),
                TextButton(onPressed: _forgot, child: const Text('Forgot PIN?')),
                const SizedBox(height: 10),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
