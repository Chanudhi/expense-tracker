import 'package:flutter/foundation.dart';

/// Which bottom tab is showing. Screens can jump to another tab with [go].
class NavController extends ChangeNotifier {
  static const home = 0, insights = 1, add = 2, activity = 3, profile = 4;

  int _index = 0;
  int get index => _index;

  void go(int i) {
    if (i == _index) return;
    _index = i;
    notifyListeners();
  }
}
