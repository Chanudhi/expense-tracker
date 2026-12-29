import 'package:flutter/services.dart';

/// Talks to Android to hide the app from screenshots and the recent-apps view.
class PrivacyService {
  static const _channel = MethodChannel('pennyfox/privacy');

  Future<void> setSecure(bool on) async {
    try {
      await _channel.invokeMethod('setSecure', {'on': on});
    } on MissingPluginException {
      // Not running on Android (tests, desktop): nothing to do.
    } on PlatformException {
      // Ignore: privacy flag is best-effort.
    }
  }
}
