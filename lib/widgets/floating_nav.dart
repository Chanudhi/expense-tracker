import 'package:flutter/material.dart';
import '../theme.dart';

class NavItem {
  final IconData icon;
  final IconData activeIcon;
  final String label;
  const NavItem(this.icon, this.activeIcon, this.label);
}

/// A floating, rounded pill bar. The selected tab gets a soft bubble and a
/// little bounce.
class FloatingNavBar extends StatelessWidget {
  final int selected;
  final ValueChanged<int> onTap;
  final List<NavItem> items;
  const FloatingNavBar({super.key, required this.selected, required this.onTap, required this.items});

  @override
  Widget build(BuildContext context) {
    final dark = Theme.of(context).brightness == Brightness.dark;
    final inactive = dark ? AppTheme.textSecondaryDark : AppTheme.textSecondaryLight;

    return SafeArea(
      top: false,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(18, 0, 18, 12),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 8),
          decoration: BoxDecoration(
            color: dark ? const Color(0xFF2B2438).withAlpha(240) : Colors.white.withAlpha(235),
            borderRadius: BorderRadius.circular(36),
            border: Border.all(color: Colors.white.withAlpha(dark ? 20 : 180)),
            boxShadow: [BoxShadow(color: const Color(0xFF8C5A3C).withAlpha(dark ? 60 : 45), blurRadius: 28, offset: const Offset(0, 10))],
          ),
          child: Row(
            children: [
              for (var i = 0; i < items.length; i++)
                Expanded(
                  child: _Tab(
                    item: items[i],
                    selected: i == selected,
                    inactive: inactive,
                    onTap: () => onTap(i),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

class _Tab extends StatelessWidget {
  final NavItem item;
  final bool selected;
  final Color inactive;
  final VoidCallback onTap;
  const _Tab({required this.item, required this.selected, required this.inactive, required this.onTap});

  @override
  Widget build(BuildContext context) {
    final color = selected ? AppTheme.primary : inactive;
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 320),
        curve: Curves.easeOutBack,
        padding: const EdgeInsets.symmetric(vertical: 8),
        decoration: BoxDecoration(
          color: selected ? AppTheme.primary.withAlpha(34) : Colors.transparent,
          borderRadius: BorderRadius.circular(26),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            AnimatedScale(
              scale: selected ? 1.18 : 1,
              duration: const Duration(milliseconds: 380),
              curve: Curves.elasticOut,
              child: Icon(selected ? item.activeIcon : item.icon, color: color, size: 24),
            ),
            const SizedBox(height: 2),
            Text(item.label, maxLines: 1, style: AppTheme.heading(color, 11, selected ? 600 : 500)),
          ],
        ),
      ),
    );
  }
}
