// Ringkasan isi file:
// - Sediakan pilihan kondisi tanaman untuk mengisi catatan.
// - Sediakan pilihan motif dan warna polos untuk sampul.
// - Cocokkan nilai yang tersimpan dengan opsi yang bisa tampil di aplikasi.

import 'package:flutter/material.dart';

// Pilihan kondisi dipakai untuk mencatat perkembangan dan menyaring jurnal.
/// Pilihan kondisi tanaman sesuai `CONDITION_CHOICES` di model Django.
class PlantConditionOption {
  final String value;
  final String label;
  final Color badgeBg;
  final Color badgeTextColor;

  const PlantConditionOption({
    required this.value,
    required this.label,
    required this.badgeBg,
    required this.badgeTextColor,
  });

  static const List<PlantConditionOption> all = [
    PlantConditionOption(
      value: 'healthy',
      label: 'Healthy',
      badgeBg: Color(0xFFE8F5E9),
      badgeTextColor: Color(0xFF1F9142),
    ),
    PlantConditionOption(
      value: 'needs_attention',
      label: 'Needs Attention',
      badgeBg: Color(0xFFFEF3C7),
      badgeTextColor: Color(0xFFB45309),
    ),
    PlantConditionOption(
      value: 'wilting',
      label: 'Wilting',
      badgeBg: Color(0xFFFEE2E2),
      badgeTextColor: Color(0xFFB91C1C),
    ),
    PlantConditionOption(
      value: 'flowering',
      label: 'Flowering',
      badgeBg: Color(0xFFE0F2FE),
      badgeTextColor: Color(0xFF0369A1),
    ),
    PlantConditionOption(
      value: 'fruiting',
      label: 'Fruiting',
      badgeBg: Color(0xFFFFFBEB),
      badgeTextColor: Color(0xFFD97706),
    ),
    PlantConditionOption(
      value: 'ready_to_harvest',
      label: 'Ready to Harvest',
      badgeBg: Color(0xFFF3F4F6),
      badgeTextColor: Color(0xFF4B5563),
    ),
  ];

  static PlantConditionOption fromValue(String value) {
    return all.firstWhere(
      (opt) => opt.value == value,
      orElse: () => all.first,
    );
  }
}

// Pilihan sampul bisa dipilih saat menyiapkan buku tanaman.
/// Pilihan sampul buku jurnal sesuai `COVER_CHOICES` di model Django.
class CoverPatternOption {
  final String value;
  final String label;
  final Color primaryColor;
  final Color accentColor;

  const CoverPatternOption({
    required this.value,
    required this.label,
    required this.primaryColor,
    required this.accentColor,
  });

  static const List<CoverPatternOption> all = [
    CoverPatternOption(
      value: 'brushes',
      label: 'Brushes',
      primaryColor: Color(0xFFF4ECDC),
      accentColor: Color(0xFFB87352),
    ),
    CoverPatternOption(
      value: 'dots',
      label: 'Dots',
      primaryColor: Color(0xFFF2EBD9),
      accentColor: Color(0xFF8C6E50),
    ),
    CoverPatternOption(
      value: 'flowers',
      label: 'Flowers',
      primaryColor: Color(0xFFE6EDE3),
      accentColor: Color(0xFF5C7A55),
    ),
    CoverPatternOption(
      value: 'seeds',
      label: 'Seeds',
      primaryColor: Color(0xFFDCE7DB),
      accentColor: Color(0xFF435338),
    ),
    CoverPatternOption(
      value: 'soft',
      label: 'Soft',
      primaryColor: Color(0xFFFAF8F2),
      accentColor: Color(0xFF22301F),
    ),
    CoverPatternOption(
      value: 'leaves',
      label: 'Leaves',
      primaryColor: Color(0xFFE5F5EB),
      accentColor: Color(0xFF1F9142),
    ),
    CoverPatternOption(
      value: 'bark',
      label: 'Bark',
      primaryColor: Color(0xFFD4A96A),
      accentColor: Color(0xFF6B4226),
    ),
    CoverPatternOption(
      value: 'terra',
      label: 'Terra',
      primaryColor: Color(0xFFEBDCD0),
      accentColor: Color(0xFFA0522D),
    ),
    CoverPatternOption(
      value: 'moss',
      label: 'Moss',
      primaryColor: Color(0xFFC8D8B8),
      accentColor: Color(0xFF3D5C35),
    ),
    CoverPatternOption(
      value: 'clay',
      label: 'Clay',
      primaryColor: Color(0xFFF0DFC8),
      accentColor: Color(0xFFC17B5A),
    ),
    CoverPatternOption(
      value: 'pebbles',
      label: 'Pebbles',
      primaryColor: Color(0xFFF5F0E8),
      accentColor: Color(0xFF1F9142),
    ),
    CoverPatternOption(
      value: 'polkadot',
      label: 'Polkadot',
      primaryColor: Color(0xFFFAF4E6),
      accentColor: Color(0xFFC26D42),
    ),
    CoverPatternOption(
      value: 'solid',
      label: 'Solid Color',
      primaryColor: Color(0xFF4ECB72),
      accentColor: Color(0xFF1F9142),
    ),
  ];

  static CoverPatternOption fromValue(String value) {
    return all.firstWhere(
      (opt) => opt.value == value,
      orElse: () => all.first,
    );
  }

  /// Palet warna hex untuk sampul `solid`, disamakan dengan `form.html` di web.
  static const List<String> solidColorPalette = [
    '#14401F',
    '#1F9142',
    '#4ECB72',
    '#93E0A8',
    '#FF9D2E',
    '#7EA3B0',
    '#5D4037',
    '#22301F',
  ];
}
