import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'package:ecopatch_app/onboarding/growing_plant.dart';
import 'package:ecopatch_app/theme/app_colors.dart';
import 'package:ecopatch_app/smart_care/widgets/care_art.dart';
import 'package:ecopatch_app/theme/app_icons.dart';
import 'package:ecopatch_app/theme/app_theme.dart';
import 'package:ecopatch_app/widgets/google_auth_button.dart';
import 'package:ecopatch_app/widgets/module_icon.dart';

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

class _OnboardingScreenState extends State<OnboardingScreen>
    with TickerProviderStateMixin {
  late final _growth = AnimationController(
    vsync: this,
    duration: const Duration(seconds: 3),
  )..addStatusListener(_onGrowthStatus);
  late final _celebration = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 850),
  );
  bool _touched = false;
  bool _watering = false;
  bool _finished = false;

  static const _headlines = [
    ('Mulai dari satu ', 'biji.'),
    ('Biji jadi ', 'tunas.'),
    ('Rawat tepat ', 'waktu.'),
    ('Catat tiap ', 'perubahan.'),
    ('Panen, lalu ', 'bagi.'),
  ];

  bool get _reduceMotion => MediaQuery.disableAnimationsOf(context);

  void _onGrowthStatus(AnimationStatus status) {
    if (status != AnimationStatus.completed || _growth.value < 1 || _finished) {
      return;
    }
    setState(() {
      _finished = true;
      _watering = false;
    });
    HapticFeedback.lightImpact();
    if (!_reduceMotion) _celebration.forward();
  }

  void _tapPot() {
    if (_finished) return;
    setState(() => _touched = true);
    final next = _reduceMotion
        ? ((_growth.value * 4).floor() + 1) / 4
        : _growth.value + .12;
    final target = next.clamp(0.0, 1.0);
    if (_reduceMotion) {
      _growth.value = target;
    } else {
      _growth.animateTo(target, duration: const Duration(milliseconds: 180));
    }
  }

  void _startWatering() {
    if (_finished) return;
    if (_reduceMotion) {
      _tapPot();
      return;
    }
    setState(() {
      _touched = true;
      _watering = true;
    });
    _growth.forward();
  }

  void _stopWatering() {
    if (!_watering) return;
    _growth.stop();
    setState(() => _watering = false);
  }

  void _skip() {
    _growth.stop();
    setState(() {
      _finished = true;
      _watering = false;
      _touched = true;
    });
    _growth.value = 1;
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_reduceMotion && _watering) {
      _growth.stop();
      _watering = false;
    }
  }

  @override
  void dispose() {
    _growth.dispose();
    _celebration.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: AnimatedBuilder(
        animation: Listenable.merge([_growth, _celebration]),
        builder: (context, _) {
          final growth = _growth.value;
          final stage = math.min(4, (growth * 4).floor());
          final (opening, emphasis) = _headlines[stage];
          return DecoratedBox(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [
                  Color.lerp(
                    AppColors.surface100,
                    const Color(0xFFD9F4DD),
                    growth,
                  )!,
                  Color.lerp(AppColors.surface300, AppColors.brand300, growth)!,
                ],
              ),
            ),
            child: SafeArea(
              child: ListView(
                padding: const EdgeInsets.fromLTRB(22, 8, 22, 28),
                children: [
                  Center(
                    child: ConstrainedBox(
                      constraints: const BoxConstraints(maxWidth: 440),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          Align(
                            alignment: Alignment.centerRight,
                            child: _finished
                                ? const SizedBox(height: 48)
                                : TextButton(
                                    key: const Key('onboarding-skip'),
                                    onPressed: _skip,
                                    child: const Text('Lewati'),
                                  ),
                          ),
                          Text.rich(
                            TextSpan(
                              children: [
                                TextSpan(text: opening),
                                TextSpan(
                                  text: emphasis,
                                  style: const TextStyle(
                                    decoration: TextDecoration.underline,
                                    decorationStyle: TextDecorationStyle.wavy,
                                    decorationColor: AppColors.brand600,
                                  ),
                                ),
                              ],
                            ),
                            style: AppTheme.heading(fontSize: 34),
                          ),
                          const SizedBox(height: 10),
                          Semantics(
                            container: true,
                            button: true,
                            enabled: !_finished,
                            label: 'Siram Petak',
                            value: '${(growth * 100).round()} persen',
                            onTap: _finished ? null : _tapPot,
                            excludeSemantics: true,
                            child: GestureDetector(
                              key: const Key('onboarding-pot'),
                              behavior: HitTestBehavior.opaque,
                              onTap: _tapPot,
                              onLongPressStart: (_) => _startWatering(),
                              onLongPressEnd: (_) => _stopWatering(),
                              onLongPressCancel: _stopWatering,
                              child: CustomPaint(
                                foregroundPainter: _WaterPainter(
                                  watering: _watering,
                                  growth: growth,
                                  burst: _reduceMotion ? 0 : _celebration.value,
                                ),
                                child: Center(
                                  child: CustomPaint(
                                    size: const Size(210, 190),
                                    painter: GrowingPlantPainter(
                                      growth: growth,
                                      sway:
                                          _watering ? math.sin(growth * 18) : 0,
                                      happy: _watering || _finished,
                                    ),
                                  ),
                                ),
                              ),
                            ),
                          ),
                          if (!_touched)
                            Padding(
                              padding: const EdgeInsets.only(top: 10),
                              child: Center(
                                child: Chip(
                                  avatar: _reduceMotion ||
                                          !CareArt.animateAmbient
                                      ? const Icon(Icons.touch_app_outlined)
                                      : TweenAnimationBuilder<double>(
                                          tween: Tween(begin: 4, end: 0),
                                          duration:
                                              const Duration(milliseconds: 650),
                                          curve: Curves.easeOutBack,
                                          builder: (context, offset, child) =>
                                              Transform.translate(
                                                  offset: Offset(0, offset),
                                                  child: child),
                                          child: const Icon(
                                              Icons.touch_app_outlined),
                                        ),
                                  label: Text(
                                    _reduceMotion
                                        ? 'Ketuk untuk menyiram'
                                        : 'Tahan untuk menyiram',
                                  ),
                                ),
                              ),
                            ),
                          const SizedBox(height: 18),
                          Wrap(
                            alignment: WrapAlignment.spaceBetween,
                            spacing: 8,
                            runSpacing: 8,
                            children: [
                              for (var i = 0; i < EcoModule.values.length; i++)
                                Opacity(
                                  opacity: i <= stage ? 1 : .36,
                                  child: ModuleIcon(
                                    EcoModule.values[i],
                                    size: 27,
                                  ),
                                ),
                            ],
                          ),
                          if (_finished) ...[
                            const SizedBox(height: 18),
                            FilledButton(
                              key: const Key('onboarding-register'),
                              onPressed: widget.onRegister,
                              child: const Text('Mulai berkebun'),
                            ),
                            GoogleAuthButton(
                              onSignedIn: widget.onGoogleSignedIn,
                            ),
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
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }
}

class _WaterPainter extends CustomPainter {
  const _WaterPainter({
    required this.watering,
    required this.growth,
    required this.burst,
  });

  final bool watering;
  final double growth;
  final double burst;

  @override
  void paint(Canvas canvas, Size size) {
    final center = size.width / 2;
    if (watering) {
      final cloud = Paint()..color = const Color(0xFFEAF5F4);
      for (final (x, y, radius) in [
        (-16.0, 16.0, 12.0),
        (0.0, 9.0, 16.0),
        (16.0, 16.0, 12.0),
      ]) {
        canvas.drawCircle(Offset(center + x, y + 15), radius, cloud);
      }
      final water = Paint()
        ..color = const Color(0xFF328FA6)
        ..strokeWidth = 2.5
        ..strokeCap = StrokeCap.round;
      for (var i = 0; i < 8; i++) {
        final y = 44 + ((growth * 12 + i / 8) % 1) * 66;
        final x = center - 26 + i * 7;
        canvas.drawLine(Offset(x, y), Offset(x - 2, y + 7), water);
      }
    }
    if (burst <= 0 || burst >= 1) return;
    final leaf = Paint()
      ..color = AppColors.brand600.withValues(alpha: 1 - burst);
    for (var i = 0; i < 12; i++) {
      final angle = i * math.pi / 6;
      final at = Offset(
        center + math.cos(angle) * burst * 98,
        92 + math.sin(angle) * burst * 64,
      );
      canvas.drawOval(Rect.fromCenter(center: at, width: 9, height: 4), leaf);
    }
  }

  @override
  bool shouldRepaint(_WaterPainter old) =>
      old.watering != watering || old.growth != growth || old.burst != burst;
}
