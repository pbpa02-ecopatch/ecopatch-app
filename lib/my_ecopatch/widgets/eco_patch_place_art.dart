import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';

import 'package:ecopatch_app/theme/app_icons.dart';
import 'package:ecopatch_app/theme/app_colors.dart';
import 'package:ecopatch_app/my_ecopatch/models/patch_plant.dart';
import 'package:ecopatch_app/theme/app_theme.dart';
import 'package:ecopatch_app/widgets/module_icon.dart';

class EcoPatchPlaceArt extends StatelessWidget {
  const EcoPatchPlaceArt(
      {super.key,
      required this.space,
      required this.width,
      this.statusCounts = const {}});

  final String space;
  final double width;
  final Map<String, int> statusCounts;

  static const _places = {
    'balcony',
    'indoor',
    'terrace',
    'rooftop',
    'small_yard'
  };

  @override
  Widget build(BuildContext context) {
    final visible = <String>[];
    var entries = 0;
    final previewLimit = width >= 100 ? 9 : 4;
    for (final status in PatchPlant.statuses.keys) {
      final count = statusCounts[status] ?? 0;
      if (count <= 0) continue;
      entries += count;
      for (var i = 0; i < count && visible.length < previewLimit; i++) {
        visible.add(status);
      }
    }
    final remaining = entries - visible.length;

    return ExcludeSemantics(
      child: Container(
        width: width,
        height: width,
        clipBehavior: Clip.antiAlias,
        decoration: BoxDecoration(
          color: AppColors.surface300,
          borderRadius: BorderRadius.circular(width >= 100 ? 20 : 15),
        ),
        foregroundDecoration: BoxDecoration(
          borderRadius: BorderRadius.circular(width >= 100 ? 20 : 15),
          border: Border.all(color: AppColors.border),
        ),
        child: Stack(
          fit: StackFit.expand,
          children: [
            if (_places.contains(space))
              SvgPicture.asset('assets/my_ecopatch/place-$space.svg',
                  fit: BoxFit.cover)
            else
              Center(child: ModuleIcon(EcoModule.myEcoPatch, size: width / 2)),
            if (visible.isNotEmpty)
              Positioned(
                bottom: 4,
                left: 3,
                right: 3,
                child: Wrap(
                  alignment: WrapAlignment.center,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  spacing: 1,
                  runSpacing: 0,
                  children: [
                    for (final status in visible)
                      _PlantStageArt(
                          status: status, width: width >= 100 ? 22 : 16),
                    if (remaining > 0)
                      DecoratedBox(
                        decoration: BoxDecoration(
                          color: AppColors.surface200,
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 3),
                          child: Text('+$remaining',
                              style: AppTheme.body(
                                  fontSize: 9, fontWeight: FontWeight.w700)),
                        ),
                      ),
                  ],
                ),
              ),
          ],
        ),
      ),
    );
  }
}

class _PlantStageArt extends StatelessWidget {
  const _PlantStageArt({required this.status, required this.width});

  final String status;
  final double width;

  @override
  Widget build(BuildContext context) {
    final sprite = switch (status) {
      'planned' => 'seed',
      'planted' => 'sprout',
      'growing' => 'grow',
      'harvested' => 'harvest',
      _ => 'bare',
    };
    return Opacity(
      key: ValueKey('garden-plant-$status'),
      opacity: status == 'removed' ? .65 : 1,
      child: SvgPicture.asset('assets/my_ecopatch/plot-$sprite.svg',
          width: width, height: width, alignment: Alignment.bottomCenter),
    );
  }
}
