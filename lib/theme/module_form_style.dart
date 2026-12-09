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

  static final cancel = TextButton.styleFrom(foregroundColor: SeedColors.muted);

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
