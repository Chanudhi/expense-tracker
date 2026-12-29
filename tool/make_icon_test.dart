// Run with: flutter test tool/make_icon_test.dart
// Renders the fox into PNGs used by flutter_launcher_icons.
import 'dart:io';
import 'dart:ui' as ui;

import 'package:expense_tracker/widgets/fox_mascot.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

Future<void> render(String path, {required bool background, required double foxScale}) async {
  const s = 1024.0;
  final recorder = ui.PictureRecorder();
  final canvas = Canvas(recorder);
  if (background) {
    canvas.drawRect(
      const Rect.fromLTWH(0, 0, s, s),
      Paint()..shader = ui.Gradient.linear(Offset.zero, const Offset(s, s), const [Color(0xFF8E7BFF), Color(0xFF6B4EFF)]),
    );
  }
  final fox = s * foxScale;
  canvas.save();
  canvas.translate((s - fox) / 2, (s - fox) / 2 + fox * 0.05);
  FoxPainter(0.12, FoxMood.happy).paint(canvas, Size(fox, fox));
  canvas.restore();
  final image = await recorder.endRecording().toImage(s.toInt(), s.toInt());
  final bytes = await image.toByteData(format: ui.ImageByteFormat.png);
  File(path).writeAsBytesSync(bytes!.buffer.asUint8List());
}

void main() {
  test('render icons', () async {
    await render('assets/icon/icon.png', background: true, foxScale: 0.85);
    await render('assets/icon/icon_fg.png', background: false, foxScale: 0.62);
  });
}
