import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';

import 'package:ecopatch_app/screens/login_screen.dart';
import 'package:ecopatch_app/theme/app_colors.dart';
import 'package:ecopatch_app/theme/app_icons.dart';
import 'package:ecopatch_app/theme/app_theme.dart';

/// Pengganti halaman berisi data pribadi saat dibuka oleh tamu.
class LockedPage extends StatelessWidget {
  const LockedPage({super.key, required this.module});

  final EcoModule module;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(24),
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 360),
          child: Column(
            children: [
              ExcludeSemantics(
                child: SvgPicture.asset(
                  'assets/smart_care/petak_curious.svg',
                  height: 150,
                ),
              ),
              const SizedBox(height: 16),
              Text(
                module.heading,
                textAlign: TextAlign.center,
                style: AppTheme.heading(fontSize: 24),
              ),
              const SizedBox(height: 8),
              Text(
                'Masuk dulu untuk membuka ${module.label}.',
                textAlign: TextAlign.center,
                style: AppTheme.body(color: AppColors.inkMuted),
              ),
              const SizedBox(height: 20),
              FilledButton(
                key: const Key('locked-login'),
                onPressed: () => Navigator.of(context).push<bool>(
                  MaterialPageRoute(builder: (_) => const LoginScreen()),
                ),
                child: const Text('Masuk atau daftar'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
