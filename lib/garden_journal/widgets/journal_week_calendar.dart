import 'package:flutter/material.dart';

import 'package:ecopatch_app/garden_journal/providers/journal_provider.dart';
import 'package:ecopatch_app/theme/app_colors.dart';
import 'package:ecopatch_app/theme/app_theme.dart';

/// Strip kalender aktivitas 7 hari terakhir (matching web).
class JournalWeekCalendar extends StatelessWidget {
  final List<WeekDayActivity> days;

  const JournalWeekCalendar({super.key, required this.days});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      decoration: BoxDecoration(
        color: AppColors.surface200,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.border, width: 1.0),
        boxShadow: AppTheme.cardShadow,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(
                Icons.calendar_today_outlined,
                size: 15,
                color: AppColors.brand600,
              ),
              const SizedBox(width: 6),
              Text(
                '7 Hari Terakhir',
                style: AppTheme.heading(
                  fontSize: 13,
                  color: AppColors.ink,
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: days.map((day) => _buildDayCol(day)).toList(),
          ),
          const SizedBox(height: 8),
          const Divider(height: 1, color: Color(0xFFF0E5D0)),
          const SizedBox(height: 8),
          // Legenda kalender
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              _legendItem(const Color(0xFF1F9142), 'Sudah mencatat'),
              const SizedBox(width: 14),
              _legendItem(const Color(0xFFE8DECA), 'Belum ada'),
              const SizedBox(width: 14),
              _legendItem(AppColors.accentMango, 'Hari ini'),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildDayCol(WeekDayActivity day) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 30,
          height: 30,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: day.hasEntry
                ? const Color(0xFF1F9142)
                : (day.isToday ? const Color(0xFFFFF7ED) : const Color(0xFFFAF7F0)),
            border: Border.all(
              color: day.hasEntry
                  ? const Color(0xFF157A3C)
                  : (day.isToday ? AppColors.accentMango : const Color(0xFFE5D7BE)),
              width: day.isToday ? 1.6 : 1.0,
            ),
          ),
          child: Center(
            child: day.hasEntry
                ? const Icon(Icons.check, size: 16, color: Colors.white)
                : Text(
                    '${day.date.day}',
                    style: TextStyle(
                      fontFamily: 'PlusJakartaSans',
                      fontSize: 11,
                      fontWeight: day.isToday ? FontWeight.w700 : FontWeight.w500,
                      color: day.isToday ? AppColors.accentMango : AppColors.inkMuted,
                    ),
                  ),
          ),
        ),
        const SizedBox(height: 4),
        Text(
          day.dayName,
          style: TextStyle(
            fontFamily: 'PlusJakartaSans',
            fontSize: 10,
            fontWeight: day.isToday ? FontWeight.w700 : FontWeight.w500,
            color: day.isToday ? AppColors.brand600 : AppColors.inkMuted,
          ),
        ),
        if (day.isToday)
          Container(
            width: 4,
            height: 4,
            margin: const EdgeInsets.only(top: 2),
            decoration: const BoxDecoration(
              color: AppColors.accentMango,
              shape: BoxShape.circle,
            ),
          )
        else
          const SizedBox(height: 6),
      ],
    );
  }

  Widget _legendItem(Color color, String text) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 7,
          height: 7,
          decoration: BoxDecoration(
            color: color,
            shape: BoxShape.circle,
          ),
        ),
        const SizedBox(width: 4),
        Text(
          text,
          style: AppTheme.body(
            fontSize: 10,
            color: AppColors.inkMuted,
          ),
        ),
      ],
    );
  }
}
