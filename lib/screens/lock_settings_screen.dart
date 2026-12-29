import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../providers/lock_controller.dart';
import '../theme.dart';
import '../widgets/anim.dart';
import '../widgets/cute_popups.dart';
import '../widgets/fox_mascot.dart';
import '../widgets/pin_entry.dart';

/// Full-screen PIN prompt used to verify the current PIN. Pops with true/false.
class _VerifyPinScreen extends StatelessWidget {
  final String title;
  const _VerifyPinScreen({required this.title});

  @override
  Widget build(BuildContext context) {
    final lock = context.read<LockController>();
    return _PinScaffold(
      child: PinEntryView(
        title: title,
        subtitle: 'Enter your current PIN',
        onComplete: (pin) async {
          switch (lock.verifyPin(pin)) {
            case PinResult.ok:
              Navigator.pop(context, true);
              return null;
            case PinResult.coolingDown:
              return 'Too many tries. Please wait ${lock.cooldownLeft.inSeconds + 1}s.';
            case PinResult.wrong:
              return 'Not quite. Try again.';
          }
        },
      ),
    );
  }
}

/// Choose a PIN, then type it again to confirm. Pops with the PIN, or null.
class _NewPinScreen extends StatefulWidget {
  final String title;
  const _NewPinScreen({required this.title});

  @override
  State<_NewPinScreen> createState() => _NewPinScreenState();
}

class _NewPinScreenState extends State<_NewPinScreen> {
  String? _first;

  @override
  Widget build(BuildContext context) {
    return _PinScaffold(
      child: PinEntryView(
        key: ValueKey(_first == null),
        title: _first == null ? widget.title : 'Once more',
        subtitle: _first == null ? 'Pick $kPinLength numbers you will remember' : 'Type the same PIN again to confirm',
        onComplete: (pin) async {
          if (_first == null) {
            setState(() => _first = pin);
            return null;
          }
          if (pin != _first) {
            setState(() => _first = null);
            return 'Those did not match. Let us start again.';
          }
          Navigator.pop(context, pin);
          return null;
        },
      ),
    );
  }
}

class _PinScaffold extends StatelessWidget {
  final Widget child;
  const _PinScaffold({required this.child});

  @override
  Widget build(BuildContext context) {
    final dark = Theme.of(context).brightness == Brightness.dark;
    return Container(
      decoration: BoxDecoration(gradient: AppTheme.backgroundGradient(dark)),
      child: Scaffold(
        backgroundColor: Colors.transparent,
        appBar: AppBar(),
        body: SafeArea(child: child),
      ),
    );
  }
}

class LockSettingsScreen extends StatelessWidget {
  const LockSettingsScreen({super.key});

  Future<bool> _verify(BuildContext context, String title) async =>
      await Navigator.push<bool>(context, MaterialPageRoute(builder: (_) => _VerifyPinScreen(title: title))) ?? false;

  Future<void> _turnOn(BuildContext context) async {
    final lock = context.read<LockController>();
    final pin = await Navigator.push<String>(context, MaterialPageRoute(builder: (_) => const _NewPinScreen(title: 'Create a PIN')));
    if (pin == null || !context.mounted) return;
    await lock.setPin(pin);
    if (!context.mounted) return;
    showFoxSnack(context, 'App lock is on. Your money is private now!');

    if (await lock.biometricsAvailable && context.mounted) {
      final yes = await showCuteConfirm(
        context,
        title: 'Unlock with a touch?',
        message: 'Use your fingerprint or face instead of typing the PIN. The PIN always works as a backup.',
        confirmText: 'Yes, please',
        cancelText: 'Not now',
      );
      if (yes && context.mounted) {
        final ok = await lock.setBiometric(true);
        if (context.mounted) {
          showFoxSnack(context, ok ? 'Fingerprint / face unlock is on.' : 'Could not confirm it. You can try again here later.', mood: ok ? FoxMood.happy : FoxMood.worried);
        }
      }
    }
  }

  Future<void> _turnOff(BuildContext context) async {
    final lock = context.read<LockController>();
    if (!await _verify(context, 'Turn off app lock') || !context.mounted) return;
    await lock.disable();
    if (context.mounted) showFoxSnack(context, 'App lock is off.', mood: FoxMood.worried);
  }

  Future<void> _changePin(BuildContext context) async {
    final lock = context.read<LockController>();
    if (!await _verify(context, 'Change PIN') || !context.mounted) return;
    final pin = await Navigator.push<String>(context, MaterialPageRoute(builder: (_) => const _NewPinScreen(title: 'New PIN')));
    if (pin == null || !context.mounted) return;
    await lock.setPin(pin);
    if (context.mounted) showFoxSnack(context, 'PIN changed.');
  }

  @override
  Widget build(BuildContext context) {
    final lock = context.watch<LockController>();
    final dark = Theme.of(context).brightness == Brightness.dark;
    final main = dark ? AppTheme.textMainDark : AppTheme.textMainLight;

    return Container(
      decoration: BoxDecoration(gradient: AppTheme.backgroundGradient(dark)),
      child: Scaffold(
        backgroundColor: Colors.transparent,
        appBar: AppBar(title: const Text('Privacy & security')),
        body: ListView(
          padding: const EdgeInsets.fromLTRB(20, 4, 20, 32),
          children: [
            FadeSlideIn(
              child: Row(children: [
                FoxMascot(size: 96, mood: lock.enabled ? FoxMood.happy : FoxMood.worried),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    lock.enabled ? 'Your money is behind a PIN.' : 'Anyone who picks up your phone can see your money right now.',
                    style: AppTheme.body(main, 15, 700),
                  ),
                ),
              ]),
            ),
            const SizedBox(height: 16),
            FadeSlideIn(
              index: 1,
              child: _tile(context, Icons.lock_rounded, 'App lock', 'Ask for a PIN when the app opens',
                  trailing: Switch(value: lock.enabled, onChanged: (on) => on ? _turnOn(context) : _turnOff(context))),
            ),
            if (lock.enabled) ...[
              FutureBuilder<bool>(
                future: lock.biometricsAvailable,
                builder: (context, snap) {
                  final available = snap.data ?? false;
                  return FadeSlideIn(
                    index: 2,
                    child: _tile(context, Icons.fingerprint_rounded, 'Fingerprint / face unlock',
                        available ? 'Unlock with a touch. The PIN stays as backup.' : 'Not set up on this phone. Add a fingerprint in phone settings first.',
                        trailing: Switch(
                          value: lock.biometricEnabled,
                          onChanged: available
                              ? (on) async {
                                  final ok = await lock.setBiometric(on);
                                  if (on && !ok && context.mounted) showFoxSnack(context, 'Could not confirm it. Try again.', mood: FoxMood.worried);
                                }
                              : null,
                        )),
                  );
                },
              ),
              FadeSlideIn(
                index: 3,
                child: _tile(context, Icons.timer_outlined, 'Lock again after', 'How long the app can rest in the background',
                    below: Wrap(spacing: 8, runSpacing: 8, children: [
                      for (final o in const {0: 'Right away', 30: '30 sec', 60: '1 min', 300: '5 min'}.entries)
                        ChoiceChip(
                          label: Text(o.value, style: AppTheme.body(lock.autoLockSeconds == o.key ? Colors.white : main, 13, 700)),
                          selected: lock.autoLockSeconds == o.key,
                          showCheckmark: false,
                          selectedColor: AppTheme.primary,
                          backgroundColor: AppTheme.primary.withAlpha(24),
                          onSelected: (_) => lock.setAutoLockSeconds(o.key),
                        ),
                    ])),
              ),
              FadeSlideIn(
                index: 4,
                child: _tile(context, Icons.visibility_off_outlined, 'Hide in app switcher', 'Blank preview in recent apps and no screenshots',
                    trailing: Switch(value: lock.secureScreen, onChanged: lock.setSecureScreen)),
              ),
              FadeSlideIn(index: 5, child: _tile(context, Icons.pin_outlined, 'Change PIN', 'Pick a new $kPinLength-digit PIN', onTap: () => _changePin(context))),
            ],
            const SizedBox(height: 16),
            Text(
              'Your data never leaves this phone. The PIN is stored only as a scrambled hash, and after 5 wrong tries the app pauses before letting you try again.',
              style: Theme.of(context).textTheme.bodyMedium?.copyWith(fontSize: 12),
            ),
          ],
        ),
      ),
    );
  }

  Widget _tile(BuildContext context, IconData icon, String title, String subtitle, {Widget? trailing, Widget? below, VoidCallback? onTap}) {
    final dark = Theme.of(context).brightness == Brightness.dark;
    final main = dark ? AppTheme.textMainDark : AppTheme.textMainLight;
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          borderRadius: BorderRadius.circular(22),
          onTap: onTap,
          child: Ink(
            padding: const EdgeInsets.all(16),
            decoration: AppTheme.soft(context, 22),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(children: [
                  Container(
                    padding: const EdgeInsets.all(10),
                    decoration: BoxDecoration(color: AppTheme.primary.withAlpha(30), borderRadius: BorderRadius.circular(14)),
                    child: Icon(icon, color: AppTheme.primary, size: 22),
                  ),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                      Text(title, style: AppTheme.heading(main, 16, 600)),
                      const SizedBox(height: 2),
                      Text(subtitle, style: Theme.of(context).textTheme.bodyMedium?.copyWith(fontSize: 12)),
                    ]),
                  ),
                  if (trailing != null) trailing,
                  if (trailing == null && onTap != null) const Icon(Icons.chevron_right_rounded),
                ]),
                if (below != null) ...[const SizedBox(height: 12), below],
              ],
            ),
          ),
        ),
      ),
    );
  }
}
