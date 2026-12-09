import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:provider/provider.dart';

import 'package:ecopatch_app/core/auth_provider.dart';
import 'package:ecopatch_app/screens/login_screen.dart';
import 'package:ecopatch_app/theme/app_colors.dart';
import 'package:ecopatch_app/theme/app_theme.dart';
import 'package:ecopatch_app/widgets/city_chips.dart';
import 'package:ecopatch_app/widgets/google_auth_button.dart';

class _StepInfo {
  const _StepInfo({
    required this.petak,
    required this.skyTop,
    required this.skyBottom,
  });

  final String petak;
  final Color skyTop;
  final Color skyBottom;
}

/// Satu pertanyaan per langkah: nama → kota → akun.
const List<_StepInfo> _steps = [
  _StepInfo(
    petak: 'curious',
    skyTop: Color(0xFFFFD9A8),
    skyBottom: Color(0xFFFDEDC9),
  ),
  _StepInfo(
    petak: 'happy',
    skyTop: Color(0xFF9EDCF0),
    skyBottom: Color(0xFFE6F6F4),
  ),
  _StepInfo(
    petak: 'proud',
    skyTop: Color(0xFFFFB5A0),
    skyBottom: Color(0xFFFFE3B3),
  ),
];

const _finaleSky = _StepInfo(
  petak: 'cheer',
  skyTop: Color(0xFFBDEEC7),
  skyBottom: Color(0xFFFDEDC9),
);

enum _Phase { form, working, done }

enum _ProfileState { pending, saved, skipped, failed }

/// Layar daftar: tiga pertanyaan singkat lalu layar penutup.
///
/// Akun dibuat di langkah terakhir; nama dan kota yang sudah diisi langsung
/// disimpan sesudahnya. Nama dan kota boleh dilewati. Kontak (WhatsApp dan
/// Instagram) tidak ditanyakan di sini, tetapi saat dibutuhkan di Seed Exchange.
/// Petak menanggapi isian secara langsung, dan di layar penutup pengguna diajak
/// membuat kebun pertamanya. Layar menutup dengan `pop(true)`.
class RegisterScreen extends StatefulWidget {
  const RegisterScreen({super.key});

  @override
  State<RegisterScreen> createState() => _RegisterScreenState();
}

class _RegisterScreenState extends State<RegisterScreen>
    with SingleTickerProviderStateMixin {
  final _accountKey = GlobalKey<FormState>();
  final _firstName = TextEditingController();
  final _username = TextEditingController();
  final _email = TextEditingController();
  final _password = TextEditingController();
  final _confirm = TextEditingController();
  int _step = 0;
  bool _forward = true;
  late final AnimationController _confetti = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 2200),
  );
  _Phase _phase = _Phase.form;
  _ProfileState _profileState = _ProfileState.pending;
  String _city = '';
  bool _obscure = true;
  bool _accountCreated = false;
  AuthResult? _error;

  @override
  void initState() {
    super.initState();
    _password.addListener(_refresh);
    _confirm.addListener(_refresh);
  }

  void _refresh() => setState(() {});

  @override
  void dispose() {
    for (final c in [
      _firstName,
      _username,
      _email,
      _password,
      _confirm,
    ]) {
      c.dispose();
    }
    _confetti.dispose();
    super.dispose();
  }

  String get _name => _firstName.text.trim();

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

  void _goTo(int step) {
    HapticFeedback.selectionClick();
    setState(() {
      _forward = step > _step;
      _step = step;
      _error = null;
    });
  }

  void _back() {
    if (_step > 0) _goTo(_step - 1);
  }

  Map<String, String> _profile() => {
        if (_name.isNotEmpty) 'first_name': _name,
        if (_city.isNotEmpty) 'city': _city,
      };

  /// Syarat password yang sama dengan validator server, supaya pengguna tahu
  /// sebelum menekan tombol.
  bool get _longEnough => _password.text.length >= 8;
  bool get _notOnlyDigits =>
      _password.text.isNotEmpty && !RegExp(r'^\d+$').hasMatch(_password.text);
  bool get _matches =>
      _confirm.text.isNotEmpty && _confirm.text == _password.text;

  Future<void> _submit() async {
    final auth = context.read<AuthProvider>();
    if (auth.isBusy) return;
    if (!(_accountKey.currentState?.validate() ?? false)) return;
    if (!_longEnough || !_notOnlyDigits || !_matches) return;

    setState(() {
      _error = null;
      _phase = _Phase.working;
      _accountCreated = false;
      _profileState = _ProfileState.pending;
    });

    final result = await auth.register(
      username: _username.text,
      email: _email.text,
      password: _password.text,
    );
    if (!mounted) return;
    if (!result.success) {
      // Error akun (username dipakai, password lemah, dst.) ada di langkah akun.
      setState(() {
        _error = result;
        _phase = _Phase.form;
      });
      return;
    }

    setState(() => _accountCreated = true);
    final profile = _profile();
    if (profile.isEmpty) {
      setState(() {
        _profileState = _ProfileState.skipped;
        _phase = _Phase.done;
      });
      _celebrate();
      return;
    }
    final saved = await auth.updateProfile(profile);
    if (!mounted) return;
    setState(() {
      _profileState =
          saved.success ? _ProfileState.saved : _ProfileState.failed;
      _phase = _Phase.done;
    });
    _celebrate();
  }

  /// Hujan confetti dan getar saat akun jadi (dilewati bila animasi dimatikan).
  void _celebrate() {
    HapticFeedback.mediumImpact();
    if (!MediaQuery.disableAnimationsOf(context)) _confetti.forward(from: 0);
  }

  void _finish({required bool createPatch}) {
    final auth = context.read<AuthProvider>();
    if (createPatch) auth.requestMyPatchTab();
    Navigator.of(context).pop(true);
  }

  void _openLogin() {
    Navigator.of(context).pushReplacement(
      MaterialPageRoute<bool>(builder: (_) => const LoginScreen()),
    );
  }

  @override
  Widget build(BuildContext context) {
    final info = _phase == _Phase.form ? _steps[_step] : _finaleSky;

    return PopScope(
      // Saat akun sedang dibuat, jangan ditutup; setelah jadi, boleh keluar.
      canPop: _phase == _Phase.done || (_phase == _Phase.form && _step == 0),
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop && _phase == _Phase.form) _back();
      },
      child: Theme(
        data: _fieldTheme(Theme.of(context)),
        child: Scaffold(
          body: AnimatedContainer(
            duration: const Duration(milliseconds: 400),
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [info.skyTop, info.skyBottom],
              ),
            ),
            child: SafeArea(
              child: Center(
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 480),
                  child: switch (_phase) {
                    _Phase.form => _formView(info),
                    _ => _finaleView(),
                  },
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  /// Kolom isian putih membulat supaya terbaca di atas latar gradasi.
  ThemeData _fieldTheme(ThemeData base) {
    OutlineInputBorder border(Color color) => OutlineInputBorder(
          borderRadius: BorderRadius.circular(20),
          borderSide: BorderSide(color: color),
        );
    return base.copyWith(
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: AppColors.surface200,
        border: border(AppColors.border),
        enabledBorder: border(AppColors.border),
        focusedBorder: border(AppColors.sideActive),
        errorBorder: border(AppColors.danger),
        focusedErrorBorder: border(AppColors.danger),
        contentPadding:
            const EdgeInsets.symmetric(horizontal: 18, vertical: 16),
      ),
    );
  }

  // ---------------------------------------------------------------- form

  Widget _formView(_StepInfo info) {
    return Column(
      children: [
        _topBar(),
        Expanded(
          child: ListView(
            padding: const EdgeInsets.fromLTRB(24, 4, 24, 24),
            children: [
              _petak(info),
              const SizedBox(height: 12),
              // Langkah baru masuk dari arah geser; langkah lama keluar ke
              // arah sebaliknya.
              AnimatedSwitcher(
                duration: const Duration(milliseconds: 320),
                switchInCurve: Curves.easeOutCubic,
                switchOutCurve: Curves.easeInCubic,
                layoutBuilder: (current, previous) => Stack(
                  alignment: Alignment.topCenter,
                  children: [...previous, if (current != null) current],
                ),
                transitionBuilder: (child, animation) {
                  final entering = child.key == ValueKey(_step);
                  final dx = (entering == _forward) ? 0.18 : -0.18;
                  return FadeTransition(
                    opacity: animation,
                    child: SlideTransition(
                      position: Tween(
                        begin: Offset(entering ? dx : 0, 0),
                        end: Offset.zero,
                      ).animate(animation),
                      child: child,
                    ),
                  );
                },
                child: Column(
                  key: ValueKey(_step),
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: _stepContent(),
                ),
              ),
              if (_step == 0) ...[
                const SizedBox(height: 16),
                GoogleAuthButton(
                  label: 'Daftar dengan Google',
                  onSignedIn: () => Navigator.of(context).pop(true),
                ),
                const SizedBox(height: 4),
                TextButton(
                  key: const Key('go-login'),
                  onPressed: _openLogin,
                  child: const Text('Sudah punya akun? Masuk'),
                ),
              ],
            ],
          ),
        ),
      ],
    );
  }

  /// Apa yang Petak katakan, mengikuti isian pengguna saat itu.
  String get _petakSays {
    switch (_step) {
      case 0:
        return _name.isEmpty ? 'Hai! Aku Petak.' : 'Halo, $_name!';
      case 1:
        return _city.isEmpty ? 'Pilih kotamu, ya.' : '$_city? Keren!';
      default:
        if (_matches && _longEnough && _notOnlyDigits) {
          return 'Siap dibuat!';
        }
        return switch (_strength) {
          0 => 'Tinggal buat akunmu.',
          1 => 'Tambah panjang lagi.',
          2 => 'Hampir kuat.',
          _ => 'Mantap, kuat!',
        };
    }
  }

  /// Kekuatan 0 sampai 4 hanya sebagai isyarat; yang menentukan tetap server.
  int get _strength {
    final value = _password.text;
    if (value.isEmpty) return 0;
    var score = 0;
    if (value.length >= 8) score += 1;
    if (value.length >= 12) score += 1;
    if (RegExp(r'[A-Za-z]').hasMatch(value) && RegExp(r'\d').hasMatch(value)) {
      score += 1;
    }
    if (RegExp(r'[^A-Za-z0-9]').hasMatch(value) ||
        (RegExp(r'[a-z]').hasMatch(value) &&
            RegExp(r'[A-Z]').hasMatch(value))) {
      score += 1;
    }
    return score.clamp(1, 4);
  }

  Widget _petak(_StepInfo info) {
    return SizedBox(
      height: 120,
      child: Stack(
        alignment: Alignment.center,
        children: [
          ExcludeSemantics(
            child: AnimatedSwitcher(
              duration: const Duration(milliseconds: 300),
              transitionBuilder: (child, animation) =>
                  ScaleTransition(scale: animation, child: child),
              child: SvgPicture.asset(
                'assets/smart_care/petak_${info.petak}.svg',
                key: ValueKey('$_step-${info.petak}'),
                height: 104,
              ),
            ),
          ),
          Align(
            alignment: const Alignment(0.95, -0.9),
            child: AnimatedSwitcher(
              duration: const Duration(milliseconds: 200),
              transitionBuilder: (child, animation) => ScaleTransition(
                scale: animation,
                alignment: Alignment.bottomLeft,
                child: FadeTransition(opacity: animation, child: child),
              ),
              child: Container(
                key: ValueKey(_petakSays),
                constraints: const BoxConstraints(maxWidth: 150),
                padding:
                    const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                decoration: BoxDecoration(
                  color: AppColors.surface200,
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: AppColors.border),
                  boxShadow: AppTheme.cardShadow,
                ),
                child: Text(
                  _petakSays,
                  key: const Key('register-petak-says'),
                  textAlign: TextAlign.center,
                  style: AppTheme.body(
                    fontSize: 12.5,
                    fontWeight: FontWeight.w700,
                    height: 1.3,
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  List<Widget> _stepContent() {
    switch (_step) {
      case 0:
        return _nameStep();
      case 1:
        return _cityStep();
      default:
        return _accountStep();
    }
  }

  Widget _topBar() {
    return Padding(
      padding: const EdgeInsets.fromLTRB(8, 4, 24, 0),
      child: Row(
        children: [
          IconButton(
            key: const Key('register-back'),
            tooltip: 'Kembali',
            icon: const Icon(Icons.arrow_back_rounded),
            onPressed: () =>
                _step == 0 ? Navigator.of(context).maybePop() : _back(),
          ),
          Expanded(
            child: Row(
              children: [
                for (var i = 0; i < _steps.length; i++) ...[
                  if (i > 0) const SizedBox(width: 6),
                  Expanded(
                    child: AnimatedContainer(
                      duration: const Duration(milliseconds: 300),
                      height: 8,
                      decoration: BoxDecoration(
                        color: i <= _step
                            ? AppColors.sideActive
                            : AppColors.surface200,
                        borderRadius: BorderRadius.circular(99),
                      ),
                    ),
                  ),
                ],
              ],
            ),
          ),
          const SizedBox(width: 12),
          Text(
            '${_step + 1}/${_steps.length}',
            style: AppTheme.body(fontSize: 13, fontWeight: FontWeight.w700),
          ),
        ],
      ),
    );
  }

  /// Judul besar dengan satu kata kunci yang ditandai (pil mangga).
  Widget _title(String before, String accent, [String after = '']) {
    final style = AppTheme.heading(
        fontSize: 32, fontWeight: FontWeight.w800, height: 1.2);
    return Semantics(
      header: true,
      label: '$before$accent$after',
      child: ExcludeSemantics(
        child: Text.rich(
          TextSpan(
            style: style,
            children: [
              TextSpan(text: before),
              WidgetSpan(
                alignment: PlaceholderAlignment.baseline,
                baseline: TextBaseline.alphabetic,
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 10),
                  decoration: BoxDecoration(
                    color: AppColors.accentMango.withValues(alpha: 0.55),
                    borderRadius: BorderRadius.circular(14),
                  ),
                  child: Text(accent, style: style),
                ),
              ),
              TextSpan(text: after),
            ],
          ),
          textAlign: TextAlign.center,
        ),
      ),
    );
  }

  Widget _subtitle(String text) => Padding(
        padding: const EdgeInsets.only(top: 10, bottom: 22),
        child: Text(
          text,
          textAlign: TextAlign.center,
          style: AppTheme.body(fontSize: 14, color: AppColors.inkMuted),
        ),
      );

  Widget _nextButton({
    required String label,
    required VoidCallback onPressed,
    Key key = const Key('register-next'),
  }) =>
      FilledButton(key: key, onPressed: onPressed, child: Text(label));

  List<Widget> _nameStep() => [
        _title('Kita panggil kamu ', 'siapa', '?'),
        _subtitle('Nama panggilan saja cukup. Bisa diganti kapan pun.'),
        TextFormField(
          key: const Key('register-first-name'),
          controller: _firstName,
          maxLength: 30,
          autofocus: false,
          textCapitalization: TextCapitalization.words,
          textInputAction: TextInputAction.done,
          onChanged: (_) => setState(() {}),
          onFieldSubmitted: (_) => _goTo(1),
          decoration: InputDecoration(
            labelText: 'Nama panggilan',
            counterText: '',
            prefixIcon: const Icon(Icons.waving_hand_outlined),
            errorText: _server('first_name'),
          ),
        ),
        const SizedBox(height: 20),
        _nextButton(
          label: _name.isEmpty ? 'Lewati dulu' : 'Lanjut',
          onPressed: () => _goTo(1),
        ),
      ];

  List<Widget> _cityStep() => [
        _title(
          _name.isEmpty ? 'Kebunmu di ' : '$_name, kebunmu di ',
          'kota mana',
          '?',
        ),
        _subtitle('Dipakai untuk prakiraan cuaca di Smart Care.'),
        CityChips(
          value: _city,
          onChanged: (city) => setState(() => _city = city),
        ),
        const SizedBox(height: 24),
        _nextButton(
          label: _city.isEmpty ? 'Lewati dulu' : 'Lanjut',
          onPressed: () => _goTo(2),
        ),
      ];

  List<Widget> _accountStep() => [
        _title('Terakhir, ', 'amankan', ' akunmu'),
        _subtitle('Supaya kebun dan jurnalmu tersimpan dan bisa dibuka lagi.'),
        Form(
          key: _accountKey,
          child: Column(
            children: [
              TextFormField(
                key: const Key('register-username'),
                controller: _username,
                textInputAction: TextInputAction.next,
                autocorrect: false,
                decoration: InputDecoration(
                  labelText: 'Username',
                  prefixIcon: const Icon(Icons.person_outline_rounded),
                  errorText: _server('username'),
                ),
                validator: (value) => (value == null || value.trim().isEmpty)
                    ? 'Username wajib diisi.'
                    : null,
              ),
              const SizedBox(height: 14),
              TextFormField(
                key: const Key('register-email'),
                controller: _email,
                keyboardType: TextInputType.emailAddress,
                textInputAction: TextInputAction.next,
                decoration: InputDecoration(
                  labelText: 'Email',
                  helperText: 'Dipakai untuk reset password.',
                  prefixIcon: const Icon(Icons.mail_outline_rounded),
                  errorText: _server('email'),
                ),
                validator: (value) {
                  final text = value?.trim() ?? '';
                  if (text.isEmpty) return 'Email wajib diisi.';
                  if (!text.contains('@')) return 'Format email belum benar.';
                  return null;
                },
              ),
              const SizedBox(height: 14),
              TextFormField(
                key: const Key('register-password'),
                controller: _password,
                obscureText: _obscure,
                textInputAction: TextInputAction.next,
                decoration: InputDecoration(
                  labelText: 'Password',
                  prefixIcon: const Icon(Icons.lock_outline_rounded),
                  errorText: _server('password'),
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
              const SizedBox(height: 14),
              TextFormField(
                key: const Key('register-confirm'),
                controller: _confirm,
                obscureText: _obscure,
                onFieldSubmitted: (_) => _submit(),
                decoration: const InputDecoration(
                  labelText: 'Ulangi password',
                  prefixIcon: Icon(Icons.lock_reset_rounded),
                ),
                validator: (value) =>
                    value != _password.text ? 'Password tidak sama.' : null,
              ),
            ],
          ),
        ),
        const SizedBox(height: 14),
        _strengthMeter(),
        const SizedBox(height: 8),
        _check('Minimal 8 karakter', _longEnough),
        _check('Bukan hanya angka', _notOnlyDigits),
        _check('Kedua password sama', _matches),
        if (_generalError != null)
          Padding(
            padding: const EdgeInsets.only(top: 12),
            child: Text(
              _generalError!,
              key: const Key('register-error'),
              textAlign: TextAlign.center,
              style: AppTheme.body(color: AppColors.danger),
            ),
          ),
        const SizedBox(height: 20),
        _nextButton(
          key: const Key('register-submit'),
          label: 'Buat akun',
          onPressed: _submit,
        ),
      ];

  Widget _strengthMeter() {
    final level = _strength;
    const labels = ['', 'Lemah', 'Cukup', 'Kuat', 'Sangat kuat'];
    final color = [
      AppColors.border,
      AppColors.danger,
      AppColors.accentMango,
      AppColors.accentSky,
      AppColors.sideActive,
    ][level];
    return Semantics(
      label: level == 0
          ? 'Kekuatan password'
          : 'Kekuatan password: ${labels[level]}',
      child: Row(
        key: const Key('register-strength'),
        children: [
          for (var i = 1; i <= 4; i++) ...[
            if (i > 1) const SizedBox(width: 6),
            Expanded(
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 250),
                height: 6,
                decoration: BoxDecoration(
                  color: i <= level ? color : AppColors.surface200,
                  borderRadius: BorderRadius.circular(99),
                ),
              ),
            ),
          ],
          const SizedBox(width: 10),
          SizedBox(
            width: 72,
            child: Text(
              labels[level],
              style: AppTheme.body(
                fontSize: 12,
                fontWeight: FontWeight.w700,
                color: level == 0 ? AppColors.inkMuted : color,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _check(String label, bool ok) => Padding(
        padding: const EdgeInsets.symmetric(vertical: 2),
        child: Row(
          children: [
            Icon(
              ok ? Icons.check_circle_rounded : Icons.circle_outlined,
              size: 20,
              color: ok ? AppColors.sideActive : AppColors.inkMuted,
            ),
            const SizedBox(width: 8),
            Text(
              label,
              style: AppTheme.body(
                fontSize: 13,
                fontWeight: ok ? FontWeight.w700 : FontWeight.w400,
                color: ok ? AppColors.ink : AppColors.inkMuted,
              ),
            ),
          ],
        ),
      );

  // -------------------------------------------------------------- finale

  Widget _finaleView() => Stack(
        children: [
          Positioned.fill(child: _finaleContent()),
          if (_phase == _Phase.done)
            Positioned.fill(
              child: IgnorePointer(
                child: AnimatedBuilder(
                  animation: _confetti,
                  builder: (context, _) => _confetti.isAnimating
                      ? CustomPaint(
                          painter: _ConfettiPainter(progress: _confetti.value),
                        )
                      : const SizedBox.shrink(),
                ),
              ),
            ),
        ],
      );

  Widget _finaleContent() {
    final done = _phase == _Phase.done;
    final failed = _profileState == _ProfileState.failed;
    final title = done
        ? (_name.isEmpty ? 'Siap berkebun!' : 'Siap, $_name!')
        : 'Menyiapkan akunmu…';

    return ListView(
      padding: const EdgeInsets.fromLTRB(24, 32, 24, 24),
      children: [
        SizedBox(
          height: 150,
          child: ExcludeSemantics(
            child: AnimatedSwitcher(
              duration: const Duration(milliseconds: 350),
              transitionBuilder: (child, animation) =>
                  ScaleTransition(scale: animation, child: child),
              child: SvgPicture.asset(
                'assets/smart_care/petak_${done ? 'cheer' : 'curious'}.svg',
                key: ValueKey(done),
                height: 150,
              ),
            ),
          ),
        ),
        const SizedBox(height: 12),
        Text(
          title,
          key: const Key('register-finale-title'),
          textAlign: TextAlign.center,
          style: AppTheme.heading(fontSize: 32, fontWeight: FontWeight.w800),
        ),
        const SizedBox(height: 6),
        Text(
          done
              ? 'Akunmu sudah jadi. Tinggal satu langkah lagi.'
              : 'Sebentar ya, kami sedang menyiapkan semuanya.',
          textAlign: TextAlign.center,
          style: AppTheme.body(fontSize: 14, color: AppColors.inkMuted),
        ),
        const SizedBox(height: 20),
        Container(
          decoration: AppTheme.card(),
          padding: const EdgeInsets.fromLTRB(18, 14, 18, 14),
          child: Column(
            children: [
              _progressRow(
                'Membuat akunmu',
                _accountCreated ? _RowState.done : _RowState.working,
              ),
              _progressRow(
                switch (_profileState) {
                  _ProfileState.skipped => 'Profil bisa dilengkapi nanti',
                  _ProfileState.failed =>
                    'Profil belum tersimpan, lengkapi lewat Ubah profil',
                  _ => 'Menyimpan profilmu',
                },
                _profileState == _ProfileState.saved ||
                        _profileState == _ProfileState.skipped
                    ? _RowState.done
                    : failed
                        ? _RowState.warning
                        : (_accountCreated
                            ? _RowState.working
                            : _RowState.waiting),
              ),
              if (_city.isNotEmpty)
                _progressRow(
                  'Cuaca Smart Care untuk $_city',
                  done && !failed ? _RowState.done : _RowState.waiting,
                ),
            ],
          ),
        ),
        if (done) ...[
          const SizedBox(height: 24),
          Container(
            decoration: AppTheme.card(color: AppColors.brand300),
            padding: const EdgeInsets.all(18),
            child: Column(
              children: [
                Text(
                  'Yuk, buat kebun pertamamu',
                  textAlign: TextAlign.center,
                  style: AppTheme.heading(fontSize: 20),
                ),
                const SizedBox(height: 4),
                Text(
                  'Kebun adalah petak tempat tanamanmu tinggal. Kamu bisa '
                  'punya lebih dari satu.',
                  textAlign: TextAlign.center,
                  style: AppTheme.body(fontSize: 13, color: AppColors.inkMuted),
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),
          FilledButton(
            key: const Key('register-create-patch'),
            onPressed: () => _finish(createPatch: true),
            child: const Text('Buat kebun pertamaku'),
          ),
          const SizedBox(height: 4),
          TextButton(
            key: const Key('register-later'),
            onPressed: () => _finish(createPatch: false),
            child: const Text('Nanti saja'),
          ),
        ],
      ],
    );
  }

  Widget _progressRow(String label, _RowState state) {
    final Widget icon = switch (state) {
      _RowState.done => const Icon(Icons.check_circle_rounded,
          color: AppColors.sideActive, size: 22),
      _RowState.warning => const Icon(Icons.info_outline_rounded,
          color: AppColors.accentMango, size: 22),
      _RowState.working => const SizedBox(
          width: 20,
          height: 20,
          child: CircularProgressIndicator(strokeWidth: 2.5),
        ),
      _RowState.waiting =>
        const Icon(Icons.circle_outlined, color: AppColors.border, size: 22),
    };
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Row(
        children: [
          SizedBox(width: 24, height: 24, child: Center(child: icon)),
          const SizedBox(width: 12),
          Expanded(
            child: Text(
              label,
              style: AppTheme.body(
                fontSize: 14,
                fontWeight: state == _RowState.waiting
                    ? FontWeight.w400
                    : FontWeight.w700,
                color: state == _RowState.waiting
                    ? AppColors.inkMuted
                    : AppColors.ink,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

enum _RowState { waiting, working, done, warning }

/// Hujan confetti dari atas layar. Posisi dan warna partikel tetap (acak
/// berbenih), jadi geraknya hanya bergantung pada [progress].
class _ConfettiPainter extends CustomPainter {
  _ConfettiPainter({required this.progress}) {
    final random = math.Random(11);
    for (var i = 0; i < 44; i++) {
      _pieces.add(_Piece(
        x: random.nextDouble(),
        delay: random.nextDouble() * 0.35,
        drift: (random.nextDouble() - 0.5) * 0.25,
        spin: random.nextDouble() * 8 + 2,
        size: random.nextDouble() * 6 + 5,
        color: _colors[i % _colors.length],
      ));
    }
  }

  final double progress;
  final List<_Piece> _pieces = [];

  static const _colors = [
    AppColors.accentMango,
    AppColors.accentSky,
    AppColors.brand500,
    AppColors.danger,
    Color(0xFFFFD54F),
  ];

  @override
  void paint(Canvas canvas, Size size) {
    for (final piece in _pieces) {
      final t = ((progress - piece.delay) / (1 - piece.delay)).clamp(0.0, 1.0);
      if (t <= 0) continue;
      final y = -20 + (size.height * 0.85) * Curves.easeIn.transform(t);
      final x = size.width * (piece.x + piece.drift * t) +
          math.sin(t * 9 + piece.spin) * 12;
      canvas.save();
      canvas.translate(x, y);
      canvas.rotate(t * piece.spin);
      canvas.drawRRect(
        RRect.fromRectAndRadius(
          Rect.fromCenter(
              center: Offset.zero,
              width: piece.size,
              height: piece.size * 0.55),
          const Radius.circular(2),
        ),
        Paint()..color = piece.color.withValues(alpha: 1 - t * t * t),
      );
      canvas.restore();
    }
  }

  @override
  bool shouldRepaint(_ConfettiPainter old) => old.progress != progress;
}

class _Piece {
  const _Piece({
    required this.x,
    required this.delay,
    required this.drift,
    required this.spin,
    required this.size,
    required this.color,
  });

  final double x;
  final double delay;
  final double drift;
  final double spin;
  final double size;
  final Color color;
}
