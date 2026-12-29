import 'package:flutter/material.dart';
import '../theme.dart';
import '../widgets/anim.dart';
import '../widgets/fox_mascot.dart';

class SplashScreen extends StatelessWidget {
  const SplashScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final dark = Theme.of(context).brightness == Brightness.dark;
    final main = dark ? AppTheme.textMainDark : AppTheme.textMainLight;
    final secondary = dark ? AppTheme.textSecondaryDark : AppTheme.textSecondaryLight;

    return Scaffold(
      body: Container(
        decoration: BoxDecoration(gradient: AppTheme.backgroundGradient(dark)),
        child: SafeArea(
          child: Column(
            children: [
              const Spacer(flex: 3),
              TweenAnimationBuilder<double>(
                tween: Tween(begin: 0, end: 1),
                duration: const Duration(milliseconds: 1100),
                curve: Curves.elasticOut,
                builder: (context, v, child) => Transform.scale(scale: v, child: child),
                child: const FoxMascot(size: 220),
              ),
              const SizedBox(height: 12),
              TweenAnimationBuilder<double>(
                tween: Tween(begin: 0, end: 1),
                duration: const Duration(milliseconds: 1500),
                curve: const Interval(0.35, 1, curve: Curves.easeOutCubic),
                builder: (context, v, child) => Opacity(
                  opacity: v,
                  child: Transform.translate(offset: Offset(0, (1 - v) * 18), child: child),
                ),
                child: Column(
                  children: [
                    Text(kAppName, style: AppTheme.heading(AppTheme.primary, 46, 700)),
                    const SizedBox(height: 4),
                    Text(kTagline, style: AppTheme.body(secondary, 16, 600)),
                  ],
                ),
              ),
              const Spacer(flex: 2),
              const PawLoader(size: 20),
              const SizedBox(height: 10),
              Text('waking up the fox...', style: AppTheme.body(main.withAlpha(150), 13, 600)),
              const SizedBox(height: 36),
            ],
          ),
        ),
      ),
    );
  }
}
