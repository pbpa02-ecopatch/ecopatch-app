import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import 'package:ecopatch_app/core/auth_provider.dart';
import 'package:ecopatch_app/theme/app_colors.dart';
import 'package:ecopatch_app/theme/app_theme.dart';

/// Kota yang didukung server (`CITY_CHOICES` di `main/models.py` repo Django).
const List<String> profileCities = [
  'Jakarta',
  'Bogor',
  'Depok',
  'Tangerang',
  'Bekasi',
  'Bandung',
  'Semarang',
  'Yogyakarta',
  'Surabaya',
  'Malang',
  'Medan',
  'Makassar',
];

/// Layar ubah profil: nama, email, kota, deskripsi, WhatsApp, dan Instagram.
///
/// Kota dipakai server untuk cuaca Smart Care dan terisi otomatis di listing
/// Seed Exchange. Hanya field yang berubah yang dikirim, jadi akun tanpa email
/// (misalnya dari Google) tetap bisa mengganti kota. Menutup dirinya dengan
/// `pop(true)` setelah tersimpan.
class ProfileScreen extends StatefulWidget {
  const ProfileScreen({super.key});

  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen> {
  final _formKey = GlobalKey<FormState>();
  late final AuthUser _initial;
  late final TextEditingController _firstName;
  late final TextEditingController _lastName;
  late final TextEditingController _email;
  late final TextEditingController _bio;
  late final TextEditingController _whatsapp;
  late final TextEditingController _instagram;
  late String _city;
  AuthResult? _error;

  @override
  void initState() {
    super.initState();
    final user = context.read<AuthProvider>().user!;
    _initial = user;
    _firstName = TextEditingController(text: user.firstName);
    _lastName = TextEditingController(text: user.lastName);
    _email = TextEditingController(text: user.email);
    _bio = TextEditingController(text: user.bio);
    _whatsapp = TextEditingController(text: user.whatsapp);
    _instagram = TextEditingController(text: user.instagram);
    _city = user.city;
  }

  @override
  void dispose() {
    _firstName.dispose();
    _lastName.dispose();
    _email.dispose();
    _bio.dispose();
    _whatsapp.dispose();
    _instagram.dispose();
    super.dispose();
  }

  /// Hanya field yang berbeda dari data saat layar dibuka.
  Map<String, String> _changes() => {
        if (_firstName.text.trim() != _initial.firstName)
          'first_name': _firstName.text.trim(),
        if (_lastName.text.trim() != _initial.lastName)
          'last_name': _lastName.text.trim(),
        if (_email.text.trim() != _initial.email) 'email': _email.text.trim(),
        if (_city != _initial.city) 'city': _city,
        if (_bio.text.trim() != _initial.bio) 'bio': _bio.text.trim(),
        if (_whatsapp.text.trim() != _initial.whatsapp)
          'whatsapp': _whatsapp.text.trim(),
        if (_instagram.text.trim() != _initial.instagram)
          'instagram': _instagram.text.trim(),
      };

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

  Future<void> _save() async {
    final auth = context.read<AuthProvider>();
    if (auth.isBusy) return;
    setState(() => _error = null);
    if (!(_formKey.currentState?.validate() ?? false)) return;

    final changes = _changes();
    if (changes.isEmpty) {
      Navigator.of(context).pop(false);
      return;
    }

    final result = await auth.updateProfile(changes);
    if (!mounted) return;
    if (result.success) {
      Navigator.of(context).pop(true);
    } else {
      setState(() => _error = result);
    }
  }

  @override
  Widget build(BuildContext context) {
    final busy = context.watch<AuthProvider>().isBusy;
    // Kota di luar daftar (misalnya diubah dari situs) tetap ditampilkan.
    final cities = [
      if (_city.isNotEmpty && !profileCities.contains(_city)) _city,
      ...profileCities,
    ];

    return Scaffold(
      appBar: AppBar(title: const Text('Ubah profil')),
      body: SafeArea(
        child: Form(
          key: _formKey,
          child: ListView(
            padding: const EdgeInsets.fromLTRB(20, 20, 20, 32),
            children: [
              Text(
                '@${_initial.username}',
                style: AppTheme.body(
                  fontWeight: FontWeight.w700,
                  color: AppColors.inkMuted,
                ),
              ),
              const SizedBox(height: 12),
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(
                    child: TextFormField(
                      key: const Key('profile-first-name'),
                      controller: _firstName,
                      enabled: !busy,
                      maxLength: 30,
                      textInputAction: TextInputAction.next,
                      decoration: InputDecoration(
                        labelText: 'Nama depan',
                        counterText: '',
                        errorText: _server('first_name'),
                      ),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: TextFormField(
                      key: const Key('profile-last-name'),
                      controller: _lastName,
                      enabled: !busy,
                      maxLength: 30,
                      textInputAction: TextInputAction.next,
                      decoration: InputDecoration(
                        labelText: 'Nama belakang',
                        counterText: '',
                        errorText: _server('last_name'),
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 16),
              TextFormField(
                key: const Key('profile-email'),
                controller: _email,
                enabled: !busy,
                keyboardType: TextInputType.emailAddress,
                textInputAction: TextInputAction.next,
                decoration: InputDecoration(
                  labelText: 'Email',
                  errorText: _server('email'),
                ),
                // Kosong boleh selama tidak diubah (akun Google tanpa email).
                validator: (value) {
                  final text = value?.trim() ?? '';
                  if (text == _initial.email) return null;
                  if (text.isEmpty) return 'Email wajib diisi.';
                  if (!text.contains('@')) return 'Format email belum benar.';
                  return null;
                },
              ),
              const SizedBox(height: 16),
              DropdownButtonFormField<String>(
                key: const Key('profile-city'),
                initialValue: _city,
                isExpanded: true,
                decoration: InputDecoration(
                  labelText: 'Kota tempat tinggal',
                  helperText: 'Dipakai untuk cuaca di Smart Care.',
                  errorText: _server('city'),
                ),
                items: [
                  const DropdownMenuItem(value: '', child: Text('Belum dipilih')),
                  for (final city in cities)
                    DropdownMenuItem(value: city, child: Text(city)),
                ],
                onChanged: busy
                    ? null
                    : (value) => setState(() => _city = value ?? ''),
              ),
              const SizedBox(height: 16),
              TextFormField(
                key: const Key('profile-bio'),
                controller: _bio,
                enabled: !busy,
                minLines: 2,
                maxLines: 4,
                maxLength: 300,
                decoration: InputDecoration(
                  labelText: 'Deskripsi',
                  errorText: _server('bio'),
                ),
              ),
              const SizedBox(height: 8),
              TextFormField(
                key: const Key('profile-whatsapp'),
                controller: _whatsapp,
                enabled: !busy,
                keyboardType: TextInputType.phone,
                textInputAction: TextInputAction.next,
                decoration: InputDecoration(
                  labelText: 'WhatsApp',
                  helperText: 'Boleh 0812... atau +62 812... Dirapikan otomatis.',
                  errorText: _server('whatsapp'),
                ),
              ),
              const SizedBox(height: 16),
              TextFormField(
                key: const Key('profile-instagram'),
                controller: _instagram,
                enabled: !busy,
                autocorrect: false,
                decoration: InputDecoration(
                  labelText: 'Instagram',
                  helperText: 'Cukup username-nya, tanpa tautan.',
                  errorText: _server('instagram'),
                ),
              ),
              if (_generalError != null) ...[
                const SizedBox(height: 12),
                Text(
                  _generalError!,
                  key: const Key('profile-error'),
                  style: AppTheme.body(color: AppColors.danger),
                ),
              ],
              const SizedBox(height: 24),
              FilledButton(
                key: const Key('profile-save'),
                onPressed: busy ? null : _save,
                child: busy
                    ? const SizedBox(
                        width: 20,
                        height: 20,
                        child: CircularProgressIndicator(
                          strokeWidth: 2.5,
                          color: Colors.white,
                        ),
                      )
                    : const Text('Simpan'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
