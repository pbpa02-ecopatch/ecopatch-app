import 'package:flutter/material.dart';

/// Token warna lokal Seed Exchange.
///
/// Nilainya disalin dari `.seed-page` di
/// `seed_exchange/static/seed_exchange/css/seed_exchange.css` repo web, supaya
/// dropdown, kartu, dan hero di aplikasi memakai warna yang sama dengan web.
class SeedColors {
  const SeedColors._();

  /// Latar lembar: `linear-gradient(180deg, #fdf7e8, #faefd5)`.
  static const Color sheetTop = Color(0xFFFDF7E8);
  static const Color sheetBottom = Color(0xFFFAEFD5);
  static const LinearGradient sheetGradient = LinearGradient(
    begin: Alignment.topCenter,
    end: Alignment.bottomCenter,
    stops: [0, 0.3, 1],
    colors: [sheetTop, sheetTop, sheetBottom],
  );

  /// Permukaan kartu, field, dan menu (`#fffdf6`).
  static const Color cream = Color(0xFFFFFDF6);

  /// Latar catatan di kartu detail (`.seed-note`).
  static const Color note = Color(0xFFF8F2E1);

  /// Garis kuat `--seed-line-strong` (`#b9a46a`).
  static const Color line = Color(0xFFB9A46A);

  /// Garis lembut `--seed-line` (`rgba(182, 154, 99, .38)`).
  static const Color lineSoft = Color(0x61B69A63);

  /// Garis field input `#9c8e5e`.
  static const Color fieldLine = Color(0xFF9C8E5E);

  /// Tanah `--seed-soil`, dipakai untuk aksen garis tipis.
  static const Color soil = Color(0xFF8A6A4A);

  /// Isian pil/lencana netral: garis `#b9a46a` pada opasitas 30%.
  static const Color tintSoft = Color(0x4DB9A46A);

  /// Isian pil jenis listing: garis `#b9a46a` pada opasitas 22%.
  static const Color tintType = Color(0x38B9A46A);

  /// Isian pil status "selesai": tinta `#17301f` pada opasitas 8%.
  static const Color tintMuted = Color(0x1417301F);

  /// Krem tembus pandang untuk kartu keadaan kosong (`#fffdf6` opasitas 55%).
  static const Color creamGlass = Color(0x8CFFFDF6);

  static const Color ink = Color(0xFF17301F);
  static const Color muted = Color(0xFF4C6853);

  static const Color brand = Color(0xFF2FBF5C);
  static const Color brandStrong = Color(0xFF167A38);
  static const Color brandEdge = Color(0xFF0F5A28);
  static const Color brandSoft = Color(0xFFE2F4E5);
  static const Color mango = Color(0xFFFF9D2E);

  static const Color warn = Color(0xFF9A4A12);
  static const Color warnBg = Color(0xFFFDE5CB);
  static const Color late = Color(0xFFA3301F);
  static const Color lateBg = Color(0xFFFBDCD5);
  static const Color rain = Color(0xFF1F6F99);
  static const Color rainBg = Color(0xFFDCEDF3);

  /// Warna bayangan menu dropdown (`.seed-menu`).
  static const Color menuShadow = Color(0x7322301F);

  /// Garis bawah hero `.seed-hero`.
  static const Color heroEdge = Color(0xFFD8C48D);

  static const heroBorder =
      Border(bottom: BorderSide(color: heroEdge, width: 3));

  /// Gradien langit-ke-rumput pada latar hero.
  static const LinearGradient heroGradient = LinearGradient(
    begin: Alignment.topCenter,
    end: Alignment.bottomCenter,
    stops: [0, 0.34, 0.66, 1],
    colors: [
      Color(0xFFFFEFC4),
      Color(0xFFFFF7E0),
      Color(0xFFEEF7DF),
      Color(0xFFDFF1D4),
    ],
  );

  /// Bayangan `.seed-card`: `0 14px 30px -18px rgba(23, 48, 31, .35)`.
  static const List<BoxShadow> cardShadow = [
    BoxShadow(
      color: Color(0x5917301F),
      blurRadius: 30,
      spreadRadius: -18,
      offset: Offset(0, 14),
    ),
  ];

  /// Bayangan `.seed-detail-card`: `0 30px 60px -34px rgba(23, 48, 31, .45)`.
  static const List<BoxShadow> detailShadow = [
    BoxShadow(
      color: Color(0x7317301F),
      blurRadius: 60,
      spreadRadius: -34,
      offset: Offset(0, 30),
    ),
  ];

  /// Bayangan `.seed-form-card`: `0 26px 50px -34px rgba(23, 48, 31, .5)`.
  static const List<BoxShadow> formShadow = [
    BoxShadow(
      color: Color(0x8017301F),
      blurRadius: 50,
      spreadRadius: -34,
      offset: Offset(0, 26),
    ),
  ];

  /// Kartu krem bergaris seperti `.seed-card`.
  static BoxDecoration card({double radius = 22}) => BoxDecoration(
        color: cream,
        borderRadius: BorderRadius.circular(radius),
        border: Border.all(color: lineSoft, width: 1.5),
        boxShadow: cardShadow,
      );

  /// Kartu detail besar seperti `.seed-detail-card`.
  static BoxDecoration detailCard() => BoxDecoration(
        color: cream,
        borderRadius: BorderRadius.circular(30),
        border: Border.all(color: lineSoft, width: 1.5),
        boxShadow: detailShadow,
      );

  /// Kartu form seperti `.seed-form-card`.
  static BoxDecoration formCard() => BoxDecoration(
        color: cream,
        borderRadius: BorderRadius.circular(28),
        border: Border.all(color: lineSoft, width: 1.5),
        boxShadow: formShadow,
      );
}
