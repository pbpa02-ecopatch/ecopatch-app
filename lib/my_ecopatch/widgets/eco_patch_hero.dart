import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';

import 'package:ecopatch_app/my_ecopatch/models/eco_patch.dart';
import 'package:ecopatch_app/theme/app_colors.dart';
import 'package:ecopatch_app/seed_exchange/widgets/seed_colors.dart';
import 'package:ecopatch_app/theme/app_theme.dart';

class EcoPatchHero extends StatefulWidget {
  static bool animateAmbient = true;

  const EcoPatchHero({super.key, required this.patches});

  final List<EcoPatch>? patches;

  @override
  State<EcoPatchHero> createState() => _EcoPatchHeroState();
}

class _EcoPatchHeroState extends State<EcoPatchHero>
    with SingleTickerProviderStateMixin {
  late final _motion = AnimationController(
    vsync: this,
    duration: const Duration(seconds: 12),
  );

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final enabled = EcoPatchHero.animateAmbient &&
        !(MediaQuery.maybeDisableAnimationsOf(context) ?? false);
    if (enabled && !_motion.isAnimating) {
      _motion.repeat();
    } else if (!enabled && _motion.isAnimating) {
      _motion.reset();
    }
  }

  @override
  void dispose() {
    _motion.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final gardens = widget.patches;
    final growing = gardens?.fold(0, (sum, patch) => sum + patch.growingCount);
    final plants = gardens?.fold(0, (sum, patch) => sum + patch.plantCount);
    final shown = gardens?.take(5).toList().reversed ?? const <EcoPatch>[];
    final stages = [for (final patch in shown) patch.stage];
    if (gardens != null && gardens.isEmpty) stages.add('invite');
    final more = (gardens?.length ?? 0) - 5;
    final speech = switch (growing) {
      null => 'Ruang kecilmu punya banyak cerita.',
      _ when gardens!.isEmpty =>
        'Kebun pertamamu dimulai dari satu langkah kecil.',
      > 0 => '$growing tanamanmu sedang tumbuh. Jangan lupa disiram ya!',
      _ =>
        'Ruang kecilmu punya banyak cerita. Yuk, lihat yang tumbuh hari ini!',
    };

    final introduction = Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text('My EcoPatch', style: AppTheme.heading(fontSize: 32)),
        Text('Kelola semua kebun dan tanamanmu dalam satu tempat.',
            style: AppTheme.body(color: AppColors.inkMuted)),
        if (gardens != null) ...[
          const SizedBox(height: 12),
          Wrap(
            spacing: 6,
            runSpacing: 6,
            children: [
              _StatChip('${gardens.length} kebun'),
              _StatChip('$plants tanaman'),
              _StatChip('$growing sedang tumbuh'),
            ],
          ),
        ],
      ],
    );

    final garden = Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
          decoration: BoxDecoration(
            color: AppColors.surface200,
            border: Border.all(color: AppColors.border),
            borderRadius: BorderRadius.circular(16),
          ),
          child: Text(speech,
              textAlign: TextAlign.center,
              style: AppTheme.body(fontSize: 12, color: AppColors.inkMuted)),
        ),
        ExcludeSemantics(
          child: SizedBox(
            height: 110,
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                Expanded(
                    child: Row(
                  mainAxisAlignment: MainAxisAlignment.end,
                  children: [
                    for (final stage in stages)
                      Flexible(
                          child: SvgPicture.asset(
                        'assets/my_ecopatch/plot-${_plotAsset(stage)}.svg',
                        width: 54,
                        height: 62,
                        alignment: Alignment.bottomCenter,
                      )),
                    if (more > 0)
                      Text('+$more', style: AppTheme.body(fontSize: 12)),
                  ],
                )),
                SizedBox(
                  width: 110,
                  child: AspectRatio(
                    aspectRatio: 540 / 430,
                    child: AnimatedBuilder(
                      animation: _motion,
                      child: SvgPicture.asset(
                          'assets/my_ecopatch/petak-siram.svg'),
                      builder: (context, petak) {
                        final phase = _motion.value;
                        return Transform.translate(
                          offset: Offset(0, -3 * math.sin(phase * 6 * math.pi)),
                          child: Stack(
                            fit: StackFit.expand,
                            children: [
                              petak!,
                              RepaintBoundary(
                                child: Transform.translate(
                                  offset: Offset(0, (phase * 6 % 1) * 9),
                                  child: Opacity(
                                    opacity: 1 - phase * 6 % 1,
                                    child: SvgPicture.asset(
                                        'assets/my_ecopatch/petak-tetes.svg'),
                                  ),
                                ),
                              ),
                            ],
                          ),
                        );
                      },
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ],
    );

    return Container(
      clipBehavior: Clip.antiAlias,
      decoration: const BoxDecoration(border: SeedColors.heroBorder),
      child: Stack(
        children: [
          const Positioned.fill(
            child: DecoratedBox(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [AppColors.surface100, AppColors.brand300],
                ),
              ),
            ),
          ),
          Positioned.fill(
            child: ExcludeSemantics(
              child: Stack(
                fit: StackFit.expand,
                children: [
                  SvgPicture.asset(
                    'assets/my_ecopatch/garden-scene.svg',
                    key: const Key('ecopatch-hero-landscape'),
                    fit: BoxFit.cover,
                    alignment: Alignment.bottomCenter,
                  ),
                  AnimatedBuilder(
                    animation: _motion,
                    child: SvgPicture.asset(
                      'assets/my_ecopatch/garden-clouds.svg',
                      fit: BoxFit.cover,
                      alignment: Alignment.bottomCenter,
                    ),
                    builder: (context, child) => Transform.translate(
                      offset:
                          Offset(10 * math.sin(_motion.value * 2 * math.pi), 0),
                      child: child,
                    ),
                  ),
                ],
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 22, 20, 4),
            child: LayoutBuilder(builder: (context, constraints) {
              const contentHeight = 332.0 - 22 - 4;
              final wide = constraints.maxWidth >= 580;

              return ConstrainedBox(
                constraints: const BoxConstraints(minHeight: contentHeight),
                child: wide
                    ? Row(
                        children: [
                          Expanded(child: introduction),
                          const SizedBox(width: 20),
                          Expanded(
                            child: Align(
                              alignment: Alignment.centerRight,
                              child: ConstrainedBox(
                                constraints:
                                    const BoxConstraints(maxWidth: 440),
                                child: garden,
                              ),
                            ),
                          ),
                        ],
                      )
                    : Column(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          introduction,
                          const SizedBox(height: 12),
                          garden,
                        ],
                      ),
              );
            }),
          ),
        ],
      ),
    );
  }

  String _plotAsset(String stage) => switch (stage) {
        'invite' || 'seed' || 'sprout' || 'grow' || 'harvest' => stage,
        _ => 'bare',
      };
}

class _StatChip extends StatelessWidget {
  const _StatChip(this.label);

  final String label;

  @override
  Widget build(BuildContext context) => Chip(
        label: Text(label),
        backgroundColor: AppColors.surface200,
        side: const BorderSide(color: AppColors.border),
        visualDensity: VisualDensity.compact,
        labelStyle: AppTheme.body(fontSize: 11, fontWeight: FontWeight.w700),
      );
}
