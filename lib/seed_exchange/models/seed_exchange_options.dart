/// Satu pilihan filter dengan nilai API dan label tampilan.
class SeedExchangeOption {
  const SeedExchangeOption(this.value, this.label);

  final String value;
  final String label;
}

/// Pilihan filter Seed Exchange, disalin dari `seed_exchange/models.py` di web.
class SeedExchangeOptions {
  const SeedExchangeOptions._();

  /// Jenis listing (`item_type`).
  static const List<SeedExchangeOption> itemTypes = [
    SeedExchangeOption('seed', 'Seed'),
    SeedExchangeOption('seedling', 'Seedling'),
    SeedExchangeOption('cutting', 'Cutting'),
    SeedExchangeOption('plant', 'Plant'),
  ];

  /// Jenis transaksi (`transaction_type`).
  static const List<SeedExchangeOption> transactionTypes = [
    SeedExchangeOption('giveaway', 'Give Away'),
    SeedExchangeOption('swap', 'Swap'),
  ];

  /// Status listing (`status`).
  static const List<SeedExchangeOption> statuses = [
    SeedExchangeOption('available', 'Available'),
    SeedExchangeOption('requested', 'Menunggu konfirmasi'),
    SeedExchangeOption('reserved', 'Reserved'),
    SeedExchangeOption('completed', 'Completed'),
  ];

  /// Kota yang diterima server (`CITY_CHOICES`).
  static const List<String> cities = [
    'Jakarta',
    'Bogor',
    'Depok',
    'Tangerang',
    'Bekasi',
    'Bandung',
    'Semarang',
    'Yogyakarta',
    'Surabaya',
    'Malang',
    'Medan',
    'Makassar',
  ];

  /// Label dari [value]; nilai tak dikenal dikembalikan apa adanya.
  static String labelOf(List<SeedExchangeOption> options, String value) {
    for (final option in options) {
      if (option.value == value) return option.label;
    }
    return value;
  }
}
