/// Satu pilihan filter atau atribut tanaman dengan nilai API dan label tampilan.
class PlantOption {
  const PlantOption(this.value, this.label);

  final String value;
  final String label;
}

/// Pilihan filter & atribut Plant Library, disalin dari `plant_library/models.py` di web.
class PlantOptions {
  const PlantOptions._();

  /// Header User-Agent deskriptif untuk mengunduh gambar (mis. dari Wikimedia).
  static const String imageUserAgent =
      'EcoPatchApp/1.0 (https://github.com/pbpa02-ecopatch/ecopatch-app)';

  static const List<PlantOption> categories = [
    PlantOption('vegetables', 'Sayuran'),
    PlantOption('herbs', 'Herbal'),
    PlantOption('fruit_container', 'Buah & Tanaman Pot'),
    PlantOption('flowers', 'Bunga'),
    PlantOption('indoor_low_light', 'Indoor & Cahaya Rendah'),
    PlantOption('aromatic_useful', 'Aromatik & Serbaguna'),
  ];

  static const List<PlantOption> sunlights = [
    PlantOption('full', 'Cahaya penuh'),
    PlantOption('partial', 'Cahaya sedang'),
    PlantOption('shade', 'Teduh'),
  ];

  static const List<PlantOption> difficulties = [
    PlantOption('easy', 'Mudah'),
    PlantOption('medium', 'Sedang'),
    PlantOption('hard', 'Sulit'),
  ];

  static const List<PlantOption> indoorOutdoors = [
    PlantOption('indoor', 'Dalam ruangan'),
    PlantOption('outdoor', 'Outdoor'),
    PlantOption('both', 'Indoor & Outdoor'),
  ];

  static const List<PlantOption> spaces = [
    PlantOption('balcony', 'Balkon'),
    PlantOption('indoor', 'Pot indoor'),
    PlantOption('terrace', 'Teras'),
    PlantOption('rooftop', 'Atap'),
    PlantOption('small_yard', 'Halaman kecil'),
    PlantOption('any', 'Fleksibel'),
  ];

  static const List<PlantOption> waterings = [
    PlantOption('low', 'Jarang'),
    PlantOption('moderate', 'Sedang'),
    PlantOption('high', 'Sering'),
  ];

  /// Mengembalikan label tampilan dari [value]; nilai tak dikenal dikembalikan apa adanya.
  static String labelOf(List<PlantOption> options, String value) {
    if (value.isEmpty) return '';
    for (final option in options) {
      if (option.value == value) return option.label;
    }
    return value;
  }
}
