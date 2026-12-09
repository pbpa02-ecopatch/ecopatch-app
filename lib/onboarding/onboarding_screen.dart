import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_svg/flutter_svg.dart';

import 'package:ecopatch_app/onboarding/growing_plant.dart';
import 'package:ecopatch_app/smart_care/widgets/care_art.dart';
import 'package:ecopatch_app/theme/app_colors.dart';
import 'package:ecopatch_app/theme/app_icons.dart';
import 'package:ecopatch_app/theme/app_theme.dart';
import 'package:ecopatch_app/widgets/google_auth_button.dart';
import 'package:ecopatch_app/widgets/module_icon.dart';

class _Slide {
  const _Slide({
    required this.module,
    required this.stage,
    required this.title,
    required this.body,
    required this.petak,
    required this.skyTop,
    required this.skyBottom,
    required this.lines,
  });

  final EcoModule module;
  final String stage;
  final String title;
  final String body;
  final String petak;
  final Color skyTop;
  final Color skyBottom;

  /// Ucapan Petak, bergantian setiap tanaman disiram (diketuk).
  final List<String> lines;
}

const List<_Slide> _slides = [
  _Slide(
    module: EcoModule.plantLibrary,
    stage: 'Benih',
    title: 'Pilih yang cocok di rumahmu',
    body: 'Cari tanaman sesuai cahaya, ruang, dan waktu yang kamu punya.',
    petak: 'curious',
    skyTop: Color(0xFFFFD9A8),
    skyBottom: Color(0xFFFDEDC9),
    lines: [
      'Siram aku dong!',
      'Balkon kecil pun cukup.',
      'Pilih yang pas dulu, ya.'
    ],
  ),
  _Slide(
    module: EcoModule.smartCare,
    stage: 'Tunas',
    title: 'Rawat tepat waktu',
    body: 'Jadwal siram dan pupuk, plus prakiraan cuaca tujuh hari.',
    petak: 'happy',
    skyTop: Color(0xFF9EDCF0),
    skyBottom: Color(0xFFE6F6F4),
    lines: ['Segarnya!', 'Aku ingatkan jadwalnya.', 'Hujan? Siram dilewati.'],
  ),
  _Slide(
    module: EcoModule.gardenJournal,
    stage: 'Tumbuh',
    title: 'Catat tiap perubahan',
    body: 'Simpan foto, tinggi, dan kondisi tanaman dalam satu buku jurnal.',
    petak: 'proud',
    skyTop: Color(0xFFBDEEC7),
    skyBottom: Color(0xFFFDF6DD),
    lines: [
      'Lihat, aku tumbuh!',
      'Foto tiap minggu, ya.',
      'Tinggiku sudah bertambah.'
    ],
  ),
  _Slide(
    module: EcoModule.seedExchange,
    stage: 'Panen',
    title: 'Panen, lalu berbagi',
    body: 'Tukar atau bagikan benih dan bibit dengan sesama pekebun.',
    petak: 'cheer',
    skyTop: Color(0xFFFFB5A0),
    skyBottom: Color(0xFFFFE3B3),
    lines: ['Panen!', 'Benihnya bagi-bagi, yuk.', 'Tukar dengan tetangga.'],
  ),
];

/// Perkenalan aplikasi: satu tanaman tumbuh seiring halaman digeser.
///
/// Panggungnya bisa diajak main: ketuk di mana saja untuk menyiram, dan Petak
/// menjawab dengan tetesan air, goyangan tanaman, dan ucapan. Slide terakhir
/// langsung menjadi pintu masuk (Google, buat akun, masuk, atau tamu).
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

  /// Dipanggil setelah masuk dengan Google berhasil.
  final VoidCallback onGoogleSignedIn;

  @override
  State<OnboardingScreen> createState() => _OnboardingScreenState();
}

class _OnboardingScreenState extends State<OnboardingScreen>
    with TickerProviderStateMixin {
  final _pages = PageController();
  late final AnimationController _ambient = AnimationController(
    vsync: this,
    duration: const Duration(seconds: 4),
  );

  /// Tetesan air dan goyangan setelah tanaman diketuk (0 → 1).
  late final AnimationController _splash = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1100),
  );
  int _index = 0;
  int _waterings = 0;
  Offset _tapAt = Offset.zero;
  String? _bubble;
  Timer? _bubbleTimer;

  bool get _isLast => _index == _slides.length - 1;

  bool get _reduceMotion => MediaQuery.disableAnimationsOf(context);

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (CareArt.animateAmbient && !_reduceMotion) {
      if (!_ambient.isAnimating) _ambient.repeat();
    } else {
      _ambient.stop();
    }
  }

  @override
  void dispose() {
    _bubbleTimer?.cancel();
    _pages.dispose();
    _ambient.dispose();
    _splash.dispose();
    super.dispose();
  }

  void _goToPage(int page) {
    if (_reduceMotion) {
      _pages.jumpToPage(page);
    } else {
      _pages.animateToPage(
        page,
        duration: const Duration(milliseconds: 650),
        curve: Curves.easeInOutCubic,
      );
    }
  }

  void _next() {
    if (!_isLast) _goToPage(_index + 1);
  }

  /// "Lewati" membawa langsung ke pilihan masuk di slide terakhir.
  void _skip() => _goToPage(_slides.length - 1);

  /// Ketuk panggung: siram tanaman, Petak menjawab.
  void _water(Offset at) {
    HapticFeedback.lightImpact();
    final lines = _slides[_index].lines;
    _waterings += 1;
    _bubbleTimer?.cancel();
    setState(() {
      _tapAt = at;
      _bubble = _waterings % 7 == 0
          ? 'Kamu rajin sekali!'
          : lines[(_waterings - 1) % lines.length];
    });
    if (!_reduceMotion) _splash.forward(from: 0);
    _bubbleTimer = Timer(const Duration(milliseconds: 2400), () {
      if (mounted) setState(() => _bubble = null);
    });
  }

  /// Posisi geser saat ini, termasuk nilai di antara dua halaman.
  double get _position => _pages.hasClients && _pages.position.haveDimensions
      ? _pages.page!.clamp(0.0, _slides.length - 1.0)
      : _index.toDouble();

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: AnimatedBuilder(
        animation: Listenable.merge([_pages, _ambient]),
        builder: (context, child) {
          final position = _position;
          final from = position.floor();
          final to = position.ceil();
          final t = position - from;
          return DecoratedBox(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [
                  Color.lerp(_slides[from].skyTop, _slides[to].skyTop, t)!,
                  Color.lerp(
                      _slides[from].skyBottom, _slides[to].skyBottom, t)!,
                ],
              ),
            ),
            child: child,
          );
        },
        child: SafeArea(
          child: Column(
            children: [
              _topBar(),
              Expanded(
                child: LayoutBuilder(
                  builder: (context, constraints) {
                    // Di layar pendek, kartu teks butuh porsi lebih besar.
                    final stageHeight = constraints.maxHeight *
                        (constraints.maxHeight < 520 ? 0.46 : 0.62);
                    return Stack(
                      children: [
                        Positioned(
                          left: 0,
                          right: 0,
                          top: 0,
                          height: stageHeight,
                          child: AnimatedBuilder(
                            animation:
                                Listenable.merge([_pages, _ambient, _splash]),
                            builder: (context, _) => _stage(),
                          ),
                        ),
                        // Di atas panggung, jadi geseran di mana pun terbaca.
                        PageView.builder(
                          controller: _pages,
                          itemCount: _slides.length,
                          onPageChanged: (i) {
                            HapticFeedback.selectionClick();
                            _bubbleTimer?.cancel();
                            setState(() {
                              _index = i;
                              _bubble = null;
                            });
                          },
                          itemBuilder: (context, i) => Padding(
                            padding: EdgeInsets.only(top: stageHeight),
                            child: Center(
                              child: ConstrainedBox(
                                constraints:
                                    const BoxConstraints(maxWidth: 480),
                                child: _caption(_slides[i]),
                              ),
                            ),
                          ),
                        ),
                        // Ketukan di panggung menyiram tanaman. Translucent,
                        // jadi geseran tetap sampai ke PageView di bawahnya.
                        Positioned(
                          left: 0,
                          right: 0,
                          top: 0,
                          height: stageHeight,
                          child: Semantics(
                            button: true,
                            label: 'Siram tanaman',
                            child: GestureDetector(
                              key: const Key('onboarding-stage'),
                              behavior: HitTestBehavior.translucent,
                              onTapDown: (d) => _water(d.localPosition),
                            ),
                          ),
                        ),
                      ],
                    );
                  },
                ),
              ),
              ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 480),
                child: _controls(),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _topBar() {
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 8, 12, 0),
      child: Row(
        children: [
          SvgPicture.asset('assets/images/logo.svg', height: 32),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              'EcoPatch',
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: AppTheme.heading(fontSize: 20),
            ),
          ),
          if (!_isLast)
            TextButton(
              key: const Key('onboarding-skip'),
              style: TextButton.styleFrom(foregroundColor: AppColors.ink),
              onPressed: _skip,
              child: const Text('Lewati'),
            )
          else
            const SizedBox(height: 48),
        ],
      ),
    );
  }

  Widget _stage() {
    final position = _position;
    final progress = position / (_slides.length - 1);
    final wave = math.sin(_ambient.value * 2 * math.pi);
    final slide = _slides[position.round()];
    // Goyangan dan sentakan tumbuh sesaat setelah disiram.
    final splash = _splash.value;
    final kick = splash == 0 ? 0.0 : math.sin(splash * math.pi);
    final shake = kick * math.sin(splash * 18) * 0.9;

    return ExcludeSemantics(
      child: Stack(
        fit: StackFit.expand,
        children: [
          // Matahari melintas dari kiri (pagi) ke kanan (sore).
          Align(
            alignment: Alignment(
              -0.8 + 1.6 * progress,
              -0.55 - 0.35 * math.sin(progress * math.pi),
            ),
            child: Container(
              width: 52,
              height: 52,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: AppColors.accentMango,
                boxShadow: [
                  BoxShadow(
                    color: AppColors.accentMango.withValues(alpha: 0.45),
                    blurRadius: 28 + 6 * wave,
                    spreadRadius: 6 + 3 * wave,
                  ),
                ],
              ),
            ),
          ),
          _skyline('assets/smart_care/skyline_far.svg', progress * 0.5, 0.55),
          _skyline('assets/smart_care/skyline_near.svg', progress, 0.8),
          Align(
            alignment: Alignment.bottomCenter,
            child: FittedBox(
              fit: BoxFit.scaleDown,
              alignment: Alignment.bottomCenter,
              child: SizedBox(
                width: 340,
                height: 320,
                child: Stack(
                  children: [
                    Positioned(
                      left: 50,
                      right: 90,
                      bottom: 0,
                      top: 10,
                      child: CustomPaint(
                        painter: GrowingPlantPainter(
                          growth: (progress + 0.035 * kick).clamp(0.0, 1.0),
                          sway: (wave + shake).clamp(-1.0, 1.0),
                        ),
                      ),
                    ),
                    Positioned(
                      right: 0,
                      bottom: 0,
                      width: 108,
                      height: 106,
                      child: Transform.translate(
                        offset: Offset(0, -4 - 4 * wave - 14 * kick),
                        child: AnimatedSwitcher(
                          duration: const Duration(milliseconds: 250),
                          child: SvgPicture.asset(
                            'assets/smart_care/petak_${slide.petak}.svg',
                            key: ValueKey(slide.petak),
                          ),
                        ),
                      ),
                    ),
                    Positioned(
                      left: 8,
                      top: 56 + 6 * wave,
                      child: AnimatedSwitcher(
                        duration: const Duration(milliseconds: 300),
                        transitionBuilder: (child, animation) =>
                            ScaleTransition(scale: animation, child: child),
                        child: Container(
                          key: ValueKey(slide.module),
                          width: 64,
                          height: 64,
                          decoration: BoxDecoration(
                            color: AppColors.surface200,
                            borderRadius: BorderRadius.circular(22),
                            boxShadow: AppTheme.cardShadow,
                          ),
                          child: Center(
                            child: ModuleIcon(slide.module, size: 36),
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
          if (_splash.isAnimating)
            Positioned.fill(
              child: IgnorePointer(
                child: CustomPaint(
                  painter: _DropsPainter(progress: splash, origin: _tapAt),
                ),
              ),
            ),
          Align(
            alignment: const Alignment(0.95, -0.2),
            child: AnimatedSwitcher(
              duration: const Duration(milliseconds: 220),
              transitionBuilder: (child, animation) => ScaleTransition(
                scale: animation,
                alignment: Alignment.bottomRight,
                child: FadeTransition(opacity: animation, child: child),
              ),
              child: _bubble == null
                  ? const SizedBox.shrink()
                  : Container(
                      key: ValueKey(_bubble),
                      constraints: const BoxConstraints(maxWidth: 170),
                      margin: const EdgeInsets.only(right: 8),
                      padding: const EdgeInsets.symmetric(
                          horizontal: 14, vertical: 8),
                      decoration: BoxDecoration(
                        color: AppColors.surface200,
                        borderRadius: BorderRadius.circular(18),
                        border: Border.all(color: AppColors.border),
                        boxShadow: AppTheme.cardShadow,
                      ),
                      child: Text(
                        _bubble!,
                        key: const Key('onboarding-bubble'),
                        textAlign: TextAlign.center,
                        style: AppTheme.body(
                            fontSize: 13, fontWeight: FontWeight.w700),
                      ),
                    ),
            ),
          ),
        ],
      ),
    );
  }

  /// Gedung kota yang bergeser pelan (parallax).
  Widget _skyline(String asset, double progress, double opacity) {
    return Align(
      alignment: Alignment.bottomCenter,
      child: SizedBox(
        height: 120,
        width: double.infinity,
        child: Opacity(
          opacity: opacity,
          child: SvgPicture.asset(
            asset,
            fit: BoxFit.cover,
            alignment: Alignment(-1 + 2 * progress, 1),
          ),
        ),
      ),
    );
  }

  Widget _caption(_Slide slide) {
    return Container(
      width: double.infinity,
      margin: const EdgeInsets.fromLTRB(16, 0, 16, 0),
      decoration: AppTheme.card(),
      child: Center(
        child: SingleChildScrollView(
          padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 14),
          child: Column(
            children: [
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
                decoration: BoxDecoration(
                  color: AppColors.brand300,
                  borderRadius: BorderRadius.circular(99),
                ),
                child: Text(
                  '${slide.stage} · ${slide.module.label}',
                  style:
                      AppTheme.body(fontSize: 12, fontWeight: FontWeight.w700),
                ),
              ),
              const SizedBox(height: 10),
              Text(
                slide.title,
                textAlign: TextAlign.center,
                style:
                    AppTheme.heading(fontSize: 26, fontWeight: FontWeight.w800),
              ),
              const SizedBox(height: 6),
              Text(
                slide.body,
                textAlign: TextAlign.center,
                style: AppTheme.body(fontSize: 15, color: AppColors.inkMuted),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _controls() {
    return Padding(
      padding: const EdgeInsets.fromLTRB(24, 14, 24, 8),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Semantics(
            label: 'Halaman ${_index + 1} dari ${_slides.length}',
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                for (var i = 0; i < _slides.length; i++)
                  GestureDetector(
                    key: Key('onboarding-dot-$i'),
                    behavior: HitTestBehavior.opaque,
                    onTap: () => _goToPage(i),
                    child: Padding(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 4, vertical: 8),
                      child: AnimatedContainer(
                        duration: const Duration(milliseconds: 250),
                        width: i == _index ? 26 : 8,
                        height: 8,
                        decoration: BoxDecoration(
                          color: i <= _index
                              ? AppColors.sideActive
                              : AppColors.surface200,
                          borderRadius: BorderRadius.circular(99),
                        ),
                      ),
                    ),
                  ),
              ],
            ),
          ),
          const SizedBox(height: 4),
          AnimatedSize(
            duration: const Duration(milliseconds: 300),
            curve: Curves.easeOutCubic,
            alignment: Alignment.topCenter,
            child: _isLast
                ? _entryChoices()
                : SizedBox(
                    width: double.infinity,
                    child: FilledButton(
                      key: const Key('onboarding-next'),
                      style: FilledButton.styleFrom(
                        backgroundColor: AppColors.sideActive,
                      ),
                      onPressed: _next,
                      child: const Text('Lanjut'),
                    ),
                  ),
          ),
        ],
      ),
    );
  }

  /// Slide terakhir: pintu masuk, muncul satu per satu.
  Widget _entryChoices() {
    Widget item(int order, Widget child) => TweenAnimationBuilder<double>(
          tween: Tween(begin: _reduceMotion ? 1 : 0, end: 1),
          duration: Duration(milliseconds: 320 + order * 90),
          curve: Curves.easeOutCubic,
          builder: (context, t, child) => Opacity(
            opacity: t,
            child: Transform.translate(
              offset: Offset(0, 18 * (1 - t)),
              child: child,
            ),
          ),
          child: child,
        );

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        item(
          0,
          GoogleAuthButton(
            dividerBelow: true,
            onSignedIn: widget.onGoogleSignedIn,
          ),
        ),
        item(
          1,
          FilledButton(
            key: const Key('onboarding-register'),
            style: FilledButton.styleFrom(
              backgroundColor: AppColors.sideActive,
            ),
            onPressed: () {
              HapticFeedback.mediumImpact();
              widget.onRegister();
            },
            child: const Text('Buat akun'),
          ),
        ),
        const SizedBox(height: 8),
        item(
          2,
          OutlinedButton(
            key: const Key('onboarding-login'),
            style: OutlinedButton.styleFrom(
              backgroundColor: AppColors.surface200,
            ),
            onPressed: widget.onLogin,
            child: const Text('Masuk'),
          ),
        ),
        item(
          3,
          TextButton(
            key: const Key('onboarding-guest'),
            style: TextButton.styleFrom(foregroundColor: AppColors.ink),
            onPressed: widget.onGuest,
            child: const Text('Lihat-lihat dulu'),
          ),
        ),
      ],
    );
  }
}

/// Tetesan air yang jatuh dari titik ketukan ke pot, lalu riak kecil.
class _DropsPainter extends CustomPainter {
  const _DropsPainter({required this.progress, required this.origin});

  final double progress;
  final Offset origin;

  @override
  void paint(Canvas canvas, Size size) {
    final potY = size.height - 70;
    final paint = Paint()..style = PaintingStyle.fill;
    for (var i = 0; i < 7; i++) {
      final delay = i * 0.07;
      final t = ((progress - delay) / 0.55).clamp(0.0, 1.0);
      if (t <= 0) continue;
      final x = origin.dx + (i - 3) * 10.0 + math.sin(i * 2.1) * 4;
      final startY = math.max(8.0, origin.dy - 24);
      final y = startY + (potY - startY) * Curves.easeIn.transform(t);
      if (t < 1) {
        paint.color = AppColors.accentSky.withValues(alpha: 0.9 * (1 - t * t));
        final drop = Path()
          ..moveTo(x, y - 9)
          ..quadraticBezierTo(x + 5, y, x, y + 4)
          ..quadraticBezierTo(x - 5, y, x, y - 9);
        canvas.drawPath(drop, paint);
      } else {
        final ripple = ((progress - delay - 0.55) / 0.35).clamp(0.0, 1.0);
        if (ripple < 1) {
          canvas.drawOval(
            Rect.fromCenter(
              center: Offset(x, potY),
              width: 8 + 22 * ripple,
              height: 3 + 7 * ripple,
            ),
            Paint()
              ..style = PaintingStyle.stroke
              ..strokeWidth = 1.5
              ..color =
                  AppColors.accentSky.withValues(alpha: 0.7 * (1 - ripple)),
          );
        }
      }
    }
  }

  @override
  bool shouldRepaint(_DropsPainter old) =>
      old.progress != progress || old.origin != origin;
}
