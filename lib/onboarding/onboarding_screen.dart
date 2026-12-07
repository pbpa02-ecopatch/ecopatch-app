import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';

import 'package:ecopatch_app/onboarding/growing_plant.dart';
import 'package:ecopatch_app/smart_care/widgets/care_art.dart';
import 'package:ecopatch_app/theme/app_colors.dart';
import 'package:ecopatch_app/theme/app_icons.dart';
import 'package:ecopatch_app/theme/app_theme.dart';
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
  });

  final EcoModule module;
  final String stage;
  final String title;
  final String body;
  final String petak;
  final Color skyTop;
  final Color skyBottom;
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
  ),
  _Slide(
    module: EcoModule.smartCare,
    stage: 'Tunas',
    title: 'Rawat tepat waktu',
    body: 'Jadwal siram dan pupuk, plus prakiraan cuaca tujuh hari.',
    petak: 'happy',
    skyTop: Color(0xFF9EDCF0),
    skyBottom: Color(0xFFE6F6F4),
  ),
  _Slide(
    module: EcoModule.gardenJournal,
    stage: 'Tumbuh',
    title: 'Catat tiap perubahan',
    body: 'Simpan foto, tinggi, dan kondisi tanaman dalam satu buku jurnal.',
    petak: 'proud',
    skyTop: Color(0xFFBDEEC7),
    skyBottom: Color(0xFFFDF6DD),
  ),
  _Slide(
    module: EcoModule.seedExchange,
    stage: 'Panen',
    title: 'Panen, lalu berbagi',
    body: 'Tukar atau bagikan benih dan bibit dengan sesama pekebun.',
    petak: 'cheer',
    skyTop: Color(0xFFFFB5A0),
    skyBottom: Color(0xFFFFE3B3),
  ),
];

/// Perkenalan aplikasi: satu tanaman tumbuh seiring halaman digeser.
class OnboardingScreen extends StatefulWidget {
  const OnboardingScreen({super.key, required this.onStart});

  final VoidCallback onStart;

  @override
  State<OnboardingScreen> createState() => _OnboardingScreenState();
}

class _OnboardingScreenState extends State<OnboardingScreen>
    with SingleTickerProviderStateMixin {
  final _pages = PageController();
  late final AnimationController _ambient = AnimationController(
    vsync: this,
    duration: const Duration(seconds: 4),
  );
  int _index = 0;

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
    _pages.dispose();
    _ambient.dispose();
    super.dispose();
  }

  void _next() {
    if (_isLast) {
      widget.onStart();
    } else if (_reduceMotion) {
      _pages.jumpToPage(_index + 1);
    } else {
      _pages.nextPage(
        duration: const Duration(milliseconds: 650),
        curve: Curves.easeInOutCubic,
      );
    }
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
                            animation: Listenable.merge([_pages, _ambient]),
                            builder: (context, _) => _stage(),
                          ),
                        ),
                        // Di atas panggung, jadi geseran di mana pun terbaca.
                        PageView.builder(
                          controller: _pages,
                          itemCount: _slides.length,
                          onPageChanged: (i) => setState(() => _index = i),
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
              onPressed: widget.onStart,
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
                          growth: progress,
                          sway: wave,
                        ),
                      ),
                    ),
                    Positioned(
                      right: 0,
                      bottom: 0,
                      width: 108,
                      height: 106,
                      child: Transform.translate(
                        offset: Offset(0, -4 - 4 * wave),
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
                  AnimatedContainer(
                    duration: const Duration(milliseconds: 250),
                    width: i == _index ? 26 : 8,
                    height: 8,
                    margin: const EdgeInsets.symmetric(horizontal: 4),
                    decoration: BoxDecoration(
                      color: i <= _index
                          ? AppColors.sideActive
                          : AppColors.surface200,
                      borderRadius: BorderRadius.circular(99),
                    ),
                  ),
              ],
            ),
          ),
          const SizedBox(height: 12),
          SizedBox(
            width: double.infinity,
            child: FilledButton(
              key: const Key('onboarding-next'),
              style: FilledButton.styleFrom(
                backgroundColor: AppColors.sideActive,
              ),
              onPressed: _next,
              child: Text(_isLast ? 'Mulai berkebun' : 'Lanjut'),
            ),
          ),
        ],
      ),
    );
  }
}
