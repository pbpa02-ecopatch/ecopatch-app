// Membuat PNG ikon launcher dari `assets/images/logo.svg`.
//
// Jalankan dari akar proyek, lalu buat ikon tiap platform:
//
//   flutter test tool/render_launcher_icon_test.dart
//   dart run flutter_launcher_icons
//
// Hasilnya `assets/icon/icon.png` (logo di atas krem, untuk ikon biasa) dan
// `assets/icon/icon_foreground.png` (logo transparan yang diperkecil agar
// aman dari pemotongan bentuk ikon adaptif Android).
import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:flutter_test/flutter_test.dart';

/// `--surface-100` di web (`AppColors.surface100`).
const Color _cream = Color(0xFFFDEDC9);
const double _size = 1024;

/// flutter_svg merender `mask` dengan alfa yang salah (warna jadi pucat).
/// Maskernya `mask-type:alpha` dengan isi pekat, jadi sama saja dengan
/// `clipPath` bentuk yang sama.
String _withClipPath(String svg) => svg
    .replaceFirst(RegExp(r'<mask [^>]*>'), '<clipPath id="ecopatch-logo-mask">')
    .replaceFirst('</mask>', '</clipPath>')
    .replaceFirst('mask="url(#ecopatch-logo-mask)"', 'clip-path="url(#ecopatch-logo-mask)"');

Future<void> _render(
  WidgetTester tester, {
  required String path,
  required double logoFraction,
  Color? background,
}) async {
  tester.view.physicalSize = const Size(_size, _size);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);

  final key = GlobalKey();
  final svg = _withClipPath(File('assets/images/logo.svg').readAsStringSync());
  await tester.pumpWidget(
    Directionality(
      textDirection: TextDirection.ltr,
      child: RepaintBoundary(
        key: key,
        child: Container(
          width: _size,
          height: _size,
          color: background,
          alignment: Alignment.center,
          child: SizedBox(
            width: _size * logoFraction,
            height: _size * logoFraction,
            child: SvgPicture.string(svg),
          ),
        ),
      ),
    ),
  );
  // SVG dimuat secara asinkron dari bundel aset.
  await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 300)));
  await tester.pump();

  final boundary = key.currentContext!.findRenderObject()! as RenderRepaintBoundary;
  final bytes = await tester.runAsync(() async {
    final image = await boundary.toImage();
    final data = await image.toByteData(format: ui.ImageByteFormat.png);
    return data!.buffer.asUint8List();
  });

  final file = File(path)..createSync(recursive: true);
  file.writeAsBytesSync(bytes!);
}

void main() {
  testWidgets('render ikon launcher', (tester) async {
    await _render(
      tester,
      path: 'assets/icon/icon.png',
      logoFraction: 0.68,
      background: _cream,
    );
    await _render(
      tester,
      path: 'assets/icon/icon_foreground.png',
      logoFraction: 0.56,
    );
  });
}
