// Ringkasan isi file:
// - Buka pemilih dengan sampul yang sedang dipakai.
// - Coba motif, warna polos, atau warna kustom sambil melihat pratinjau.
// - Kembalikan pilihan ke formulir setelah pengguna menyetujuinya.

import 'package:flutter/material.dart';

import 'package:ecopatch_app/garden_journal/models/garden_journal_options.dart';
import 'package:ecopatch_app/garden_journal/widgets/book_cover_artwork.dart';
import 'package:ecopatch_app/theme/app_colors.dart';
import 'package:ecopatch_app/theme/app_theme.dart';

/// Hasil pilihan sampul dari [CoverPickerSheet].
class CoverSelectionResult {
  final String pattern;
  final String coverColor;

  const CoverSelectionResult({
    required this.pattern,
    required this.coverColor,
  });
}

/// Modal pemilih sampul buku jurnal (matching web `Pilih sampul` modal).
///
/// Menampilkan pratinjau buku live di atas, tab `Motif` (12 motif) dan
/// `Warna polos` (Palet EcoPatch, Warna Netral, & Warna Kustom).
class CoverPickerSheet extends StatefulWidget {
  final String initialPattern;
  final String initialColor;

  const CoverPickerSheet({
    super.key,
    required this.initialPattern,
    required this.initialColor,
  });

  static Future<CoverSelectionResult?> show(
    BuildContext context, {
    required String initialPattern,
    required String initialColor,
  }) {
    return showModalBottomSheet<CoverSelectionResult>(
      context: context,
      backgroundColor: AppColors.surface200,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (_) => CoverPickerSheet(
        initialPattern: initialPattern,
        initialColor: initialColor,
      ),
    );
  }

  @override
  State<CoverPickerSheet> createState() => _CoverPickerSheetState();
}

class _CoverPickerSheetState extends State<CoverPickerSheet> {
  static const List<String> _ecopatchPalette = [
    '#14401F',
    '#1F9142',
    '#4ECB72',
    '#8DE2A2',
    '#D4F5DC',
    '#FF9D2E',
    '#7EA3B0',
    '#FBEAC2',
  ];

  static const List<String> _neutralPalette = [
    '#FFFFFF',
    '#F5F4F0',
    '#E6DEC8',
    '#CFC2A8',
    '#B2B2B2',
    '#707070',
    '#424242',
    '#141414',
  ];

  late String _pattern;
  late String _color;
  late bool _isSolidTab;

  @override
  void initState() {
    super.initState();
    _pattern = widget.initialPattern;
    _color = widget.initialColor.isNotEmpty
        ? widget.initialColor
        : _ecopatchPalette[2];
    _isSolidTab = _pattern == 'solid';
  }

  Color _parseHex(String hex) {
    try {
      final clean = hex.replaceAll('#', '');
      if (clean.length == 6) {
        return Color(int.parse('FF$clean', radix: 16));
      }
    } catch (_) {}
    return const Color(0xFF4ECB72);
  }

  String _toHex(Color c) {
    final r = (c.r * 255).round().clamp(0, 255).toRadixString(16).padLeft(2, '0');
    final g = (c.g * 255).round().clamp(0, 255).toRadixString(16).padLeft(2, '0');
    final b = (c.b * 255).round().clamp(0, 255).toRadixString(16).padLeft(2, '0');
    return '#$r$g$b'.toUpperCase();
  }

  // Buat warna sampul sendiri dari dialog warna.
  Future<void> _openCustomColorDialog() async {
    var hsv = HSVColor.fromColor(_parseHex(_color));
    final initial = hsv.toColor();
    final rCtrl = TextEditingController(
      text: '${(initial.r * 255).round()}',
    );
    final gCtrl = TextEditingController(
      text: '${(initial.g * 255).round()}',
    );
    final bCtrl = TextEditingController(
      text: '${(initial.b * 255).round()}',
    );

    void syncRgbText(Color c) {
      rCtrl.text = '${(c.r * 255).round()}';
      gCtrl.text = '${(c.g * 255).round()}';
      bCtrl.text = '${(c.b * 255).round()}';
    }

    final picked = await showDialog<Color>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDialogState) {
          final current = hsv.toColor();
          final hueColor = HSVColor.fromAHSV(1, hsv.hue, 1, 1).toColor();

          void applyRgbFromFields() {
            final r = int.tryParse(rCtrl.text.trim()) ?? 0;
            final g = int.tryParse(gCtrl.text.trim()) ?? 0;
            final b = int.tryParse(bCtrl.text.trim()) ?? 0;
            final next = Color.fromARGB(
              255,
              r.clamp(0, 255),
              g.clamp(0, 255),
              b.clamp(0, 255),
            );
            setDialogState(() {
              hsv = HSVColor.fromColor(next);
            });
          }

          return AlertDialog(
            backgroundColor: AppColors.surface200,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(20),
            ),
            title: Text(
              'Pilih Warna Kustom',
              style: AppTheme.heading(fontSize: 17),
            ),
            content: SizedBox(
              width: 300,
              child: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    // 1. Kotak pemilih warna 2D (Saturation x Brightness)
                    LayoutBuilder(
                      builder: (context, constraints) {
                        final boxW = constraints.maxWidth;
                        const boxH = 175.0;

                        void updateSv(Offset local) {
                          final s = (local.dx / boxW).clamp(0.0, 1.0);
                          final v = (1.0 - local.dy / boxH).clamp(0.0, 1.0);
                          setDialogState(() {
                            hsv = hsv.withSaturation(s).withValue(v);
                            syncRgbText(hsv.toColor());
                          });
                        }

                        final dotX =
                            (hsv.saturation * boxW).clamp(8.0, boxW - 8.0);
                        final dotY =
                            ((1.0 - hsv.value) * boxH).clamp(8.0, boxH - 8.0);

                        return GestureDetector(
                          onPanDown: (d) => updateSv(d.localPosition),
                          onPanUpdate: (d) => updateSv(d.localPosition),
                          child: ClipRRect(
                            borderRadius: BorderRadius.circular(12),
                            child: SizedBox(
                              width: boxW,
                              height: boxH,
                              child: Stack(
                                children: [
                                  Positioned.fill(
                                    child: DecoratedBox(
                                      decoration: BoxDecoration(
                                        gradient: LinearGradient(
                                          colors: [Colors.white, hueColor],
                                        ),
                                      ),
                                    ),
                                  ),
                                  const Positioned.fill(
                                    child: DecoratedBox(
                                      decoration: BoxDecoration(
                                        gradient: LinearGradient(
                                          begin: Alignment.topCenter,
                                          end: Alignment.bottomCenter,
                                          colors: [
                                            Colors.transparent,
                                            Colors.black,
                                          ],
                                        ),
                                      ),
                                    ),
                                  ),
                                  Positioned(
                                    left: dotX - 9,
                                    top: dotY - 9,
                                    child: Container(
                                      width: 18,
                                      height: 18,
                                      decoration: BoxDecoration(
                                        color: current,
                                        shape: BoxShape.circle,
                                        border: Border.all(
                                          color: Colors.white,
                                          width: 2.5,
                                        ),
                                        boxShadow: const [
                                          BoxShadow(
                                            color: Color(0x66000000),
                                            blurRadius: 4,
                                          ),
                                        ],
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        );
                      },
                    ),

                    const SizedBox(height: 14),

                    // 2. Lingkaran preview + bar pelangi Hue
                    Row(
                      children: [
                        Container(
                          width: 38,
                          height: 38,
                          decoration: BoxDecoration(
                            color: current,
                            shape: BoxShape.circle,
                            border: Border.all(
                              color: AppColors.border,
                              width: 1.5,
                            ),
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: LayoutBuilder(
                            builder: (context, constraints) {
                              final barW = constraints.maxWidth;
                              void updateHue(Offset local) {
                                final h =
                                    ((local.dx / barW).clamp(0.0, 1.0)) * 360.0;
                                setDialogState(() {
                                  hsv = hsv.withHue(h);
                                  syncRgbText(hsv.toColor());
                                });
                              }

                              final thumbX =
                                  ((hsv.hue / 360.0) * barW).clamp(8.0, barW - 8.0);

                              return GestureDetector(
                                onPanDown: (d) => updateHue(d.localPosition),
                                onPanUpdate: (d) => updateHue(d.localPosition),
                                child: SizedBox(
                                  height: 24,
                                  child: Stack(
                                    alignment: Alignment.centerLeft,
                                    children: [
                                      Container(
                                        height: 14,
                                        decoration: BoxDecoration(
                                          borderRadius:
                                              BorderRadius.circular(999),
                                          gradient: const LinearGradient(
                                            colors: [
                                              Color(0xFFFF0000),
                                              Color(0xFFFFFF00),
                                              Color(0xFF00FF00),
                                              Color(0xFF00FFFF),
                                              Color(0xFF0000FF),
                                              Color(0xFFFF00FF),
                                              Color(0xFFFF0000),
                                            ],
                                          ),
                                        ),
                                      ),
                                      Positioned(
                                        left: thumbX - 9,
                                        child: Container(
                                          width: 18,
                                          height: 18,
                                          decoration: BoxDecoration(
                                            color: hueColor,
                                            shape: BoxShape.circle,
                                            border: Border.all(
                                              color: Colors.white,
                                              width: 2.5,
                                            ),
                                            boxShadow: const [
                                              BoxShadow(
                                                color: Color(0x55000000),
                                                blurRadius: 3,
                                              ),
                                            ],
                                          ),
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              );
                            },
                          ),
                        ),
                      ],
                    ),

                    const SizedBox(height: 14),

                    // 3. Kotak R / G / B seperti browser picker
                    Row(
                      children: [
                        Expanded(
                          child: _rgbField(
                            controller: rCtrl,
                            label: 'R',
                            onChanged: (_) => applyRgbFromFields(),
                          ),
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: _rgbField(
                            controller: gCtrl,
                            label: 'G',
                            onChanged: (_) => applyRgbFromFields(),
                          ),
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: _rgbField(
                            controller: bCtrl,
                            label: 'B',
                            onChanged: (_) => applyRgbFromFields(),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(ctx),
                child: const Text('Batal'),
              ),
              FilledButton(
                onPressed: () => Navigator.pop(ctx, current),
                child: const Text('Pilih Warna'),
              ),
            ],
          );
        },
      ),
    );

    rCtrl.dispose();
    gCtrl.dispose();
    bCtrl.dispose();

    if (picked != null) {
      setState(() {
        _pattern = 'solid';
        _color = _toHex(picked);
        _isSolidTab = true;
      });
    }
  }

  Widget _rgbField({
    required TextEditingController controller,
    required String label,
    required ValueChanged<String> onChanged,
  }) {
    return Column(
      children: [
        TextField(
          controller: controller,
          keyboardType: TextInputType.number,
          textAlign: TextAlign.center,
          onChanged: onChanged,
          style: AppTheme.body(fontSize: 13, fontWeight: FontWeight.w600),
          decoration: InputDecoration(
            isDense: true,
            contentPadding: const EdgeInsets.symmetric(
              horizontal: 6,
              vertical: 8,
            ),
            filled: true,
            fillColor: Colors.white,
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(8),
              borderSide: const BorderSide(color: AppColors.border),
            ),
            enabledBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(8),
              borderSide: const BorderSide(color: AppColors.border),
            ),
          ),
        ),
        const SizedBox(height: 4),
        Text(
          label,
          style: AppTheme.body(fontSize: 11, color: AppColors.inkMuted),
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final motifs =
        CoverPatternOption.all.where((opt) => opt.value != 'solid').toList();
    final maxHeight = MediaQuery.of(context).size.height * 0.86;

    return SafeArea(
      child: ConstrainedBox(
        constraints: BoxConstraints(maxHeight: maxHeight),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 14, 20, 18),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              // Header: Pilih sampul + tombol X
              Row(
                children: [
                  Expanded(
                    child: Text(
                      'Pilih sampul',
                      style: AppTheme.heading(fontSize: 18),
                    ),
                  ),
                  IconButton(
                    onPressed: () => Navigator.pop(context),
                    icon: const Icon(Icons.close, color: AppColors.inkMuted),
                    tooltip: 'Tutup',
                  ),
                ],
              ),

              Expanded(
                child: SingleChildScrollView(
                  child: Column(
                    children: [
                      const SizedBox(height: 4),
                      // Pratinjau buku live di tengah
                      _buildLiveBookPreview(),
                      const SizedBox(height: 14),
                      Text(
                        'Pilih motif atau warna sampul yang paling kamu sukai:',
                        textAlign: TextAlign.center,
                        style: AppTheme.body(
                          fontSize: 13,
                          color: AppColors.inkMuted,
                        ),
                      ),
                      const SizedBox(height: 14),

                      // Segmented pill tab: Motif | Warna polos
                      Container(
                        padding: const EdgeInsets.all(4),
                        decoration: BoxDecoration(
                          color: const Color(0xFFF6EFE1),
                          borderRadius: BorderRadius.circular(999),
                          border: Border.all(color: AppColors.border),
                        ),
                        child: Row(
                          children: [
                            Expanded(
                              child: _tabButton(
                                label: 'Motif',
                                active: !_isSolidTab,
                                onTap: () {
                                  setState(() {
                                    _isSolidTab = false;
                                    if (_pattern == 'solid') {
                                      _pattern = 'flowers';
                                    }
                                  });
                                },
                              ),
                            ),
                            Expanded(
                              child: _tabButton(
                                label: 'Warna polos',
                                active: _isSolidTab,
                                onTap: () {
                                  setState(() {
                                    _isSolidTab = true;
                                    _pattern = 'solid';
                                    if (_color.isEmpty) {
                                      _color = _ecopatchPalette[2];
                                    }
                                  });
                                },
                              ),
                            ),
                          ],
                        ),
                      ),

                      const SizedBox(height: 16),

                      if (!_isSolidTab)
                        _buildMotifGrid(motifs)
                      else
                        _buildSolidColorSection(),

                      const SizedBox(height: 12),
                    ],
                  ),
                ),
              ),

              const SizedBox(height: 10),
              SizedBox(
                width: double.infinity,
                child: FilledButton(
                  onPressed: () {
                    Navigator.pop(
                      context,
                      CoverSelectionResult(
                        pattern: _pattern,
                        coverColor: _pattern == 'solid' ? _color : '',
                      ),
                    );
                  },
                  child: const Text('Pakai sampul ini'),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  // Menampilkan pratinjau sampul saat pengguna mengubah pilihannya.
  Widget _buildLiveBookPreview() {
    return Container(
      width: 96,
      height: 132,
      decoration: const BoxDecoration(
        borderRadius: BorderRadius.only(
          topRight: Radius.circular(14),
          bottomRight: Radius.circular(14),
          topLeft: Radius.circular(4),
          bottomLeft: Radius.circular(4),
        ),
        boxShadow: [
          BoxShadow(
            color: Color(0x2822301F),
            offset: Offset(2, 6),
            blurRadius: 14,
          ),
        ],
      ),
      child: BookCoverArtwork(
        pattern: _pattern,
        coverColor: _color,
        child: Stack(
          children: [
            Positioned(
              left: 0,
              top: 0,
              bottom: 0,
              width: 12,
              child: Container(
                color: Colors.black.withValues(alpha: 0.08),
              ),
            ),
            Positioned(
              left: 12,
              right: 0,
              bottom: 16,
              child: Center(
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 4,
                  ),
                  decoration: BoxDecoration(
                    color: const Color(0xFFFDFAF3),
                    borderRadius: BorderRadius.circular(999),
                    boxShadow: const [
                      BoxShadow(
                        color: Color(0x1F000000),
                        blurRadius: 4,
                        offset: Offset(0, 1.5),
                      ),
                    ],
                  ),
                  child: Text(
                    'Jurnal',
                    style: AppTheme.heading(
                      fontSize: 12,
                      color: AppColors.ink,
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _tabButton({
    required String label,
    required bool active,
    required VoidCallback onTap,
  }) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(999),
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 10),
        decoration: BoxDecoration(
          color: active ? AppColors.brand600 : Colors.transparent,
          borderRadius: BorderRadius.circular(999),
        ),
        child: Center(
          child: Text(
            label,
            style: AppTheme.body(
              fontSize: 13.5,
              fontWeight: FontWeight.w700,
              color: active ? Colors.white : AppColors.inkMuted,
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildMotifGrid(List<CoverPatternOption> motifs) {
    return GridView.builder(
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: 3,
        crossAxisSpacing: 12,
        mainAxisSpacing: 12,
        childAspectRatio: 0.78,
      ),
      itemCount: motifs.length,
      itemBuilder: (ctx, idx) {
        final opt = motifs[idx];
        final isSelected = _pattern == opt.value;
        return InkWell(
          onTap: () {
            setState(() {
              _pattern = opt.value;
            });
          },
          borderRadius: BorderRadius.circular(12),
          child: Container(
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(12),
              border: Border.all(
                color: isSelected ? AppColors.brand600 : AppColors.border,
                width: isSelected ? 2.4 : 1.0,
              ),
              boxShadow: const [
                BoxShadow(
                  color: Color(0x14000000),
                  blurRadius: 6,
                  offset: Offset(0, 2),
                ),
              ],
            ),
            child: BookCoverArtwork(
              pattern: opt.value,
              borderRadius: BorderRadius.circular(10),
              child: const SizedBox.expand(),
            ),
          ),
        );
      },
    );
  }

  Widget _buildSolidColorSection() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _paletteSectionTitle('PALET ECOPATCH'),
        const SizedBox(height: 10),
        _buildColorSwatches(_ecopatchPalette),
        const SizedBox(height: 18),
        _paletteSectionTitle('WARNA NETRAL'),
        const SizedBox(height: 10),
        _buildColorSwatches(_neutralPalette),
        const SizedBox(height: 18),
        _paletteSectionTitle('WARNA KUSTOM'),
        const SizedBox(height: 10),
        InkWell(
          onTap: _openCustomColorDialog,
          borderRadius: BorderRadius.circular(999),
          child: Container(
            width: 38,
            height: 38,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              gradient: const SweepGradient(
                colors: [
                  Colors.red,
                  Colors.yellow,
                  Colors.green,
                  Colors.cyan,
                  Colors.blue,
                  Colors.purple,
                  Colors.red,
                ],
              ),
              border: Border.all(
                color: (!_ecopatchPalette.contains(_color.toUpperCase()) &&
                        !_neutralPalette.contains(_color.toUpperCase()))
                    ? AppColors.brand600
                    : AppColors.border,
                width: 2.2,
              ),
            ),
          ),
        ),
      ],
    );
  }

  Widget _paletteSectionTitle(String text) {
    return Text(
      text,
      style: AppTheme.body(
        fontSize: 11.5,
        fontWeight: FontWeight.w800,
        color: AppColors.inkMuted,
      ).copyWith(letterSpacing: 0.6),
    );
  }

  Widget _buildColorSwatches(List<String> hexes) {
    return Wrap(
      spacing: 10,
      runSpacing: 10,
      children: hexes.map((hex) {
        final selected = _color.toUpperCase() == hex;
        final color = _parseHex(hex);
        return InkWell(
          onTap: () {
            setState(() {
              _pattern = 'solid';
              _color = hex;
            });
          },
          borderRadius: BorderRadius.circular(999),
          child: Container(
            width: 36,
            height: 36,
            padding: const EdgeInsets.all(2),
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              border: Border.all(
                color: selected ? AppColors.brand600 : Colors.transparent,
                width: 2.2,
              ),
            ),
            child: Container(
              decoration: BoxDecoration(
                color: color,
                shape: BoxShape.circle,
                border: Border.all(
                  color: const Color(0x22000000),
                  width: 1,
                ),
              ),
            ),
          ),
        );
      }).toList(),
    );
  }
}
