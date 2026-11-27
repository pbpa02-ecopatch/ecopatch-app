import 'package:flutter/material.dart';

import 'package:ecopatch_app/seed_exchange/models/seed_exchange.dart';
import 'package:ecopatch_app/theme/app_colors.dart';
import 'package:ecopatch_app/theme/app_theme.dart';

const Color _greenBackground = Color(0xFFE2F4E5);
const Color _greenForeground = Color(0xFF167A38);
const Color _amberBackground = Color(0xFFFDE5CB);
const Color _amberForeground = Color(0xFF9A4A12);
const Color _blueBackground = Color(0xFFDCEDF3);
const Color _blueForeground = Color(0xFF1F6F99);
const Color _mutedBackground = Color(0x1417301F);

/// Pil kecil untuk jenis, transaksi, dan status listing.
class SeedExchangePill extends StatelessWidget {
  const SeedExchangePill({
    super.key,
    required this.label,
    required this.background,
    required this.foreground,
    this.dot = false,
  });

  final String label;
  final Color background;
  final Color foreground;
  final bool dot;

  factory SeedExchangePill.itemType(SeedExchange listing) {
    return SeedExchangePill(
      label: listing.itemTypeDisplay,
      background: AppColors.surface300,
      foreground: AppColors.inkMuted,
    );
  }

  factory SeedExchangePill.transaction(SeedExchange listing) {
    final giveaway = listing.transactionType == 'giveaway';
    return SeedExchangePill(
      label: listing.transactionTypeDisplay,
      background: giveaway ? _greenBackground : _amberBackground,
      foreground: giveaway ? _greenForeground : _amberForeground,
    );
  }

  factory SeedExchangePill.status(SeedExchange listing) {
    return SeedExchangePill(
      label: listing.statusDisplay,
      background: statusBackground(listing.status),
      foreground: statusForeground(listing.status),
      dot: true,
    );
  }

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

  static Color statusForeground(String status) {
    switch (status) {
      case 'available':
        return _greenForeground;
      case 'requested':
        return _amberForeground;
      case 'reserved':
        return _blueForeground;
      default:
        return AppColors.inkMuted;
    }
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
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
                color: foreground,
                shape: BoxShape.circle,
              ),
            ),
            const SizedBox(width: 5),
          ],
          Text(
            label,
            style: AppTheme.body(
              fontSize: 11.5,
              fontWeight: FontWeight.w700,
              color: foreground,
              height: 1.2,
            ),
          ),
        ],
      ),
    );
  }
}
