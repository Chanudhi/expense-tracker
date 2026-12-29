import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../providers/expense_provider.dart';
import '../theme.dart';
import '../widgets/fox_mascot.dart';
import 'lock_settings_screen.dart';

/// Three friendly steps on first launch: name, currency, privacy.
class OnboardingScreen extends StatefulWidget {
  const OnboardingScreen({super.key});

  @override
  State<OnboardingScreen> createState() => _OnboardingScreenState();
}

class _OnboardingScreenState extends State<OnboardingScreen> {
  final _name = TextEditingController();
  String _currency = 'Rs';
  int _step = 0;

  @override
  void dispose() {
    _name.dispose();
    super.dispose();
  }

  Future<void> _finish() =>
      context.read<ExpenseProvider>().completeOnboarding(name: _name.text, currency: _currency);

  @override
  Widget build(BuildContext context) {
    final dark = Theme.of(context).brightness == Brightness.dark;
    final main = dark ? AppTheme.textMainDark : AppTheme.textMainLight;
    final secondary = dark ? AppTheme.textSecondaryDark : AppTheme.textSecondaryLight;

    final steps = <({String title, String text, Widget body})>[
      (
        title: 'Hi, I am your Pennyfox!',
        text: 'I will help you see where your money goes. What should I call you?',
        body: TextField(
          controller: _name,
          textCapitalization: TextCapitalization.words,
          textAlign: TextAlign.center,
          style: AppTheme.heading(main, 22, 600),
          decoration: const InputDecoration(hintText: 'Your name (optional)'),
          onSubmitted: (_) => setState(() => _step = 1),
        ),
      ),
      (
        title: 'Which money do you use?',
        text: 'You can change this any time in Profile.',
        body: Wrap(
          alignment: WrapAlignment.center,
          spacing: 10,
          runSpacing: 10,
          children: [
            for (final c in kCurrencies.entries)
              ChoiceChip(
                label: Text('${c.key}  ${c.value}'),
                selected: _currency == c.key,
                showCheckmark: false,
                selectedColor: AppTheme.primary,
                labelStyle: TextStyle(color: _currency == c.key ? Colors.white : main, fontWeight: FontWeight.w700),
                onSelected: (_) => setState(() => _currency = c.key),
              ),
          ],
        ),
      ),
      (
        title: 'Keep it private',
        text: 'Everything stays on this phone. Want a PIN or fingerprint so only you can open the app?',
        body: OutlinedButton.icon(
          icon: const Icon(Icons.lock_outline_rounded),
          label: const Text('Set up app lock'),
          onPressed: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const LockSettingsScreen())),
        ),
      ),
    ];
    final s = steps[_step];
    final last = _step == steps.length - 1;

    return Material(
      child: Container(
        decoration: BoxDecoration(gradient: AppTheme.backgroundGradient(dark)),
        child: SafeArea(
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 28),
            child: Column(
              children: [
                Align(
                  alignment: Alignment.centerRight,
                  child: TextButton(onPressed: _finish, child: const Text('Skip')),
                ),
                const Spacer(),
                FoxMascot(size: 150, mood: _step == 2 ? FoxMood.worried : FoxMood.happy),
                const SizedBox(height: 16),
                AnimatedSwitcher(
                  duration: const Duration(milliseconds: 300),
                  child: Column(
                    key: ValueKey(_step),
                    children: [
                      Text(s.title, textAlign: TextAlign.center, style: AppTheme.heading(main, 28, 600)),
                      const SizedBox(height: 10),
                      Text(s.text, textAlign: TextAlign.center, style: AppTheme.body(secondary, 15, 600)),
                      const SizedBox(height: 28),
                      s.body,
                    ],
                  ),
                ),
                const Spacer(),
                Row(mainAxisAlignment: MainAxisAlignment.center, children: [
                  for (var i = 0; i < steps.length; i++)
                    AnimatedContainer(
                      duration: const Duration(milliseconds: 250),
                      margin: const EdgeInsets.symmetric(horizontal: 4),
                      width: i == _step ? 22 : 8,
                      height: 8,
                      decoration: BoxDecoration(
                        color: i == _step ? AppTheme.primary : AppTheme.primary.withAlpha(70),
                        borderRadius: BorderRadius.circular(4),
                      ),
                    ),
                ]),
                const SizedBox(height: 20),
                SizedBox(
                  width: double.infinity,
                  height: 56,
                  child: ElevatedButton(
                    onPressed: last ? _finish : () => setState(() => _step++),
                    child: Text(last ? "Let's go!" : 'Next', style: AppTheme.heading(Colors.white, 18, 600)),
                  ),
                ),
                const SizedBox(height: 24),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
