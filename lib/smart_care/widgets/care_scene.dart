import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';

import 'package:ecopatch_app/smart_care/widgets/care_art.dart';
import 'package:ecopatch_app/seed_exchange/widgets/seed_colors.dart';
import 'package:ecopatch_app/theme/app_theme.dart';

/// Warna teks dan label di atas adegan (`--care-fg`, `--care-muted`).
const Color _fg = Color(0xFF17301F);

/// Satu angka kecil di bawah judul adegan ("Kelembapan 78%").
class CareStat {
  const CareStat(this.label, this.value);

  final String label;
  final String value;
}

/// Semua yang ditampilkan adegan: langit, Petak, kata-kata, dan gelembung.
class CareSceneData {
  const CareSceneData({
    required this.sky,
    required this.mood,
    required this.city,
    required this.dateLabel,
    required this.temperature,
    required this.condition,
    required this.iconName,
    required this.stats,
    required this.pill,
    required this.tone,
    required this.message,
    this.onRetry,
    this.proud = false,
  });

  /// `clear`, `soft`, atau `rain`.
  final String sky;
  final PetakMood mood;
  final String city;
  final String dateLabel;

  /// Suhu siap tampil ("29°" atau "--°").
  final String temperature;
  final String condition;

  /// Ikon cuaca (`sun`, `cloudsun`, `cloud`, `rain`) atau null.
  final String? iconName;
  final List<CareStat> stats;

  /// Judul pendek gelembung dan nada warnanya (`rain`, `drizzle`, `heat`,
  /// `humid`, `ok`, `proud`).
  final String pill;
  final String tone;
  final String message;

  /// Bila ada, gelembung menampilkan tautan "Coba lagi".
  final VoidCallback? onRetry;

  /// Semua tugas selesai: payung disimpan dan Petak bangga.
  final bool proud;

  bool get rainy => sky == 'rain';
}

/// Adegan balkon di puncak Smart Care, digambar ulang dari web: langit,
/// matahari, awan, kota, hujan, pagar balkon, dan Petak yang bereaksi pada
/// cuaca hari terpilih.
class CareScene extends StatefulWidget {
  const CareScene({super.key, required this.data});

  final CareSceneData data;

  @override
  State<CareScene> createState() => _CareSceneState();
}

class _CareSceneState extends State<CareScene> with TickerProviderStateMixin {
  // Tinggi balkon (`--fh` di web) dan lebar gambar aslinya.
  static const double _fh = 200;
  static const Duration _fade = Duration(milliseconds: 900);

  /// Satu putaran = 1000 detik; hujan membaca waktu dari sini.
  late final AnimationController _rainClock = AnimationController(
    vsync: this,
    duration: const Duration(seconds: 1000),
  );
  late final AnimationController _drift = AnimationController(
    vsync: this,
    duration: const Duration(seconds: 40),
  );

  bool _still = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _still = (MediaQuery.maybeDisableAnimationsOf(context) ?? false) ||
        !CareArt.animateAmbient;
    if (_still) {
      _rainClock.stop();
      _drift.stop();
    } else {
      if (!_rainClock.isAnimating) _rainClock.repeat();
      if (!_drift.isAnimating) _drift.repeat(reverse: true);
    }
  }

  @override
  void dispose() {
    _rainClock.dispose();
    _drift.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final d = widget.data;
    final sky = d.sky;

    return LayoutBuilder(
      builder: (context, constraints) {
        final w = constraints.maxWidth;
        // Gambar balkon 1200 x 280 menutupi lebar adegan ("slice").
        final scale = math.max(w / 1200, _fh / 280);
        final petakWidth = 190 * scale;
        // Dalam hujan payung berdiri di atas Petak, jadi gelembung naik.
        final raised = d.rainy && !d.proud;
        final bubbleBottom = (raised ? 262 : 214) * scale + 6;

        return ClipRect(
          child: Stack(
            children: [
              // ---- langit
              for (final entry in _skies.entries)
                Positioned.fill(
                  child: AnimatedOpacity(
                    duration: _fade,
                    opacity: sky == entry.key ? 1 : 0,
                    child: DecoratedBox(
                      decoration: BoxDecoration(
                        gradient: LinearGradient(
                          begin: Alignment.topCenter,
                          end: Alignment.bottomCenter,
                          colors: entry.value.$1,
                          stops: entry.value.$2,
                        ),
                      ),
                    ),
                  ),
                ),

              // ---- matahari
              _Sun(sky: sky, width: w, floorHeight: _fh),

              // ---- awan
              ..._clouds(sky, w),

              // ---- kota (jauh lalu dekat)
              _Skyline(
                asset: CareArt.skylineFar,
                width: w,
                bottom: _fh * 0.17 + 12,
                rainy: d.rainy,
                opacity: 0.75,
              ),
              _Skyline(
                asset: CareArt.skylineNear,
                width: w,
                bottom: _fh * 0.17,
                rainy: d.rainy,
              ),

              // ---- warna dingin dan hujan
              Positioned.fill(
                child: IgnorePointer(
                  child: AnimatedOpacity(
                    duration: _fade,
                    opacity: d.rainy ? 1 : 0,
                    child: const DecoratedBox(
                      decoration: BoxDecoration(
                        gradient: LinearGradient(
                          begin: Alignment.topCenter,
                          end: Alignment.bottomCenter,
                          colors: [Color(0x143C647D), Color(0x523C647D)],
                        ),
                      ),
                    ),
                  ),
                ),
              ),
              Positioned.fill(
                child: IgnorePointer(
                  child: AnimatedOpacity(
                    duration: const Duration(milliseconds: 800),
                    opacity: d.rainy ? 0.75 : 0,
                    child: AnimatedBuilder(
                      animation: _rainClock,
                      builder: (context, _) => CustomPaint(
                        painter: _RainPainter(
                          seconds: _still ? 0.5 : _rainClock.value * 1000,
                        ),
                      ),
                    ),
                  ),
                ),
              ),

              // ---- balkon, Petak, payung
              Positioned(
                left: 0,
                right: 0,
                bottom: 0,
                height: _fh,
                child: SvgPicture.asset(
                  CareArt.balcony,
                  fit: BoxFit.cover,
                  alignment: Alignment.bottomCenter,
                ),
              ),
              Positioned(
                left: w / 2 - petakWidth / 2,
                bottom: 24 * scale,
                child: PetakMascot(
                  mood: d.proud ? PetakMood.proud : d.mood,
                  width: petakWidth,
                  semanticLabel: d.proud
                      ? 'Petak bangga'
                      : switch (d.mood) {
                          PetakMood.cheer => 'Petak bersemangat',
                          PetakMood.happy => 'Petak senang',
                          PetakMood.curious => 'Petak penasaran',
                          PetakMood.proud => 'Petak bangga',
                        },
                ),
              ),
              Positioned(
                left: 0,
                right: 0,
                bottom: 0,
                height: _fh,
                child: IgnorePointer(
                  child: AnimatedSlide(
                    duration: const Duration(milliseconds: 500),
                    curve: Curves.easeOutBack,
                    offset: raised ? Offset.zero : const Offset(0, -0.08),
                    child: AnimatedOpacity(
                      duration: const Duration(milliseconds: 400),
                      opacity: raised ? 1 : 0,
                      child: SvgPicture.asset(
                        CareArt.umbrella,
                        fit: BoxFit.cover,
                        alignment: Alignment.bottomCenter,
                      ),
                    ),
                  ),
                ),
              ),

              // ---- garis tipis di dasar adegan
              const Positioned(
                left: 0,
                right: 0,
                bottom: 0,
                height: 10,
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    border: SeedColors.heroBorder,
                    gradient: LinearGradient(
                      begin: Alignment.topCenter,
                      end: Alignment.bottomCenter,
                      colors: [Color(0x0017301F), Color(0x1F17301F)],
                    ),
                  ),
                ),
              ),

              // ---- kata-kata dan gelembung (menentukan tinggi adegan)
              AnimatedPadding(
                duration: const Duration(milliseconds: 400),
                curve: Curves.easeOutCubic,
                padding: EdgeInsets.fromLTRB(20, 20, 20, bubbleBottom + 12),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _Copy(data: d),
                    const SizedBox(height: 22),
                    Center(child: _Bubble(data: d, maxWidth: math.min(330, w - 32))),
                  ],
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  List<Widget> _clouds(String sky, double w) {
    final opacity = switch (sky) {
      'rain' => 1.0,
      'soft' => 0.85,
      _ => 0.35,
    };
    final color =
        sky == 'rain' ? const Color(0xFFDFE8EA) : const Color(0xFFFFFFFF);
    // x (pecahan lebar), y, ukuran, arah geser
    const specs = [
      (0.04, 70.0, 210.0, 1.0, _cloudA),
      (0.46, 36.0, 170.0, -1.0, _cloudB),
      (0.74, 96.0, 150.0, 1.0, _cloudC),
    ];
    return [
      for (final s in specs)
        Positioned(
          left: w * s.$1,
          top: s.$2,
          child: IgnorePointer(
            child: AnimatedBuilder(
              animation: _drift,
              builder: (context, child) => Transform.translate(
                offset: Offset(
                  s.$4 * 36 * (_still ? 0.5 : _drift.value),
                  0,
                ),
                child: child,
              ),
              child: TweenAnimationBuilder<double>(
                duration: _fade,
                tween: Tween(end: opacity),
                builder: (context, o, _) => Opacity(
                  opacity: o,
                  child: SvgPicture.string(
                    s.$5,
                    width: s.$3,
                    colorFilter: ColorFilter.mode(color, BlendMode.srcIn),
                  ),
                ),
              ),
            ),
          ),
        ),
    ];
  }

  // Warna dan titik henti tiap langit (`.care-sk-*` di CSS web).
  static const Map<String, (List<Color>, List<double>)> _skies = {
    'clear': (
      [Color(0xFFFDE9C0), Color(0xFFFDD9A0), Color(0xFFFCC885)],
      [0, 0.55, 1],
    ),
    'soft': (
      [Color(0xFFE7ECEA), Color(0xFFF3E6C8), Color(0xFFF7DCAE)],
      [0, 0.58, 1],
    ),
    'rain': (
      [Color(0xFF8EAEBD), Color(0xFFB6CDD0), Color(0xFFE2E1C8)],
      [0, 0.52, 1],
    ),
  };

  static const _cloudA =
      '<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 -8 128 72"><path d="M0 60a30 30 0 0 1 18-27 38 38 0 0 1 70-6 30 30 0 0 1 36 33z"/></svg>';
  static const _cloudB =
      '<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 -8 112 64"><path d="M0 52a26 26 0 0 1 16-24 34 34 0 0 1 62-5 26 26 0 0 1 30 29z"/></svg>';
  static const _cloudC =
      '<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 -8 120 68"><path d="M0 58a28 28 0 0 1 17-25 36 36 0 0 1 66-6 28 28 0 0 1 33 31z"/></svg>';
}

/// Matahari: cakram bertingkat yang terbit di kala cerah dan tenggelam di balik
/// kota saat berawan.
class _Sun extends StatelessWidget {
  const _Sun({required this.sky, required this.width, required this.floorHeight});

  final String sky;
  final double width;
  final double floorHeight;

  @override
  Widget build(BuildContext context) {
    final size = (width * 0.22).clamp(180.0, 300.0);
    final sink = switch (sky) {
      'clear' => 0.34,
      _ => 0.48,
    };
    final opacity = switch (sky) {
      'clear' => 1.0,
      'soft' => 0.55,
      _ => 0.0,
    };
    return AnimatedPositioned(
      duration: const Duration(milliseconds: 1400),
      curve: Curves.easeOutCubic,
      left: width * 0.68 - size / 2,
      bottom: floorHeight + 10 - size * sink,
      width: size,
      height: size,
      child: IgnorePointer(
        child: AnimatedOpacity(
          duration: const Duration(milliseconds: 1000),
          opacity: opacity,
          child: CustomPaint(painter: _SunPainter()),
        ),
      ),
    );
  }
}

class _SunPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final c = size.center(Offset.zero);
    final r = size.width / 2;
    canvas.drawCircle(c, r, Paint()..color = const Color(0x73FFC85A));
    canvas.drawCircle(c, r * 0.79, Paint()..color = const Color(0xFFFFD871));
    canvas.drawCircle(c, r * 0.48, Paint()..color = const Color(0xFFFFF6C9));
  }

  @override
  bool shouldRepaint(_SunPainter old) => false;
}

/// Satu lapis kota; saat hujan warnanya memudar (`saturate(.5) brightness(.9)`).
class _Skyline extends StatelessWidget {
  const _Skyline({
    required this.asset,
    required this.width,
    required this.bottom,
    required this.rainy,
    this.opacity = 1,
  });

  final String asset;
  final double width;
  final double bottom;
  final bool rainy;
  final double opacity;

  static ColorFilter _filter(double t) {
    final s = 1 - 0.5 * t; // saturasi
    final b = 1 - 0.1 * t; // kecerahan
    const r = 0.2126, g = 0.7152, bl = 0.0722;
    return ColorFilter.matrix([
      (r + (1 - r) * s) * b, g * (1 - s) * b, bl * (1 - s) * b, 0, 0, //
      r * (1 - s) * b, (g + (1 - g) * s) * b, bl * (1 - s) * b, 0, 0, //
      r * (1 - s) * b, g * (1 - s) * b, (bl + (1 - bl) * s) * b, 0, 0, //
      0, 0, 0, 1, 0, //
    ]);
  }

  @override
  Widget build(BuildContext context) {
    return Positioned(
      left: -width * 0.03,
      width: width * 1.06,
      bottom: bottom,
      height: 170,
      child: IgnorePointer(
        child: Opacity(
          opacity: opacity,
          child: TweenAnimationBuilder<double>(
            duration: const Duration(milliseconds: 900),
            tween: Tween(end: rainy ? 1 : 0),
            builder: (context, t, child) =>
                ColorFiltered(colorFilter: _filter(t), child: child),
            child: SvgPicture.asset(
              asset,
              fit: BoxFit.cover,
              alignment: Alignment.bottomCenter,
            ),
          ),
        ),
      ),
    );
  }
}

/// Garis-garis hujan yang jatuh miring, tiap garis dengan jeda dan lama sendiri.
class _RainPainter extends CustomPainter {
  _RainPainter({required this.seconds});

  final double seconds;

  @override
  void paint(Canvas canvas, Size size) {
    final rnd = math.Random(7);
    final count = (size.width * size.height / 3200).round().clamp(30, 120);
    final paint = Paint()
      ..color = const Color(0xFF5B93B3)
      ..strokeWidth = 1.6
      ..strokeCap = StrokeCap.round;

    for (var i = 0; i < count; i++) {
      final x = rnd.nextDouble() * (size.width + 30);
      final y = rnd.nextDouble() * size.height;
      final delay = rnd.nextDouble() * 1.2;
      final duration = 0.76 + rnd.nextDouble() * 0.4;
      final p = (((seconds - delay) / duration) % 1 + 1) % 1;
      final alpha = p < 0.12
          ? p / 0.12
          : p > 0.88
              ? (1 - p) / 0.12
              : 1.0;
      final from = Offset(x - 14 * p, y - 30 + 140 * p);
      canvas.drawLine(
        from,
        from + const Offset(-7, 26),
        paint..color = const Color(0xFF5B93B3).withValues(alpha: 0.8 * alpha),
      );
    }
  }

  @override
  bool shouldRepaint(_RainPainter old) => old.seconds != seconds;
}

/// Kota, tanggal, judul, suhu, dan angka kecil di sisi atas adegan.
class _Copy extends StatelessWidget {
  const _Copy({required this.data});

  final CareSceneData data;

  @override
  Widget build(BuildContext context) {
    final label = [
      if (data.city.isNotEmpty) data.city,
      data.dateLabel,
    ].join(' · ');

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            const CareLineIcon('pin', size: 17, color: _fg),
            const SizedBox(width: 6),
            Flexible(
              child: Text(
                label,
                key: const Key('scene-eyebrow'),
                overflow: TextOverflow.ellipsis,
                style: AppTheme.body(
                  fontSize: 14,
                  fontWeight: FontWeight.w700,
                  color: _fg,
                  height: 1.3,
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 4),
        Text(
          'Smart Care',
          style: AppTheme.heading(
            fontSize: 44,
            fontWeight: FontWeight.w800,
            color: _fg,
            height: 0.98,
          ),
        ),
        const SizedBox(height: 8),
        Row(
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            if (data.iconName != null) ...[
              CareLineIcon(data.iconName!, size: 30, color: _fg),
              const SizedBox(width: 8),
            ],
            Text(
              data.temperature,
              key: const Key('scene-temp'),
              style: AppTheme.heading(
                fontSize: 38,
                fontWeight: FontWeight.w800,
                color: _fg,
                height: 1,
              ),
            ),
            const SizedBox(width: 10),
            Flexible(
              child: Text(
                data.condition,
                key: const Key('scene-condition'),
                overflow: TextOverflow.ellipsis,
                style: AppTheme.body(
                  fontSize: 15,
                  fontWeight: FontWeight.w600,
                  color: _fg,
                  height: 1.2,
                ),
              ),
            ),
          ],
        ),
        if (data.stats.isNotEmpty) ...[
          const SizedBox(height: 12),
          IntrinsicHeight(
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                for (var i = 0; i < data.stats.length; i++)
                  Flexible(
                    child: Container(
                      padding: EdgeInsets.only(
                        left: i == 0 ? 0 : 12,
                        right: 12,
                      ),
                      decoration: BoxDecoration(
                        border: i == 0
                            ? null
                            : Border(
                                left: BorderSide(
                                  color: _fg.withValues(alpha: 0.25),
                                ),
                              ),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            data.stats[i].label,
                            style: AppTheme.body(
                              fontSize: 11.5,
                              fontWeight: FontWeight.w600,
                              color: _fg.withValues(alpha: 0.78),
                              height: 1.2,
                            ),
                          ),
                          const Spacer(),
                          Text(
                            data.stats[i].value,
                            style: AppTheme.heading(
                              fontSize: 18,
                              fontWeight: FontWeight.w800,
                              color: _fg,
                              height: 1.2,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
              ],
            ),
          ),
        ],
      ],
    );
  }
}

/// Gelembung bicara Petak: pil judul, saran, dan ekor ke arah Petak.
class _Bubble extends StatelessWidget {
  const _Bubble({required this.data, required this.maxWidth});

  final CareSceneData data;
  final double maxWidth;

  static (Color, Color) _tone(String tone) => switch (tone) {
        'rain' => (const Color(0xFF1F6F99), Colors.white),
        'drizzle' || 'humid' || 'soft' =>
          (const Color(0xFFDCEDF3), const Color(0xFF1F6F99)),
        'heat' => (const Color(0xFFFDE5CB), const Color(0xFF9A4A12)),
        'proud' => (const Color(0xFF167A38), Colors.white),
        _ => (const Color(0xFFE2F4E5), const Color(0xFF167A38)),
      };

  @override
  Widget build(BuildContext context) {
    final (bg, fg) = _tone(data.tone);

    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          key: const Key('scene-bubble'),
          width: maxWidth,
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 13),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(22),
            boxShadow: const [
              BoxShadow(
                color: Color(0x8017301F),
                blurRadius: 30,
                spreadRadius: -14,
                offset: Offset(0, 14),
              ),
            ],
          ),
          child: AnimatedSize(
            duration: const Duration(milliseconds: 250),
            alignment: Alignment.topCenter,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 10, vertical: 2),
                  decoration: BoxDecoration(
                    color: bg,
                    borderRadius: BorderRadius.circular(99),
                  ),
                  child: Text(
                    data.pill,
                    key: const Key('scene-pill'),
                    style: AppTheme.body(
                      fontSize: 11.5,
                      fontWeight: FontWeight.w800,
                      color: fg,
                      height: 1.5,
                    ),
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  data.message,
                  key: const Key('scene-message'),
                  style: AppTheme.body(
                    fontSize: 14.5,
                    fontWeight: FontWeight.w600,
                    height: 1.4,
                  ),
                ),
                if (data.onRetry != null)
                  InkWell(
                    key: const Key('weather-retry'),
                    onTap: data.onRetry,
                    child: Padding(
                      padding: const EdgeInsets.only(top: 6, bottom: 2),
                      child: Text(
                        'Coba lagi',
                        style: AppTheme.body(
                          fontSize: 13.5,
                          fontWeight: FontWeight.w700,
                          color: const Color(0xFF167A38),
                          height: 1.2,
                        ).copyWith(decoration: TextDecoration.underline),
                      ),
                    ),
                  ),
              ],
            ),
          ),
        ),
        // ekor gelembung menunjuk ke kepala Petak
        CustomPaint(size: const Size(22, 10), painter: _TailPainter()),
      ],
    );
  }
}

class _TailPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final path = Path()
      ..moveTo(0, 0)
      ..lineTo(size.width, 0)
      ..quadraticBezierTo(size.width * 0.62, 0, size.width / 2 + 1, size.height)
      ..quadraticBezierTo(size.width * 0.38, 0, 0, 0)
      ..close();
    canvas.drawPath(path, Paint()..color = Colors.white);
  }

  @override
  bool shouldRepaint(_TailPainter old) => false;
}
