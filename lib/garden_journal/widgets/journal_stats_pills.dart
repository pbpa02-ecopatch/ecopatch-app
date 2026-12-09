// Ringkasan isi file:
// - Terima jumlah buku, catatan, dan hari menulis.
// - Tampilkan masing-masing angka dalam kartu ringkas.
// - Sesuaikan susunan kartu dengan lebar yang tersedia.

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

  // Menampilkan jumlah buku, catatan, dan hari pengguna menulis.
  @override
  Widget build(BuildContext context) {
    return Wrap(
      spacing: 8,
      runSpacing: 8,
      children: [
        _buildPill(
          icon: Icons.eco_outlined,
          count: totalBooks,
          label: 'Buku Tanaman',
        ),
        _buildPill(
          icon: Icons.description_outlined,
          count: totalEntries,
          label: 'Lembar Catatan',
        ),
        _buildPill(
          icon: Icons.calendar_today_outlined,
          count: daysWritten,
          label: 'Hari Menulis',
        ),
      ],
    );
  }

  Widget _buildPill({
    required IconData icon,
    required int count,
    required String label,
  }) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
      decoration: BoxDecoration(
        color: AppColors.surface200,
        borderRadius: BorderRadius.circular(999),
        border: Border.all(color: AppColors.border, width: 1.2),
        boxShadow: const [
          BoxShadow(
            color: AppColors.shadow,
            blurRadius: 6,
            offset: Offset(0, 2),
          ),
        ],
      ),
      child: FittedBox(
        fit: BoxFit.scaleDown,
        alignment: Alignment.centerLeft,
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 15, color: AppColors.brand600),
            const SizedBox(width: 6),
            Text(
              '$count ',
              style: AppTheme.body(
                fontSize: 13.5,
                fontWeight: FontWeight.w800,
                color: AppColors.ink,
                height: 1.2,
              ),
            ),
            Text(
              label,
              style: AppTheme.body(
                fontSize: 13,
                fontWeight: FontWeight.w600,
                color: AppColors.inkMuted,
                height: 1.2,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
