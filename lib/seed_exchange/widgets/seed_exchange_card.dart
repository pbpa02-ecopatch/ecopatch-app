import 'package:flutter/material.dart';

import 'package:ecopatch_app/seed_exchange/models/seed_exchange.dart';
import 'package:ecopatch_app/seed_exchange/widgets/seed_colors.dart';
import 'package:ecopatch_app/seed_exchange/widgets/seed_exchange_pill.dart';
import 'package:ecopatch_app/theme/app_icons.dart';
import 'package:ecopatch_app/theme/app_theme.dart';
import 'package:ecopatch_app/widgets/module_icon.dart';

/// Kartu satu listing pada layar list Seed Exchange.
class SeedExchangeCard extends StatelessWidget {
  const SeedExchangeCard({super.key, required this.listing, this.onTap});

  final SeedExchange listing;

  /// Biasanya membuka halaman detail listing.
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final location = listing.plantName.isEmpty
        ? listing.city
        : '${listing.city} · ${listing.plantName}';
    final description = listing.description.isEmpty
        ? 'Belum ada deskripsi.'
        : listing.description;

    return Container(
      decoration: SeedColors.card(),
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
                    _Media(image: listing.image),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            listing.title,
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            style: AppTheme.heading(
                              fontSize: 18,
                              color: SeedColors.ink,
                            ),
                          ),
                          const SizedBox(height: 3),
                          Row(
                            children: [
                              const Icon(
                                Icons.place_outlined,
                                size: 14,
                                color: SeedColors.muted,
                              ),
                              const SizedBox(width: 4),
                              Expanded(
                                child: Text(
                                  location,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: AppTheme.body(
                                    fontSize: 12.5,
                                    color: SeedColors.muted,
                                  ),
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 8),
                          Wrap(
                            spacing: 6,
                            runSpacing: 6,
                            children: [
                              SeedExchangePill.itemType(listing),
                              SeedExchangePill.transaction(listing),
                            ],
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                Text(
                  description,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: AppTheme.body(
                    fontSize: 13,
                    color: SeedColors.muted,
                  ),
                ),
                const SizedBox(height: 12),
                const Divider(color: SeedColors.lineSoft, height: 1),
                const SizedBox(height: 10),
                Row(
                  children: [
                    Container(
                      width: 26,
                      height: 26,
                      alignment: Alignment.center,
                      decoration: const BoxDecoration(
                        color: SeedColors.brandSoft,
                        shape: BoxShape.circle,
                      ),
                      child: Text(
                        _initial(listing.owner),
                        style: AppTheme.body(
                          fontSize: 12,
                          fontWeight: FontWeight.w800,
                          color: SeedColors.brandStrong,
                          height: 1,
                        ),
                      ),
                    ),
                    const SizedBox(width: 7),
                    Expanded(
                      child: Text(
                        '@${listing.owner}',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: AppTheme.body(
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                          color: SeedColors.muted,
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    SeedExchangePill.status(listing),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  /// Huruf pertama nama pemilik untuk avatar; "?" bila namanya kosong.
  static String _initial(String value) {
    final trimmed = value.trim();
    return trimmed.isEmpty ? '?' : trimmed[0].toUpperCase();
  }
}

/// Foto listing 88 px; bila tidak ada atau gagal dimuat, tampil ikon cadangan.
class _Media extends StatelessWidget {
  const _Media({required this.image});

  final String? image;

  @override
  Widget build(BuildContext context) {
    return ClipRRect(
      borderRadius: BorderRadius.circular(14),
      child: SizedBox(
        width: 88,
        height: 88,
        child: image == null
            ? const _Placeholder()
            : Image.network(
                image!,
                fit: BoxFit.cover,
                errorBuilder: (context, error, stackTrace) =>
                    const _Placeholder(),
              ),
      ),
    );
  }
}

/// Ikon Seed Exchange di atas latar hijau lembut sebagai pengganti foto.
class _Placeholder extends StatelessWidget {
  const _Placeholder();

  @override
  Widget build(BuildContext context) {
    return Container(
      color: SeedColors.brandSoft,
      alignment: Alignment.center,
      child: const ModuleIcon(EcoModule.seedExchange, size: 34),
    );
  }
}
