// Ringkasan isi file:
// - Terima jumlah buku, catatan, dan hari menulis.
// - Tampilkan masing-masing angka dalam kartu ringkas.
// - Sesuaikan susunan kartu dengan lebar yang tersedia.

import 'package:flutter/material.dart';

import 'package:ecopatch_app/widgets/hero_stat_pill.dart';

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
        HeroStatPill(
          icon: Icons.eco_outlined,
          count: totalBooks,
          label: 'Buku Tanaman',
        ),
        HeroStatPill(
          icon: Icons.description_outlined,
          count: totalEntries,
          label: 'Lembar Catatan',
        ),
        HeroStatPill(
          icon: Icons.calendar_today_outlined,
          count: daysWritten,
          label: 'Hari Menulis',
        ),
      ],
    );
  }
}
