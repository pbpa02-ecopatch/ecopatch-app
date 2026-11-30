import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';

/// Suasana Petak, sama dengan empat wajah di halaman Smart Care web.
enum PetakMood {
  /// Hari cerah: bersemangat, kedua tangan terangkat.
  cheer,

  /// Hari berawan: senang.
  happy,

  /// Hari hujan atau cuaca belum jelas: penasaran.
  curious,

  /// Semua tugas hari itu selesai: bangga.
  proud,
}

/// Lokasi aset gambar Smart Care. Semuanya digambar ulang dari SVG di repo web
/// (`smart_care/templates/smart_care/_petak_faces.html` dan `_scene_art.html`).
class CareArt {
  const CareArt._();

  static const _dir = 'assets/smart_care';

  /// Animasi yang berulang terus (napas Petak, hujan, awan). Test mematikannya
  /// lewat `test/flutter_test_config.dart` supaya `pumpAndSettle` bisa selesai.
  static bool animateAmbient = true;

  static String petak(PetakMood mood) => '$_dir/petak_${mood.name}.svg';
  static const balcony = '$_dir/balcony.svg';
  static const umbrella = '$_dir/umbrella.svg';
  static const skylineFar = '$_dir/skyline_far.svg';
  static const skylineNear = '$_dir/skyline_near.svg';

  /// Rasio gambar Petak: viewBox `-10 -10 420 410`.
  static const petakAspect = 420 / 410;
}

/// Petak si maskot: bernapas pelan dan berganti wajah dengan halus.
///
/// Animasi dimatikan bila sistem meminta (`disableAnimations`), jadi test dan
/// pengguna yang mengurangi gerakan melihat gambar diam.
class PetakMascot extends StatefulWidget {
  const PetakMascot({
    super.key,
    required this.mood,
    required this.width,
    this.semanticLabel,
  });

  final PetakMood mood;
  final double width;
  final String? semanticLabel;

  @override
  State<PetakMascot> createState() => _PetakMascotState();
}

class _PetakMascotState extends State<PetakMascot>
    with SingleTickerProviderStateMixin {
  late final AnimationController _breath = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 3800),
  );

  bool _animate = true;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final still = MediaQuery.maybeDisableAnimationsOf(context) ?? false;
    _animate = !still && CareArt.animateAmbient;
    if (_animate) {
      if (!_breath.isAnimating) _breath.repeat(reverse: true);
    } else {
      _breath.stop();
    }
  }

  @override
  void dispose() {
    _breath.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final height = widget.width / CareArt.petakAspect;
    final art = SizedBox(
      width: widget.width,
      height: height,
      child: AnimatedSwitcher(
        duration: const Duration(milliseconds: 400),
        child: SvgPicture.asset(
          CareArt.petak(widget.mood),
          key: ValueKey(widget.mood),
          width: widget.width,
          height: height,
        ),
      ),
    );

    return Semantics(
      label: widget.semanticLabel ?? 'Petak, maskot EcoPatch',
      image: true,
      excludeSemantics: true,
      child: AnimatedBuilder(
        animation: _breath,
        child: art,
        builder: (context, child) {
          final lift = _animate
              ? -4 * (widget.width / 190) * Curves.easeInOut.transform(_breath.value)
              : 0.0;
          return Transform.translate(offset: Offset(0, lift), child: child);
        },
      ),
    );
  }
}

/// Ikon garis (24 x 24) yang sama dengan ikon web: jenis tugas dan cuaca.
class CareLineIcon extends StatelessWidget {
  const CareLineIcon(this.name, {super.key, this.size = 20, required this.color});

  /// Jenis tugas (`watering`, ...) atau cuaca (`sun`, `cloudsun`, `cloud`,
  /// `rain`) atau ikon umum (`pin`, `calendar`, `plus`, `chevron-left`, ...).
  final String name;
  final double size;
  final Color color;

  static const _paths = <String, String>{
    // jenis tugas (templates/smart_care/_type_icon.html)
    'watering':
        '<path d="M12 3.2c3.2 3.8 5.6 6.7 5.6 9.7a5.6 5.6 0 0 1-11.2 0c0-3 2.4-5.9 5.6-9.7z"/>',
    'fertilizing':
        '<path d="M12 21v-8"/><path d="M12 13c0-3.5-2.5-5.5-6-5.5 0 3.5 2.5 5.5 6 5.5z"/><path d="M12 11c0-3 2.2-5 5.5-5 0 3-2.2 5-5.5 5z"/>',
    'pruning':
        '<circle cx="6" cy="6" r="3"/><circle cx="6" cy="18" r="3"/><path d="M8.1 7.9L20 19M8.1 16.1L20 5"/>',
    'repotting':
        '<path d="M5 9h14l-1.6 10.3a2 2 0 0 1-2 1.7H8.6a2 2 0 0 1-2-1.7L5 9z"/><path d="M4 9h16"/><path d="M12 9V5.5"/><path d="M12 5.5c-2 0-3.2-1-3.5-2.5 2 0 3.3.8 3.5 2.5z"/>',
    'harvesting':
        '<path d="M3 10h18l-1.8 9a2 2 0 0 1-2 1.6H6.8a2 2 0 0 1-2-1.6L3 10z"/><path d="M8 10l3-6M16 10l-3-6"/><path d="M9 14v3M12 14v3M15 14v3"/>',
    'inspection': '<circle cx="11" cy="11" r="6"/><path d="M20 20l-4.2-4.2"/>',
    // cuaca (smart_care.js, ICONS)
    'rain':
        '<path d="M7 15a4 4 0 0 1-.6-7.96A5.5 5.5 0 0 1 17 6.5 4.3 4.3 0 0 1 17 15H7z"/><path d="M8 18l-1 2.5M12 18l-1 2.5M16 18l-1 2.5"/>',
    'cloud':
        '<path d="M7 18a4 4 0 0 1-.6-7.96A5.5 5.5 0 0 1 17 9.5 4.3 4.3 0 0 1 17 18H7z"/>',
    'cloudsun':
        '<path d="M12 3v1.5M5 6l1 1M19 6l-1 1M3.5 12H5"/><path d="M8 11a4 4 0 0 1 7.5-1"/><path d="M8 20a3.5 3.5 0 0 1-.4-7A5 5 0 0 1 17.5 13 3.7 3.7 0 0 1 17 20H8z"/>',
    'sun':
        '<circle cx="12" cy="12" r="4"/><path d="M12 3v2M12 19v2M3 12h2M19 12h2M5.6 5.6l1.4 1.4M17 17l1.4 1.4M5.6 18.4L7 17M17 7l1.4-1.4"/>',
    // umum
    'pin':
        '<path d="M12 21s-6.5-5.6-6.5-11a6.5 6.5 0 0 1 13 0c0 5.4-6.5 11-6.5 11z"/><circle cx="12" cy="10" r="2.4"/>',
    'calendar':
        '<rect x="4" y="5.5" width="16" height="14.5" rx="3"/><path d="M8 3.5v4M16 3.5v4M4 10h16"/>',
    'plus': '<path d="M12 5v14M5 12h14"/>',
    'chevron-left': '<path d="M15 6l-6 6 6 6"/>',
    'chevron-right': '<path d="M9 6l6 6-6 6"/>',
    'chevron-down': '<path d="M6 9l6 6 6-6"/>',
    'check': '<path d="M5 12.5l4.5 4.5L19 7.5"/>',
    'alert':
        '<circle cx="12" cy="12" r="9"/><path d="M12 8v5M12 16.5h.01"/>',
    'sprig':
        '<path d="M12 21v-9"/><path d="M12 12c0-3.6-2.6-5.6-6.4-5.6 0 3.6 2.6 5.6 6.4 5.6z"/><path d="M12 10c0-3.2 2.3-5.2 6-5.2 0 3.2-2.3 5.2-6 5.2z"/>',
    'edit':
        '<path d="M4 20l1-4L16.5 4.5a2.1 2.1 0 0 1 3 3L8 19l-4 1z"/><path d="M14.5 6.5l3 3"/>',
    'trash': '<path d="M4 7h16M9 7V4.5h6V7M6.5 7l1 13h9l1-13"/>',
  };

  static String _hex(Color c) {
    final rgb = c.toARGB32() & 0xFFFFFF;
    return '#${rgb.toRadixString(16).padLeft(6, '0')}';
  }

  @override
  Widget build(BuildContext context) {
    final body = _paths[name] ?? _paths['inspection']!;
    final svg = '<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 24 24" '
        'fill="none" stroke="${_hex(color)}" stroke-width="1.9" '
        'stroke-linecap="round" stroke-linejoin="round">$body</svg>';
    return SvgPicture.string(svg, width: size, height: size);
  }
}
