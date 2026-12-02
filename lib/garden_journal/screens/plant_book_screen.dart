import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';

import 'package:ecopatch_app/garden_journal/models/garden_journal_entry.dart';
import 'package:ecopatch_app/garden_journal/models/garden_journal_options.dart';
import 'package:ecopatch_app/garden_journal/models/journal_image.dart';
import 'package:ecopatch_app/garden_journal/providers/journal_provider.dart';
import 'package:ecopatch_app/garden_journal/screens/journal_form_page.dart';
import 'package:ecopatch_app/garden_journal/widgets/height_chart.dart';
import 'package:ecopatch_app/theme/app_colors.dart';
import 'package:ecopatch_app/theme/app_theme.dart';

/// Halaman membaca buku jurnal per tanaman (matching web `plant_history.html`).
class PlantBookScreen extends StatefulWidget {
  final String plantName;
  final JournalProvider provider;

  const PlantBookScreen({
    super.key,
    required this.plantName,
    required this.provider,
  });

  @override
  State<PlantBookScreen> createState() => _PlantBookScreenState();
}

class _PlantBookScreenState extends State<PlantBookScreen> {
  int _currentPageIndex = 0;

  List<GardenJournalEntry> get _plantEntries =>
      widget.provider.getEntriesForPlant(widget.plantName);

  GardenJournalEntry? get _currentEntry {
    final list = _plantEntries;
    if (list.isEmpty) return null;
    if (_currentPageIndex >= list.length) {
      _currentPageIndex = list.length - 1;
    }
    return list[_currentPageIndex];
  }

  double? get _latestHeight {
    for (final e in _plantEntries) {
      if (e.plantHeight != null && e.plantHeight! > 0) {
        return e.plantHeight;
      }
    }
    return null;
  }

  double? get _growthDiff {
    final valid = _plantEntries
        .where((e) => e.plantHeight != null && e.plantHeight! > 0)
        .toList();
    if (valid.length < 2) return null;
    final latest = valid.first.plantHeight!;
    final oldest = valid.last.plantHeight!;
    return latest - oldest;
  }

  Future<void> _quickPhotoUpload(int entryId) async {
    final picker = ImagePicker();
    final source = await showModalBottomSheet<ImageSource>(
      context: context,
      backgroundColor: AppColors.surface200,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (ctx) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 12),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              ListTile(
                leading: const Icon(Icons.camera_alt, color: AppColors.brand600),
                title: const Text('Kamera Belakang'),
                onTap: () => Navigator.pop(ctx, ImageSource.camera),
              ),
              ListTile(
                leading: const Icon(Icons.photo_library, color: AppColors.brand600),
                title: const Text('Galeri / File'),
                onTap: () => Navigator.pop(ctx, ImageSource.gallery),
              ),
            ],
          ),
        ),
      ),
    );

    if (source == null) return;

    try {
      final file = await picker.pickImage(
        source: source,
        maxWidth: 1600,
        maxHeight: 1600,
        imageQuality: 85,
      );
      if (file != null) {
        final bytes = await file.readAsBytes();
        final image = JournalImage(bytes: bytes, filename: file.name);
        final error = image.error;
        if (error != null) {
          if (mounted) {
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(
                content: Text(error),
                backgroundColor: AppColors.danger,
              ),
            );
          }
          return;
        }
        await widget.provider.quickUploadPhoto(
          entryId,
          image.bytes,
          image.uploadFilename,
        );
        if (mounted) {
          setState(() {});
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('Foto berhasil diunggah!'),
              backgroundColor: AppColors.brand600,
            ),
          );
        }
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Gagal mengunggah foto: $e'),
            backgroundColor: AppColors.danger,
          ),
        );
      }
    }
  }

  void _confirmDelete(GardenJournalEntry entry) {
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
            child: Text('Batal', style: AppTheme.body(fontWeight: FontWeight.w600)),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: AppColors.danger,
              foregroundColor: Colors.white,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
            ),
            onPressed: () async {
              Navigator.pop(ctx);
              try {
                await widget.provider.deleteEntry(entry.id);
                if (mounted) {
                  setState(() {
                    if (_currentPageIndex > 0) _currentPageIndex--;
                  });
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(
                      content: Text('Catatan berhasil dihapus'),
                      backgroundColor: AppColors.brand600,
                    ),
                  );
                }
              } catch (e) {
                if (mounted) {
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

  @override
  Widget build(BuildContext context) {
    final entries = _plantEntries;
    final current = _currentEntry;
    final latestCond = entries.isNotEmpty ? entries.first.plantCondition : 'healthy';
    final condOpt = PlantConditionOption.fromValue(latestCond);

    return Scaffold(
      backgroundColor: AppColors.surface100,
      appBar: AppBar(
        backgroundColor: AppColors.surface100,
        elevation: 0,
        title: Text(
          'Buku: ${widget.plantName}',
          style: AppTheme.heading(fontSize: 18),
        ),
        actions: [
          IconButton(
            icon: const Icon(Icons.add, color: AppColors.brand600),
            tooltip: 'Tambah Catatan',
            onPressed: () async {
              final created = await Navigator.push<bool>(
                context,
                MaterialPageRoute(
                  builder: (_) => JournalFormPage(
                    provider: widget.provider,
                    initialPlantName: widget.plantName,
                  ),
                ),
              );
              if (created == true && mounted) {
                setState(() {
                  _currentPageIndex = 0;
                });
              }
            },
          ),
        ],
      ),
      body: entries.isEmpty
          ? _buildEmptyState()
          : ListView(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 32),
              children: [
                // 1. Header Tanaman + Mascot & Badge
                Container(
                  padding: const EdgeInsets.all(16),
                  decoration: AppTheme.card(),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Container(
                            width: 44,
                            height: 44,
                            decoration: const BoxDecoration(
                              color: AppColors.brand300,
                              shape: BoxShape.circle,
                            ),
                            child: const Icon(
                              Icons.local_florist,
                              color: AppColors.brand600,
                              size: 24,
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  widget.plantName,
                                  style: AppTheme.heading(fontSize: 20),
                                ),
                                const SizedBox(height: 4),
                                Row(
                                  children: [
                                    Container(
                                      padding: const EdgeInsets.symmetric(
                                        horizontal: 8,
                                        vertical: 3,
                                      ),
                                      decoration: BoxDecoration(
                                        color: condOpt.badgeBg,
                                        borderRadius: BorderRadius.circular(6),
                                      ),
                                      child: Text(
                                        condOpt.label,
                                        style: TextStyle(
                                          fontFamily: 'PlusJakartaSans',
                                          fontSize: 11,
                                          fontWeight: FontWeight.w700,
                                          color: condOpt.badgeTextColor,
                                        ),
                                      ),
                                    ),
                                    if (current != null && current.ecopatchName.isNotEmpty) ...[
                                      const SizedBox(width: 6),
                                      Container(
                                        padding: const EdgeInsets.symmetric(
                                          horizontal: 8,
                                          vertical: 3,
                                        ),
                                        decoration: BoxDecoration(
                                          color: const Color(0xFFFAF6EE),
                                          borderRadius: BorderRadius.circular(6),
                                          border: Border.all(color: AppColors.border),
                                        ),
                                        child: Text(
                                          current.ecopatchName,
                                          style: AppTheme.body(
                                            fontSize: 11,
                                            fontWeight: FontWeight.w600,
                                            color: AppColors.inkMuted,
                                          ),
                                        ),
                                      ),
                                    ],
                                  ],
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),

                      const SizedBox(height: 16),

                      // 2. Tiga Mini Cards Ringkasan (matching web)
                      Row(
                        children: [
                          Expanded(
                            child: _miniSummaryCard(
                              number: '${entries.length}',
                              label: 'catatan',
                            ),
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: _miniSummaryCard(
                              number: _latestHeight != null
                                  ? _latestHeight!.toStringAsFixed(0)
                                  : '—',
                              label: 'cm tinggi',
                            ),
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: _miniSummaryCard(
                              number: _growthDiff != null
                                  ? (_growthDiff! > 0
                                      ? '+${_growthDiff!.toStringAsFixed(0)}'
                                      : _growthDiff!.toStringAsFixed(0))
                                  : '—',
                              label: 'cm sejak awal',
                              color: _growthDiff != null && _growthDiff! > 0
                                  ? AppColors.brand600
                                  : AppColors.ink,
                            ),
                          ),
                        ],
                      ),

                      const SizedBox(height: 16),

                      // 3. Embedded Height Chart
                      const Text(
                        'GRAFIK PERKEMBANGAN TINGGI',
                        style: TextStyle(
                          fontFamily: 'PlusJakartaSans',
                          fontSize: 10.5,
                          fontWeight: FontWeight.w700,
                          letterSpacing: 0.5,
                          color: AppColors.inkMuted,
                        ),
                      ),
                      const SizedBox(height: 8),
                      HeightChart(entries: entries, height: 120),
                    ],
                  ),
                ),

                const SizedBox(height: 16),

                // 4. Daftar Isi (TOC) Horizontal Chips
                SizedBox(
                  height: 38,
                  child: ListView.separated(
                    scrollDirection: Axis.horizontal,
                    itemCount: entries.length,
                    separatorBuilder: (_, __) => const SizedBox(width: 6),
                    itemBuilder: (ctx, idx) {
                      final isSelected = idx == _currentPageIndex;
                      final e = entries[idx];
                      return InkWell(
                        onTap: () {
                          setState(() {
                            _currentPageIndex = idx;
                          });
                        },
                        borderRadius: BorderRadius.circular(20),
                        child: Container(
                          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                          decoration: BoxDecoration(
                            color: isSelected ? AppColors.brand600 : AppColors.surface200,
                            borderRadius: BorderRadius.circular(20),
                            border: Border.all(
                              color: isSelected ? AppColors.brand600 : AppColors.border,
                            ),
                          ),
                          child: Row(
                            children: [
                              Text(
                                '${e.date.day}/${e.date.month}',
                                style: TextStyle(
                                  fontFamily: 'PlusJakartaSans',
                                  fontSize: 11,
                                  fontWeight: FontWeight.w600,
                                  color: isSelected ? Colors.white : AppColors.inkMuted,
                                ),
                              ),
                              const SizedBox(width: 4),
                              Text(
                                e.title,
                                style: TextStyle(
                                  fontFamily: 'PlusJakartaSans',
                                  fontSize: 11.5,
                                  fontWeight: FontWeight.w700,
                                  color: isSelected ? Colors.white : AppColors.ink,
                                ),
                              ),
                            ],
                          ),
                        ),
                      );
                    },
                  ),
                ),

                const SizedBox(height: 16),

                // 5. Lembaran Catatan Aktif (Page Content)
                if (current != null) _buildPageContent(current, entries.length),
              ],
            ),
    );
  }

  Widget _buildEmptyState() {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(Icons.menu_book, size: 64, color: AppColors.border),
            const SizedBox(height: 14),
            Text(
              'Buku Masih Kosong',
              style: AppTheme.heading(fontSize: 18),
            ),
            const SizedBox(height: 6),
            Text(
              'Belum ada catatan untuk tanaman ${widget.plantName}.',
              style: AppTheme.body(fontSize: 13, color: AppColors.inkMuted),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 16),
            ElevatedButton.icon(
              style: ElevatedButton.styleFrom(
                backgroundColor: AppColors.brand600,
                foregroundColor: Colors.white,
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
              ),
              icon: const Icon(Icons.add, size: 18),
              label: const Text('Tulis Lembaran Pertama'),
              onPressed: () async {
                final created = await Navigator.push<bool>(
                  context,
                  MaterialPageRoute(
                    builder: (_) => JournalFormPage(
                      provider: widget.provider,
                      initialPlantName: widget.plantName,
                    ),
                  ),
                );
                if (created == true && mounted) {
                  setState(() {});
                }
              },
            ),
          ],
        ),
      ),
    );
  }

  Widget _miniSummaryCard({
    required String number,
    required String label,
    Color? color,
  }) {
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 8),
      decoration: BoxDecoration(
        color: const Color(0xFFFAF6EE),
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: AppColors.border, width: 0.8),
      ),
      child: Column(
        children: [
          Text(
            number,
            style: AppTheme.heading(
              fontSize: 16,
              color: color ?? AppColors.ink,
            ),
          ),
          const SizedBox(height: 2),
          Text(
            label,
            style: AppTheme.body(
              fontSize: 10.5,
              color: AppColors.inkMuted,
            ),
            textAlign: TextAlign.center,
          ),
        ],
      ),
    );
  }

  Widget _buildPageContent(GardenJournalEntry entry, int total) {
    final isFirst = _currentPageIndex == 0;
    final isLast = _currentPageIndex == total - 1;
    final condOpt = PlantConditionOption.fromValue(entry.plantCondition);

    return Container(
      padding: const EdgeInsets.all(20),
      decoration: AppTheme.card(),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Header: Navigasi tombol halaman < dan >
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                '${entry.date.day}/${entry.date.month}/${entry.date.year}',
                style: AppTheme.heading(fontSize: 13, color: AppColors.inkMuted),
              ),
              Row(
                children: [
                  IconButton(
                    icon: const Icon(Icons.chevron_left),
                    onPressed: isLast
                        ? null
                        : () {
                            setState(() {
                              _currentPageIndex++;
                            });
                          },
                    tooltip: 'Halaman Lebih Lama',
                  ),
                  Text(
                    'Hal ${_currentPageIndex + 1} / $total',
                    style: AppTheme.body(
                      fontSize: 12,
                      fontWeight: FontWeight.w700,
                      color: AppColors.brand600,
                    ),
                  ),
                  IconButton(
                    icon: const Icon(Icons.chevron_right),
                    onPressed: isFirst
                        ? null
                        : () {
                            setState(() {
                              _currentPageIndex--;
                            });
                          },
                    tooltip: 'Halaman Lebih Baru',
                  ),
                ],
              ),
            ],
          ),

          const SizedBox(height: 10),

          // Judul
          Text(
            entry.title,
            style: AppTheme.heading(fontSize: 18, color: AppColors.ink),
          ),

          const SizedBox(height: 10),

          // Badges
          Row(
            children: [
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                decoration: BoxDecoration(
                  color: condOpt.badgeBg,
                  borderRadius: BorderRadius.circular(6),
                ),
                child: Text(
                  entry.plantConditionDisplay,
                  style: TextStyle(
                    fontFamily: 'PlusJakartaSans',
                    fontSize: 11,
                    fontWeight: FontWeight.w700,
                    color: condOpt.badgeTextColor,
                  ),
                ),
              ),
              if (entry.plantHeight != null) ...[
                const SizedBox(width: 8),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                  decoration: BoxDecoration(
                    color: const Color(0xFFFAF6EE),
                    borderRadius: BorderRadius.circular(6),
                    border: Border.all(color: AppColors.border),
                  ),
                  child: Text(
                    '${entry.plantHeight} cm',
                    style: AppTheme.body(
                      fontSize: 11,
                      fontWeight: FontWeight.w600,
                      color: AppColors.ink,
                    ),
                  ),
                ),
              ],
            ],
          ),

          const SizedBox(height: 14),

          // Notes
          Text(
            entry.notes,
            style: AppTheme.body(
              fontSize: 13.5,
              height: 1.6,
              color: AppColors.ink,
            ),
          ),

          const SizedBox(height: 16),

          // Polaroid Photo Slot (dengan quick upload)
          if (entry.image != null && entry.image!.isNotEmpty) ...[
            Container(
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(10),
                border: Border.all(color: const Color(0xFFEADBBE)),
                boxShadow: const [
                  BoxShadow(
                    color: Color(0x15000000),
                    blurRadius: 4,
                    offset: Offset(0, 2),
                  ),
                ],
              ),
              child: Column(
                children: [
                  ClipRRect(
                    borderRadius: BorderRadius.circular(6),
                    child: Image.network(
                      JournalImage.resolveUrl(entry.image) ?? entry.image!,
                      height: 170,
                      width: double.infinity,
                      fit: BoxFit.cover,
                      errorBuilder: (_, __, ___) => Container(
                        height: 120,
                        color: const Color(0xFFFAF6EE),
                        alignment: Alignment.center,
                        child: Text(
                          'Foto tidak dapat dimuat',
                          style: AppTheme.body(fontSize: 11, color: AppColors.inkMuted),
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: 6),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        'Foto: ${entry.date.day}/${entry.date.month}/${entry.date.year}',
                        style: AppTheme.body(fontSize: 10.5, color: AppColors.inkMuted),
                      ),
                      TextButton(
                        onPressed: () => _quickPhotoUpload(entry.id),
                        child: const Text('Ganti foto', style: TextStyle(fontSize: 11)),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ] else ...[
            InkWell(
              onTap: () => _quickPhotoUpload(entry.id),
              borderRadius: BorderRadius.circular(10),
              child: Container(
                padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 16),
                decoration: BoxDecoration(
                  color: const Color(0xFFFAF6EE),
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(color: AppColors.border),
                ),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    const Icon(Icons.add_a_photo_outlined, size: 18, color: AppColors.brand600),
                    const SizedBox(width: 8),
                    Text(
                      'Tambah foto untuk catatan ini',
                      style: AppTheme.heading(fontSize: 12, color: AppColors.brand600),
                    ),
                  ],
                ),
              ),
            ),
          ],

          const SizedBox(height: 20),
          const Divider(color: Color(0xFFEADBBE), height: 1),
          const SizedBox(height: 12),

          // Footer: Tombol Edit & Hapus
          Row(
            mainAxisAlignment: MainAxisAlignment.end,
            children: [
              OutlinedButton.icon(
                style: OutlinedButton.styleFrom(
                  foregroundColor: AppColors.ink,
                  side: const BorderSide(color: AppColors.border),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                ),
                icon: const Icon(Icons.edit_outlined, size: 15),
                label: const Text('Edit'),
                onPressed: () async {
                  final updated = await Navigator.push<bool>(
                    context,
                    MaterialPageRoute(
                      builder: (_) => JournalFormPage(
                        provider: widget.provider,
                        existingEntry: entry,
                      ),
                    ),
                  );
                  if (updated == true && mounted) {
                    setState(() {});
                  }
                },
              ),
              const SizedBox(width: 8),
              OutlinedButton.icon(
                style: OutlinedButton.styleFrom(
                  foregroundColor: AppColors.danger,
                  side: const BorderSide(color: Color(0xFFFCA5A5)),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                ),
                icon: const Icon(Icons.delete_outline, size: 15),
                label: const Text('Hapus'),
                onPressed: () => _confirmDelete(entry),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
