import 'package:flutter/material.dart';

import 'package:ecopatch_app/smart_care/widgets/care_art.dart';
import 'package:ecopatch_app/theme/app_colors.dart';
import 'package:ecopatch_app/theme/app_theme.dart';

/// Keadaan kosong atau gagal: Petak, pesan, dan satu tombol ajakan.
///
/// Petak ikut suasana cuaca hari itu, seperti kartu hari kosong di web.
class CareStateView extends StatelessWidget {
  const CareStateView({
    super.key,
    required this.title,
    required this.message,
    this.mood = PetakMood.curious,
    this.actionLabel,
    this.actionIcon,
    this.onAction,
    this.actionKey,
  });

  final String title;
  final String message;
  final PetakMood mood;
  final String? actionLabel;
  final String? actionIcon;
  final VoidCallback? onAction;
  final Key? actionKey;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.fromLTRB(20, 20, 20, 22),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.72),
        borderRadius: BorderRadius.circular(28),
        border: Border.all(color: const Color(0x61B69A63)),
      ),
      child: Column(
        children: [
          PetakMascot(mood: mood, width: 118),
          const SizedBox(height: 8),
          Text(
            title,
            textAlign: TextAlign.center,
            style: AppTheme.heading(
              fontSize: 21,
              fontWeight: FontWeight.w800,
              height: 1.15,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            message,
            textAlign: TextAlign.center,
            style: AppTheme.body(
              fontSize: 14,
              fontWeight: FontWeight.w500,
              color: const Color(0xFF4C6853),
              height: 1.45,
            ),
          ),
          if (actionLabel != null && onAction != null) ...[
            const SizedBox(height: 18),
            CarePillButton(
              key: actionKey,
              label: actionLabel!,
              icon: actionIcon,
              onPressed: onAction!,
            ),
          ],
        ],
      ),
    );
  }
}

/// Tombol hijau penuh dengan tepi bawah yang lebih gelap, seperti `.care-btn`.
class CarePillButton extends StatelessWidget {
  const CarePillButton({
    super.key,
    required this.label,
    required this.onPressed,
    this.icon,
  });

  final String label;
  final String? icon;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(99),
        boxShadow: const [
          BoxShadow(color: AppColors.sideActiveEdge, offset: Offset(0, 4)),
        ],
      ),
      child: Material(
        color: AppColors.sideActive,
        borderRadius: BorderRadius.circular(99),
        child: InkWell(
          borderRadius: BorderRadius.circular(99),
          onTap: onPressed,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 22, vertical: 12),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                if (icon != null) ...[
                  CareLineIcon(icon!, size: 18, color: Colors.white),
                  const SizedBox(width: 8),
                ],
                Flexible(
                  child: Text(
                    label,
                    textAlign: TextAlign.center,
                    style: AppTheme.body(
                      fontSize: 14.5,
                      fontWeight: FontWeight.w800,
                      color: Colors.white,
                      height: 1.2,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
