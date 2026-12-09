import 'dart:math' as math;

import 'package:flutter/material.dart';

import 'package:ecopatch_app/theme/app_colors.dart';

/// Tanaman tomat dalam pot yang tumbuh mengikuti [growth].
///
/// 0 = benih, 1/3 = tunas, 2/3 = tanaman berdaun, 1 = siap panen.
class GrowingPlantPainter extends CustomPainter {
  const GrowingPlantPainter({
    required this.growth,
    required this.sway,
    this.happy = false,
  });

  final bool happy;

  final double growth;

  /// Goyangan daun, -1 sampai 1.
  final double sway;

  /// Progres 0..1 di antara dua titik pertumbuhan, dengan sedikit pegas.
  double _stage(double from, double to) {
    final t = ((growth - from) / (to - from)).clamp(0.0, 1.0);
    return Curves.easeOutBack.transform(t);
  }

  @override
  void paint(Canvas canvas, Size size) {
    final cx = size.width / 2;
    final potTop = size.height - 78;

    final stemHeight = 14 + (potTop - 40) * growth.clamp(0.0, 1.0);
    final tip = Offset(cx + sway * 6 * growth, potTop - stemHeight);
    final bend = Offset(cx - 14, potTop - stemHeight * 0.5);

    // Titik pada batang (kurva Bezier kuadratik).
    Offset onStem(double t) {
      final u = 1 - t;
      return Offset(cx, potTop) * (u * u) + bend * (2 * u * t) + tip * (t * t);
    }

    if (growth > 0.04) {
      canvas.drawPath(
        Path()
          ..moveTo(cx, potTop)
          ..quadraticBezierTo(bend.dx, bend.dy, tip.dx, tip.dy),
        Paint()
          ..color = AppColors.brand600
          ..style = PaintingStyle.stroke
          ..strokeCap = StrokeCap.round
          ..strokeWidth = 4 + 4 * growth,
      );
    }

    void leaf(Offset base, double angle, double length) {
      if (length <= 0) return;
      canvas
        ..save()
        ..translate(base.dx, base.dy)
        ..rotate(angle + sway * 0.07);
      final shape = Path()
        ..moveTo(0, 0)
        ..quadraticBezierTo(length * 0.45, -length * 0.55, length, 0)
        ..quadraticBezierTo(length * 0.45, length * 0.4, 0, 0);
      canvas.drawPath(shape, Paint()..color = AppColors.brand500);
      canvas.drawLine(
        Offset.zero,
        Offset(length * 0.7, 0),
        Paint()
          ..color = AppColors.brand300
          ..strokeCap = StrokeCap.round
          ..strokeWidth = 2,
      );
      canvas.restore();
    }

    // Daun pucuk muncul lebih dulu, lalu daun di sepanjang batang.
    final shoot = _stage(0.08, 0.3);
    leaf(tip, -math.pi * 0.82, 38 * shoot);
    leaf(tip, -math.pi * 0.18, 38 * shoot);
    final lower = _stage(0.4, 0.62);
    leaf(onStem(0.35), math.pi + 0.25, 58 * lower);
    leaf(onStem(0.48), -0.25, 56 * lower);
    final upper = _stage(0.55, 0.75);
    leaf(onStem(0.7), math.pi + 0.45, 46 * upper);
    leaf(onStem(0.78), -0.5, 44 * upper);

    void tomato(Offset at, double radius) {
      if (radius <= 0) return;
      canvas.drawCircle(at, radius, Paint()..color = AppColors.danger);
      canvas.drawCircle(
        at.translate(-radius * 0.3, -radius * 0.3),
        radius * 0.25,
        Paint()..color = Colors.white.withValues(alpha: 0.7),
      );
      leaf(at.translate(0, -radius), -math.pi * 0.85, radius * 0.9);
      leaf(at.translate(0, -radius), -math.pi * 0.15, radius * 0.9);
    }

    final fruit = _stage(0.8, 1);
    tomato(onStem(0.58).translate(32, 12), 15 * fruit);
    tomato(onStem(0.76).translate(-34, 8), 13 * fruit);
    tomato(onStem(0.92).translate(26, 8), 11 * fruit);

    // Pot digambar terakhir supaya menutup pangkal batang.
    final pot = Path()
      ..moveTo(cx - 54, potTop + 12)
      ..lineTo(cx + 54, potTop + 12)
      ..lineTo(cx + 40, size.height - 4)
      ..quadraticBezierTo(cx, size.height + 4, cx - 40, size.height - 4)
      ..close();
    canvas.drawPath(pot, Paint()..color = AppColors.accentMango);

    final faceY = potTop + 36;
    final ink = Paint()..color = AppColors.ink;
    final cheeks = Paint()..color = const Color(0xFFF8A27F);
    for (final side in [-1, 1]) {
      canvas.drawCircle(Offset(cx + side * 15, faceY), 3.2, ink);
      canvas.drawCircle(Offset(cx + side * 22, faceY + 9), 4.5, cheeks);
    }
    canvas.drawPath(
      Path()
        ..moveTo(cx - (happy ? 11 : 7), faceY + 7)
        ..quadraticBezierTo(
          cx,
          faceY + (happy ? 24 : 17),
          cx + (happy ? 11 : 7),
          faceY + 7,
        ),
      Paint()
        ..color = AppColors.ink
        ..style = PaintingStyle.stroke
        ..strokeCap = StrokeCap.round
        ..strokeWidth = 2.5,
    );

    final rim = RRect.fromRectAndRadius(
      Rect.fromCenter(center: Offset(cx, potTop + 8), width: 128, height: 20),
      const Radius.circular(10),
    );
    canvas.drawRRect(rim, Paint()..color = const Color(0xFFE8851A));

    // Gundukan tanah, dengan benih yang terlihat sebelum bertunas.
    canvas.drawOval(
      Rect.fromCenter(center: Offset(cx, potTop - 1), width: 100, height: 16),
      Paint()..color = const Color(0xFF6B4A2B),
    );
    final seed = 1 - (growth / 0.15).clamp(0.0, 1.0);
    if (seed > 0) {
      canvas.drawOval(
        Rect.fromCenter(
          center: Offset(cx, potTop - 9),
          width: 18 * seed,
          height: 24 * seed,
        ),
        Paint()..color = const Color(0xFFC89B5C),
      );
    }
  }

  @override
  bool shouldRepaint(GrowingPlantPainter old) =>
      old.growth != growth || old.sway != sway || old.happy != happy;
}
