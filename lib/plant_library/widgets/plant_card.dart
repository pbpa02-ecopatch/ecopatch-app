import 'package:flutter/material.dart';

import 'package:ecopatch_app/plant_library/models/plant.dart';
import 'package:ecopatch_app/plant_library/models/plant_options.dart';
import 'package:ecopatch_app/theme/app_colors.dart';
import 'package:ecopatch_app/theme/app_theme.dart';

/// Kartu ringkasan satu tanaman di daftar Plant Library.
class PlantCard extends StatelessWidget {
  const PlantCard({
    super.key,
    required this.plant,
    required this.onTap,
    this.onAddToPatch,
  });

  final Plant plant;
  final VoidCallback onTap;
  final VoidCallback? onAddToPatch;

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: AppTheme.card(),
      child: Material(
        color: Colors.transparent,
        borderRadius: BorderRadius.circular(AppTheme.radiusCard),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.all(14),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _PlantThumb(imageUrl: plant.imageUrl),
                    const SizedBox(width: 14),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Expanded(
                                child: Text(
                                  plant.name,
                                  style: AppTheme.heading(fontSize: 18),
                                  maxLines: 2,
                                  overflow: TextOverflow.ellipsis,
                                ),
                              ),
                              if (plant.difficultyLabel.isNotEmpty) ...[
                                const SizedBox(width: 8),
                                _DifficultyBadge(
                                  difficulty: plant.difficulty,
                                  label: plant.difficultyLabel,
                                ),
                              ],
                            ],
                          ),
                          if (plant.scientificName.isNotEmpty) ...[
                            const SizedBox(height: 2),
                            Text(
                              plant.scientificName,
                              style: AppTheme.body(
                                fontSize: 12.5,
                                color: AppColors.inkMuted,
                              ).copyWith(fontStyle: FontStyle.italic),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ],
                          const SizedBox(height: 8),
                          Wrap(
                            spacing: 6,
                            runSpacing: 6,
                            children: [
                              if (plant.categoryLabel.isNotEmpty)
                                _InfoPill(
                                  icon: Icons.eco_outlined,
                                  label: plant.categoryLabel,
                                  background: AppColors.brand300,
                                  foreground: AppColors.sideActive,
                                ),
                              if (plant.sunlightLabel.isNotEmpty)
                                _InfoPill(
                                  icon: Icons.wb_sunny_outlined,
                                  label: plant.sunlightLabel,
                                  background: AppColors.surface100,
                                  foreground: AppColors.ink,
                                ),
                              if (plant.indoorOutdoorLabel.isNotEmpty)
                                _InfoPill(
                                  icon: Icons.home_outlined,
                                  label: plant.indoorOutdoorLabel,
                                  background: AppColors.sideBackground,
                                  foreground: AppColors.inkMuted,
                                  borderColor: AppColors.border,
                                ),
                            ],
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
                if (plant.recommendationReason.isNotEmpty) ...[
                  const SizedBox(height: 10),
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 8,
                    ),
                    decoration: BoxDecoration(
                      color: AppColors.brand300.withValues(alpha: 0.45),
                      borderRadius: BorderRadius.circular(14),
                    ),
                    child: Row(
                      children: [
                        const Icon(
                          Icons.auto_awesome,
                          size: 16,
                          color: AppColors.brand600,
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            plant.recommendationReason,
                            style: AppTheme.body(
                              fontSize: 12.5,
                              fontWeight: FontWeight.w600,
                              color: AppColors.sideActive,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
                if (onAddToPatch != null)
                  Align(
                    alignment: AlignmentDirectional.centerEnd,
                    child: TextButton.icon(
                      onPressed: onAddToPatch,
                      icon: const Icon(Icons.add_circle_outline),
                      label: const Text('Tambah ke EcoPatch'),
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

class _PlantThumb extends StatelessWidget {
  const _PlantThumb({required this.imageUrl});

  final String? imageUrl;

  @override
  Widget build(BuildContext context) {
    return ClipRRect(
      borderRadius: BorderRadius.circular(18),
      child: Container(
        width: 82,
        height: 82,
        color: AppColors.surface100,
        child: imageUrl != null
            ? Image.network(
                imageUrl!,
                fit: BoxFit.cover,
                cacheWidth: 240,
                headers: const {
                  'User-Agent': PlantOptions.imageUserAgent,
                },
                loadingBuilder: (_, child, progress) =>
                    progress == null ? child : const _ThumbPlaceholder(),
                errorBuilder: (_, __, ___) => const _ThumbPlaceholder(),
              )
            : const _ThumbPlaceholder(),
      ),
    );
  }
}

class _ThumbPlaceholder extends StatelessWidget {
  const _ThumbPlaceholder();

  @override
  Widget build(BuildContext context) {
    return const Center(
      child: Icon(
        Icons.local_florist,
        size: 34,
        color: AppColors.brand600,
      ),
    );
  }
}

class _DifficultyBadge extends StatelessWidget {
  const _DifficultyBadge({required this.difficulty, required this.label});

  final String difficulty;
  final String label;

  @override
  Widget build(BuildContext context) {
    final Color bg;
    final Color fg;
    switch (difficulty) {
      case 'easy':
        bg = AppColors.brand300;
        fg = AppColors.sideActive;
      case 'medium':
        bg = AppColors.surface300;
        fg = AppColors.ink;
      default:
        bg = AppColors.accentMango.withValues(alpha: 0.25);
        fg = AppColors.ink;
    }

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: ShapeDecoration(color: bg, shape: const StadiumBorder()),
      child: Text(
        label,
        style: AppTheme.body(
          fontSize: 11,
          fontWeight: FontWeight.w700,
          color: fg,
        ),
      ),
    );
  }
}

class _InfoPill extends StatelessWidget {
  const _InfoPill({
    required this.icon,
    required this.label,
    required this.background,
    required this.foreground,
    this.borderColor,
  });

  final IconData icon;
  final String label;
  final Color background;
  final Color foreground;
  final Color? borderColor;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
      decoration: ShapeDecoration(
        color: background,
        shape: StadiumBorder(
          side: borderColor != null
              ? BorderSide(color: borderColor!)
              : BorderSide.none,
        ),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 13, color: foreground),
          const SizedBox(width: 4),
          Flexible(
            child: Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: AppTheme.body(
                fontSize: 11.5,
                fontWeight: FontWeight.w600,
                color: foreground,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
