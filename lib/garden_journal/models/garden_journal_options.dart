import 'package:flutter/material.dart';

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
      value: 'flowers',
      label: 'Flowers',
      primaryColor: Color(0xFF2E7D32),
      accentColor: Color(0xFFFFB74D),
    ),
    CoverPatternOption(
      value: 'leaves',
      label: 'Leaves',
      primaryColor: Color(0xFF1B5E20),
      accentColor: Color(0xFF81C784),
    ),
    CoverPatternOption(
      value: 'brushes',
      label: 'Brushes',
      primaryColor: Color(0xFF00796B),
      accentColor: Color(0xFF80CBC4),
    ),
    CoverPatternOption(
      value: 'dots',
      label: 'Dots',
      primaryColor: Color(0xFFE65100),
      accentColor: Color(0xFFFFB74D),
    ),
    CoverPatternOption(
      value: 'seeds',
      label: 'Seeds',
      primaryColor: Color(0xFF5D4037),
      accentColor: Color(0xFFA1887F),
    ),
    CoverPatternOption(
      value: 'soft',
      label: 'Soft',
      primaryColor: Color(0xFF78909C),
      accentColor: Color(0xFFCFD8DC),
    ),
    CoverPatternOption(
      value: 'bark',
      label: 'Bark',
      primaryColor: Color(0xFF4E342E),
      accentColor: Color(0xFF8D6E63),
    ),
    CoverPatternOption(
      value: 'terra',
      label: 'Terra',
      primaryColor: Color(0xFFBF360C),
      accentColor: Color(0xFFFF8A65),
    ),
    CoverPatternOption(
      value: 'moss',
      label: 'Moss',
      primaryColor: Color(0xFF33691E),
      accentColor: Color(0xFFAED581),
    ),
    CoverPatternOption(
      value: 'clay',
      label: 'Clay',
      primaryColor: Color(0xFFD84315),
      accentColor: Color(0xFFFFAB91),
    ),
    CoverPatternOption(
      value: 'pebbles',
      label: 'Pebbles',
      primaryColor: Color(0xFF455A64),
      accentColor: Color(0xFF90A4AE),
    ),
    CoverPatternOption(
      value: 'polkadot',
      label: 'Polkadot',
      primaryColor: Color(0xFFAD1457),
      accentColor: Color(0xFFF48FB1),
    ),
    CoverPatternOption(
      value: 'solid',
      label: 'Solid Color',
      primaryColor: Color(0xFF1F9142),
      accentColor: Color(0xFF2FBF5C),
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
