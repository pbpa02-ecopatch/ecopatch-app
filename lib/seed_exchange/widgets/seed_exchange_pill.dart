import 'package:flutter/material.dart';

import 'package:ecopatch_app/seed_exchange/models/seed_exchange.dart';
import 'package:ecopatch_app/seed_exchange/widgets/seed_colors.dart';
import 'package:ecopatch_app/theme/app_theme.dart';

// Pasangan warna latar dan teks tiap pil, diambil dari token [SeedColors].
const Color _greenBackground = SeedColors.brandSoft;
const Color _greenForeground = SeedColors.brandStrong;
const Color _amberBackground = SeedColors.warnBg;
const Color _amberForeground = SeedColors.warn;
const Color _blueBackground = SeedColors.rainBg;
const Color _blueForeground = SeedColors.rain;
const Color _mutedBackground = SeedColors.tintMuted;
const Color _typeBackground = SeedColors.tintType;

/// Pil kecil untuk jenis, transaksi, dan status listing.
class SeedExchangePill extends StatelessWidget {
  const SeedExchangePill({
    super.key,
    required this.label,
    required this.background,
    required this.foreground,
    this.dot = false,
  });

/// Teks pil, misalnya "Give Away" atau "Available".
  final String label;
  final Color background;
  final Color foreground;

  /// Titik kecil di depan label; dipakai pil status.
  final bool dot;

  /// Pil jenis listing (Seed, Seedling, Cutting, Plant), selalu netral.
  factory SeedExchangePill.itemType(SeedExchange listing) {
    return SeedExchangePill(
      label: listing.itemTypeDisplay,
      background: _typeBackground,
      foreground: SeedColors.muted,
    );
  }

  /// Pil jenis transaksi: hijau untuk Give Away, oranye untuk Swap.
  factory SeedExchangePill.transaction(SeedExchange listing) {
    final giveaway = listing.transactionType == 'giveaway';
    return SeedExchangePill(
      label: listing.transactionTypeDisplay,
      background: giveaway ? _greenBackground : _amberBackground,
      foreground: giveaway ? _greenForeground : _amberForeground,
    );
  }

  /// Pil status listing, lengkap dengan titik penanda.
  factory SeedExchangePill.status(SeedExchange listing) {
    return SeedExchangePill(
      label: listing.statusDisplay,
      background: statusBackground(listing.status),
      foreground: statusForeground(listing.status),
      dot: true,
    );
  }

  /// Warna latar pil untuk [status] API; status tak dikenal dianggap selesai.
  static Color statusBackground(String status) {
    switch (status) {
      case 'available':
        return _greenBackground;
      case 'requested':
        return _amberBackground;
      case 'reserved':
        return _blueBackground;
      default:
        return _mutedBackground;
    }
  }

  /// Warna teks pil untuk [status] API; pasangan dari [statusBackground].
  static Color statusForeground(String status) {
    switch (status) {
      case 'available':
        return _greenForeground;
      case 'requested':
        return _amberForeground;
      case 'reserved':
        return _blueForeground;
      default:
        return SeedColors.muted;
    }
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 3),
      decoration: BoxDecoration(
        color: background,
        borderRadius: BorderRadius.circular(999),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (dot) ...[
            Container(
              width: 6,
              height: 6,
              decoration: BoxDecoration(
                color: foreground.withValues(alpha: 0.75),
                shape: BoxShape.circle,
              ),
            ),
            const SizedBox(width: 5),
          ],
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
