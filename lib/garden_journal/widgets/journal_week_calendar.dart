// Ringkasan isi file:
// - Terima aktivitas jurnal tujuh hari terakhir.
// - Tandai hari yang punya catatan dan hari ini.
// - Tampilkan legenda untuk membantu pengguna membaca kalender.

import 'dart:math' as math;

import 'package:flutter/material.dart';

import 'package:ecopatch_app/garden_journal/providers/journal_provider.dart';
import 'package:ecopatch_app/theme/app_colors.dart';
import 'package:ecopatch_app/theme/app_theme.dart';

/// Strip kalender aktivitas 7 hari terakhir (matching web `journal-week-calendar-wrap`).
class JournalWeekCalendar extends StatelessWidget {
  final List<WeekDayActivity> days;

  const JournalWeekCalendar({super.key, required this.days});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
      decoration: BoxDecoration(
        color: AppColors.surface200,
        borderRadius: BorderRadius.circular(22),
        border: Border.all(color: AppColors.border, width: 1.2),
        boxShadow: AppTheme.cardShadow,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          LayoutBuilder(
            builder: (context, constraints) {
              final textScale =
                  MediaQuery.textScalerOf(context).scale(13.5) / 13.5;
              final isCompact = constraints.maxWidth < 380 * textScale;
              final titleWidget = Text(
                '7 hari terakhir',
                style: AppTheme.heading(
                  fontSize: 13.5,
                  fontWeight: FontWeight.w800,
                  color: AppColors.ink,
                ),
              );
              final daysRow = Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: days.map((day) => _buildDayCol(day)).toList(),
              );

              if (isCompact) {
                return Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    titleWidget,
                    const SizedBox(height: 8),
                    SizedBox(
                      width: constraints.maxWidth,
                      child: FittedBox(
                        fit: BoxFit.scaleDown,
                        alignment: Alignment.center,
                        child: ConstrainedBox(
                          constraints: BoxConstraints(
                            minWidth: constraints.maxWidth,
                          ),
                          child: daysRow,
                        ),
                      ),
                    ),
                  ],
                );
              }

              return Row(
                crossAxisAlignment: CrossAxisAlignment.center,
                children: [
                  titleWidget,
                  const SizedBox(width: 12),
                  Expanded(
                    child: LayoutBuilder(
                      builder: (context, dayConstraints) => FittedBox(
                        fit: BoxFit.scaleDown,
                        child: ConstrainedBox(
                          constraints:
                              BoxConstraints(minWidth: dayConstraints.maxWidth),
                          child: daysRow,
                        ),
                      ),
                    ),
                  ),
                ],
              );
            },
          ),
          const SizedBox(height: 10),
          Divider(
            height: 1,
            thickness: 1,
            color: AppColors.border.withValues(alpha: 0.65),
          ),
          const SizedBox(height: 9),
          // Legenda kalender
          Wrap(
            spacing: 14,
            runSpacing: 4,
            children: [
              _legendItem(
                dot: Container(
                  width: 9,
                  height: 9,
                  decoration: const BoxDecoration(
                    color: AppColors.brand600,
                    shape: BoxShape.circle,
                  ),
                ),
                text: 'Sudah mencatat',
              ),
              _legendItem(
                dot: const SizedBox(
                  width: 9,
                  height: 9,
                  child: CustomPaint(
                    painter: _DashedCirclePainter(
                      color: AppColors.inkMuted,
                      strokeWidth: 1.2,
                    ),
                  ),
                ),
                text: 'Belum ada',
              ),
              _legendItem(
                dot: Container(
                  width: 9,
                  height: 9,
                  decoration: BoxDecoration(
                    color: Colors.white,
                    shape: BoxShape.circle,
                    border: Border.all(color: AppColors.brand600, width: 1.8),
                  ),
                ),
                text: 'Hari ini',
              ),
            ],
          ),
        ],
      ),
    );
  }

  // Status tiap hari menunjukkan kapan pengguna mencatat perkembangan tanaman.
  Widget _buildDayCol(WeekDayActivity day) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 24,
          height: 24,
          padding: day.isToday ? const EdgeInsets.all(2) : EdgeInsets.zero,
          decoration: day.isToday
              ? BoxDecoration(
                  shape: BoxShape.circle,
                  border: Border.all(color: AppColors.brand600, width: 1.6),
                )
              : null,
          child: day.hasEntry
              ? Container(
                  decoration: const BoxDecoration(
                    color: AppColors.brand600,
                    shape: BoxShape.circle,
                  ),
                  child: const Center(
                    child: Icon(Icons.check, size: 15, color: Colors.white),
                  ),
                )
              : CustomPaint(
                  painter: _DashedCirclePainter(
                    color: day.isToday
                        ? AppColors.brand600.withValues(alpha: 0.65)
                        : AppColors.border,
                    strokeWidth: 1.4,
                  ),
                ),
        ),
        const SizedBox(height: 5),
        Text(
          day.dayName,
          style: AppTheme.body(
            fontSize: 11,
            fontWeight: day.isToday ? FontWeight.w700 : FontWeight.w600,
            color: day.isToday ? AppColors.brand600 : AppColors.inkMuted,
            height: 1.2,
          ),
        ),
      ],
    );
  }

  Widget _legendItem({required Widget dot, required String text}) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        dot,
        const SizedBox(width: 5),
        Flexible(
          child: Text(
            text,
            style: AppTheme.body(
              fontSize: 11.5,
              fontWeight: FontWeight.w600,
              color: AppColors.inkMuted,
              height: 1.2,
            ),
          ),
        ),
      ],
    );
  }
}

class _DashedCirclePainter extends CustomPainter {
  const _DashedCirclePainter({
    required this.color,
    required this.strokeWidth,
  });

  final Color color;
  final double strokeWidth;

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = strokeWidth;

    final radius = (math.min(size.width, size.height) - strokeWidth) / 2;
    final center = Offset(size.width / 2, size.height / 2);
    const dashCount = 10;
    const step = (2 * math.pi) / dashCount;
    const sweep = step * 0.56;

    for (var i = 0; i < dashCount; i++) {
      canvas.drawArc(
        Rect.fromCircle(center: center, radius: radius),
        i * step,
        sweep,
        false,
        paint,
      );
    }
  }

  @override
  bool shouldRepaint(covariant _DashedCirclePainter oldDelegate) =>
      oldDelegate.color != color || oldDelegate.strokeWidth != strokeWidth;
}
