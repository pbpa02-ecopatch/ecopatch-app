import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import 'package:ecopatch_app/core/auth_provider.dart';
import 'package:ecopatch_app/screens/login_screen.dart';
import 'package:ecopatch_app/screens/profile_screen.dart';
import 'package:ecopatch_app/theme/app_colors.dart';
import 'package:ecopatch_app/theme/app_theme.dart';

/// Tombol akun di bar atas: "Masuk" untuk tamu, avatar (dengan menu akun dan
/// keluar) untuk pengguna yang sudah masuk.
///
/// Tidak menampilkan apa pun bila [AuthProvider] tidak ada di pohon widget,
/// misalnya pada test yang hanya menguji navigasi.
class AccountButton extends StatelessWidget {
  const AccountButton({super.key});

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthProvider?>();
    if (auth == null) return const SizedBox.shrink();

    switch (auth.status) {
      case AuthStatus.unknown:
        return const SizedBox(
          width: 24,
          height: 24,
          child: CircularProgressIndicator(strokeWidth: 2.5),
        );
      case AuthStatus.guest:
        return FilledButton.tonalIcon(
          key: const Key('account-login'),
          onPressed: () => Navigator.of(context).push<bool>(
            MaterialPageRoute(builder: (_) => const LoginScreen()),
          ),
          style: FilledButton.styleFrom(
            minimumSize: const Size(0, 36),
            padding: const EdgeInsets.symmetric(horizontal: 14),
            tapTargetSize: MaterialTapTargetSize.shrinkWrap,
            visualDensity: VisualDensity.compact,
            backgroundColor: AppColors.brand300,
            foregroundColor: AppColors.sideActiveEdge,
            textStyle: AppTheme.body(fontSize: 14, fontWeight: FontWeight.w700),
          ),
          icon: const Icon(Icons.person_outline, size: 18),
          label: const Text('Masuk'),
        );
      case AuthStatus.authenticated:
        final name = auth.user?.displayName ?? '';
        return InkResponse(
          key: const Key('account-avatar'),
          radius: 24,
          onTap: () => _openSheet(context),
          child: Container(
            padding: const EdgeInsets.all(2),
            decoration: const BoxDecoration(
              shape: BoxShape.circle,
              color: AppColors.brand300,
            ),
            child: CircleAvatar(
              radius: 16,
              backgroundColor: AppColors.brand600,
              child: Text(
                name.isEmpty ? '?' : name.characters.first.toUpperCase(),
                style: AppTheme.body(
                  fontSize: 15,
                  fontWeight: FontWeight.w700,
                  color: Colors.white,
                  height: 1.2,
                ),
              ),
            ),
          ),
        );
    }
  }

  void _openSheet(BuildContext context) {
    showModalBottomSheet<void>(
      context: context,
      backgroundColor: AppColors.surface200,
      showDragHandle: true,
      builder: (sheetContext) => const _AccountSheet(),
    );
  }
}

class _AccountSheet extends StatelessWidget {
  const _AccountSheet();

  Future<void> _logout(BuildContext context) async {
    final auth = context.read<AuthProvider>();
    final navigator = Navigator.of(context);
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Keluar dari akun?'),
        content: const Text('Kamu bisa masuk lagi kapan saja.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: const Text('Batal'),
          ),
          TextButton(
            key: const Key('confirm-logout'),
            onPressed: () => Navigator.of(dialogContext).pop(true),
            style: TextButton.styleFrom(foregroundColor: AppColors.danger),
            child: const Text('Keluar'),
          ),
        ],
      ),
    );
    if (confirmed != true) return;
    await auth.logout();
    if (navigator.canPop()) navigator.pop();
  }

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthProvider>();
    final user = auth.user;

    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(24, 0, 24, 20),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(user?.displayName ?? '',
                style: AppTheme.heading(fontSize: 22)),
            if (user != null && user.displayName != user.username)
              Text(
                '@${user.username}',
                style: AppTheme.body(color: AppColors.inkMuted),
              ),
            if (user != null && user.email.isNotEmpty)
              Text(user.email, style: AppTheme.body(color: AppColors.inkMuted)),
            if (user != null && user.city.isNotEmpty) ...[
              const SizedBox(height: 4),
              Row(
                children: [
                  const Icon(Icons.location_on_outlined,
                      size: 16, color: AppColors.inkMuted),
                  const SizedBox(width: 4),
                  Text(user.city,
                      style: AppTheme.body(color: AppColors.inkMuted)),
                ],
              ),
            ],
            const SizedBox(height: 20),
            SizedBox(
              width: double.infinity,
              child: FilledButton.tonalIcon(
                key: const Key('edit-profile'),
                onPressed: () {
                  final navigator = Navigator.of(context);
                  navigator.pop(); // tutup menu akun
                  navigator.push<bool>(
                    MaterialPageRoute(builder: (_) => const ProfileScreen()),
                  );
                },
                style: FilledButton.styleFrom(
                  backgroundColor: AppColors.brand300,
                  foregroundColor: AppColors.sideActiveEdge,
                ),
                icon: const Icon(Icons.edit_outlined, size: 18),
                label: const Text('Ubah profil'),
              ),
            ),
            const SizedBox(height: 8),
            SizedBox(
              width: double.infinity,
              child: OutlinedButton.icon(
                key: const Key('logout'),
                onPressed: auth.isBusy ? null : () => _logout(context),
                icon: const Icon(Icons.logout, size: 18),
                label: const Text('Keluar'),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
