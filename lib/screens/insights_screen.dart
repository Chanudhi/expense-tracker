import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../providers/expense_provider.dart';
import '../theme.dart';
import '../widgets/anim.dart';
import '../widgets/insights_section.dart';

class InsightsScreen extends StatelessWidget {
  const InsightsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<ExpenseProvider>();
    final dark = Theme.of(context).brightness == Brightness.dark;
    final main = dark ? AppTheme.textMainDark : AppTheme.textMainLight;

    return Scaffold(
      backgroundColor: Colors.transparent,
      body: SafeArea(
        bottom: false,
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(20, 16, 20, 24),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              FadeSlideIn(child: Text('Insights', style: AppTheme.heading(main, 28, 600))),
              const SizedBox(height: 4),
              FadeSlideIn(index: 1, child: Text("What the fox noticed about your money", style: Theme.of(context).textTheme.bodyMedium)),
              const SizedBox(height: 20),
              FadeSlideIn(index: 2, child: InsightsSection(provider: provider)),
            ],
          ),
        ),
      ),
    );
  }
}
