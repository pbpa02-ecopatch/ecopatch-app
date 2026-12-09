import 'package:flutter/material.dart';

import 'package:ecopatch_app/seed_exchange/widgets/seed_colors.dart';
import 'package:ecopatch_app/theme/app_theme.dart';

/// Banner oranye berisi pesan galat jaringan dan tombol "Coba lagi".
///
/// Dipakai di layar list dan layar detail ketika data lama masih bisa
/// ditampilkan, jadi galatnya tampil di atas konten, bukan menggantikannya.
class SeedErrorBanner extends StatelessWidget {
  const SeedErrorBanner({
    super.key,
    required this.message,
    required this.onRetry,
  });

  /// Pesan yang ditampilkan; biasanya dari `ApiException.message`.
  final String message;

  /// Dipanggil saat tombol "Coba lagi" ditekan.
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.fromLTRB(14, 10, 8, 10),
      decoration: BoxDecoration(
        color: SeedColors.warnBg,
        borderRadius: BorderRadius.circular(16),
      ),
      child: Row(
        children: [
          const Icon(
            Icons.wifi_off_outlined,
            size: 18,
            color: SeedColors.warn,
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              message,
              style: AppTheme.body(
                fontSize: 12.5,
                color: SeedColors.warn,
              ),
            ),
          ),
          TextButton(
            style: TextButton.styleFrom(foregroundColor: SeedColors.warn),
            onPressed: onRetry,
            child: const Text('Coba lagi'),
          ),
        ],
      ),
    );
  }
}
