import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:provider/provider.dart';
import 'package:url_launcher/url_launcher.dart';

import 'package:ecopatch_app/core/auth_provider.dart';
import 'package:ecopatch_app/core/config.dart';
import 'package:ecopatch_app/screens/register_screen.dart';
import 'package:ecopatch_app/theme/app_colors.dart';
import 'package:ecopatch_app/theme/app_theme.dart';
import 'package:ecopatch_app/widgets/google_auth_button.dart';

/// Layar masuk. Menutup dirinya (`pop(true)`) setelah berhasil masuk.
class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key, this.openResetPage});

  final Future<bool> Function(Uri)? openResetPage;

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final _formKey = GlobalKey<FormState>();
  final _username = TextEditingController();
  final _password = TextEditingController();
  bool _obscure = true;
  AuthResult? _error;

  @override
  void dispose() {
    _username.dispose();
    _password.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    final auth = context.read<AuthProvider>();
    if (auth.isBusy) return;
    if (!(_formKey.currentState?.validate() ?? false)) return;

    setState(() => _error = null);
    final result = await auth.login(_username.text, _password.text);
    if (!mounted) return;
    if (result.success) {
      Navigator.of(context).pop(true);
    } else {
      setState(() => _error = result);
    }
  }

  Future<void> _openPasswordReset() async {
    final uri = Uri.parse('$ecoPatchWebUrl/lupa-password/');
    try {
      final opened = await (widget.openResetPage?.call(uri) ??
          launchUrl(uri, mode: LaunchMode.externalApplication));
      if (opened) return;
    } catch (_) {
      // Tampilkan pesan jika browser tidak tersedia.
    }
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Halaman lupa password belum bisa dibuka.')),
    );
  }

  void _openRegister() {
    Navigator.of(context).pushReplacement(
      MaterialPageRoute<bool>(builder: (_) => const RegisterScreen()),
    );
  }

  @override
  Widget build(BuildContext context) {
    final busy = context.watch<AuthProvider>().isBusy;

    return Scaffold(
      appBar: AppBar(title: const Text('Masuk')),
      body: SafeArea(
        child: Form(
          key: _formKey,
          child: ListView(
            padding: const EdgeInsets.fromLTRB(24, 24, 24, 32),
            children: [
              Center(
                child: SvgPicture.asset('assets/images/logo.svg', height: 64),
              ),
              const SizedBox(height: 16),
              Text(
                'Selamat datang kembali',
                textAlign: TextAlign.center,
                style: AppTheme.heading(fontSize: 24),
              ),
              Text(
                'Masuk untuk mengelola kebun dan tugas perawatanmu.',
                textAlign: TextAlign.center,
                style: AppTheme.body(color: AppColors.inkMuted),
              ),
              const SizedBox(height: 24),
              TextFormField(
                key: const Key('login-username'),
                controller: _username,
                enabled: !busy,
                autofillHints: const [AutofillHints.username],
                textInputAction: TextInputAction.next,
                decoration: const InputDecoration(labelText: 'Username'),
                validator: (value) => (value == null || value.trim().isEmpty)
                    ? 'Username wajib diisi.'
                    : null,
              ),
              const SizedBox(height: 16),
              TextFormField(
                key: const Key('login-password'),
                controller: _password,
                enabled: !busy,
                obscureText: _obscure,
                autofillHints: const [AutofillHints.password],
                onFieldSubmitted: (_) => _submit(),
                decoration: InputDecoration(
                  labelText: 'Password',
                  suffixIcon: IconButton(
                    tooltip: _obscure
                        ? 'Tampilkan password'
                        : 'Sembunyikan password',
                    icon: Icon(_obscure
                        ? Icons.visibility_outlined
                        : Icons.visibility_off_outlined),
                    onPressed: () => setState(() => _obscure = !_obscure),
                  ),
                ),
                validator: (value) => (value == null || value.isEmpty)
                    ? 'Password wajib diisi.'
                    : null,
              ),
              Align(
                alignment: Alignment.centerRight,
                child: TextButton(
                  onPressed: busy ? null : _openPasswordReset,
                  child: const Text('Lupa password?'),
                ),
              ),
              if (_error != null) ...[
                const SizedBox(height: 12),
                Semantics(
                  liveRegion: true,
                  child: Text(
                    _error!.message!,
                    key: const Key('login-error'),
                    style: AppTheme.body(
                      color: Theme.of(context).brightness == Brightness.dark
                          ? Theme.of(context).colorScheme.error
                          : const Color(0xFFA32929),
                    ),
                  ),
                ),
              ],
              const SizedBox(height: 24),
              FilledButton(
                key: const Key('login-submit'),
                onPressed: busy ? null : _submit,
                child: busy
                    ? const SizedBox(
                        width: 20,
                        height: 20,
                        child: CircularProgressIndicator(
                          strokeWidth: 2.5,
                          color: Colors.white,
                        ),
                      )
                    : const Text('Masuk'),
              ),
              const SizedBox(height: 12),
              GoogleAuthButton(
                onSignedIn: () => Navigator.of(context).pop(true),
              ),
              const SizedBox(height: 8),
              TextButton(
                key: const Key('go-register'),
                onPressed: busy ? null : _openRegister,
                child: const Text('Belum punya akun? Daftar'),
              ),
              TextButton(
                key: const Key('continue-guest'),
                onPressed: busy ? null : () => Navigator.of(context).pop(false),
                child: const Text('Lanjut sebagai tamu'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
