import 'package:flutter/material.dart';
import 'package:expense_tracker/main.dart';
import 'package:expense_tracker/providers/expense_provider.dart';
import 'package:expense_tracker/providers/lock_controller.dart';
import 'package:expense_tracker/providers/nav_controller.dart';
import 'package:expense_tracker/providers/reminder_controller.dart';
import 'package:expense_tracker/services/reminder_service.dart';
import 'package:expense_tracker/screens/lock_screen.dart';
import 'package:expense_tracker/services/biometric_service.dart';
import 'package:expense_tracker/theme.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

class NoBio implements BiometricGate {
  @override
  Future<bool> get isAvailable async => false;
  @override
  Future<bool> authenticate(String reason) async => false;
}

Widget app(SharedPreferences prefs) => MultiProvider(
      providers: [
        ChangeNotifierProvider(create: (_) => ExpenseProvider(prefs)),
        ChangeNotifierProvider(create: (_) => ThemeProvider(prefs)),
        ChangeNotifierProvider(create: (_) => NavController()),
        ChangeNotifierProvider(create: (_) => LockController(prefs, biometrics: NoBio())),
        ChangeNotifierProvider(create: (_) => ReminderController(prefs, reminders: FakeReminders())),
      ],
      child: const MyApp(),
    );

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  testWidgets('splash shows, then the app opens on Home with all tabs', (tester) async {
    SharedPreferences.setMockInitialValues({});
    final prefs = await SharedPreferences.getInstance();

    await tester.pumpWidget(app(prefs));

    expect(find.text(kAppName), findsOneWidget); // splash
    await tester.pump(const Duration(seconds: 4)); // splash timer + fade

    // First run: the welcome tour, then the app.
    expect(find.text("Hi, I am your Pennyfox!"), findsOneWidget);
    await tester.tap(find.text("Skip"));
    await tester.pump(const Duration(seconds: 1));

    for (final label in ['Home', 'Insights', 'Add', 'Activity', 'Profile']) {
      expect(find.text(label), findsOneWidget);
    }

    await tester.tap(find.text('Insights'));
    await tester.pump(const Duration(seconds: 1));
    expect(find.text('Forecast & tips'), findsOneWidget);
  });

  testWidgets('a locked app asks for the PIN: wrong PIN is refused, right PIN opens it', (tester) async {
    SharedPreferences.setMockInitialValues({});
    final prefs = await SharedPreferences.getInstance();
    await tester.runAsync(() => LockController(prefs, biometrics: NoBio()).setPin('1234')); // then "restart"
    await tester.runAsync(() => ExpenseProvider(prefs).completeOnboarding());

    await tester.pumpWidget(app(prefs));
    await tester.pump(const Duration(seconds: 4));
    expect(find.text('Welcome back'), findsOneWidget);

    Future<void> type(String pin) async {
      for (final d in pin.split('')) {
        await tester.tap(find.descendant(of: find.byType(LockScreen), matching: find.text(d)));
        await tester.pump(const Duration(milliseconds: 20));
      }
      await tester.pump(const Duration(milliseconds: 300));
    }

    await type('9999');
    expect(find.textContaining('Not quite'), findsOneWidget);
    expect(find.text('Welcome back'), findsOneWidget);

    await type('1234');
    await tester.pump(const Duration(seconds: 1));
    expect(find.text('Welcome back'), findsNothing);
  });
}

class FakeReminders implements ReminderGate {
  @override
  Future<bool> requestPermission() async => true;
  @override
  Future<void> scheduleDaily(int hour, int minute) async {}
  @override
  Future<void> cancel() async {}
  @override
  Future<void> showNow() async {}
}
