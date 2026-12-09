// Ringkasan isi file:
// - Ambil catatan dengan data tinggi di atas nol.
// - Urutkan pengukuran berdasarkan tanggal agar perubahan mudah dibaca.
// - Tampilkan grafik atau pesan jika belum ada pengukuran.

import 'dart:math' as math;
import 'package:flutter/material.dart';

import 'package:ecopatch_app/garden_journal/models/garden_journal_entry.dart';
import 'package:ecopatch_app/theme/app_colors.dart';
import 'package:ecopatch_app/theme/app_theme.dart';

/// Grafik perkembangan tinggi tanaman (cm) berbasis CustomPainter.
/// Tampilan identik dengan Chart.js di website `plant_history.html`.
class HeightChart extends StatelessWidget {
  final List<GardenJournalEntry> entries;
  final double height;

  const HeightChart({
    super.key,
    required this.entries,
    this.height = 130,
  });

  // Grafik merangkum perkembangan tinggi tanaman dari catatan yang punya pengukuran.
  @override
  Widget build(BuildContext context) {
    // Ambil hanya entri yang memiliki data tinggi dan urutkan tanggal tertua -> terbaru
    final validEntries = entries
        .where((e) => e.plantHeight != null && e.plantHeight! > 0)
        .toList()
      ..sort((a, b) => a.date.compareTo(b.date));

    if (validEntries.isEmpty) {
      return Container(
        height: height,
        alignment: Alignment.center,
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: const Color(0xFFF9F7F1),
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: AppColors.border, width: 0.8),
        ),
        child: Text(
          'Belum ada data ukuran / tinggi tanaman.',
          style: AppTheme.body(fontSize: 12, color: AppColors.inkMuted),
          textAlign: TextAlign.center,
        ),
      );
    }

    return Container(
      height: height,
      padding: const EdgeInsets.fromLTRB(10, 14, 10, 8),
      decoration: BoxDecoration(
        color: const Color(0xFFFAF8F3),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppColors.border, width: 0.8),
      ),
      child: CustomPaint(
        size: Size(double.infinity, height),
        painter: _HeightChartPainter(validEntries),
      ),
    );
  }
}

class _HeightChartPainter extends CustomPainter {
  final List<GardenJournalEntry> entries;

  _HeightChartPainter(this.entries);

  @override
  void paint(Canvas canvas, Size size) {
    if (entries.isEmpty) return;

    final heights = entries.map((e) => e.plantHeight!).toList();
    final minH = heights.reduce(math.min);
    final maxH = heights.reduce(math.max);
    final range = (maxH - minH).clamp(1.0, double.infinity);

    const padLeft = 14.0;
    const padRight = 14.0;
    const padTop = 18.0;
    const padBottom = 20.0;

    final drawWidth = size.width - padLeft - padRight;
    final drawHeight = size.height - padTop - padBottom;

    final points = <Offset>[];
    for (int i = 0; i < entries.length; i++) {
      final x = entries.length == 1
          ? size.width / 2
          : padLeft + (i / (entries.length - 1)) * drawWidth;
      final normalizedY = (entries[i].plantHeight! - minH) / range;
      final y = size.height - padBottom - (normalizedY * drawHeight);
      points.add(Offset(x, y));
    }

    // 1. Gambar area gradient di bawah garis
    final fillPath = Path();
    fillPath.moveTo(points.first.dx, size.height - padBottom);
    for (final p in points) {
      fillPath.lineTo(p.dx, p.dy);
    }
    fillPath.lineTo(points.last.dx, size.height - padBottom);
    fillPath.close();

    final fillPaint = Paint()
      ..shader = const LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        colors: [
          Color(0x332E7D32),
          Color(0x052E7D32),
        ],
      ).createShader(Rect.fromLTWH(0, 0, size.width, size.height));
    canvas.drawPath(fillPath, fillPaint);

    // 2. Gambar garis data
    final linePaint = Paint()
      ..color = const Color(0xFF1F9142)
      ..strokeWidth = 2.4
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;

    final linePath = Path();
    linePath.moveTo(points.first.dx, points.first.dy);
    for (int i = 1; i < points.length; i++) {
      linePath.lineTo(points[i].dx, points[i].dy);
    }
    canvas.drawPath(linePath, linePaint);

    // 3. Titik lingkaran data dan teks nilai
    final dotPaint = Paint()
      ..color = const Color(0xFF1F9142)
      ..style = PaintingStyle.fill;

    final whiteDotPaint = Paint()
      ..color = Colors.white
      ..style = PaintingStyle.fill;

    for (int i = 0; i < points.length; i++) {
      final p = points[i];
      canvas.drawCircle(p, 4.5, dotPaint);
      canvas.drawCircle(p, 2.2, whiteDotPaint);

      // Label teks tinggi di atas titik
      final valStr = '${entries[i].plantHeight!.toStringAsFixed(1)} cm';
      final textPainter = TextPainter(
        text: TextSpan(
          text: valStr,
          style: const TextStyle(
            fontSize: 9.5,
            fontWeight: FontWeight.w700,
            color: Color(0xFF167A38),
            fontFamily: 'PlusJakartaSans',
          ),
        ),
        textDirection: TextDirection.ltr,
      )..layout();

      textPainter.paint(
        canvas,
        Offset(p.dx - (textPainter.width / 2), p.dy - 14),
      );

      // Label tanggal di bawah titik
      final d = entries[i].date;
      final dateStr = '${d.day}/${d.month}';
      final datePainter = TextPainter(
        text: TextSpan(
          text: dateStr,
          style: const TextStyle(
            fontSize: 9.0,
            fontWeight: FontWeight.w600,
            color: Color(0xFF7A8B71),
            fontFamily: 'PlusJakartaSans',
          ),
        ),
        textDirection: TextDirection.ltr,
      )..layout();

      datePainter.paint(
        canvas,
        Offset(p.dx - (datePainter.width / 2), size.height - padBottom + 4),
      );
    }
  }

  @override
  bool shouldRepaint(covariant _HeightChartPainter oldDelegate) {
    return oldDelegate.entries != entries;
  }
}
