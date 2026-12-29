import 'package:expense_tracker/main.dart';
import 'package:expense_tracker/providers/expense_provider.dart';
import 'package:expense_tracker/providers/nav_controller.dart';
import 'package:expense_tracker/theme.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  testWidgets('splash shows, then the app opens on Home with all tabs', (tester) async {
    SharedPreferences.setMockInitialValues({});
    final prefs = await SharedPreferences.getInstance();

    await tester.pumpWidget(MultiProvider(
      providers: [
        ChangeNotifierProvider(create: (_) => ExpenseProvider(prefs)),
        ChangeNotifierProvider(create: (_) => ThemeProvider(prefs)),
        ChangeNotifierProvider(create: (_) => NavController()),
      ],
      child: const MyApp(),
    ));

    expect(find.text(kAppName), findsOneWidget); // splash
    await tester.pump(const Duration(seconds: 4)); // splash timer + fade

    for (final label in ['Home', 'Insights', 'Add', 'Activity', 'Profile']) {
      expect(find.text(label), findsOneWidget);
    }

    await tester.tap(find.text('Insights'));
    await tester.pump(const Duration(seconds: 1));
    expect(find.text('Forecast & tips'), findsOneWidget);
  });
}
