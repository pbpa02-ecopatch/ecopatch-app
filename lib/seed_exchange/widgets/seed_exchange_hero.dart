import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';

import 'package:ecopatch_app/seed_exchange/widgets/seed_colors.dart';
import 'package:ecopatch_app/theme/app_theme.dart';

/// Hero halaman Seed Exchange, mengikuti `.seed-hero` di web: langit krem,
/// matahari, awan, bendera hias, bukit, pagar, dan maskot Tukar Bibit di depan
/// gerai bibit.
class SeedExchangeHero extends StatelessWidget {
  const SeedExchangeHero({super.key, required this.onCreate});

  final VoidCallback onCreate;

  @override
  Widget build(BuildContext context) {
    // Hero punya tinggi tetap supaya panggung SVG dan maskot tetap rapi.
    // Batasi skala teks di dalamnya agar copy tidak mendorong CTA keluar dari
    // panggung saat pengguna memakai ukuran teks aksesibilitas yang besar.
    return MediaQuery.withClampedTextScaling(
      maxScaleFactor: 1.2,
      child: _buildHero(context),
    );
  }

  Widget _buildHero(BuildContext context) {
    return Container(
      clipBehavior: Clip.antiAlias,
      decoration: const BoxDecoration(
        border: Border(bottom: BorderSide(color: Color(0xFFD8C48D), width: 3)),
        gradient: LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          stops: [0, 0.34, 0.66, 1],
          colors: [
            Color(0xFFFFEFC4),
            Color(0xFFFFF7E0),
            Color(0xFFEEF7DF),
            Color(0xFFDFF1D4),
          ],
        ),
      ),
      child: SizedBox(
        height: 420,
        child: Stack(
          children: [
            Positioned.fill(
              child: ExcludeSemantics(
                child: SvgPicture.asset(
                  'assets/seed_exchange/hero-scene.svg',
                  fit: BoxFit.cover,
                  alignment: Alignment.bottomCenter,
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 22, 20, 0),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Seed Exchange',
                    style: AppTheme.heading(
                      fontSize: 38,
                      fontWeight: FontWeight.w800,
                      height: 1,
                    ),
                  ),
                  const SizedBox(height: 10),
                  ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 300),
                    child: Text(
                      'Temukan bibit, stek, dan biji untuk ditukar atau '
                      'dibagikan bersama tetangga.',
                      style: AppTheme.body(
                        fontSize: 14,
                        height: 1.5,
                        color: SeedColors.muted,
                      ),
                    ),
                  ),
                  const SizedBox(height: 16),
                  FilledButton.icon(
                    onPressed: onCreate,
                    style: FilledButton.styleFrom(
                      backgroundColor: SeedColors.brandStrong,
                      foregroundColor: Colors.white,
                      padding: const EdgeInsets.symmetric(
                        horizontal: 20,
                        vertical: 14,
                      ),
                      shape: const StadiumBorder(),
                    ),
                    icon: const Icon(Icons.add, size: 18),
                    label: const Text('Buat Listing'),
                  ),
                ],
              ),
            ),
            Positioned(
              left: 0,
              right: 0,
              bottom: 0,
              child: ExcludeSemantics(
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    SvgPicture.asset(
                      'assets/seed_exchange/hero-stall.svg',
                      width: 124,
                    ),
                    Transform.translate(
                      offset: const Offset(-22, 0),
                      child: SvgPicture.asset(
                        'assets/seed_exchange/tukar-bibit.svg',
                        width: 148,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
