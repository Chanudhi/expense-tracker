import 'package:expense_tracker/providers/expense_provider.dart';
import 'package:expense_tracker/providers/lock_controller.dart';
import 'package:expense_tracker/services/biometric_service.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

class FakeBio implements BiometricGate {
  bool available = true;
  bool succeeds = true;
  int prompts = 0;
  @override
  Future<bool> get isAvailable async => available;
  @override
  Future<bool> authenticate(String reason) async {
    prompts++;
    return succeeds;
  }
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  late DateTime now;
  late FakeBio bio;
  late SharedPreferences prefs;

  Future<LockController> make() async {
    return LockController(prefs, biometrics: bio, clock: () => now);
  }

  setUp(() async {
    now = DateTime(2026, 7, 15, 12);
    bio = FakeBio();
    SharedPreferences.setMockInitialValues({});
    prefs = await SharedPreferences.getInstance();
  });

  test('starts unlocked with no PIN, locked on cold start once a PIN exists', () async {
    final a = await make();
    expect(a.enabled, false);
    expect(a.locked, false);

    await a.setPin('1234');
    expect(a.enabled, true);
    expect(a.locked, false); // just set it, no need to lock out the user

    final restarted = await make(); // app restart
    expect(restarted.locked, true);
  });

  test('the PIN is not stored in plain text', () async {
    final a = await make();
    await a.setPin('4821');
    expect(prefs.getKeys().any((k) => (prefs.get(k)).toString().contains('4821')), false);
  });

  test('right PIN passes, wrong PIN fails', () async {
    final a = await make();
    await a.setPin('1234');
    expect(a.verifyPin('1234'), PinResult.ok);
    expect(a.verifyPin('0000'), PinResult.wrong);
  });

  test('5 wrong tries cause a cooldown, which ends and then resets on success', () async {
    final a = await make();
    await a.setPin('1234');
    for (var i = 0; i < 5; i++) {
      expect(a.verifyPin('9999'), PinResult.wrong);
    }
    expect(a.cooldownLeft.inSeconds, 30);
    expect(a.verifyPin('1234'), PinResult.coolingDown); // even the right PIN waits

    now = now.add(const Duration(seconds: 31));
    expect(a.cooldownLeft, Duration.zero);
    expect(a.verifyPin('1234'), PinResult.ok);
    expect(a.triesLeft, 5);
  });

  test('cooldown survives an app restart and grows on repeat offences', () async {
    final a = await make();
    await a.setPin('1234');
    for (var i = 0; i < 5; i++) {
      a.verifyPin('9999');
    }
    final b = await make();
    expect(b.verifyPin('1234'), PinResult.coolingDown);

    now = now.add(const Duration(seconds: 31));
    for (var i = 0; i < 5; i++) {
      b.verifyPin('9999');
    }
    expect(b.cooldownLeft.inSeconds, 60);
  });

  test('auto-lock respects the delay', () async {
    final a = await make();
    await a.setPin('1234');
    await a.setAutoLockSeconds(30);

    a.onPaused();
    now = now.add(const Duration(seconds: 10));
    a.onResumed();
    expect(a.locked, false);

    a.onPaused();
    now = now.add(const Duration(seconds: 45));
    a.onResumed();
    expect(a.locked, true);
  });

  test('a second pause event while returning (Android sends hidden) does not reset the timer', () async {
    final a = await make();
    await a.setPin('1234');
    await a.setAutoLockSeconds(30);
    a.onPaused();
    now = now.add(const Duration(seconds: 45));
    a.onPaused(); // hidden fires again as the app returns
    a.onResumed();
    expect(a.locked, true);
  });

  test('"right away" locks on every return', () async {
    final a = await make();
    await a.setPin('1234');
    await a.setAutoLockSeconds(0);
    a.onPaused();
    a.onResumed();
    expect(a.locked, true);
  });

  test('biometric unlock works, and its system dialog does not re-lock the app', () async {
    final a = await make();
    await a.setPin('1234');
    expect(await a.setBiometric(true), true);
    await a.setAutoLockSeconds(0);

    a.lock();
    expect(await a.tryBiometric(), true);
    expect(a.locked, false);

    // The dialog closing produces a paused/resumed pair right after auth.
    a.onPaused();
    a.onResumed();
    expect(a.locked, false);
  });

  test('biometrics cannot be turned on if unavailable or if the check fails', () async {
    final a = await make();
    await a.setPin('1234');
    bio.available = false;
    expect(await a.setBiometric(true), false);
    bio.available = true;
    bio.succeeds = false;
    expect(await a.setBiometric(true), false);
    expect(a.biometricEnabled, false);
  });

  test('turning the lock off clears the PIN', () async {
    final a = await make();
    await a.setPin('1234');
    await a.disable();
    expect(a.enabled, false);
    expect((await make()).locked, false);
  });

  test('hide amounts masks every formatted amount', () async {
    final p = ExpenseProvider(prefs, clock: () => now);
    expect(p.money(1234.5), contains('1,234.50'));
    await p.setHideAmounts(true);
    expect(p.money(1234.5), isNot(contains('1,234')));
    expect(p.money(1234.5), contains('••••'));
  });
}
