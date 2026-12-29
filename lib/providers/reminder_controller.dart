import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../services/reminder_service.dart';

/// Whether the daily reminder is on, and when.
class ReminderController extends ChangeNotifier {
  ReminderController(this._prefs, {ReminderGate? reminders}) : _gate = reminders ?? DeviceReminders();

  static const _onKey = 'reminder_on';
  static const _hourKey = 'reminder_hour';
  static const _minuteKey = 'reminder_minute';

  final SharedPreferences _prefs;
  final ReminderGate _gate;

  bool get enabled => _prefs.getBool(_onKey) ?? false;
  TimeOfDay get time => TimeOfDay(hour: _prefs.getInt(_hourKey) ?? 20, minute: _prefs.getInt(_minuteKey) ?? 0);

  /// Turns it on. Returns false (and stays off) if Android permission is refused.
  Future<bool> enable(TimeOfDay at) async {
    if (!await _gate.requestPermission()) return false;
    await _prefs.setInt(_hourKey, at.hour);
    await _prefs.setInt(_minuteKey, at.minute);
    await _prefs.setBool(_onKey, true);
    await _gate.scheduleDaily(at.hour, at.minute);
    notifyListeners();
    return true;
  }

  Future<void> setTime(TimeOfDay at) async {
    await _prefs.setInt(_hourKey, at.hour);
    await _prefs.setInt(_minuteKey, at.minute);
    if (enabled) await _gate.scheduleDaily(at.hour, at.minute);
    notifyListeners();
  }

  Future<void> disable() async {
    await _prefs.setBool(_onKey, false);
    await _gate.cancel();
    notifyListeners();
  }

  /// Call at app start so the schedule survives daylight-saving changes.
  Future<void> refresh() async {
    if (!enabled) return;
    try {
      await _gate.scheduleDaily(time.hour, time.minute);
    } catch (_) {
      // Scheduling is best effort.
    }
  }

  Future<void> sendTest() => _gate.showNow();
}
