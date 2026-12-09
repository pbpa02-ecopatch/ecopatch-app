// Ringkasan isi file:
// - Terima pilihan motif dan warna sampul.
// - Gambar tampilan sampul sesuai pilihan tersebut.
// - Pakai tampilan yang sama saat memilih sampul dan saat melihat buku.

import 'package:flutter/material.dart';

import 'package:ecopatch_app/garden_journal/models/garden_journal_options.dart';

// Hubungkan pilihan sampul dengan tampilan yang dilihat pengguna.
/// Merender motif sampul buku jurnal sesuai CSS `journal_books.css` di web.
class BookCoverArtwork extends StatelessWidget {
  final String pattern;
  final String coverColor;
  final BorderRadius borderRadius;
  final Widget? child;

  const BookCoverArtwork({
    super.key,
    required this.pattern,
    this.coverColor = '',
    this.borderRadius = const BorderRadius.only(
      topRight: Radius.circular(14),
      bottomRight: Radius.circular(14),
      topLeft: Radius.circular(4),
      bottomLeft: Radius.circular(4),
    ),
    this.child,
  });

  Color _resolveBaseColor() {
    if (pattern == 'solid' && coverColor.isNotEmpty) {
      try {
        final hex = coverColor.replaceAll('#', '');
        if (hex.length == 6) {
          return Color(int.parse('FF$hex', radix: 16));
        }
      } catch (_) {}
    }
    return CoverPatternOption.fromValue(pattern).primaryColor;
  }

  @override
  Widget build(BuildContext context) {
    final baseColor = _resolveBaseColor();
    return ClipRRect(
      borderRadius: borderRadius,
      child: CustomPaint(
        painter: _BookCoverPatternPainter(
          pattern: pattern,
          baseColor: baseColor,
        ),
        child: child ?? const SizedBox.expand(),
      ),
    );
  }
}

class _BookCoverPatternPainter extends CustomPainter {
  final String pattern;
  final Color baseColor;

  const _BookCoverPatternPainter({
    required this.pattern,
    required this.baseColor,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final rect = Offset.zero & size;
    canvas.drawRect(rect, Paint()..color = baseColor);

    switch (pattern) {
      case 'brushes':
        _paintWash(canvas, size, Offset(size.width * 0.8, size.height * 0.2),
            size.width * 0.65, const Color(0x33C1824B));
        _paintWash(canvas, size, Offset(size.width * 0.2, size.height * 0.8),
            size.width * 0.6, const Color(0x2E465F41));
        _paintLinearWash(
            canvas, rect, const Color(0x38B87352), const Color(0x00B87352));
        break;

      case 'dots':
        _paintGrid(canvas, size, 8, const Color(0x148C6E50), strokeWidth: 1);
        break;

      case 'flowers':
        _paintWash(canvas, size, Offset(size.width * 0.15, size.height * 0.15),
            size.width * 0.65, const Color(0x385C7A55));
        _paintWash(canvas, size, Offset(size.width * 0.85, size.height * 0.85),
            size.width * 0.7, const Color(0x338C6E50));
        _paintDiagonalLines(canvas, size, 16, const Color(0x0D5C7A55));
        break;

      case 'seeds':
        _paintGrid(canvas, size, 12, const Color(0x14435338), strokeWidth: 1);
        _paintWash(canvas, size, Offset(size.width * 0.5, size.height * 0.5),
            size.width * 0.7, const Color(0x1F5C7A55));
        break;

      case 'soft':
        _paintRuledLines(
          canvas,
          size,
          stepY: 18,
          stepX: 18,
          lineYColor: const Color(0x1C22301F),
          lineXColor: const Color(0x0D22301F),
        );
        break;

      case 'leaves':
        _paintWash(canvas, size, Offset(size.width * 0.25, size.height * 0.25),
            size.width * 0.65, const Color(0x2E1F9142));
        _paintWash(canvas, size, Offset(size.width * 0.75, size.height * 0.75),
            size.width * 0.65, const Color(0x2E4ECB72));
        break;

      case 'bark':
        _paintWash(canvas, size, Offset(size.width * 0.75, size.height * 0.3),
            size.width * 0.65, const Color(0x408B5E3C));
        _paintWash(canvas, size, Offset(size.width * 0.25, size.height * 0.75),
            size.width * 0.6, const Color(0x33A0784C));
        _paintHorizontalLines(canvas, size, 13, const Color(0x106B4226));
        break;

      case 'terra':
        _paintWash(canvas, size, Offset(size.width * 0.75, size.height * 0.25),
            size.width * 0.65, const Color(0x38C17B5A));
        _paintWash(canvas, size, Offset(size.width * 0.25, size.height * 0.75),
            size.width * 0.65, const Color(0x2E8B5E3C));
        break;

      case 'moss':
        _paintWash(canvas, size, Offset(size.width * 0.3, size.height * 0.3),
            size.width * 0.65, const Color(0x383D5C35));
        _paintWash(canvas, size, Offset(size.width * 0.7, size.height * 0.7),
            size.width * 0.65, const Color(0x386B8F5E));
        break;

      case 'clay':
        _paintWash(canvas, size, Offset(size.width * 0.8, size.height * 0.2),
            size.width * 0.6, const Color(0x2E8B5E3C));
        _paintWash(canvas, size, Offset(size.width * 0.2, size.height * 0.8),
            size.width * 0.65, const Color(0x40D4A96A));
        break;

      case 'pebbles':
        _paintPebbles(canvas, size);
        break;

      case 'polkadot':
        _paintPolkadot(canvas, size);
        break;

      case 'solid':
      default:
        break;
    }
  }

  void _paintWash(
    Canvas canvas,
    Size size,
    Offset center,
    double radius,
    Color color,
  ) {
    final safeRadius = radius <= 0 ? 1.0 : radius;
    final paint = Paint()
      ..shader = RadialGradient(
        colors: [color, color.withValues(alpha: 0)],
      ).createShader(Rect.fromCircle(center: center, radius: safeRadius));
    canvas.drawCircle(center, safeRadius, paint);
  }

  void _paintLinearWash(Canvas canvas, Rect rect, Color start, Color end) {
    final paint = Paint()
      ..shader = LinearGradient(
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
        colors: [start, end],
      ).createShader(rect);
    canvas.drawRect(rect, paint);
  }

  void _paintGrid(Canvas canvas, Size size, double step, Color color,
      {double strokeWidth = 1}) {
    final paint = Paint()
      ..color = color
      ..strokeWidth = strokeWidth;
    for (double x = 0; x < size.width; x += step) {
      canvas.drawLine(Offset(x, 0), Offset(x, size.height), paint);
    }
    for (double y = 0; y < size.height; y += step) {
      canvas.drawLine(Offset(0, y), Offset(size.width, y), paint);
    }
  }

  void _paintRuledLines(
    Canvas canvas,
    Size size, {
    required double stepY,
    required double stepX,
    required Color lineYColor,
    required Color lineXColor,
  }) {
    final pY = Paint()
      ..color = lineYColor
      ..strokeWidth = 1.4;
    for (double y = stepY; y < size.height; y += stepY) {
      canvas.drawLine(Offset(0, y), Offset(size.width, y), pY);
    }
    final pX = Paint()
      ..color = lineXColor
      ..strokeWidth = 1.2;
    for (double x = stepX; x < size.width; x += stepX) {
      canvas.drawLine(Offset(x, 0), Offset(x, size.height), pX);
    }
  }

  void _paintHorizontalLines(
      Canvas canvas, Size size, double step, Color color) {
    final paint = Paint()
      ..color = color
      ..strokeWidth = 1.5;
    for (double y = step; y < size.height; y += step) {
      canvas.drawLine(Offset(0, y), Offset(size.width, y), paint);
    }
  }

  void _paintDiagonalLines(
      Canvas canvas, Size size, double step, Color color) {
    final paint = Paint()
      ..color = color
      ..strokeWidth = 1;
    for (double x = -size.height; x < size.width + size.height; x += step) {
      canvas.drawLine(
        Offset(x, 0),
        Offset(x + size.height, size.height),
        paint,
      );
    }
  }

  void _paintPebbles(Canvas canvas, Size size) {
    const tile = 54.0;
    const spots = [
      (0.50, 0.50, 6.0, Color(0xFF1F9142)),
      (0.20, 0.20, 4.8, Color(0xFFD4A96A)),
      (0.80, 0.80, 5.2, Color(0xFF4ECB72)),
      (0.78, 0.22, 4.0, Color(0xFF8B5E3C)),
      (0.22, 0.78, 4.4, Color(0xFFFF9D2E)),
      (0.50, 0.80, 3.6, Color(0xFF3D5C35)),
      (0.80, 0.50, 4.4, Color(0xFFC8D8B8)),
      (0.20, 0.50, 4.0, Color(0xFFD0E8D8)),
    ];
    for (double ox = 0; ox < size.width; ox += tile) {
      for (double oy = 0; oy < size.height; oy += tile) {
        for (final s in spots) {
          canvas.drawCircle(
            Offset(ox + tile * s.$1, oy + tile * s.$2),
            s.$3,
            Paint()..color = s.$4,
          );
        }
      }
    }
  }

  void _paintPolkadot(Canvas canvas, Size size) {
    const tile = 28.0;
    final terraPaint = Paint()..color = const Color(0xFFC26D42);
    final sagePaint = Paint()..color = const Color(0xFF527853);
    for (double ox = 0; ox < size.width + tile; ox += tile) {
      for (double oy = 0; oy < size.height + tile; oy += tile) {
        canvas.drawCircle(Offset(ox, oy), 4.2, terraPaint);
        canvas.drawCircle(Offset(ox + tile / 2, oy + tile / 2), 4.2, sagePaint);
      }
    }
  }

  @override
  bool shouldRepaint(covariant _BookCoverPatternPainter oldDelegate) {
    return oldDelegate.pattern != pattern || oldDelegate.baseColor != baseColor;
  }
}
