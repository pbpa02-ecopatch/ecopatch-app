import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';

import 'package:ecopatch_app/garden_journal/providers/journal_provider.dart';
import 'package:ecopatch_app/garden_journal/widgets/journal_stats_pills.dart';
import 'package:ecopatch_app/garden_journal/widgets/journal_week_calendar.dart';
import 'package:ecopatch_app/theme/app_colors.dart';
import 'package:ecopatch_app/theme/app_theme.dart';

/// Warna teks utama di atas adegan, disamakan dengan Smart Care (`--care-fg`).
const Color _fg = Color(0xFF17301F);

/// Hero banner bergaya ilustrasi kebun + meja kayu (matching web `list.html`).
class JournalHeroBanner extends StatelessWidget {
  const JournalHeroBanner({
    super.key,
    required this.provider,
    required this.onCreateTap,
    this.onOpenMyEcoPatch,
  });

  final JournalProvider provider;
  final VoidCallback? onCreateTap;
  final VoidCallback? onOpenMyEcoPatch;

  @override
  Widget build(BuildContext context) {
    final canWrite = provider.canWriteJournal;
    final hasEntries = provider.totalEntries > 0;

    final String badgeText;
    final String bubbleText;
    final Color pillBg;
    final Color pillFg;

    if (!canWrite) {
      badgeText = 'Kebunmu masih kosong';
      bubbleText =
          'Tambahkan tanamanmu dulu di My EcoPatch, nanti bukunya otomatis aku buatkan di sini.';
      pillBg = const Color(0xFFE2F4E5);
      pillFg = const Color(0xFF167A38);
    } else if (!hasEntries && provider.hasPlannedPlants) {
      badgeText = 'Tips Integrasi';
      bubbleText =
          'Buku tanamanmu sudah siap dicatat! Nanti kalau bibitnya sudah ditanam di pot/tanah, ubah status ke Planted di My EcoPatch ya, supaya Smart Care bisa bantu ingetin jadwal siram!';
      pillBg = const Color(0xFFDCEDF3);
      pillFg = const Color(0xFF1F6F99);
    } else if (!hasEntries) {
      badgeText = 'Tanaman sudah siap';
      bubbleText =
          'Tanamanmu sudah terdaftar! Yuk tulis catatan pertamamu dengan klik Tulis Jurnal Baru.';
      pillBg = const Color(0xFFE2F4E5);
      pillFg = const Color(0xFF167A38);
    } else {
      badgeText = 'Catatan Kebun';
      bubbleText =
          'Sudah catat kabar kebunmu hari ini? Rekam pertumbuhan dan cerita kebunmu yuk!';
      pillBg = const Color(0xFFE2F4E5);
      pillFg = const Color(0xFF167A38);
    }

    return Container(
      width: double.infinity,
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [
            Color(0xFFFFF4DC),
            Color(0xFFEEF8E2),
            Color(0xFFDFF2D4),
          ],
          stops: [0.0, 0.48, 1.0],
        ),
        border: Border(
          bottom: BorderSide(color: Color(0xFFD8C48D), width: 3),
        ),
      ),
      child: LayoutBuilder(
        builder: (context, constraints) {
          final isWide = constraints.maxWidth >= 680;
          return Stack(
            children: [
              // Lapisan latar belakang ilustrasi (matahari, awan, bukit, pagar, meja & buku)
              Positioned.fill(
                child: IgnorePointer(
                  child: CustomPaint(
                    painter: _JournalHeroScenePainter(isWide: isWide),
                  ),
                ),
              ),

              // Konten utama + Mascot Petak Mencatat
              Padding(
                padding: EdgeInsets.fromLTRB(
                  16,
                  18,
                  16,
                  isWide ? 24 : 18,
                ),
                child: isWide
                    ? Row(
                        crossAxisAlignment: CrossAxisAlignment.end,
                        children: [
                          Expanded(
                            flex: 7,
                            child: Padding(
                              padding: const EdgeInsets.only(bottom: 14),
                              child: _buildLeftContent(context, isWide: true),
                            ),
                          ),
                          const SizedBox(width: 16),
                          Expanded(
                            flex: 5,
                            child: _buildMascotScene(
                              badgeText: badgeText,
                              bubbleText: bubbleText,
                              pillBg: pillBg,
                              pillFg: pillFg,
                              mascotHeight: 136,
                            ),
                          ),
                        ],
                      )
                    : Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          _buildLeftContent(context, isWide: false),
                          const SizedBox(height: 16),
                          Row(
                            crossAxisAlignment: CrossAxisAlignment.end,
                            children: [
                              // Ruang untuk properti buku & mug pensil di sebelah kiri bawah
                              const SizedBox(width: 112),
                              Expanded(
                                child: _buildMascotScene(
                                  badgeText: badgeText,
                                  bubbleText: bubbleText,
                                  pillBg: pillBg,
                                  pillFg: pillFg,
                                  mascotHeight: 108,
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
              ),
            ],
          );
        },
      ),
    );
  }

  Widget _buildLeftContent(BuildContext context, {required bool isWide}) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Garden Journal',
          style: AppTheme.heading(
            fontSize: isWide ? 44 : 38,
            fontWeight: FontWeight.w800,
            color: _fg,
            height: 0.98,
          ),
        ),
        const SizedBox(height: 6),
        Text(
          'Rekam cerita tumbuh kebunmu, satu lembar setiap hari.',
          style: AppTheme.body(
            fontSize: 15,
            fontWeight: FontWeight.w500,
            color: AppColors.inkMuted,
            height: 1.4,
          ),
        ),
        const SizedBox(height: 14),
        JournalStatsPills(
          totalBooks: provider.totalBooks,
          totalEntries: provider.totalEntries,
          daysWritten: provider.daysWrittenCount,
        ),
        const SizedBox(height: 12),
        JournalWeekCalendar(days: provider.last7Days),
        const SizedBox(height: 14),
        SizedBox(
          width: isWide ? null : double.infinity,
          child: FilledButton.icon(
            icon: const Icon(Icons.add, size: 20),
            label: Text(
              provider.canWriteJournal
                  ? 'Tulis Jurnal Baru'
                  : 'Tambah Tanaman di My EcoPatch',
            ),
            onPressed: provider.canWriteJournal ? onCreateTap : onOpenMyEcoPatch,
          ),
        ),
      ],
    );
  }

  Widget _buildMascotScene({
    required String badgeText,
    required String bubbleText,
    required Color pillBg,
    required Color pillFg,
    required double mascotHeight,
  }) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.end,
      children: [
        // Gelembung bicara Petak (matching Smart Care _Bubble)
        Container(
          width: double.infinity,
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 13),
          decoration: BoxDecoration(
            color: AppColors.surface200,
            borderRadius: BorderRadius.circular(22),
            boxShadow: const [
              BoxShadow(
                color: Color(0x8017301F),
                blurRadius: 30,
                spreadRadius: -14,
                offset: Offset(0, 14),
              ),
            ],
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 10, vertical: 2),
                decoration: BoxDecoration(
                  color: pillBg,
                  borderRadius: BorderRadius.circular(99),
                ),
                child: Text(
                  badgeText,
                  style: AppTheme.body(
                    fontSize: 11.5,
                    fontWeight: FontWeight.w800,
                    color: pillFg,
                    height: 1.5,
                  ),
                ),
              ),
              const SizedBox(height: 6),
              Text(
                bubbleText,
                style: AppTheme.body(
                  fontSize: 14,
                  fontWeight: FontWeight.w600,
                  color: AppColors.ink,
                  height: 1.4,
                ),
              ),
            ],
          ),
        ),
        // Ekor gelembung menunjuk ke kepala Petak
        Padding(
          padding: const EdgeInsets.only(right: 46),
          child: CustomPaint(
            size: const Size(22, 10),
            painter: _BubbleTailPainter(),
          ),
        ),
        // Maskot Petak Mencatat berdiri di atas meja kayu
        Padding(
          padding: const EdgeInsets.only(right: 8),
          child: SvgPicture.asset(
            'assets/garden_journal/petak_mencatat.svg',
            height: mascotHeight,
            fit: BoxFit.contain,
            semanticsLabel: 'Petak sedang mencatat jurnal kebun',
          ),
        ),
      ],
    );
  }
}

class _BubbleTailPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final path = Path()
      ..moveTo(0, 0)
      ..lineTo(size.width, 0)
      ..quadraticBezierTo(size.width * 0.62, 0, size.width / 2 + 1, size.height)
      ..quadraticBezierTo(size.width * 0.38, 0, 0, 0)
      ..close();
    canvas.drawPath(path, Paint()..color = AppColors.surface200);
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

class _JournalHeroScenePainter extends CustomPainter {
  const _JournalHeroScenePainter({required this.isWide});

  final bool isWide;

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;
    const deskHeight = 24.0;
    final deskTop = h - deskHeight;

    // 1. Matahari pagi & sinar lembut di kanan
    final sunCenter = Offset(
      isWide ? w * 0.77 : w * 0.72,
      math.max(54, deskTop - 92),
    );
    final sunGlow = Paint()
      ..shader = RadialGradient(
        colors: [
          const Color(0xFFFFE9A6).withValues(alpha: 0.9),
          const Color(0xFFFFDC7D).withValues(alpha: 0.55),
          const Color(0xFFFEBA54).withValues(alpha: 0.22),
          const Color(0x00FEBA54),
        ],
        stops: const [0.0, 0.34, 0.68, 1.0],
      ).createShader(Rect.fromCircle(center: sunCenter, radius: 74));
    canvas.drawCircle(sunCenter, 74, sunGlow);

    // Sinar matahari halus
    final rayPaint = Paint()
      ..color = const Color(0xFFFFE9A6).withValues(alpha: 0.35)
      ..strokeWidth = 3
      ..strokeCap = StrokeCap.round;
    for (var i = 0; i < 12; i++) {
      final angle = (i * math.pi * 2) / 12;
      final p1 = sunCenter + Offset(math.cos(angle) * 34, math.sin(angle) * 34);
      final p2 = sunCenter + Offset(math.cos(angle) * 56, math.sin(angle) * 56);
      canvas.drawLine(p1, p2, rayPaint);
    }

    final sunCore = Paint()
      ..shader = const RadialGradient(
        colors: [Color(0xFFFFF3C4), Color(0xFFFFD86B), Color(0xFFFEBA54)],
      ).createShader(Rect.fromCircle(center: sunCenter, radius: 28));
    canvas.drawCircle(sunCenter, 28, sunCore);

    // 2. Awan lembut
    _drawCloud(canvas, Offset(w * 0.82, 34), 1.0, const Color(0xEBFDEBC9));
    _drawCloud(canvas, Offset(w * 0.42, 52), 0.78, const Color(0xD9FFD8A8));

    // 3. Burung kecil di langit
    final birdPaint = Paint()
      ..color = const Color(0xFF6B8F77)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.8
      ..strokeCap = StrokeCap.round;
    _drawBird(canvas, Offset(w * 0.34, 52), 9, birdPaint);
    _drawBird(canvas, Offset(w * 0.38, 44), 6.5, birdPaint);

    // 4. Bukit belakang (#9AD5B5)
    final backHill = Path()
      ..moveTo(0, deskTop - 46)
      ..cubicTo(
        w * 0.22,
        deskTop - 74,
        w * 0.48,
        deskTop - 68,
        w * 0.70,
        deskTop - 44,
      )
      ..cubicTo(
        w * 0.86,
        deskTop - 28,
        w * 0.94,
        deskTop - 52,
        w,
        deskTop - 58,
      )
      ..lineTo(w, deskTop)
      ..lineTo(0, deskTop)
      ..close();
    canvas.drawPath(backHill, Paint()..color = const Color(0xFF9AD5B5));

    // 5. Pagar kayu tipis (#FBF1D6)
    final fenceTop = deskTop - 36;
    final fencePaint = Paint()..color = const Color(0xFFFBF1D6);
    final fenceBorder = Paint()
      ..color = const Color(0xFFD9C28F)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.0;
    for (double x = 4; x < w; x += 22) {
      final picket = Path()
        ..moveTo(x, deskTop)
        ..lineTo(x, fenceTop + 6)
        ..lineTo(x + 7, fenceTop)
        ..lineTo(x + 14, fenceTop + 6)
        ..lineTo(x + 14, deskTop)
        ..close();
      canvas.drawPath(picket, fencePaint);
      canvas.drawPath(picket, fenceBorder);
    }
    canvas.drawRect(
      Rect.fromLTWH(0, fenceTop + 12, w, 4),
      Paint()..color = const Color(0xFFE8D3A0),
    );
    canvas.drawRect(
      Rect.fromLTWH(0, fenceTop + 24, w, 4),
      Paint()..color = const Color(0xFFE8D3A0),
    );

    // 6. Bukit depan (#6FBF8E)
    final frontHill = Path()
      ..moveTo(0, deskTop - 20)
      ..cubicTo(
        w * 0.25,
        deskTop - 42,
        w * 0.55,
        deskTop - 22,
        w * 0.78,
        deskTop - 38,
      )
      ..cubicTo(
        w * 0.90,
        deskTop - 46,
        w * 0.96,
        deskTop - 34,
        w,
        deskTop - 32,
      )
      ..lineTo(w, deskTop)
      ..lineTo(0, deskTop)
      ..close();
    canvas.drawPath(frontHill, Paint()..color = const Color(0xFF6FBF8E));

    // Bunga kecil di padang rumput
    _drawFlower(canvas, Offset(w * 0.24, deskTop - 16), const Color(0xFFFF8FA8));
    _drawFlower(canvas, Offset(w * 0.62, deskTop - 18), const Color(0xFFFFFDF6));

    // 7. Meja kayu di bagian bawah (#EED29E -> #BA8D4F)
    final deskRect = Rect.fromLTWH(0, deskTop, w, deskHeight);
    canvas.drawRect(
      deskRect,
      Paint()
        ..shader = const LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [
            Color(0xFFEED29E),
            Color(0xFFDEB87E),
            Color(0xFFCCA062),
            Color(0xFFBA8D4F),
          ],
          stops: [0.0, 0.4, 0.85, 1.0],
        ).createShader(deskRect),
    );
    canvas.drawLine(
      Offset(0, deskTop),
      Offset(w, deskTop),
      Paint()
        ..color = const Color(0xFFFAEDD1)
        ..strokeWidth = 2,
    );
    canvas.drawLine(
      Offset(0, deskTop + 8),
      Offset(w, deskTop + 8),
      Paint()
        ..color = const Color(0x388D5F22)
        ..strokeWidth = 1.2,
    );

    // 8. Properti meja: tumpukan buku, pot kecil, mug pensil & bingkai foto
    final propsX = isWide ? w * 0.48 : 14.0;
    _drawDeskProps(canvas, Offset(propsX, deskTop));
  }

  void _drawCloud(Canvas canvas, Offset center, double s, Color color) {
    final p = Paint()..color = color;
    canvas.drawOval(
      Rect.fromCenter(center: center, width: 58 * s, height: 18 * s),
      p,
    );
    canvas.drawOval(
      Rect.fromCenter(
        center: center + Offset(-10 * s, -7 * s),
        width: 30 * s,
        height: 22 * s,
      ),
      p,
    );
    canvas.drawOval(
      Rect.fromCenter(
        center: center + Offset(10 * s, -9 * s),
        width: 26 * s,
        height: 20 * s,
      ),
      p,
    );
  }

  void _drawBird(Canvas canvas, Offset p, double span, Paint paint) {
    final path = Path()
      ..moveTo(p.dx - span, p.dy)
      ..quadraticBezierTo(p.dx - span * 0.5, p.dy - span * 0.65, p.dx, p.dy)
      ..quadraticBezierTo(p.dx + span * 0.5, p.dy - span * 0.65, p.dx + span, p.dy);
    canvas.drawPath(path, paint);
  }

  void _drawFlower(Canvas canvas, Offset c, Color petalColor) {
    final petal = Paint()..color = petalColor;
    for (final offset in const [
      Offset(0, -3.5),
      Offset(3.5, 0),
      Offset(0, 3.5),
      Offset(-3.5, 0),
    ]) {
      canvas.drawCircle(c + offset, 2.5, petal);
    }
    canvas.drawCircle(c, 2.0, Paint()..color = const Color(0xFFFF9D2E));
  }

  void _drawDeskProps(Canvas canvas, Offset origin) {
    final x = origin.dx;
    final y = origin.dy;

    // Buku hijau (bawah)
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromLTWH(x, y - 16, 68, 16),
        const Radius.circular(3),
      ),
      Paint()..color = const Color(0xFF1F9142),
    );
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromLTWH(x + 7, y - 13, 58, 10),
        const Radius.circular(2),
      ),
      Paint()..color = const Color(0xFFFFF9EB),
    );
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromLTWH(x, y - 16, 6, 16),
        const Radius.circular(2),
      ),
      Paint()..color = const Color(0xFFD9B641),
    );

    // Buku biru/teal (atas)
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromLTWH(x + 3, y - 31, 65, 15),
        const Radius.circular(3),
      ),
      Paint()..color = const Color(0xFF229CB8),
    );
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromLTWH(x + 9, y - 28, 56, 9),
        const Radius.circular(2),
      ),
      Paint()..color = const Color(0xFFFFF9EB),
    );
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromLTWH(x + 3, y - 31, 6, 15),
        const Radius.circular(2),
      ),
      Paint()..color = const Color(0xFFD9B641),
    );

    // Pita pembatas buku pink
    final ribbon = Path()
      ..moveTo(x + 52, y - 18)
      ..lineTo(x + 52, y - 2)
      ..lineTo(x + 55, y - 5)
      ..lineTo(x + 58, y - 2)
      ..lineTo(x + 58, y - 18)
      ..close();
    canvas.drawPath(ribbon, Paint()..color = const Color(0xFFFF8FA8));

    // Pot kecil di atas buku
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromLTWH(x + 28, y - 41, 16, 10),
        const Radius.circular(2),
      ),
      Paint()..color = const Color(0xFFF2A243),
    );
    final leafLeft = Path()
      ..moveTo(x + 36, y - 41)
      ..cubicTo(x + 33, y - 49, x + 27, y - 47, x + 28, y - 42)
      ..close();
    final leafRight = Path()
      ..moveTo(x + 36, y - 41)
      ..cubicTo(x + 39, y - 49, x + 45, y - 47, x + 44, y - 42)
      ..close();
    canvas.drawPath(leafLeft, Paint()..color = const Color(0xFF2FBF5C));
    canvas.drawPath(leafRight, Paint()..color = const Color(0xFF1F9142));

    // Mug pensil keramik
    final mugX = x + 76;
    canvas.drawLine(
      Offset(mugX + 6, y - 18),
      Offset(mugX + 3, y - 34),
      Paint()
        ..color = const Color(0xFFF0D5A8)
        ..strokeWidth = 4
        ..strokeCap = StrokeCap.round,
    );
    canvas.drawLine(
      Offset(mugX + 12, y - 18),
      Offset(mugX + 12, y - 35),
      Paint()
        ..color = const Color(0xFF8D6238)
        ..strokeWidth = 3
        ..strokeCap = StrokeCap.round,
    );
    canvas.drawLine(
      Offset(mugX + 17, y - 18),
      Offset(mugX + 20, y - 32),
      Paint()
        ..color = const Color(0xFF1F9142)
        ..strokeWidth = 3
        ..strokeCap = StrokeCap.round,
    );
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromLTWH(mugX, y - 20, 22, 20),
        const Radius.circular(4),
      ),
      Paint()..color = const Color(0xFFF2A243),
    );
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromLTWH(mugX + 2, y - 13, 18, 10),
        const Radius.circular(2.5),
      ),
      Paint()..color = const Color(0xFFDF8720),
    );

    // Bingkai foto kecil
    final frameX = mugX + 27;
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromLTWH(frameX, y - 22, 16, 22),
        const Radius.circular(2),
      ),
      Paint()..color = const Color(0xFFCF9F65),
    );
    canvas.drawRect(
      Rect.fromLTWH(frameX + 2.5, y - 19.5, 11, 14),
      Paint()..color = const Color(0xFFEBF6E5),
    );
    canvas.drawCircle(
      Offset(frameX + 8, y - 12),
      3,
      Paint()..color = const Color(0xFF2FBF5C),
    );
  }

  @override
  bool shouldRepaint(covariant _JournalHeroScenePainter oldDelegate) =>
      oldDelegate.isWide != isWide;
}
