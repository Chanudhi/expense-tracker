import 'dart:convert';
import 'dart:math';

import 'package:crypto/crypto.dart';
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../services/biometric_service.dart';
import '../services/privacy_service.dart';

const int kPinLength = 4;

enum PinResult { ok, wrong, coolingDown }

/// App lock: a PIN (stored only as a salted, slow hash), optional biometrics,
/// auto-lock when the app is in the background, and a cooldown after repeated
/// wrong PINs.
class LockController extends ChangeNotifier {
  LockController(
    this._prefs, {
    BiometricGate? biometrics,
    PrivacyService? privacy,
    DateTime Function()? clock,
  })  : _bio = biometrics ?? DeviceBiometrics(),
        _privacy = privacy ?? PrivacyService(),
        _clock = clock ?? DateTime.now {
    _locked = enabled; // a cold start always begins locked
    _applyPrivacy();
  }

  static const _hashKey = 'lock_hash';
  static const _saltKey = 'lock_salt';
  static const _bioKey = 'lock_biometric';
  static const _delayKey = 'lock_delay_s';
  static const _secureKey = 'lock_secure_screen';
  static const _failedKey = 'lock_failed';
  static const _untilKey = 'lock_until_ms';
  static const _hashRounds = 20000;
  static const _triesPerRound = 5;

  final SharedPreferences _prefs;
  final BiometricGate _bio;
  final PrivacyService _privacy;
  final DateTime Function() _clock;

  late bool _locked;
  DateTime? _pausedAt;
  DateTime? _ignoreResumeUntil;
  bool _authBusy = false;

  bool get enabled => _prefs.getString(_hashKey) != null;
  bool get locked => _locked;
  bool get biometricEnabled => enabled && (_prefs.getBool(_bioKey) ?? false);
  bool get secureScreen => _prefs.getBool(_secureKey) ?? true;

  /// Seconds the app may sit in the background before it locks (0 = always).
  int get autoLockSeconds => _prefs.getInt(_delayKey) ?? 30;

  int get _failed => _prefs.getInt(_failedKey) ?? 0;
  int get triesLeft => _triesPerRound - (_failed % _triesPerRound);

  Duration get cooldownLeft {
    final ms = _prefs.getInt(_untilKey);
    if (ms == null) return Duration.zero;
    final left = DateTime.fromMillisecondsSinceEpoch(ms).difference(_clock());
    return left.isNegative ? Duration.zero : left;
  }

  Future<bool> get biometricsAvailable => _bio.isAvailable;

  // ---------- PIN ----------

  String _hash(String pin, String salt) {
    final bytes = utf8.encode('$salt:$pin');
    var digest = sha256.convert(bytes);
    for (var i = 0; i < _hashRounds; i++) {
      digest = sha256.convert([...digest.bytes, ...bytes]);
    }
    return base64.encode(digest.bytes);
  }

  bool _sameConstantTime(String a, String b) {
    if (a.length != b.length) return false;
    var diff = 0;
    for (var i = 0; i < a.length; i++) {
      diff |= a.codeUnitAt(i) ^ b.codeUnitAt(i);
    }
    return diff == 0;
  }

  Future<void> setPin(String pin) async {
    final firstTime = !enabled;
    final rnd = Random.secure();
    final salt = base64.encode(List<int>.generate(16, (_) => rnd.nextInt(256)));
    await _prefs.setString(_saltKey, salt);
    await _prefs.setString(_hashKey, _hash(pin, salt));
    if (firstTime) await _prefs.setBool(_secureKey, true);
    await _clearFailures();
    _locked = false;
    await _applyPrivacy();
    notifyListeners();
  }

  PinResult verifyPin(String pin) {
    if (cooldownLeft > Duration.zero) return PinResult.coolingDown;
    final salt = _prefs.getString(_saltKey);
    final stored = _prefs.getString(_hashKey);
    if (salt == null || stored == null) return PinResult.ok;

    if (_sameConstantTime(_hash(pin, salt), stored)) {
      _clearFailures();
      return PinResult.ok;
    }
    final failed = _failed + 1;
    _prefs.setInt(_failedKey, failed);
    if (failed % _triesPerRound == 0) {
      final seconds = min(600, 30 * (1 << (failed ~/ _triesPerRound - 1).clamp(0, 5)));
      _prefs.setInt(_untilKey, _clock().add(Duration(seconds: seconds)).millisecondsSinceEpoch);
    }
    notifyListeners();
    return PinResult.wrong;
  }

  Future<void> _clearFailures() async {
    await _prefs.remove(_failedKey);
    await _prefs.remove(_untilKey);
  }

  /// Turns the lock off completely (also used by "forgot PIN" after wiping data).
  Future<void> disable() async {
    for (final k in [_hashKey, _saltKey, _bioKey]) {
      await _prefs.remove(k);
    }
    await _clearFailures();
    _locked = false;
    await _applyPrivacy();
    notifyListeners();
  }

  // ---------- biometrics ----------

  /// Returns true if biometrics are now on (after the user proved it works).
  Future<bool> setBiometric(bool on) async {
    if (!on) {
      await _prefs.setBool(_bioKey, false);
      notifyListeners();
      return false;
    }
    if (!enabled || !await _bio.isAvailable) return false;
    final ok = await _runAuth('Confirm it is you to turn on fingerprint / face unlock');
    if (ok) await _prefs.setBool(_bioKey, true);
    notifyListeners();
    return ok;
  }

  Future<bool> tryBiometric() async {
    if (!locked || !biometricEnabled || cooldownLeft > Duration.zero) return false;
    final ok = await _runAuth('Unlock Pennyfox');
    if (ok) unlock();
    return ok;
  }

  Future<bool> _runAuth(String reason) async {
    _authBusy = true;
    try {
      return await _bio.authenticate(reason);
    } finally {
      _authBusy = false;
      // The system dialog closing triggers a "resumed" event; don't treat it as
      // the user coming back from another app.
      _ignoreResumeUntil = _clock().add(const Duration(seconds: 2));
    }
  }

  // ---------- locking ----------

  void unlock() {
    if (!_locked) return;
    _locked = false;
    notifyListeners();
  }

  void lock() {
    if (!enabled || _locked) return;
    _locked = true;
    notifyListeners();
  }

  void onPaused() {
    if (!enabled || _authBusy) return;
    // Android also sends hidden on the way back; keep the first timestamp.
    _pausedAt ??= _clock();
  }

  void onResumed() {
    final at = _pausedAt;
    _pausedAt = null;
    if (!enabled || _authBusy || at == null) return;
    final ignore = _ignoreResumeUntil;
    if (ignore != null && _clock().isBefore(ignore)) return;
    if (_clock().difference(at).inSeconds >= autoLockSeconds) lock();
  }

  // ---------- settings ----------

  Future<void> setAutoLockSeconds(int seconds) async {
    await _prefs.setInt(_delayKey, seconds);
    notifyListeners();
  }

  Future<void> setSecureScreen(bool on) async {
    await _prefs.setBool(_secureKey, on);
    await _applyPrivacy();
    notifyListeners();
  }

  Future<void> _applyPrivacy() => _privacy.setSecure(enabled && secureScreen);
}
