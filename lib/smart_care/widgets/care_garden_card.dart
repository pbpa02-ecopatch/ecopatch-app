import 'package:flutter/material.dart';

import 'package:ecopatch_app/theme/app_colors.dart';
import 'package:ecopatch_app/theme/app_theme.dart';

/// Kartu "Kebun": tanaman tumbuh sesuai tugas yang selesai, seperti di web.
class CareGardenCard extends StatelessWidget {
  const CareGardenCard({
    super.key,
    required this.done,
    required this.total,
    required this.title,
  });

  final int done;
  final int total;
  final String title;

  /// 0 = benih, 1 = tunas, 2 = tanaman, 3 = berbunga.
  int get stage {
    if (total == 0 || done == 0) return 0;
    if (done >= total) return 3;
    return done * 2 >= total ? 2 : 1;
  }

  @override
  Widget build(BuildContext context) {
    final percent = total == 0 ? 0.0 : done / total;
    final label = total == 0
        ? 'Belum ada tugas yang dijadwalkan.'
        : done == total
            ? 'Semua beres. Kebunmu terawat.'
            : '$done dari $total tugas selesai';

    return Padding(
      key: const Key('garden-card'),
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        children: [
          SizedBox(
            width: 78,
            height: 96,
            child: TweenAnimationBuilder<double>(
              // tanaman "tumbuh" lagi tiap tahap naik
              key: ValueKey(stage),
              duration: const Duration(milliseconds: 900),
              curve: Curves.elasticOut,
              tween: Tween(begin: 0.55, end: 1),
              builder: (context, t, child) => Transform.scale(
                scale: t,
                alignment: Alignment.bottomCenter,
                child: child,
              ),
              child: CustomPaint(painter: _PlantPainter(stage)),
            ),
          ),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: AppTheme.heading(
                    fontSize: 22,
                    fontWeight: FontWeight.w800,
                    height: 1.1,
                  ),
                ),
                const SizedBox(height: 3),
                Text(
                  label,
                  key: const Key('garden-label'),
                  style: AppTheme.body(
                    fontSize: 13.5,
                    fontWeight: FontWeight.w500,
                    color: const Color(0xFF4C6853),
                    height: 1.35,
                  ),
                ),
                if (total > 0) ...[
                  const SizedBox(height: 10),
                  ClipRRect(
                    borderRadius: BorderRadius.circular(999),
                    child: TweenAnimationBuilder<double>(
                      duration: const Duration(milliseconds: 600),
                      curve: Curves.easeOutBack,
                      tween: Tween(end: percent),
                      builder: (context, value, _) => LinearProgressIndicator(
                        value: value.clamp(0.0, 1.0),
                        minHeight: 8,
                        backgroundColor: const Color(0x4DB9A46A),
                        color: AppColors.brand500,
                      ),
                    ),
                  ),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// Pot terakota dengan tanaman yang berganti tahap (disalin dari SVG web).
class _PlantPainter extends CustomPainter {
  _PlantPainter(this.stage);

  final int stage;

  static const _leaf = Color(0xFF2FBF5C);
  static const _leafDark = Color(0xFF1F9142);
  static const _soil = Color(0xFF6B4A30);
  static const _pot = Color(0xFFD9743A);
  static const _rim = Color(0xFFE98A4D);

  @override
  void paint(Canvas canvas, Size size) {
    // Gambar asli berukuran 100 x 124.
    canvas.scale(size.width / 100, size.height / 124);
    final fill = Paint()..style = PaintingStyle.fill;
    final stroke = Paint()
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round
      ..strokeWidth = 4
      ..color = _leafDark;

    void leaf(double cx, double cy, double rx, double ry, double deg, Color c) {
      canvas.save();
      canvas.translate(cx, cy);
      canvas.rotate(deg * 3.14159265 / 180);
      canvas.drawOval(
        Rect.fromCenter(center: Offset.zero, width: rx * 2, height: ry * 2),
        fill..color = c,
      );
      canvas.restore();
    }

    if (stage == 0) {
      canvas.drawOval(
        Rect.fromCenter(center: const Offset(50, 88), width: 44, height: 12),
        fill..color = _soil,
      );
    }
    if (stage == 1) {
      canvas.drawLine(const Offset(50, 100), const Offset(50, 60), stroke);
      leaf(38, 52, 16, 8, -30, _leaf);
      leaf(62, 52, 16, 8, 30, _leafDark);
    }
    if (stage >= 2) {
      canvas.drawLine(
          const Offset(50, 100), Offset(50, stage == 3 ? 30 : 26), stroke);
      leaf(40, 84, 12, 6, -28, _leaf);
      leaf(60, 78, 12, 6, 28, _leafDark);
      leaf(39, 62, 11, 5.8, -30, _leaf);
      leaf(61, 56, 11, 5.8, 30, _leafDark);
      if (stage == 2) leaf(50, 22, 6, 10, 0, _leaf);
    }
    if (stage == 3) {
      for (var i = 0; i < 8; i++) {
        canvas.save();
        canvas.translate(50, 28);
        canvas.rotate(i * 45 * 3.14159265 / 180);
        canvas.drawOval(
          Rect.fromCenter(center: const Offset(0, -16), width: 12, height: 22),
          fill..color = const Color(0xFFFFD35C),
        );
        canvas.restore();
      }
      canvas.drawCircle(
          const Offset(50, 28), 9, fill..color = AppColors.accentMango);
    }

    canvas.drawOval(
      Rect.fromCenter(center: const Offset(50, 94), width: 62, height: 10),
      fill..color = _soil,
    );
    final pot = Path()
      ..moveTo(17, 98)
      ..lineTo(83, 98)
      ..lineTo(77, 120)
      ..quadraticBezierTo(77, 122, 74, 122)
      ..lineTo(26, 122)
      ..quadraticBezierTo(23, 122, 23, 120)
      ..close();
    canvas.drawPath(pot, fill..color = _pot);
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        const Rect.fromLTWH(11, 90, 78, 12),
        const Radius.circular(5),
      ),
      fill..color = _rim,
    );
  }

  @override
  bool shouldRepaint(_PlantPainter old) => old.stage != stage;
}
