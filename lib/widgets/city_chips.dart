import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'package:ecopatch_app/screens/profile_screen.dart' show profileCities;
import 'package:ecopatch_app/theme/app_colors.dart';
import 'package:ecopatch_app/theme/app_theme.dart';

/// Pilihan kota berupa chip. Memilih chip membesar sebentar dan memberi getar
/// ringan; mengetuk chip yang sama lagi mengosongkan pilihan (`''`).
class CityChips extends StatelessWidget {
  const CityChips({
    super.key,
    required this.value,
    required this.onChanged,
    this.enabled = true,
  });

  final String value;
  final ValueChanged<String> onChanged;
  final bool enabled;

  @override
  Widget build(BuildContext context) {
    return Wrap(
      alignment: WrapAlignment.center,
      spacing: 8,
      runSpacing: 8,
      children: [
        for (final city in profileCities)
          AnimatedScale(
            scale: value == city ? 1.08 : 1,
            duration: const Duration(milliseconds: 220),
            curve: Curves.easeOutBack,
            child: ChoiceChip(
              key: Key('register-city-$city'),
              label: Text(city),
              selected: value == city,
              showCheckmark: false,
              selectedColor: AppColors.brand300,
              backgroundColor: AppColors.surface200,
              side: BorderSide(
                color: value == city ? AppColors.sideActive : AppColors.border,
              ),
              labelStyle:
                  AppTheme.body(fontSize: 14, fontWeight: FontWeight.w700),
              padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 8),
              onSelected: enabled
                  ? (on) {
                      HapticFeedback.selectionClick();
                      onChanged(on ? city : '');
                    }
                  : null,
            ),
          ),
      ],
    );
  }
}
