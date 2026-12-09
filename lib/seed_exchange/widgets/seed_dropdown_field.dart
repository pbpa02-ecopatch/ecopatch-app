import 'package:flutter/material.dart';

import 'package:ecopatch_app/seed_exchange/models/seed_exchange_options.dart';
import 'package:ecopatch_app/seed_exchange/widgets/seed_colors.dart';
import 'package:ecopatch_app/seed_exchange/widgets/seed_menu.dart';
import 'package:ecopatch_app/theme/app_theme.dart';

/// Field pilihan bergaya `.seed-select-btn` + `.seed-menu` di web.
///
/// Label berada di atas kotak, kotaknya setinggi 52 px dengan garis 1,5 px,
/// dan menunya muncul menempel di bawah kotak seperti dropdown Bootstrap yang
/// dipakai halaman Seed Exchange web.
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
    return FormField<String>(
      initialValue: value,
      autovalidateMode: AutovalidateMode.onUserInteraction,
      validator: (selected) {
        if (selected == null || selected.isEmpty) {
          return 'Pilih ${label.toLowerCase()}.';
        }
        return null;
      },
      builder: (field) {
        final selected = field.value;
        final selectedLabel = _labelOf(selected);

        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Text(
                  label,
                  style: AppTheme.body(
                    fontSize: 13,
                    fontWeight: FontWeight.w700,
                    color: SeedColors.ink,
                  ),
                ),
                Text(
                  ' *',
                  style: AppTheme.body(
                    fontSize: 13,
                    fontWeight: FontWeight.w700,
                    color: SeedColors.late,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 6),
            LayoutBuilder(
              builder: (context, constraints) => SeedMenu(
                minWidth: constraints.maxWidth,
                maxWidth: constraints.maxWidth,
                items: [
                  for (final option in options)
                    SeedMenuItem(
                      label: option.label,
                      value: option.value,
                      selected: option.value == selected,
                    ),
                ],
                onSelected: (next) {
                  field.didChange(next);
                  onChanged(next);
                },
                builder: (context, isOpen, toggle) => _Trigger(
                  label: selectedLabel ?? hint,
                  placeholder: selectedLabel == null,
                  hasError: field.hasError,
                  enabled: enabled,
                  isOpen: isOpen,
                  onTap: toggle,
                ),
              ),
            ),
            if (field.hasError) ...[
              const SizedBox(height: 6),
              Text(
                field.errorText!,
                style: AppTheme.body(
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                  color: SeedColors.late,
                ),
              ),
            ],
          ],
        );
      },
    );
  }

  /// Label dari nilai terpilih; nilai di luar [options] ditampilkan apa adanya.
  String? _labelOf(String? selected) {
    if (selected == null) return null;
    for (final option in options) {
      if (option.value == selected) return option.label;
    }
    return selected;
  }
}

/// Kotak pemicu menu: label pilihan dan panah yang berbalik saat terbuka.
class _Trigger extends StatelessWidget {
  const _Trigger({
    required this.label,
    required this.placeholder,
    required this.hasError,
    required this.enabled,
    required this.isOpen,
    required this.onTap,
  });

  final String label;
  final bool placeholder;
  final bool hasError;
  final bool enabled;
  final bool isOpen;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: SeedColors.cream,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: BorderSide(
          color: hasError ? SeedColors.late : SeedColors.fieldLine,
          width: 1.5,
        ),
      ),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: enabled ? onTap : null,
        child: SizedBox(
          height: 52,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 14),
            child: Row(
              children: [
                Expanded(
                  child: Text(
                    label,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: AppTheme.body(
                      fontSize: 14,
                      fontWeight:
                          placeholder ? FontWeight.w500 : FontWeight.w600,
                      color: placeholder ? SeedColors.muted : SeedColors.ink,
                    ),
                  ),
                ),
                Icon(
                  isOpen
                      ? Icons.keyboard_arrow_up_rounded
                      : Icons.keyboard_arrow_down_rounded,
                  color: SeedColors.ink,
                  size: 20,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
