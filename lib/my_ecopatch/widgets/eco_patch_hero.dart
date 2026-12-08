import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';

import 'package:ecopatch_app/my_ecopatch/models/eco_patch.dart';
import 'package:ecopatch_app/theme/app_colors.dart';
import 'package:ecopatch_app/theme/app_theme.dart';

class EcoPatchHero extends StatelessWidget {
  const EcoPatchHero(
      {super.key, required this.patches, required this.onCreate});

  final List<EcoPatch>? patches;
  final VoidCallback onCreate;

  @override
  Widget build(BuildContext context) {
    final gardens = patches;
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
        const SizedBox(height: 12),
        FilledButton.icon(
          onPressed: onCreate,
          icon: const Icon(Icons.add),
          label: const Text('Tambah kebun'),
        ),
      ],
    );

    final garden = Column(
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
                    child: SvgPicture.asset(
                      'assets/my_ecopatch/petak-siram.svg',
                      alignment: Alignment.bottomCenter,
                    )),
              ],
            ),
          ),
        ),
      ],
    );

    return Container(
      clipBehavior: Clip.antiAlias,
      decoration: AppTheme.card(color: AppColors.surface100),
      child: Stack(
        children: [
          Positioned.fill(
            child: ExcludeSemantics(
              child: SvgPicture.asset('assets/my_ecopatch/garden-scene.svg',
                  fit: BoxFit.cover, alignment: Alignment.bottomCenter),
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 16, 16, 4),
            child: LayoutBuilder(builder: (context, constraints) {
              if (constraints.maxWidth >= 580) {
                return Row(
                  children: [
                    Expanded(child: introduction),
                    const SizedBox(width: 20),
                    Expanded(child: garden),
                  ],
                );
              }
              return Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  introduction,
                  const SizedBox(height: 12),
                  garden,
                ],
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
