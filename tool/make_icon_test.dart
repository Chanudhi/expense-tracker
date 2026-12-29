// Run with: flutter test tool/make_icon_test.dart
// Renders the fox into the Android launcher icon files.
import 'dart:io';
import 'dart:ui' as ui;

import 'package:expense_tracker/widgets/fox_mascot.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

Future<void> render(String path, int px, {required bool background, required double foxScale, bool round = false}) async {
  final s = px.toDouble();
  final recorder = ui.PictureRecorder();
  final canvas = Canvas(recorder);
  if (round) canvas.clipRRect(RRect.fromRectXY(Rect.fromLTWH(0, 0, s, s), s * .22, s * .22));
  if (background) {
    canvas.drawRect(
      Rect.fromLTWH(0, 0, s, s),
      Paint()..shader = ui.Gradient.linear(Offset.zero, Offset(s, s), const [Color(0xFF8E7BFF), Color(0xFF6B4EFF)]),
    );
  }
  final fox = s * foxScale;
  canvas.save();
  canvas.translate((s - fox) / 2, (s - fox) / 2 + fox * 0.05);
  FoxPainter(0.12, FoxMood.happy).paint(canvas, Size(fox, fox));
  canvas.restore();
  final image = await recorder.endRecording().toImage(px, px);
  final bytes = await image.toByteData(format: ui.ImageByteFormat.png);
  File(path).createSync(recursive: true);
  File(path).writeAsBytesSync(bytes!.buffer.asUint8List());
}

void main() {
  test('render icons', () async {
    const res = 'android/app/src/main/res';
    await render('assets/icon/icon.png', 1024, background: true, foxScale: 0.85, round: true);
    const sizes = {'mdpi': 48, 'hdpi': 72, 'xhdpi': 96, 'xxhdpi': 144, 'xxxhdpi': 192};
    for (final e in sizes.entries) {
      await render('$res/mipmap-${e.key}/ic_launcher.png', e.value, background: true, foxScale: 0.88, round: true);
    }
    // Adaptive icon: 108dp canvas, content kept inside the central 66% safe zone.
    await render('$res/drawable-xxxhdpi/ic_launcher_foreground.png', 432, background: false, foxScale: 0.62);
    File('$res/mipmap-anydpi-v26/ic_launcher.xml')
      ..createSync(recursive: true)
      ..writeAsStringSync('''<?xml version="1.0" encoding="utf-8"?>
<adaptive-icon xmlns:android="http://schemas.android.com/apk/res/android">
    <background android:drawable="@color/ic_launcher_background"/>
    <foreground android:drawable="@drawable/ic_launcher_foreground"/>
</adaptive-icon>
''');
    File('$res/values/ic_launcher_background.xml')
      ..createSync(recursive: true)
      ..writeAsStringSync('''<?xml version="1.0" encoding="utf-8"?>
<resources>
    <color name="ic_launcher_background">#6B4EFF</color>
</resources>
''');
  });
}
