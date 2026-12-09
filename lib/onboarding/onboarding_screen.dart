import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_svg/flutter_svg.dart';

import 'package:ecopatch_app/smart_care/widgets/care_art.dart';
import 'package:ecopatch_app/theme/app_colors.dart';
import 'package:ecopatch_app/theme/app_icons.dart';
import 'package:ecopatch_app/theme/app_theme.dart';
import 'package:ecopatch_app/widgets/google_auth_button.dart';
import 'package:ecopatch_app/widgets/module_icon.dart';

/// Onboarding empat langkah, satu fokus per layar: Petak berganti ekspresi dan
/// bicara lewat balon, satu kartu mini memperlihatkan modul yang dibahas, dan
/// langkah terakhir langsung menjadi pintu masuk.
class OnboardingScreen extends StatefulWidget {
  const OnboardingScreen({
    super.key,
    required this.onRegister,
    required this.onLogin,
    required this.onGuest,
    required this.onGoogleSignedIn,
  });

  final VoidCallback onRegister;
  final VoidCallback onLogin;
  final VoidCallback onGuest;
  final VoidCallback onGoogleSignedIn;

  @override
  State<OnboardingScreen> createState() => _OnboardingScreenState();
}

class _Beat {
  const _Beat({
    required this.mood,
    required this.says,
    required this.opening,
    required this.emphasis,
    required this.body,
    this.module,
    this.cardTitle = '',
    this.cardSubtitle = '',
    this.cardDone = false,
  });

  final PetakMood mood;
  final String says;
  final String opening;
  final String emphasis;
  final String body;
  final EcoModule? module;
  final String cardTitle;
  final String cardSubtitle;
  final bool cardDone;
}

class _OnboardingScreenState extends State<OnboardingScreen> {
  static const _beats = [
    _Beat(
      mood: PetakMood.happy,
      says: 'Hai! Aku Petak.',
      opening: 'Berkebun jadi ',
      emphasis: 'mudah.',
      body:
          'Aku temani kamu merawat tanaman di rumah, selangkah demi selangkah.',
    ),
    _Beat(
      mood: PetakMood.curious,
      says: 'Tanaman apa, ya?',
      opening: 'Temukan yang ',
      emphasis: 'pas.',
      body: 'Pilih tanaman yang cocok dengan cahaya dan ruang di rumahmu.',
      module: EcoModule.plantLibrary,
      cardTitle: 'Aglaonema',
      cardSubtitle: 'Teduh · Mudah',
    ),
    _Beat(
      mood: PetakMood.cheer,
      says: 'Waktunya siram!',
      opening: 'Rawat tepat ',
      emphasis: 'waktu.',
      body:
          'Jadwal siram dan pupuk mengikuti cuaca kotamu, lalu dicatat di jurnal.',
      module: EcoModule.smartCare,
      cardTitle: 'Siram hari ini',
      cardSubtitle: 'Selesai',
      cardDone: true,
    ),
    _Beat(
      mood: PetakMood.proud,
      says: 'Panen berhasil!',
      opening: 'Panen, lalu ',
      emphasis: 'bagi.',
      body: 'Bibit sisa bisa tumbuh di balkon tetangga lewat Seed Exchange.',
      module: EcoModule.seedExchange,
      cardTitle: 'Bibit cabai',
      cardSubtitle: 'Depok · Gratis',
    ),
  ];

  int _stage = 0;

  bool get _last => _stage == _beats.length - 1;
  bool get _reduceMotion => MediaQuery.disableAnimationsOf(context);
  Duration get _fast =>
      _reduceMotion ? Duration.zero : const Duration(milliseconds: 380);

  void _next() {
    if (_last) return;
    HapticFeedback.selectionClick();
    setState(() => _stage++);
  }

  void _back() {
    if (_stage == 0) return;
    setState(() => _stage--);
  }

  void _skip() => setState(() => _stage = _beats.length - 1);

  @override
  Widget build(BuildContext context) {
    final beat = _beats[_stage];
    final t = _stage / (_beats.length - 1);
    return Scaffold(
      body: AnimatedContainer(
        duration: _fast,
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [
              Color.lerp(const Color(0xFFFFD9A8), const Color(0xFFCDEFD6), t)!,
              Color.lerp(AppColors.surface100, const Color(0xFFEAF9EE), t)!,
            ],
          ),
        ),
        child: SafeArea(
          child: CustomScrollView(
            slivers: [
              SliverFillRemaining(
                hasScrollBody: false,
                child: Center(
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 440),
                    child: Padding(
                      padding: const EdgeInsets.fromLTRB(22, 6, 22, 22),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          _topBar(),
                          const SizedBox(height: 8),
                          Expanded(
                            child: Center(
                              child: SingleChildScrollView(
                                child: _content(beat),
                              ),
                            ),
                          ),
                          AnimatedSize(
                            duration: _fast,
                            curve: Curves.easeOutCubic,
                            alignment: Alignment.topCenter,
                            child: _last ? _entry() : _nextButton(),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _topBar() {
    return SizedBox(
      height: 48,
      child: Row(
        children: [
          SizedBox(
            width: 40,
            child: _stage == 0
                ? SvgPicture.asset('assets/images/logo.svg', height: 28)
                : IconButton(
                    key: const Key('onboarding-back'),
                    tooltip: 'Kembali',
                    onPressed: _back,
                    icon: const Icon(Icons.arrow_back),
                  ),
          ),
          const SizedBox(width: 8),
          Expanded(child: _progress()),
          const SizedBox(width: 8),
          SizedBox(
            width: 64,
            child: _last
                ? null
                : TextButton(
                    key: const Key('onboarding-skip'),
                    onPressed: _skip,
                    style: TextButton.styleFrom(
                        padding: const EdgeInsets.symmetric(horizontal: 4)),
                    child: const Text('Lewati'),
                  ),
          ),
        ],
      ),
    );
  }

  Widget _progress() {
    return Row(
      children: [
        for (var i = 0; i < _beats.length; i++) ...[
          if (i > 0) const SizedBox(width: 6),
          Expanded(
            child: AnimatedContainer(
              duration: _fast,
              height: 6,
              decoration: BoxDecoration(
                color: i <= _stage
                    ? AppColors.sideActive
                    : Colors.white.withValues(alpha: .7),
                borderRadius: BorderRadius.circular(99),
              ),
            ),
          ),
        ],
      ],
    );
  }

  Widget _content(_Beat beat) {
    return AnimatedSwitcher(
      duration: _fast,
      transitionBuilder: (child, animation) => FadeTransition(
        opacity: animation,
        child: SlideTransition(
          position: Tween(begin: const Offset(0, .06), end: Offset.zero)
              .animate(animation),
          child: child,
        ),
      ),
      child: Column(
        key: ValueKey(_stage),
        mainAxisSize: MainAxisSize.min,
        children: [
          _petak(beat),
          const SizedBox(height: 18),
          _headline(beat),
          const SizedBox(height: 10),
          Text(
            beat.body,
            textAlign: TextAlign.center,
            style: AppTheme.body(fontSize: 15, color: AppColors.inkMuted),
          ),
          if (beat.module != null) ...[
            const SizedBox(height: 22),
            _card(beat),
          ],
        ],
      ),
    );
  }

  Widget _petak(_Beat beat) {
    return SizedBox(
      height: 190,
      child: Stack(
        alignment: Alignment.center,
        children: [
          ExcludeSemantics(
            child: PetakMascot(mood: beat.mood, width: 190),
          ),
          Align(
            alignment: const Alignment(.95, -1),
            child: Container(
              key: const Key('onboarding-petak-says'),
              constraints: const BoxConstraints(maxWidth: 150),
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: AppColors.border),
                boxShadow: AppTheme.cardShadow,
              ),
              child: Text(
                beat.says,
                textAlign: TextAlign.center,
                style: AppTheme.body(
                  fontSize: 13,
                  fontWeight: FontWeight.w700,
                  height: 1.3,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  /// Judul besar dengan kata kunci di atas stabilo.
  Widget _headline(_Beat beat) {
    final style = AppTheme.heading(
      fontSize: 34,
      fontWeight: FontWeight.w800,
      height: 1.15,
    );
    return Text.rich(
      TextSpan(
        children: [
          TextSpan(text: beat.opening),
          WidgetSpan(
            alignment: PlaceholderAlignment.baseline,
            baseline: TextBaseline.alphabetic,
            child: Transform.rotate(
              angle: -.02,
              child: DecoratedBox(
                decoration: BoxDecoration(
                  color: const Color(0xFFFFD27A),
                  borderRadius: BorderRadius.circular(14),
                ),
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 10),
                  child: Text(beat.emphasis, style: style),
                ),
              ),
            ),
          ),
        ],
      ),
      textAlign: TextAlign.center,
      style: style,
    );
  }

  /// Satu kartu mini yang memperlihatkan modul pada langkah ini.
  Widget _card(_Beat beat) {
    return ExcludeSemantics(
      child: Container(
        padding: const EdgeInsets.fromLTRB(10, 10, 18, 10),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: AppColors.border),
          boxShadow: AppTheme.cardShadow,
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 44,
              height: 44,
              decoration: BoxDecoration(
                color: AppColors.brand300.withValues(alpha: .7),
                borderRadius: BorderRadius.circular(14),
              ),
              alignment: Alignment.center,
              child: ModuleIcon(beat.module!, size: 28),
            ),
            const SizedBox(width: 12),
            Flexible(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    beat.cardTitle,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: AppTheme.body(
                      fontSize: 15,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      if (beat.cardDone)
                        const Padding(
                          padding: EdgeInsets.only(right: 4),
                          child: Icon(
                            Icons.check_circle,
                            size: 14,
                            color: AppColors.brand600,
                          ),
                        ),
                      Flexible(
                        child: Text(
                          beat.cardSubtitle,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: AppTheme.body(
                            fontSize: 13,
                            color: AppColors.inkMuted,
                          ),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _nextButton() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _PillButton(
          key: const Key('onboarding-next'),
          label: 'Lanjut',
          onPressed: _next,
        ),
        TextButton(
          key: const Key('onboarding-login'),
          onPressed: widget.onLogin,
          child: const Text('Sudah punya akun? Masuk'),
        ),
      ],
    );
  }

  /// Pintu masuk di langkah terakhir.
  Widget _entry() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _PillButton(
          key: const Key('onboarding-register'),
          label: 'Mulai berkebun',
          onPressed: widget.onRegister,
        ),
        GoogleAuthButton(onSignedIn: widget.onGoogleSignedIn),
        TextButton(
          key: const Key('onboarding-login'),
          onPressed: widget.onLogin,
          child: const Text('Sudah punya akun? Masuk'),
        ),
        TextButton(
          key: const Key('onboarding-guest'),
          onPressed: widget.onGuest,
          child: const Text('Lihat-lihat dulu'),
        ),
      ],
    );
  }
}

class _PillButton extends StatelessWidget {
  const _PillButton({super.key, required this.label, required this.onPressed});

  final String label;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    return FilledButton(
      style: FilledButton.styleFrom(
        backgroundColor: AppColors.sideActive,
        minimumSize: const Size.fromHeight(56),
        shape: const StadiumBorder(),
        textStyle: AppTheme.body(fontSize: 17, fontWeight: FontWeight.w800),
      ),
      onPressed: onPressed,
      child: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Flexible(
              child: Text(label, maxLines: 1, overflow: TextOverflow.ellipsis)),
          const SizedBox(width: 8),
          const Icon(Icons.arrow_forward_rounded, size: 22),
        ],
      ),
    );
  }
}
