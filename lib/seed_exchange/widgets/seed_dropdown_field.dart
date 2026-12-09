import 'package:flutter/material.dart';

import 'package:ecopatch_app/seed_exchange/models/seed_exchange_options.dart';
import 'package:ecopatch_app/seed_exchange/widgets/seed_colors.dart';
import 'package:ecopatch_app/theme/app_theme.dart';
import 'package:ecopatch_app/theme/module_form_style.dart';

/// Field pilihan wajib di form Seed Exchange, bergaya sama dengan dropdown
/// form lain (lihat [ModuleFormStyle]).
class SeedDropdownField extends StatelessWidget {
  const SeedDropdownField({
    super.key,
    required this.label,
    required this.hint,
    required this.value,
    required this.options,
    required this.onChanged,
    this.enabled = true,
  });

  /// Judul di atas kotak; juga dipakai pada pesan "Pilih ..." bila kosong.
  final String label;

  /// Teks abu-abu saat belum ada pilihan.
  final String hint;

  /// Nilai API yang sedang terpilih, atau null bila belum memilih.
  final String? value;
  final List<SeedExchangeOption> options;
  final ValueChanged<String?> onChanged;

  /// False menonaktifkan ketukan, misalnya saat form sedang mengirim.
  final bool enabled;

  @override
  Widget build(BuildContext context) {
    final known = options.any((option) => option.value == value);
    return DropdownButtonFormField<String>(
      initialValue: known ? value : null,
      isExpanded: true,
      autovalidateMode: AutovalidateMode.onUserInteraction,
      dropdownColor: ModuleFormStyle.menuColor,
      borderRadius: ModuleFormStyle.menuRadius,
      icon: ModuleFormStyle.dropdownIcon,
      style: AppTheme.body(fontSize: 14, color: SeedColors.ink),
      decoration: ModuleFormStyle.field(
        label: Text.rich(
          TextSpan(children: [
            TextSpan(text: label),
            const TextSpan(
              text: ' *',
              style: TextStyle(color: SeedColors.late),
            ),
          ]),
          semanticsLabel: '$label, wajib diisi',
        ),
        hintText: hint,
      ),
      items: [
        for (final option in options)
          DropdownMenuItem(value: option.value, child: Text(option.label)),
      ],
      onChanged: enabled ? onChanged : null,
      validator: (selected) => selected == null || selected.isEmpty
          ? 'Pilih ${label.toLowerCase()}.'
          : null,
    );
  }
}
