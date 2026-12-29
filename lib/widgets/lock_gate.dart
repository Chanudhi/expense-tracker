import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../providers/expense_provider.dart';
import '../providers/lock_controller.dart';
import '../screens/lock_screen.dart';

/// Sits above the whole app: shows the lock screen while locked and tells the
/// controller when the app goes to / comes back from the background.
class LockGate extends StatefulWidget {
  final Widget child;
  const LockGate({super.key, required this.child});

  @override
  State<LockGate> createState() => _LockGateState();
}

class _LockGateState extends State<LockGate> with WidgetsBindingObserver {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    final lock = context.read<LockController>();
    if (state == AppLifecycleState.paused || state == AppLifecycleState.hidden) {
      lock.onPaused();
    } else if (state == AppLifecycleState.resumed) {
      lock.onResumed();
      context.read<ExpenseProvider>().processRecurring();
    }
  }

  @override
  Widget build(BuildContext context) {
    final locked = context.select<LockController, bool>((l) => l.locked);
    return Stack(
      children: [
        widget.child,
        Positioned.fill(
          child: AnimatedSwitcher(
            duration: const Duration(milliseconds: 350),
            child: locked ? const LockScreen(key: ValueKey('lock')) : const SizedBox.shrink(key: ValueKey('open')),
          ),
        ),
      ],
    );
  }
}
