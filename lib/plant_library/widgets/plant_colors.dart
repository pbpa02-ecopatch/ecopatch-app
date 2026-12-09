import 'package:flutter/material.dart';

/// Token warna Plant Library.
///
/// Nilainya disalin dari `.plant-page` di
/// `plant_library/static/plant_library/css/plant_library.css` repo web, jadi
/// filter dan komponen lain memakai bahasa visual yang sama dengan Seed
/// Exchange.
class PlantColors {
  const PlantColors._();

  static const Color sheetTop = Color(0xFFFDF7E8);
  static const Color sheetBottom = Color(0xFFFAEFD5);
  static const Color cream = Color(0xFFFFFDF6);

  static const Color line = Color(0xFFB9A46A);
  static const Color lineSoft = Color(0x61B69A63);

  static const Color ink = Color(0xFF17301F);
  static const Color muted = Color(0xFF4C6853);

  static const Color brand = Color(0xFF2FBF5C);
  static const Color brandStrong = Color(0xFF167A38);
  static const Color brandSoft = Color(0xFFE2F4E5);
  static const Color mango = Color(0xFFFF9D2E);
  static const Color mangoSoft = Color(0xFFFDE5CB);
  static const Color sky = Color(0xFF29B6D8);

  /// Isian pil netral: garis `#b9a46a` pada opasitas 20%.
  static const Color tintSoft = Color(0x33B9A46A);

  /// Pil kesulitan sedang.
  static const Color warn = Color(0xFF9A4A12);
  static const Color warnBg = Color(0xFFFDE5CB);

  /// Pil kesulitan sulit.
  static const Color late = Color(0xFFA3301F);
  static const Color lateBg = Color(0xFFFBDCD5);

  /// Bayangan kartu, sama dengan `.plant-card` di web.
  static const List<BoxShadow> cardShadow = [
    BoxShadow(
      color: Color(0x5917301F),
      blurRadius: 30,
      spreadRadius: -18,
      offset: Offset(0, 14),
    ),
  ];

  /// Kartu krem bergaris seperti `.plant-card`.
  static BoxDecoration card({double radius = 22}) => BoxDecoration(
        color: cream,
        borderRadius: BorderRadius.circular(radius),
        border: Border.all(color: lineSoft, width: 1.5),
        boxShadow: cardShadow,
      );
}
