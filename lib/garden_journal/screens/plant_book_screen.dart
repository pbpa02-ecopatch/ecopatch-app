// Ringkasan isi file:
// - Buka riwayat catatan untuk tanaman di buku yang dipilih.
// - Saring catatan berdasarkan tanggal dan pindah antar halaman buku.
// - Lihat ringkasan tinggi tanaman, lalu tambah, edit, hapus, atau unggah foto.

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
  final String? ecopatchName;
  final JournalProvider provider;

  const PlantBookScreen({
    super.key,
    required this.plantName,
    this.ecopatchName,
    required this.provider,
  });

  @override
  State<PlantBookScreen> createState() => _PlantBookScreenState();
}

class _PlantBookScreenState extends State<PlantBookScreen> {
  static const _shortMonthsId = [
    'Jan', 'Feb', 'Mar', 'Apr', 'Mei', 'Jun',
    'Jul', 'Agu', 'Sep', 'Okt', 'Nov', 'Des',
  ];
  static const _shortMonthsEn = [
    'Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun',
    'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec',
  ];

  int _currentPageIndex = 0;
  String? _selectedCondition;
  DateTime? _selectedDate;

  List<GardenJournalEntry> get _allPlantEntries =>
      widget.provider.getEntriesForPlant(
        widget.plantName,
        ecopatchName: widget.ecopatchName,
      );

  // Pilihan tanggal menentukan catatan yang bisa dibuka di halaman buku.
  List<GardenJournalEntry> get _filteredEntries {
    return _allPlantEntries.where((e) {
      final matchCond = _selectedCondition == null ||
          _selectedCondition!.isEmpty ||
          e.plantCondition == _selectedCondition;
      final matchDate = _selectedDate == null ||
          (e.date.year == _selectedDate!.year &&
              e.date.month == _selectedDate!.month &&
              e.date.day == _selectedDate!.day);
      return matchCond && matchDate;
    }).toList();
  }

  GardenJournalEntry? get _currentEntry {
    final list = _filteredEntries;
    if (list.isEmpty) return null;
    if (_currentPageIndex >= list.length) {
      _currentPageIndex = list.length - 1;
    }
    return list[_currentPageIndex];
  }

  double? get _latestHeight {
    for (final e in _allPlantEntries) {
      if (e.plantHeight != null && e.plantHeight! > 0) {
        return e.plantHeight;
      }
    }
    return null;
  }

  double? get _growthDiff {
    final valid = _allPlantEntries
        .where((e) => e.plantHeight != null && e.plantHeight! > 0)
        .toList();
    if (valid.length < 2) return null;
    final latest = valid.first.plantHeight!;
    final oldest = valid.last.plantHeight!;
    return latest - oldest;
  }

  String _formatFullDate(DateTime d) {
    final dd = d.day.toString().padLeft(2, '0');
    final mmm = _shortMonthsEn[d.month - 1];
    return '$dd $mmm ${d.year}';
  }

  String _formatShortDate(DateTime d) {
    final mmm = _shortMonthsId[d.month - 1];
    return '${d.day} $mmm';
  }

  String _conditionMascotAsset(String value) {
    switch (value) {
      case 'needs_attention':
        return 'assets/garden_journal/petak-penasaran.png';
      case 'wilting':
        return 'assets/garden_journal/petak-layu.png';
      case 'flowering':
        return 'assets/garden_journal/petak-semangat.png';
      case 'fruiting':
      case 'ready_to_harvest':
        return 'assets/garden_journal/petak-bangga.png';
      case 'healthy':
      default:
        return 'assets/garden_journal/petak-senang.png';
    }
  }

  Future<void> _pickFilterDate() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: _selectedDate ?? DateTime.now(),
      firstDate: DateTime(2020),
      lastDate: DateTime.now().add(const Duration(days: 1)),
      builder: (context, child) {
        return Theme(
          data: Theme.of(context).copyWith(
            colorScheme: const ColorScheme.light(
              primary: AppColors.brand600,
              onPrimary: Colors.white,
              surface: AppColors.surface200,
              onSurface: AppColors.ink,
            ),
          ),
          child: child!,
        );
      },
    );
    if (picked != null && mounted) {
      setState(() {
        _selectedDate = picked;
        _currentPageIndex = 0;
      });
    }
  }

  // Tambahkan foto ke catatan yang sudah ada langsung dari halaman buku.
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
                leading:
                    const Icon(Icons.photo_library, color: AppColors.brand600),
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

  // Minta konfirmasi sebelum menghapus halaman catatan dari buku.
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
            child:
                Text('Batal', style: AppTheme.body(fontWeight: FontWeight.w600)),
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
    final allEntries = _allPlantEntries;
    final entries = _filteredEntries;
    final current = _currentEntry;
    final latestCond =
        allEntries.isNotEmpty ? allEntries.first.plantCondition : 'healthy';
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
          Padding(
            padding: const EdgeInsets.only(right: 12),
            child: FilledButton.icon(
              icon: const Icon(Icons.add, size: 18),
              label: const Text('Tambah Catatan'),
              style: FilledButton.styleFrom(
                padding: const EdgeInsets.symmetric(
                  horizontal: 14,
                  vertical: 8,
                ),
                minimumSize: const Size(0, 36),
                textStyle: const TextStyle(
                  fontFamily: 'PlusJakartaSans',
                  fontSize: 13,
                  fontWeight: FontWeight.w700,
                ),
              ),
              onPressed: () async {
                final created = await Navigator.push<bool>(
                  context,
                  MaterialPageRoute(
                    builder: (_) => JournalFormPage(
                      provider: widget.provider,
                      initialPlantName: widget.plantName,
                      initialEcopatchName: widget.ecopatchName,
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
          ),
        ],
      ),
      body: allEntries.isEmpty
          ? _buildEmptyState()
          : LayoutBuilder(
              builder: (context, constraints) {
                final isDesktop = constraints.maxWidth >= 760;
                final isMobile = constraints.maxWidth < 600;
                return ListView(
                  padding: EdgeInsets.fromLTRB(
                    isDesktop ? 24 : 16,
                    4,
                    isDesktop ? 24 : 16,
                    32,
                  ),
                  children: [
                    Center(
                      child: ConstrainedBox(
                        constraints: BoxConstraints(
                          maxWidth: isDesktop ? 1040 : double.infinity,
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            // Bar filter atas: "<N> catatan untuk <Tanaman>" + Semua Kondisi + dd/mm/yyyy
                            _buildTopFilterBar(
                              entries.length,
                              isDesktop: isDesktop,
                            ),

                            const SizedBox(height: 12),

                            if (isDesktop)
                              _buildDesktopBookSpread(
                                allEntries: allEntries,
                                entries: entries,
                                current: current,
                                latestCond: latestCond,
                                condOpt: condOpt,
                              )
                            else
                              Container(
                                padding: const EdgeInsets.all(18),
                                decoration: AppTheme.card(),
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    _buildLeftSummarySection(
                                      allEntries: allEntries,
                                      entries: entries,
                                      latestCond: latestCond,
                                      condOpt: condOpt,
                                      isMobile: isMobile,
                                    ),
                                    if (current != null) ...[
                                      const SizedBox(height: 16),
                                      const Divider(
                                        color: Color(0xFFEADBBE),
                                        height: 1,
                                      ),
                                      const SizedBox(height: 16),
                                      _buildPageContent(
                                        current,
                                        entries.length,
                                      ),
                                    ],
                                  ],
                                ),
                              ),

                            if (entries.isNotEmpty) ...[
                              const SizedBox(height: 16),
                              _buildBottomJumpBar(entries.length),
                            ],
                          ],
                        ),
                      ),
                    ),
                  ],
                );
              },
            ),
    );
  }

  Widget _buildDesktopBookSpread({
    required List<GardenJournalEntry> allEntries,
    required List<GardenJournalEntry> entries,
    required GardenJournalEntry? current,
    required String latestCond,
    required PlantConditionOption condOpt,
  }) {
    return Container(
      decoration: BoxDecoration(
        color: AppColors.surface200,
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: AppColors.border, width: 1.2),
        boxShadow: const [
          BoxShadow(
            color: Color(0x2222301F),
            blurRadius: 24,
            offset: Offset(0, 10),
          ),
        ],
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(23),
        child: IntrinsicHeight(
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              // Halaman Kiri: Ringkasan, Grafik & Daftar Isi
              Expanded(
                child: Padding(
                  padding: const EdgeInsets.all(26),
                  child: _buildLeftSummarySection(
                    allEntries: allEntries,
                    entries: entries,
                    latestCond: latestCond,
                    condOpt: condOpt,
                  ),
                ),
              ),

              // Lipatan / Punggung Tengah Buku
              Container(
                width: 14,
                decoration: const BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.centerLeft,
                    end: Alignment.centerRight,
                    colors: [
                      Color(0x00D8CCB0),
                      Color(0x55C8BA9A),
                      Color(0xAAF7F3EA),
                      Color(0x55C8BA9A),
                      Color(0x00D8CCB0),
                    ],
                  ),
                ),
              ),

              // Halaman Kanan: Lembaran Catatan Aktif
              Expanded(
                child: Padding(
                  padding: const EdgeInsets.all(26),
                  child: current != null
                      ? _buildPageContent(
                          current,
                          entries.length,
                          expandToFill: true,
                        )
                      : Center(
                          child: Text(
                            'Tidak ada catatan yang cocok dengan filter.',
                            style: AppTheme.body(
                              fontSize: 13,
                              color: AppColors.inkMuted,
                            ),
                          ),
                        ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  // Menampilkan ringkasan dan grafik perkembangan tanaman.
  Widget _buildLeftSummarySection({
    required List<GardenJournalEntry> allEntries,
    required List<GardenJournalEntry> entries,
    required String latestCond,
    required PlantConditionOption condOpt,
    bool isMobile = false,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
                      // 1. Header Tanaman + Maskot Petak
                      Row(
                        children: [
                          Image.asset(
                            _conditionMascotAsset(latestCond),
                            width: 48,
                            height: 48,
                            fit: BoxFit.contain,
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
                                Wrap(
                                  spacing: 6,
                                  runSpacing: 4,
                                  children: [
                                    Container(
                                      padding: const EdgeInsets.symmetric(
                                        horizontal: 8,
                                        vertical: 3,
                                      ),
                                      decoration: BoxDecoration(
                                        color: condOpt.badgeBg,
                                        borderRadius: BorderRadius.circular(8),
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
                                    if (allEntries.first.ecopatchName.isNotEmpty)
                                      Container(
                                        padding: const EdgeInsets.symmetric(
                                          horizontal: 8,
                                          vertical: 3,
                                        ),
                                        decoration: BoxDecoration(
                                          color: const Color(0xFFFAF6EE),
                                          borderRadius:
                                              BorderRadius.circular(8),
                                          border: Border.all(
                                            color: AppColors.border,
                                          ),
                                        ),
                                        child: Row(
                                          mainAxisSize: MainAxisSize.min,
                                          children: [
                                            const Icon(
                                              Icons.location_on_outlined,
                                              size: 12,
                                              color: AppColors.inkMuted,
                                            ),
                                            const SizedBox(width: 3),
                                            Text(
                                              allEntries.first.ecopatchName,
                                              style: AppTheme.body(
                                                fontSize: 11,
                                                fontWeight: FontWeight.w600,
                                                color: AppColors.inkMuted,
                                              ),
                                            ),
                                          ],
                                        ),
                                      ),
                                  ],
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),

                      const SizedBox(height: 16),

                      // 2. RINGKASAN (3 mini card)
                      _sectionCaption('RINGKASAN'),
                      const SizedBox(height: 8),
                      _buildSummaryMetrics(allEntries.length, isMobile),

                      const SizedBox(height: 14),

                      // 3. Grafik Tinggi
                      HeightChart(
                        entries: allEntries,
                        height: isMobile ? 160 : 120,
                      ),

                      const SizedBox(height: 16),

                      // 4. DAFTAR ISI (Vertical TOC rows matching web)
                      _sectionCaption('DAFTAR ISI'),
                      const SizedBox(height: 8),
                      if (entries.isEmpty)
                        Container(
                          width: double.infinity,
                          padding: const EdgeInsets.all(14),
                          decoration: BoxDecoration(
                            color: const Color(0xFFFAF6EE),
                            borderRadius: BorderRadius.circular(12),
                            border: Border.all(color: AppColors.border),
                          ),
                          child: Text(
                            'Tidak ada catatan yang cocok dengan filter.',
                            style: AppTheme.body(
                              fontSize: 12.5,
                              color: AppColors.inkMuted,
                            ),
                          ),
                        )
                      else
                        Column(
                          children: List.generate(entries.length, (idx) {
                            final e = entries[idx];
                            final isSelected = idx == _currentPageIndex;
                            return Padding(
                              padding: const EdgeInsets.only(bottom: 6),
                              child: InkWell(
                                onTap: () =>
                                    setState(() => _currentPageIndex = idx),
                                borderRadius: BorderRadius.circular(12),
                                child: Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 10,
                                    vertical: 10,
                                  ),
                                  decoration: BoxDecoration(
                                    color: isSelected
                                        ? AppColors.brand300
                                            .withValues(alpha: 0.25)
                                        : const Color(0xFFFAF6EE),
                                    borderRadius: BorderRadius.circular(12),
                                    border: Border.all(
                                      color: isSelected
                                          ? AppColors.brand600
                                          : AppColors.border,
                                      width: isSelected ? 1.5 : 1.0,
                                    ),
                                  ),
                                  child: Row(
                                    children: [
                                      const Icon(
                                        Icons.drag_indicator,
                                        size: 16,
                                        color: AppColors.inkMuted,
                                      ),
                                      const SizedBox(width: 6),
                                      Text(
                                        _formatShortDate(e.date),
                                        style: AppTheme.body(
                                          fontSize: 12,
                                          color: AppColors.inkMuted,
                                        ),
                                      ),
                                      const SizedBox(width: 8),
                                      Expanded(
                                        child: Text(
                                          e.title,
                                          overflow: TextOverflow.ellipsis,
                                          style: AppTheme.body(
                                            fontSize: 13,
                                            fontWeight: FontWeight.w700,
                                            color: AppColors.ink,
                                          ),
                                        ),
                                      ),
                                      const SizedBox(width: 8),
                                      Container(
                                        width: 8,
                                        height: 8,
                                        decoration: const BoxDecoration(
                                          color: AppColors.brand600,
                                          shape: BoxShape.circle,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                            );
                          }),
                        ),

                      const SizedBox(height: 12),

                      // Footer ringkasan buku: Buku Jurnal Tanaman | N entri
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Flexible(
                            child: Text(
                              'Buku Jurnal Tanaman',
                              overflow: TextOverflow.ellipsis,
                              style: AppTheme.body(
                                fontSize: 11.5,
                                color: AppColors.inkMuted,
                              ).copyWith(fontStyle: FontStyle.italic),
                            ),
                          ),
                          const SizedBox(width: 8),
          Container(
            padding: const EdgeInsets.symmetric(
              horizontal: 8,
              vertical: 3,
            ),
            decoration: BoxDecoration(
              color: const Color(0xFFFAF6EE),
              borderRadius: BorderRadius.circular(8),
              border: Border.all(color: AppColors.border),
            ),
            child: Text(
              '${entries.length} entri',
              style: AppTheme.body(
                fontSize: 11,
                fontWeight: FontWeight.w600,
                color: AppColors.inkMuted,
              ),
            ),
          ),
        ],
      ),
    ],
    );
  }

  Widget _buildTopFilterBar(int filteredCount, {bool isDesktop = false}) {
    final condLabel = _selectedCondition == null
        ? 'Semua Kondisi'
        : PlantConditionOption.fromValue(_selectedCondition!).label;
    final dateLabel = _selectedDate == null
        ? 'dd/mm/yyyy'
        : '${_selectedDate!.day.toString().padLeft(2, '0')}/${_selectedDate!.month.toString().padLeft(2, '0')}/${_selectedDate!.year}';

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        RichText(
          text: TextSpan(
            style: AppTheme.body(fontSize: 13, color: AppColors.inkMuted),
            children: [
              TextSpan(
                text: '$filteredCount',
                style: AppTheme.body(
                  fontSize: 13,
                  fontWeight: FontWeight.w700,
                  color: AppColors.ink,
                ),
              ),
              const TextSpan(text: ' catatan untuk '),
              TextSpan(
                text: widget.plantName,
                style: AppTheme.body(
                  fontSize: 13,
                  fontWeight: FontWeight.w700,
                  color: AppColors.ink,
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 8),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [
            PopupMenuButton<String>(
              onSelected: (val) {
                setState(() {
                  _selectedCondition = val == '__all__' ? null : val;
                  _currentPageIndex = 0;
                });
              },
              color: AppColors.surface200,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(14),
                side: const BorderSide(color: AppColors.border),
              ),
              itemBuilder: (_) => [
                const PopupMenuItem(
                  value: '__all__',
                  child: Text('Semua Kondisi'),
                ),
                ...PlantConditionOption.all.map(
                  (opt) => PopupMenuItem(
                    value: opt.value,
                    child: Text(opt.label),
                  ),
                ),
              ],
              child: Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                decoration: BoxDecoration(
                  color: AppColors.surface200,
                  borderRadius: BorderRadius.circular(999),
                  border: Border.all(
                    color: _selectedCondition != null
                        ? AppColors.brand600
                        : AppColors.border,
                  ),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      condLabel,
                      style: AppTheme.body(
                        fontSize: 12.5,
                        fontWeight: FontWeight.w600,
                        color: AppColors.ink,
                      ),
                    ),
                    const SizedBox(width: 4),
                    const Icon(Icons.arrow_drop_down,
                        size: 18, color: AppColors.inkMuted),
                  ],
                ),
              ),
            ),
            InkWell(
              onTap: _pickFilterDate,
              borderRadius: BorderRadius.circular(999),
              child: Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                decoration: BoxDecoration(
                  color: AppColors.surface200,
                  borderRadius: BorderRadius.circular(999),
                  border: Border.all(
                    color: _selectedDate != null
                        ? AppColors.brand600
                        : AppColors.border,
                  ),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Icon(Icons.calendar_today_outlined,
                        size: 14, color: AppColors.inkMuted),
                    const SizedBox(width: 6),
                    Text(
                      dateLabel,
                      style: AppTheme.body(
                        fontSize: 12.5,
                        fontWeight: FontWeight.w600,
                        color: _selectedDate != null
                            ? AppColors.ink
                            : AppColors.inkMuted,
                      ),
                    ),
                    if (_selectedDate != null) ...[
                      const SizedBox(width: 6),
                      GestureDetector(
                        onTap: () => setState(() {
                          _selectedDate = null;
                          _currentPageIndex = 0;
                        }),
                        child: const Icon(Icons.close,
                            size: 15, color: AppColors.inkMuted),
                      ),
                    ],
                  ],
                ),
              ),
            ),
          ],
        ),
      ],
    );
  }

  Widget _sectionCaption(String text) {
    return Text(
      text,
      style: const TextStyle(
        fontFamily: 'PlusJakartaSans',
        fontSize: 10.5,
        fontWeight: FontWeight.w800,
        letterSpacing: 0.6,
        color: AppColors.inkMuted,
      ),
    );
  }

  Widget _buildBottomJumpBar(int total) {
    final isAtOldest = _currentPageIndex >= total - 1;
    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        Text(
          'Halaman ${_currentPageIndex + 1} dari $total',
          style: AppTheme.body(
            fontSize: 12.5,
            fontWeight: FontWeight.w600,
            color: AppColors.inkMuted,
          ),
        ),
        if (total > 1) ...[
          const SizedBox(width: 12),
          OutlinedButton(
            onPressed: () {
              setState(() {
                _currentPageIndex = isAtOldest ? 0 : total - 1;
              });
            },
            style: OutlinedButton.styleFrom(
              foregroundColor: AppColors.ink,
              backgroundColor: AppColors.surface200,
              side: const BorderSide(color: AppColors.border),
              shape: const StadiumBorder(),
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  isAtOldest ? 'Terbaru' : 'Hari Pertama (Awal)',
                  style: const TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(width: 4),
                Icon(
                  isAtOldest ? Icons.first_page : Icons.last_page,
                  size: 16,
                ),
              ],
            ),
          ),
        ],
      ],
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
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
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
                      initialEcopatchName: widget.ecopatchName,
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

  Widget _buildSummaryMetrics(int entryCount, bool isMobile) {
    final latestHeight = _latestHeight;
    final growth = _growthDiff;
    final cards = [
      _miniSummaryCard(number: '$entryCount', label: 'catatan'),
      _miniSummaryCard(
        number: latestHeight?.toStringAsFixed(0) ?? '—',
        label: 'cm tinggi',
      ),
      _miniSummaryCard(
        number: growth == null
            ? '—'
            : '${growth > 0 ? '+' : ''}${growth.toStringAsFixed(0)}',
        label: 'cm sejak awal',
        color: growth != null && growth > 0 ? AppColors.brand600 : AppColors.ink,
      ),
    ];

    Widget buildRow() => Row(
      children: [
        for (var index = 0; index < cards.length; index++) ...[
          if (index > 0) const SizedBox(width: 8),
          Expanded(child: cards[index]),
        ],
      ],
    );

    if (!isMobile) return buildRow();

    return LayoutBuilder(
      builder: (context, constraints) {
        final textScale = MediaQuery.textScalerOf(context).scale(10.5) / 10.5;
        if (constraints.maxWidth >= 244 * textScale) return buildRow();

        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            for (var index = 0; index < cards.length; index++) ...[
              if (index > 0) const SizedBox(height: 8),
              cards[index],
            ],
          ],
        );
      },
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

  Widget _circleNavButton({
    required IconData icon,
    required VoidCallback? onPressed,
    required String tooltip,
  }) {
    final enabled = onPressed != null;
    return Tooltip(
      message: tooltip,
      child: InkWell(
        onTap: onPressed,
        customBorder: const CircleBorder(),
        child: Container(
          width: 34,
          height: 34,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: AppColors.surface200,
            border: Border.all(
              color: enabled
                  ? AppColors.border
                  : AppColors.border.withValues(alpha: 0.45),
            ),
          ),
          child: Icon(
            icon,
            size: 18,
            color: enabled ? AppColors.ink : AppColors.inkMuted.withValues(alpha: 0.4),
          ),
        ),
      ),
    );
  }

  // Baca isi halaman, pindah catatan, atau pilih aksi untuk catatan yang terbuka.
  Widget _buildPageContent(
    GardenJournalEntry entry,
    int total, {
    bool expandToFill = false,
  }) {
    final isFirst = _currentPageIndex == 0;
    final isLast = _currentPageIndex == total - 1;
    final condOpt = PlantConditionOption.fromValue(entry.plantCondition);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisAlignment:
          expandToFill ? MainAxisAlignment.spaceBetween : MainAxisAlignment.start,
      children: [
        Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
        // Header: Tanggal + tombol < > bulat
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Flexible(
              child: Text(
                _formatFullDate(entry.date),
                overflow: TextOverflow.ellipsis,
                style: AppTheme.body(
                  fontSize: 13,
                  fontWeight: FontWeight.w500,
                  color: AppColors.inkMuted,
                ),
              ),
            ),
            const SizedBox(width: 8),
            Row(
              children: [
                _circleNavButton(
                  icon: Icons.chevron_left,
                  tooltip: 'Halaman Lebih Baru',
                  onPressed: isFirst
                      ? null
                      : () => setState(() => _currentPageIndex--),
                ),
                const SizedBox(width: 6),
                _circleNavButton(
                  icon: Icons.chevron_right,
                  tooltip: 'Halaman Lebih Lama',
                  onPressed: isLast
                      ? null
                      : () => setState(() => _currentPageIndex++),
                ),
              ],
            ),
          ],
        ),

        const SizedBox(height: 10),

        // Judul
        Text(
          entry.title,
          style: AppTheme.heading(fontSize: 19, color: AppColors.ink),
        ),

        const SizedBox(height: 8),

        // Badges: Kondisi + EcoPatch + Tinggi
        Wrap(
          spacing: 8,
          runSpacing: 6,
          children: [
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
              decoration: BoxDecoration(
                color: condOpt.badgeBg,
                borderRadius: BorderRadius.circular(8),
              ),
              child: Text(
                entry.plantConditionDisplay,
                style: TextStyle(
                  fontFamily: 'PlusJakartaSans',
                  fontSize: 11.5,
                  fontWeight: FontWeight.w700,
                  color: condOpt.badgeTextColor,
                ),
              ),
            ),
            if (entry.ecopatchName.isNotEmpty)
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                decoration: BoxDecoration(
                  color: const Color(0xFFFAF6EE),
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(color: AppColors.border),
                ),
                child: Text(
                  entry.ecopatchName,
                  style: AppTheme.body(
                    fontSize: 11.5,
                    fontWeight: FontWeight.w600,
                    color: AppColors.inkMuted,
                  ),
                ),
              ),
            if (entry.plantHeight != null)
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                decoration: BoxDecoration(
                  color: const Color(0xFFFAF6EE),
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(color: AppColors.border),
                ),
                child: Text(
                  '${entry.plantHeight} cm',
                  style: AppTheme.body(
                    fontSize: 11.5,
                    fontWeight: FontWeight.w600,
                    color: AppColors.ink,
                  ),
                ),
              ),
          ],
        ),

        const SizedBox(height: 14),

        // Catatan (italic seperti web)
        Text(
          entry.notes,
          style: AppTheme.body(
            fontSize: 13.5,
            height: 1.6,
            color: AppColors.ink,
          ).copyWith(fontStyle: FontStyle.italic),
        ),

        const SizedBox(height: 16),

        // Polaroid Photo Slot
        if (entry.image != null && entry.image!.isNotEmpty) ...[
          Container(
            padding: const EdgeInsets.fromLTRB(8, 8, 8, 10),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: const Color(0xFFEADBBE)),
              boxShadow: const [
                BoxShadow(
                  color: Color(0x14000000),
                  blurRadius: 6,
                  offset: Offset(0, 2),
                ),
              ],
            ),
            child: Column(
              children: [
                ClipRRect(
                  borderRadius: BorderRadius.circular(8),
                  child: Image.network(
                    JournalImage.resolveUrl(entry.image) ?? entry.image!,
                    height: 190,
                    width: double.infinity,
                    fit: BoxFit.cover,
                    errorBuilder: (_, __, ___) => Container(
                      height: 120,
                      color: const Color(0xFFFAF6EE),
                      alignment: Alignment.center,
                      child: Text(
                        'Foto tidak dapat dimuat',
                        style: AppTheme.body(
                          fontSize: 11,
                          color: AppColors.inkMuted,
                        ),
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  'Foto: ${_formatFullDate(entry.date)}',
                  style: AppTheme.body(
                    fontSize: 11.5,
                    color: AppColors.inkMuted,
                  ),
                ),
                const SizedBox(height: 2),
                TextButton(
                  onPressed: () => _quickPhotoUpload(entry.id),
                  style: TextButton.styleFrom(
                    foregroundColor: AppColors.brand600,
                    minimumSize: Size.zero,
                    padding:
                        const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                    tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                  ),
                  child: const Text(
                    'Ganti foto',
                    style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700),
                  ),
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
                  const Icon(
                    Icons.add_a_photo_outlined,
                    size: 18,
                    color: AppColors.brand600,
                  ),
                  const SizedBox(width: 8),
                  Flexible(
                    child: Text(
                      'Tambah foto untuk catatan ini',
                      overflow: TextOverflow.ellipsis,
                      style: AppTheme.heading(
                        fontSize: 12,
                        color: AppColors.brand600,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],

        const SizedBox(height: 18),
        ],
        ),
        Column(
          children: [
            const Divider(color: Color(0xFFEADBBE), height: 1),
            const SizedBox(height: 12),

            // Footer: Hal. 1 / 2 · Terkini + Edit & Hapus pill
            Row(
          children: [
            Expanded(
              child: Text(
                'Hal. ${_currentPageIndex + 1} / $total${_currentPageIndex == 0 ? ' · Terkini' : ''}',
                style: AppTheme.body(
                  fontSize: 12,
                  color: AppColors.inkMuted,
                ),
              ),
            ),
            OutlinedButton.icon(
              style: OutlinedButton.styleFrom(
                foregroundColor: AppColors.ink,
                side: const BorderSide(color: AppColors.border),
                shape: const StadiumBorder(),
                padding:
                    const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
              ),
              icon: const Icon(Icons.edit_outlined, size: 15),
              label: const Text('Edit', style: TextStyle(fontSize: 12.5)),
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
                shape: const StadiumBorder(),
                padding:
                    const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
              ),
              icon: const Icon(Icons.delete_outline, size: 15),
              label: const Text('Hapus', style: TextStyle(fontSize: 12.5)),
              onPressed: () => _confirmDelete(entry),
            ),
          ],
        ),
          ],
        ),
      ],
    );
  }
}
