import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import 'package:ecopatch_app/core/auth_provider.dart';
import 'package:ecopatch_app/theme/app_colors.dart';
import 'package:ecopatch_app/theme/app_theme.dart';

/// Tombol "Lanjut dengan Google" beserta pemisah "atau".
///
/// Tidak menampilkan apa pun bila Google belum dikonfigurasi. Setelah berhasil
/// masuk, [onSignedIn] dipanggil (biasanya menutup layar). Bila pengguna
/// membatalkan, tidak terjadi apa-apa.
class GoogleAuthButton extends StatefulWidget {
  const GoogleAuthButton({
    super.key,
    required this.onSignedIn,
    this.label = 'Lanjut dengan Google',
    this.dividerBelow = false,
  });

  final VoidCallback onSignedIn;
  final String label;

  /// Pemisah "atau" di bawah tombol (tombol di atas pilihan lain) dan bukan
  /// di atasnya.
  final bool dividerBelow;

  @override
  State<GoogleAuthButton> createState() => _GoogleAuthButtonState();
}

class _GoogleAuthButtonState extends State<GoogleAuthButton> {
  String? _error;

  Future<void> _press() async {
    final auth = context.read<AuthProvider>();
    if (auth.isBusy) return;
    setState(() => _error = null);
    final result = await auth.loginWithGoogle();
    if (!mounted || result.cancelled) return;
    if (result.success) {
      widget.onSignedIn();
    } else {
      setState(() => _error = result.message);
    }
  }

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthProvider?>();
    if (auth == null || !auth.googleAvailable) return const SizedBox.shrink();

    final divider = Row(
      children: [
        const Expanded(child: Divider()),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 12),
          child: Text(
            'atau',
            style: AppTheme.body(fontSize: 13, color: AppColors.inkMuted),
          ),
        ),
        const Expanded(child: Divider()),
      ],
    );

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (!widget.dividerBelow) ...[divider, const SizedBox(height: 12)],
        OutlinedButton.icon(
          key: const Key('google-auth'),
          style: OutlinedButton.styleFrom(
            backgroundColor: AppColors.surface200,
          ),
          onPressed: auth.isBusy ? null : _press,
          icon: Container(
            width: 24,
            height: 24,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              border: Border.all(color: AppColors.border),
            ),
            child: Text(
              'G',
              style: AppTheme.body(
                fontSize: 14,
                fontWeight: FontWeight.w800,
                color: const Color(0xFF4285F4),
                height: 1,
              ),
            ),
          ),
          label: Text(widget.label),
        ),
        if (_error != null)
          Padding(
            padding: const EdgeInsets.only(top: 8),
            child: Text(
              _error!,
              key: const Key('google-auth-error'),
              textAlign: TextAlign.center,
              style: AppTheme.body(fontSize: 13, color: AppColors.danger),
            ),
          ),
        if (widget.dividerBelow) ...[
          const SizedBox(height: 4),
          divider,
          const SizedBox(height: 8)
        ],
      ],
    );
  }
}
