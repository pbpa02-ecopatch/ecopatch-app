import 'package:flutter/material.dart';

import 'package:ecopatch_app/theme/app_colors.dart';
import 'package:ecopatch_app/theme/app_icons.dart';
import 'package:ecopatch_app/theme/app_theme.dart';
import 'package:ecopatch_app/widgets/module_icon.dart';

/// Isi halaman satu modul.
///
/// Untuk sementara halaman ini hanya menjelaskan modulnya,
/// mengikuti gaya kartu web: putih, bergaris `--border`, sudut 28 px.
class ModulePage extends StatelessWidget {
  const ModulePage({super.key, required this.module});

  final EcoModule module;

  @override
  Widget build(BuildContext context) {
    return ListView(
      padding: const EdgeInsets.fromLTRB(20, 20, 20, 28),
      children: [
        Container(
          padding: const EdgeInsets.all(22),
          decoration: AppTheme.card(),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Container(
                    width: 56,
                    height: 56,
                    alignment: Alignment.center,
                    decoration: const BoxDecoration(
                      color: AppColors.brand300,
                      shape: BoxShape.circle,
                    ),
                    child: ModuleIcon(module, size: 30),
                  ),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          module.label,
                          style: AppTheme.heading(fontSize: 22),
                        ),
                        Text(
                          'EcoPatch',
                          style: AppTheme.body(
                            fontSize: 12.5,
                            fontWeight: FontWeight.w600,
                            color: AppColors.brand600,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 18),
              Text(module.heading, style: AppTheme.heading(fontSize: 24)),
              const SizedBox(height: 8),
              Text(
                module.description,
                style: AppTheme.body(color: AppColors.inkMuted),
              ),
            ],
          ),
        ),
        const SizedBox(height: 16),
        Container(
          padding: const EdgeInsets.all(18),
          decoration: AppTheme.card(),
          child: Text(
            'Segera hadir di aplikasi.',
            textAlign: TextAlign.center,
            style: AppTheme.body(
              fontWeight: FontWeight.w700,
              color: AppColors.inkMuted,
            ),
          ),
        ),
      ],
    );
  }
}
