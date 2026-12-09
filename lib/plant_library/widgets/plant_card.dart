import 'package:flutter/material.dart';

import 'package:ecopatch_app/plant_library/models/plant.dart';
import 'package:ecopatch_app/plant_library/models/plant_options.dart';
import 'package:ecopatch_app/plant_library/widgets/plant_colors.dart';
import 'package:ecopatch_app/theme/app_theme.dart';

/// Kartu ringkasan satu tanaman di daftar Plant Library.
///
/// Susunannya mengikuti kartu Seed Exchange: media di kiri, judul dan pil
/// atribut di kanan, ringkasan dua baris, lalu baris kaki berisi perawatan dan
/// tingkat kesulitan.
class PlantCard extends StatelessWidget {
  const PlantCard({
    super.key,
    required this.plant,
    required this.onTap,
  });

  final Plant plant;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final meta = plant.scientificName.isNotEmpty
        ? plant.scientificName
        : plant.spaceLabel;
    final summary = plant.recommendationReason.isNotEmpty
        ? plant.recommendationReason
        : plant.description.isNotEmpty
            ? plant.description
            : 'Belum ada deskripsi.';

    return Container(
      decoration: PlantColors.card(),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(22),
          child: Padding(
            padding: const EdgeInsets.all(14),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _PlantMedia(imageUrl: plant.imageUrl),
                    const SizedBox(width: 12),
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
                                  maxLines: 2,
                                  overflow: TextOverflow.ellipsis,
                                  style: AppTheme.heading(
                                    fontSize: 18,
                                    color: PlantColors.ink,
                                  ),
                                ),
                              ),
                              if (plant.difficultyLabel.isNotEmpty) ...[
                                const SizedBox(width: 8),
                                _DifficultyPill(
                                  difficulty: plant.difficulty,
                                  label: plant.difficultyLabel,
                                ),
                              ],
                            ],
                          ),
                          if (meta.isNotEmpty) ...[
                            const SizedBox(height: 3),
                            Row(
                              children: [
                                Icon(
                                  plant.scientificName.isNotEmpty
                                      ? Icons.spa_outlined
                                      : Icons.place_outlined,
                                  size: 14,
                                  color: PlantColors.muted,
                                ),
                                const SizedBox(width: 4),
                                Expanded(
                                  child: Text(
                                    meta,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: AppTheme.body(
                                      fontSize: 12.5,
                                      color: PlantColors.muted,
                                    ).copyWith(
                                      fontStyle: plant.scientificName.isNotEmpty
                                          ? FontStyle.italic
                                          : FontStyle.normal,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ],
                          const SizedBox(height: 8),
                          Wrap(
                            spacing: 6,
                            runSpacing: 6,
                            children: [
                              if (plant.categoryLabel.isNotEmpty)
                                _PlantPill(
                                  label: plant.categoryLabel,
                                  background: PlantColors.brandSoft,
                                  foreground: PlantColors.brandStrong,
                                ),
                              if (plant.sunlightLabel.isNotEmpty)
                                _PlantPill(
                                  label: plant.sunlightLabel,
                                  background: PlantColors.mangoSoft,
                                  foreground: PlantColors.ink,
                                ),
                              if (plant.indoorOutdoorLabel.isNotEmpty)
                                _PlantPill(
                                  label: plant.indoorOutdoorLabel,
                                  background: PlantColors.tintSoft,
                                  foreground: PlantColors.muted,
                                ),
                            ],
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                Text(
                  summary,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: AppTheme.body(
                    fontSize: 13,
                    color: PlantColors.muted,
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

/// Foto tanaman 88 px; bila tidak ada atau gagal dimuat, tampil ikon cadangan.
class _PlantMedia extends StatelessWidget {
  const _PlantMedia({required this.imageUrl});

  final String? imageUrl;

  @override
  Widget build(BuildContext context) {
    return ClipRRect(
      borderRadius: BorderRadius.circular(14),
      child: SizedBox(
        width: 88,
        height: 88,
        child: imageUrl == null
            ? const _MediaPlaceholder()
            : Image.network(
                imageUrl!,
                fit: BoxFit.cover,
                cacheWidth: 240,
                headers: const {
                  'User-Agent': PlantOptions.imageUserAgent,
                },
                loadingBuilder: (_, child, progress) =>
                    progress == null ? child : const _MediaPlaceholder(),
                errorBuilder: (_, __, ___) => const _MediaPlaceholder(),
              ),
      ),
    );
  }
}

/// Ikon tanaman di atas latar hijau lembut sebagai pengganti foto.
class _MediaPlaceholder extends StatelessWidget {
  const _MediaPlaceholder();

  @override
  Widget build(BuildContext context) {
    return Container(
      color: PlantColors.brandSoft,
      alignment: Alignment.center,
      child: const Icon(
        Icons.local_florist,
        size: 34,
        color: PlantColors.brandStrong,
      ),
    );
  }
}

/// Pil kecil bergaya Seed Exchange untuk atribut tanaman.
class _PlantPill extends StatelessWidget {
  const _PlantPill({
    required this.label,
    required this.background,
    required this.foreground,
  });

  final String label;
  final Color background;
  final Color foreground;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 3),
      decoration: BoxDecoration(
        color: background,
        borderRadius: BorderRadius.circular(999),
      ),
      child: Text(
        label,
        style: AppTheme.body(
          fontSize: 11.5,
          fontWeight: FontWeight.w800,
          color: foreground,
          height: 1.2,
        ),
      ),
    );
  }
}

/// Pil tingkat kesulitan dengan titik penanda, seperti pil status.
class _DifficultyPill extends StatelessWidget {
  const _DifficultyPill({required this.difficulty, required this.label});

  final String difficulty;
  final String label;

  @override
  Widget build(BuildContext context) {
    final Color background;
    final Color foreground;
    switch (difficulty) {
      case 'easy':
        background = PlantColors.brandSoft;
        foreground = PlantColors.brandStrong;
      case 'medium':
        background = PlantColors.warnBg;
        foreground = PlantColors.warn;
      default:
        background = PlantColors.lateBg;
        foreground = PlantColors.late;
    }

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 3),
      decoration: BoxDecoration(
        color: background,
        borderRadius: BorderRadius.circular(999),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 6,
            height: 6,
            decoration: BoxDecoration(
              color: foreground.withValues(alpha: 0.75),
              shape: BoxShape.circle,
            ),
          ),
          const SizedBox(width: 5),
          Text(
            label,
            style: AppTheme.body(
              fontSize: 11.5,
              fontWeight: FontWeight.w800,
              color: foreground,
              height: 1.2,
            ),
          ),
        ],
      ),
    );
  }
}
