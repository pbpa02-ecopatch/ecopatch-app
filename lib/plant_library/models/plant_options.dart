/// Satu pilihan filter atau atribut tanaman dengan nilai API dan label tampilan.
class PlantOption {
  const PlantOption(this.value, this.label);

  final String value;
  final String label;
}

/// Pilihan filter & atribut Plant Library, selaras dengan model `Plant` di web.
class PlantOptions {
  const PlantOptions._();

  static const List<PlantOption> categories = [
    PlantOption('vegetable', 'Sayuran'),
    PlantOption('herb', 'Herba'),
    PlantOption('fruit', 'Buah'),
    PlantOption('ornamental', 'Tanaman Hias'),
    PlantOption('succulent', 'Sukulen'),
  ];

  static const List<PlantOption> sunlights = [
    PlantOption('full', 'Cahaya penuh'),
    PlantOption('partial', 'Cahaya sebagian'),
    PlantOption('shade', 'Teduh'),
  ];

  static const List<PlantOption> difficulties = [
    PlantOption('easy', 'Mudah dirawat'),
    PlantOption('medium', 'Perawatan sedang'),
    PlantOption('hard', 'Butuh perhatian'),
  ];

  static const List<PlantOption> indoorOutdoors = [
    PlantOption('indoor', 'Indoor'),
    PlantOption('outdoor', 'Outdoor'),
    PlantOption('both', 'Indoor & Outdoor'),
  ];

  static const List<PlantOption> spaces = [
    PlantOption('small', 'Ruang sempit'),
    PlantOption('medium', 'Ruang sedang'),
    PlantOption('large', 'Ruang luas'),
  ];

  static const List<PlantOption> waterings = [
    PlantOption('low', 'Jarang'),
    PlantOption('moderate', 'Sedang'),
    PlantOption('frequent', 'Sering'),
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
