import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';

import 'package:ecopatch_app/theme/app_colors.dart';
import 'package:ecopatch_app/theme/app_theme.dart';

/// Pintu masuk untuk pengguna yang belum login.
class WelcomeScreen extends StatelessWidget {
  const WelcomeScreen({
    super.key,
    required this.onRegister,
    required this.onLogin,
    required this.onGuest,
  });

  final VoidCallback onRegister;
  final VoidCallback onLogin;
  final VoidCallback onGuest;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: LayoutBuilder(
          builder: (context, constraints) {
            // Maskot mengecil di layar pendek supaya tombol tetap terlihat.
            final art = (constraints.maxHeight * 0.3).clamp(96.0, 240.0);
            return SingleChildScrollView(
              child: ConstrainedBox(
                constraints: BoxConstraints(minHeight: constraints.maxHeight),
                child: Center(
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 420),
                    child: Padding(
                      padding: const EdgeInsets.fromLTRB(24, 16, 24, 16),
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          ExcludeSemantics(
                            child: SvgPicture.asset(
                              'assets/smart_care/petak_cheer.svg',
                              height: art,
                            ),
                          ),
                          const SizedBox(height: 16),
                          Text(
                            'Halo, pekebun!',
                            textAlign: TextAlign.center,
                            style: AppTheme.heading(
                                fontSize: 30, fontWeight: FontWeight.w800),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            'Buat akun untuk menyimpan kebun, jadwal '
                            'perawatan, dan jurnalmu.',
                            textAlign: TextAlign.center,
                            style: AppTheme.body(
                                fontSize: 15, color: AppColors.inkMuted),
                          ),
                          const SizedBox(height: 24),
                          FilledButton(
                            key: const Key('welcome-register'),
                            style: FilledButton.styleFrom(
                              backgroundColor: AppColors.sideActive,
                            ),
                            onPressed: onRegister,
                            child: const Text('Buat akun'),
                          ),
                          const SizedBox(height: 10),
                          OutlinedButton(
                            key: const Key('welcome-login'),
                            style: OutlinedButton.styleFrom(
                              backgroundColor: AppColors.surface200,
                            ),
                            onPressed: onLogin,
                            child: const Text('Masuk'),
                          ),
                          const SizedBox(height: 10),
                          TextButton(
                            key: const Key('welcome-guest'),
                            style: TextButton.styleFrom(
                              foregroundColor: AppColors.ink,
                            ),
                            onPressed: onGuest,
                            child: const Text('Lihat-lihat sebagai tamu'),
                          ),
                          Text(
                            'Tamu bisa melihat Plant Library dan Seed Exchange.',
                            textAlign: TextAlign.center,
                            style: AppTheme.body(
                                fontSize: 12, color: AppColors.inkMuted),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            );
          },
        ),
      ),
    );
  }
}
