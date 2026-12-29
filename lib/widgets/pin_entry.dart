import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../providers/lock_controller.dart';
import '../theme.dart';
import 'anim.dart';
import 'fox_mascot.dart';

/// Title, fox, PIN dots and a number pad. [onComplete] gets the PIN once it is
/// full and returns an error message, or null if it was accepted.
class PinEntryView extends StatefulWidget {
  final String title;
  final String? subtitle;
  final Future<String?> Function(String pin) onComplete;

  /// Shown bottom-left of the pad (e.g. a fingerprint button).
  final Widget? leading;
  const PinEntryView({super.key, required this.title, this.subtitle, required this.onComplete, this.leading});

  @override
  State<PinEntryView> createState() => _PinEntryViewState();
}

class _PinEntryViewState extends State<PinEntryView> with SingleTickerProviderStateMixin {
  String _pin = '';
  String? _error;
  bool _busy = false;
  late final AnimationController _shake =
      AnimationController(vsync: this, duration: const Duration(milliseconds: 450));

  @override
  void dispose() {
    _shake.dispose();
    super.dispose();
  }

  Future<void> _digit(String d) async {
    if (_busy || _pin.length >= kPinLength) return;
    HapticFeedback.selectionClick();
    setState(() {
      _pin += d;
      _error = null;
    });
    if (_pin.length == kPinLength) {
      _busy = true;
      await Future.delayed(const Duration(milliseconds: 140)); // let the last dot fill
      final err = await widget.onComplete(_pin);
      if (!mounted) return;
      if (err != null) {
        HapticFeedback.heavyImpact();
        _shake.forward(from: 0);
        setState(() {
          _error = err;
          _pin = '';
        });
      }
      _busy = false;
    }
  }

  void _back() {
    if (_busy || _pin.isEmpty) return;
    HapticFeedback.selectionClick();
    setState(() => _pin = _pin.substring(0, _pin.length - 1));
  }

  @override
  Widget build(BuildContext context) {
    final dark = Theme.of(context).brightness == Brightness.dark;
    final main = dark ? AppTheme.textMainDark : AppTheme.textMainLight;
    final secondary = dark ? AppTheme.textSecondaryDark : AppTheme.textSecondaryLight;

    return LayoutBuilder(
      builder: (context, box) {
        final compact = box.maxHeight < 640;
        return Column(
          children: [
            const Spacer(),
            FoxMascot(size: compact ? 96 : 130, mood: _error == null ? FoxMood.happy : FoxMood.worried),
            const SizedBox(height: 8),
            Text(widget.title, textAlign: TextAlign.center, style: AppTheme.heading(main, 26, 600)),
            const SizedBox(height: 6),
            SizedBox(
              height: 40,
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 32),
                child: Text(
                  _error ?? widget.subtitle ?? '',
                  textAlign: TextAlign.center,
                  style: AppTheme.body(_error == null ? secondary : AppTheme.expense, 14, 700),
                ),
              ),
            ),
            const SizedBox(height: 8),
            AnimatedBuilder(
              animation: _shake,
              builder: (context, child) => Transform.translate(
                offset: Offset(math.sin(_shake.value * math.pi * 6) * 14 * (1 - _shake.value), 0),
                child: child,
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  for (var i = 0; i < kPinLength; i++)
                    AnimatedContainer(
                      duration: const Duration(milliseconds: 200),
                      curve: Curves.easeOutBack,
                      margin: const EdgeInsets.symmetric(horizontal: 9),
                      width: i < _pin.length ? 20 : 16,
                      height: i < _pin.length ? 20 : 16,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: i < _pin.length ? (_error != null ? AppTheme.expense : AppTheme.primary) : Colors.transparent,
                        border: Border.all(color: AppTheme.primary.withAlpha(i < _pin.length ? 255 : 120), width: 2),
                      ),
                    ),
                ],
              ),
            ),
            const Spacer(),
            _pad(context, main, compact),
            SizedBox(height: compact ? 12 : 28),
          ],
        );
      },
    );
  }

  Widget _pad(BuildContext context, Color main, bool compact) {
    final size = compact ? 62.0 : 72.0;
    Widget key(String label) => _Key(size: size, onTap: () => _digit(label), child: Text(label, style: AppTheme.heading(main, 28, 600)));
    return Column(
      children: [
        for (final row in const [
          ['1', '2', '3'],
          ['4', '5', '6'],
          ['7', '8', '9'],
        ])
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 7),
            child: Row(mainAxisAlignment: MainAxisAlignment.center, children: [for (final d in row) key(d)]),
          ),
        Padding(
          padding: const EdgeInsets.symmetric(vertical: 7),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              SizedBox(width: size + 28, height: size, child: Center(child: widget.leading)),
              key('0'),
              _Key(size: size, plain: true, onTap: _back, child: Icon(Icons.backspace_outlined, color: main, size: 26)),
            ],
          ),
        ),
      ],
    );
  }
}

class _Key extends StatelessWidget {
  final double size;
  final Widget child;
  final VoidCallback onTap;
  final bool plain;
  const _Key({required this.size, required this.child, required this.onTap, this.plain = false});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 14),
      child: Bounce(
        onTap: onTap,
        child: Container(
          width: size,
          height: size,
          alignment: Alignment.center,
          decoration: plain ? null : AppTheme.soft(context, size / 2),
          child: child,
        ),
      ),
    );
  }
}
