import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../providers/nav_controller.dart';
import '../theme.dart';
import '../widgets/floating_nav.dart';
import 'add_transaction_screen.dart';
import 'all_transactions_screen.dart';
import 'dashboard_screen.dart';
import 'insights_screen.dart';
import 'profile_screen.dart';

class MainScreen extends StatelessWidget {
  const MainScreen({super.key});

  static const _pages = <Widget>[
    DashboardScreen(),
    InsightsScreen(),
    AddTransactionScreen(),
    AllTransactionsScreen(),
    ProfileScreen(),
  ];

  static const _items = [
    NavItem(Icons.home_outlined, Icons.home_rounded, 'Home'),
    NavItem(Icons.insights_rounded, Icons.insights_rounded, 'Insights'),
    NavItem(Icons.add_circle_outline_rounded, Icons.add_circle_rounded, 'Add'),
    NavItem(Icons.receipt_long_outlined, Icons.receipt_long_rounded, 'Activity'),
    NavItem(Icons.person_outline_rounded, Icons.person_rounded, 'Profile'),
  ];

  @override
  Widget build(BuildContext context) {
    final nav = context.watch<NavController>();
    final dark = Theme.of(context).brightness == Brightness.dark;

    return Container(
      decoration: BoxDecoration(gradient: AppTheme.backgroundGradient(dark)),
      child: Scaffold(
        backgroundColor: Colors.transparent,
        extendBody: true,
        body: AnimatedSwitcher(
          duration: const Duration(milliseconds: 350),
          switchInCurve: Curves.easeOutCubic,
          transitionBuilder: (child, animation) => FadeTransition(
            opacity: animation,
            child: SlideTransition(
              position: Tween(begin: const Offset(0, 0.03), end: Offset.zero).animate(animation),
              child: child,
            ),
          ),
          // Keeps page content above the floating bar.
          child: SafeArea(top: false, key: ValueKey(nav.index), child: _pages[nav.index]),
        ),
        bottomNavigationBar: FloatingNavBar(selected: nav.index, onTap: nav.go, items: _items),
      ),
    );
  }
}
