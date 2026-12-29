import 'package:expense_tracker/providers/reminder_controller.dart';
import 'package:expense_tracker/services/reminder_service.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

class Spy implements ReminderGate {
  bool allow = true;
  final calls = <String>[];
  @override
  Future<bool> requestPermission() async => allow;
  @override
  Future<void> scheduleDaily(int hour, int minute) async => calls.add('schedule $hour:$minute');
  @override
  Future<void> cancel() async => calls.add('cancel');
  @override
  Future<void> showNow() async => calls.add('now');
}

void main() {
  late SharedPreferences prefs;
  late Spy spy;
  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    prefs = await SharedPreferences.getInstance();
    spy = Spy();
  });

  test('off by default, 8 pm when first enabled', () {
    final r = ReminderController(prefs, reminders: spy);
    expect(r.enabled, false);
    expect(r.time, const TimeOfDay(hour: 20, minute: 0));
  });

  test('enabling schedules at the chosen time and survives restart', () async {
    final r = ReminderController(prefs, reminders: spy);
    expect(await r.enable(const TimeOfDay(hour: 21, minute: 30)), true);
    expect(spy.calls, ['schedule 21:30']);
    final again = ReminderController(prefs, reminders: spy);
    expect(again.enabled, true);
    expect(again.time, const TimeOfDay(hour: 21, minute: 30));
  });

  test('refused permission leaves it off and schedules nothing', () async {
    spy.allow = false;
    final r = ReminderController(prefs, reminders: spy);
    expect(await r.enable(const TimeOfDay(hour: 9, minute: 0)), false);
    expect(r.enabled, false);
    expect(spy.calls, isEmpty);
  });

  test('changing time reschedules only when on; disabling cancels; refresh re-schedules', () async {
    final r = ReminderController(prefs, reminders: spy);
    await r.setTime(const TimeOfDay(hour: 7, minute: 15)); // off: just remembered
    expect(spy.calls, isEmpty);
    await r.enable(const TimeOfDay(hour: 7, minute: 15));
    await r.setTime(const TimeOfDay(hour: 8, minute: 0));
    await r.refresh();
    await r.disable();
    await r.refresh(); // off again: nothing
    expect(spy.calls, ['schedule 7:15', 'schedule 8:0', 'schedule 8:0', 'cancel']);
    expect(r.enabled, false);
  });
}
