import 'package:flutter/material.dart';

import 'package:ecopatch_app/seed_exchange/widgets/seed_colors.dart';
import 'package:ecopatch_app/theme/app_theme.dart';

/// Shared field and action styles from the Seed Exchange form.
class ModuleFormStyle {
  const ModuleFormStyle._();

  static const backgroundColor = SeedColors.sheetTop;
  static const appBarColor = SeedColors.cream;
  static const appBarForeground = SeedColors.ink;
  static const background = BoxDecoration(gradient: SeedColors.sheetGradient);

  static BoxDecoration card() => SeedColors.card(radius: 24);

  static const fieldRadius = BorderRadius.all(Radius.circular(16));
  static const fieldLine = BorderSide(color: SeedColors.fieldLine, width: 1.5);
  static const fieldFill = SeedColors.cream;

  static final primary = FilledButton.styleFrom(
    backgroundColor: SeedColors.brandStrong,
    foregroundColor: Colors.white,
    minimumSize: const Size(0, 50),
    shape: const StadiumBorder(),
    textStyle: AppTheme.body(fontSize: 15, fontWeight: FontWeight.w700),
  );

  /// Batal di bawah tombol simpan: garis tipis, tinggi sama dengan [primary].
  static final cancel = OutlinedButton.styleFrom(
    foregroundColor: SeedColors.ink,
    minimumSize: const Size(0, 50),
    shape: const StadiumBorder(),
    side: fieldLine,
    textStyle: AppTheme.body(fontSize: 15, fontWeight: FontWeight.w700),
  );

  /// Tombol ubah/edit di halaman detail: garis hijau, bentuk sama.
  static final edit = OutlinedButton.styleFrom(
    foregroundColor: SeedColors.brandStrong,
    minimumSize: const Size(0, 46),
    shape: const StadiumBorder(),
    side: const BorderSide(color: SeedColors.brandStrong, width: 1.5),
    textStyle: AppTheme.body(fontSize: 14, fontWeight: FontWeight.w700),
  );

  /// Tombol hapus di halaman detail: garis merah, bentuk sama dengan [edit].
  static final delete = OutlinedButton.styleFrom(
    foregroundColor: SeedColors.late,
    minimumSize: const Size(0, 46),
    shape: const StadiumBorder(),
    side: const BorderSide(color: SeedColors.late, width: 1.5),
    textStyle: AppTheme.body(fontSize: 14, fontWeight: FontWeight.w700),
  );

  /// Batal di dialog konfirmasi.
  static final dialogCancel =
      TextButton.styleFrom(foregroundColor: SeedColors.muted);

  /// Hapus di dialog konfirmasi.
  static final dialogDelete = FilledButton.styleFrom(
    backgroundColor: SeedColors.late,
    foregroundColor: Colors.white,
    shape: const StadiumBorder(),
  );

  /// Warna dan sudut menu dropdown di semua form.
  static const menuColor = SeedColors.cream;
  static const menuRadius = BorderRadius.all(Radius.circular(16));
  static const dropdownIcon =
      Icon(Icons.keyboard_arrow_down_rounded, color: SeedColors.muted);

  static InputDecoration field({
    String? labelText,
    Widget? label,
    String? hintText,
    String? helperText,
    String? errorText,
    Widget? suffixIcon,
  }) {
    final hintStyle = AppTheme.body(fontSize: 13, color: SeedColors.muted);
    const border =
        OutlineInputBorder(borderRadius: fieldRadius, borderSide: fieldLine);
    const error = OutlineInputBorder(
      borderRadius: fieldRadius,
      borderSide: BorderSide(color: SeedColors.late, width: 1.5),
    );
    return InputDecoration(
      label: label,
      labelText: labelText,
      hintText: hintText,
      helperText: helperText,
      errorText: errorText,
      suffixIcon: suffixIcon,
      labelStyle: hintStyle,
      hintStyle: hintStyle,
      filled: true,
      fillColor: fieldFill,
      contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
      border: border,
      enabledBorder: border,
      focusedBorder: const OutlineInputBorder(
        borderRadius: fieldRadius,
        borderSide: BorderSide(color: SeedColors.brandStrong, width: 1.5),
      ),
      errorBorder: error,
      focusedErrorBorder: error,
    );
  }
}
