// Ringkasan isi file:
// - Buka satu catatan dan lihat informasi tanaman, isi jurnal, serta foto bila ada.
// - Masuk ke formulir edit dari catatan yang sedang dibaca.
// - Konfirmasi penghapusan sebelum kembali dari detail.

import 'package:flutter/material.dart';

import 'package:ecopatch_app/garden_journal/models/garden_journal_entry.dart';
import 'package:ecopatch_app/garden_journal/models/garden_journal_options.dart';
import 'package:ecopatch_app/garden_journal/models/journal_image.dart';
import 'package:ecopatch_app/garden_journal/providers/journal_provider.dart';
import 'package:ecopatch_app/garden_journal/screens/journal_form_page.dart';
import 'package:ecopatch_app/theme/app_colors.dart';
import 'package:ecopatch_app/theme/app_theme.dart';

/// Halaman detail satu catatan jurnal (matching web `detail.html`).
class JournalDetailPage extends StatelessWidget {
  final GardenJournalEntry entry;
  final JournalProvider provider;

  const JournalDetailPage({
    super.key,
    required this.entry,
    required this.provider,
  });

  // Sajikan isi catatan lengkap dan akses ke tindakan edit atau hapus.
  @override
  Widget build(BuildContext context) {
    final condOpt = PlantConditionOption.fromValue(entry.plantCondition);

    return Scaffold(
      backgroundColor: AppColors.surface100,
      appBar: AppBar(
        backgroundColor: AppColors.surface100,
        elevation: 0,
        title: Text(
          entry.title,
          style: AppTheme.heading(fontSize: 18),
        ),
        actions: [
          IconButton(
            icon: const Icon(Icons.edit_outlined, color: AppColors.brand600),
            tooltip: 'Edit Catatan',
            onPressed: () async {
              final updated = await Navigator.push<bool>(
                context,
                MaterialPageRoute(
                  builder: (_) => JournalFormPage(
                    provider: provider,
                    existingEntry: entry,
                  ),
                ),
              );
              if (updated == true && context.mounted) {
                Navigator.pop(context, true);
              }
            },
          ),
          IconButton(
            icon: const Icon(Icons.delete_outline, color: AppColors.danger),
            tooltip: 'Hapus Catatan',
            onPressed: () => _confirmDelete(context),
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
        children: [
          // Kartu detail utama
          Container(
            padding: const EdgeInsets.all(20),
            decoration: AppTheme.card(),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Header badge kondisi & tanggal
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 4,
                      ),
                      decoration: BoxDecoration(
                        color: condOpt.badgeBg,
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: Text(
                        entry.plantConditionDisplay,
                        style: TextStyle(
                          fontFamily: 'PlusJakartaSans',
                          fontSize: 12,
                          fontWeight: FontWeight.w700,
                          color: condOpt.badgeTextColor,
                        ),
                      ),
                    ),
                    Text(
                      "${entry.date.day.toString().padLeft(2, '0')}/${entry.date.month.toString().padLeft(2, '0')}/${entry.date.year}",
                      style: AppTheme.body(
                        fontSize: 12.5,
                        color: AppColors.inkMuted,
                      ),
                    ),
                  ],
                ),

                const SizedBox(height: 14),

                // Judul catatan
                Text(
                  entry.title,
                  style: AppTheme.heading(fontSize: 22, color: AppColors.ink),
                ),

                const SizedBox(height: 12),

                // Meta badges (Tanaman, EcoPatch, Tinggi)
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    _metaChip(
                      icon: Icons.local_florist_outlined,
                      label: entry.plantName,
                    ),
                    if (entry.ecopatchName.isNotEmpty)
                      _metaChip(
                        icon: Icons.yard_outlined,
                        label: entry.ecopatchName,
                      ),
                    if (entry.plantHeight != null)
                      _metaChip(
                        icon: Icons.straighten,
                        label: '${entry.plantHeight} cm',
                      ),
                  ],
                ),

                const SizedBox(height: 16),

                // Foto polaroid jika ada
                if (entry.image != null && entry.image!.isNotEmpty) ...[
                  ClipRRect(
                    borderRadius: BorderRadius.circular(12),
                    child: Container(
                      color: const Color(0xFFF3EAD5),
                      child: Image.network(
                        JournalImage.resolveUrl(entry.image) ?? entry.image!,
                        fit: BoxFit.cover,
                        width: double.infinity,
                        height: 220,
                        errorBuilder: (_, __, ___) => Container(
                          height: 120,
                          color: const Color(0xFFFAF6EE),
                          alignment: Alignment.center,
                          child: Text(
                            'Foto tidak dapat dimuat',
                            style: AppTheme.body(
                              fontSize: 12,
                              color: AppColors.inkMuted,
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: 18),
                ],

                const Divider(color: Color(0xFFEADBBE), height: 1),
                const SizedBox(height: 16),

                // Catatan teks
                const Text(
                  'CATATAN PERKEMBANGAN',
                  style: TextStyle(
                    fontFamily: 'PlusJakartaSans',
                    fontSize: 11,
                    fontWeight: FontWeight.w700,
                    letterSpacing: 0.6,
                    color: AppColors.inkMuted,
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  entry.notes,
                  style: AppTheme.body(
                    fontSize: 14,
                    height: 1.6,
                    color: AppColors.ink,
                  ),
                ),

                const SizedBox(height: 20),

                // Footer waktu dibuat
                if (entry.createdAt != null)
                  Text(
                    'Dibuat: ${entry.createdAt!.day}/${entry.createdAt!.month}/${entry.createdAt!.year}',
                    style: AppTheme.body(
                      fontSize: 11,
                      color: AppColors.inkMuted,
                    ),
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _metaChip({required IconData icon, required String label}) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        color: const Color(0xFFFAF6EE),
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: AppColors.border, width: 0.8),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 14, color: AppColors.brand600),
          const SizedBox(width: 5),
          Flexible(
            child: Text(
              label,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: AppTheme.body(
                fontSize: 12,
                fontWeight: FontWeight.w600,
                color: AppColors.ink,
              ),
            ),
          ),
        ],
      ),
    );
  }

  // Hapus catatan hanya setelah pengguna menyetujui dialog.
  void _confirmDelete(BuildContext context) {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: AppColors.surface200,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: Text(
          'Hapus Catatan?',
          style: AppTheme.heading(fontSize: 18),
        ),
        content: Text(
          'Catatan "${entry.title}" akan dihapus selamanya. Tindakan ini tidak bisa dibatalkan.',
          style: AppTheme.body(fontSize: 13.5),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: Text(
              'Batal',
              style: AppTheme.body(fontWeight: FontWeight.w600),
            ),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: AppColors.danger,
              foregroundColor: Colors.white,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(10),
              ),
            ),
            onPressed: () async {
              Navigator.pop(ctx);
              try {
                await provider.deleteEntry(entry.id);
                if (context.mounted) {
                  Navigator.pop(context, true);
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(
                      content: Text('Catatan berhasil dihapus'),
                      backgroundColor: AppColors.brand600,
                    ),
                  );
                }
              } catch (e) {
                if (context.mounted) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(
                      content: Text('Gagal menghapus: $e'),
                      backgroundColor: AppColors.danger,
                    ),
                  );
                }
              }
            },
            child: const Text('Ya, Hapus'),
          ),
        ],
      ),
    );
  }
}
