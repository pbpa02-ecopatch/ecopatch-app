import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:provider/provider.dart';

import 'package:ecopatch_app/core/auth_provider.dart';
import 'package:ecopatch_app/screens/login_screen.dart';
import 'package:ecopatch_app/theme/app_colors.dart';
import 'package:ecopatch_app/theme/app_theme.dart';

/// Layar daftar. Akun baru langsung masuk, lalu layar menutup (`pop(true)`).
class RegisterScreen extends StatefulWidget {
  const RegisterScreen({super.key});

  @override
  State<RegisterScreen> createState() => _RegisterScreenState();
}

class _RegisterScreenState extends State<RegisterScreen> {
  final _formKey = GlobalKey<FormState>();
  final _username = TextEditingController();
  final _email = TextEditingController();
  final _password = TextEditingController();
  final _confirm = TextEditingController();
  bool _obscure = true;
  AuthResult? _error;

  @override
  void dispose() {
    _username.dispose();
    _email.dispose();
    _password.dispose();
    _confirm.dispose();
    super.dispose();
  }

  /// Error dari server untuk satu field, ditampilkan di bawah field itu.
  String? _server(String field) {
    final messages = _error?.fields[field];
    return messages == null || messages.isEmpty ? null : messages.join('\n');
  }

  /// Pesan umum hanya bila tidak ada error per field yang bisa ditunjuk.
  String? get _generalError {
    final error = _error;
    if (error == null || error.fields.isNotEmpty) return null;
    return error.message;
  }

  Future<void> _submit() async {
    final auth = context.read<AuthProvider>();
    if (auth.isBusy) return;
    setState(() => _error = null);
    if (!(_formKey.currentState?.validate() ?? false)) return;

    final result = await auth.register(
      username: _username.text,
      email: _email.text,
      password: _password.text,
    );
    if (!mounted) return;
    if (result.success) {
      Navigator.of(context).pop(true);
    } else {
      setState(() => _error = result);
    }
  }

  void _openLogin() {
    Navigator.of(context).pushReplacement(
      MaterialPageRoute<bool>(builder: (_) => const LoginScreen()),
    );
  }

  @override
  Widget build(BuildContext context) {
    final busy = context.watch<AuthProvider>().isBusy;

    return Scaffold(
      appBar: AppBar(title: const Text('Daftar')),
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
                'Mulai berkebun',
                textAlign: TextAlign.center,
                style: AppTheme.heading(fontSize: 24),
              ),
              const SizedBox(height: 24),
              TextFormField(
                key: const Key('register-username'),
                controller: _username,
                enabled: !busy,
                textInputAction: TextInputAction.next,
                decoration: InputDecoration(
                  labelText: 'Username',
                  errorText: _server('username'),
                ),
                validator: (value) => (value == null || value.trim().isEmpty)
                    ? 'Username wajib diisi.'
                    : null,
              ),
              const SizedBox(height: 16),
              TextFormField(
                key: const Key('register-email'),
                controller: _email,
                enabled: !busy,
                keyboardType: TextInputType.emailAddress,
                textInputAction: TextInputAction.next,
                decoration: InputDecoration(
                  labelText: 'Email',
                  helperText: 'Dipakai untuk reset password.',
                  errorText: _server('email'),
                ),
                validator: (value) {
                  final text = value?.trim() ?? '';
                  if (text.isEmpty) return 'Email wajib diisi.';
                  if (!text.contains('@')) return 'Format email belum benar.';
                  return null;
                },
              ),
              const SizedBox(height: 16),
              TextFormField(
                key: const Key('register-password'),
                controller: _password,
                enabled: !busy,
                obscureText: _obscure,
                textInputAction: TextInputAction.next,
                decoration: InputDecoration(
                  labelText: 'Password',
                  errorText: _server('password'),
                  suffixIcon: IconButton(
                    tooltip: _obscure ? 'Tampilkan password' : 'Sembunyikan password',
                    icon: Icon(_obscure ? Icons.visibility_outlined : Icons.visibility_off_outlined),
                    onPressed: () => setState(() => _obscure = !_obscure),
                  ),
                ),
                validator: (value) =>
                    (value == null || value.isEmpty) ? 'Password wajib diisi.' : null,
              ),
              const SizedBox(height: 16),
              TextFormField(
                key: const Key('register-confirm'),
                controller: _confirm,
                enabled: !busy,
                obscureText: _obscure,
                onFieldSubmitted: (_) => _submit(),
                decoration: const InputDecoration(labelText: 'Ulangi password'),
                validator: (value) =>
                    value != _password.text ? 'Password tidak sama.' : null,
              ),
              if (_generalError != null) ...[
                const SizedBox(height: 12),
                Text(
                  _generalError!,
                  key: const Key('register-error'),
                  style: AppTheme.body(color: AppColors.danger),
                ),
              ],
              const SizedBox(height: 24),
              FilledButton(
                key: const Key('register-submit'),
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
                    : const Text('Daftar'),
              ),
              const SizedBox(height: 8),
              TextButton(
                key: const Key('go-login'),
                onPressed: busy ? null : _openLogin,
                child: const Text('Sudah punya akun? Masuk'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
