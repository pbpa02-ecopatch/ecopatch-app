import 'package:flutter/material.dart';

import 'package:ecopatch_app/theme/app_colors.dart';
import 'package:ecopatch_app/theme/app_theme.dart';

/// Pill chips ringkasan statistik jurnal (matching web hero banner).
class JournalStatsPills extends StatelessWidget {
  final int totalBooks;
  final int totalEntries;
  final int daysWritten;

  const JournalStatsPills({
    super.key,
    required this.totalBooks,
    required this.totalEntries,
    required this.daysWritten,
  });

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      child: Row(
        children: [
          _buildPill(
            icon: Icons.menu_book,
            count: totalBooks,
            label: 'Buku Tanaman',
          ),
          const SizedBox(width: 8),
          _buildPill(
            icon: Icons.description_outlined,
            count: totalEntries,
            label: 'Lembar Catatan',
          ),
          const SizedBox(width: 8),
          _buildPill(
            icon: Icons.event_available_outlined,
            count: daysWritten,
            label: 'Hari Menulis',
          ),
        ],
      ),
    );
  }

  Widget _buildPill({
    required IconData icon,
    required int count,
    required String label,
  }) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: AppColors.surface200,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: AppColors.border, width: 1.0),
        boxShadow: const [
          BoxShadow(
            color: Color(0x1022301F),
            blurRadius: 3,
            offset: Offset(0, 1),
          ),
        ],
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 14, color: AppColors.brand600),
          const SizedBox(width: 6),
          Text(
            '$count ',
            style: AppTheme.heading(fontSize: 12.5, color: AppColors.ink),
          ),
          Text(
            label,
            style: AppTheme.body(fontSize: 12, color: AppColors.inkMuted),
          ),
        ],
      ),
    );
  }
}
