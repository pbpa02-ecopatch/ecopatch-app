import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:provider/provider.dart';

import 'package:ecopatch_app/core/auth_provider.dart';
import 'package:ecopatch_app/theme/app_colors.dart';
import 'package:ecopatch_app/theme/app_theme.dart';
import 'package:ecopatch_app/widgets/city_chips.dart';

/// Satu pertanyaan untuk pengguna yang baru masuk dengan Google: kota.
///
/// Nama sudah diberi Google, jadi hanya kota yang ditanyakan (dipakai untuk
/// cuaca Smart Care). Setelah disimpan atau dilewati, pengguna diarahkan ke tab
/// EcoPatch-ku untuk membuat kebun pertamanya.
class CityPromptScreen extends StatefulWidget {
  const CityPromptScreen({super.key});

  @override
  State<CityPromptScreen> createState() => _CityPromptScreenState();
}

class _CityPromptScreenState extends State<CityPromptScreen> {
  String _city = '';
  String? _error;

  Future<void> _save() async {
    final auth = context.read<AuthProvider>();
    if (auth.isBusy || _city.isEmpty) return;
    setState(() => _error = null);
    final result = await auth.updateProfile({'city': _city});
    if (!mounted) return;
    if (result.success) {
      _done();
    } else {
      setState(() => _error = result.message ?? 'Kota belum tersimpan.');
    }
  }

  void _done() {
    final auth = context.read<AuthProvider>();
    auth.requestMyPatchTab();
    auth.dismissCityPrompt();
  }

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthProvider>();
    final busy = auth.isBusy;
    final user = auth.user;
    final name = (user?.firstName.isNotEmpty ?? false)
        ? user!.firstName
        : (user?.displayName ?? '');

    return Scaffold(
      body: DecoratedBox(
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [Color(0xFF9EDCF0), Color(0xFFE6F6F4)],
          ),
        ),
        child: SafeArea(
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 480),
              child: ListView(
                padding: const EdgeInsets.fromLTRB(24, 32, 24, 24),
                children: [
                  ExcludeSemantics(
                    child: SvgPicture.asset(
                      'assets/smart_care/petak_happy.svg',
                      height: 120,
                    ),
                  ),
                  const SizedBox(height: 12),
                  Text(
                    name.isEmpty ? 'Selamat datang!' : 'Selamat datang, $name!',
                    key: const Key('city-prompt-title'),
                    textAlign: TextAlign.center,
                    style: AppTheme.heading(
                        fontSize: 28, fontWeight: FontWeight.w800),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    'Satu pertanyaan saja: kebunmu di kota mana? '
                    'Dipakai untuk prakiraan cuaca di Smart Care.',
                    textAlign: TextAlign.center,
                    style:
                        AppTheme.body(fontSize: 14, color: AppColors.inkMuted),
                  ),
                  const SizedBox(height: 22),
                  CityChips(
                    value: _city,
                    enabled: !busy,
                    onChanged: (city) => setState(() => _city = city),
                  ),
                  if (_error != null)
                    Padding(
                      padding: const EdgeInsets.only(top: 12),
                      child: Text(
                        _error!,
                        key: const Key('city-prompt-error'),
                        textAlign: TextAlign.center,
                        style: AppTheme.body(color: AppColors.danger),
                      ),
                    ),
                  const SizedBox(height: 24),
                  FilledButton(
                    key: const Key('city-prompt-save'),
                    onPressed: busy || _city.isEmpty ? null : _save,
                    child: busy
                        ? const SizedBox(
                            width: 20,
                            height: 20,
                            child: CircularProgressIndicator(
                              strokeWidth: 2.5,
                              color: Colors.white,
                            ),
                          )
                        : const Text('Simpan dan mulai'),
                  ),
                  TextButton(
                    key: const Key('city-prompt-skip'),
                    onPressed: busy ? null : _done,
                    child: const Text('Lewati dulu'),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
