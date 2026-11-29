/// Pemformat tanggal Bahasa Indonesia tanpa paket `intl`.
class CareFormat {
  const CareFormat._();

  static const List<String> _days = [
    'Sen', 'Sel', 'Rab', 'Kam', 'Jum', 'Sab', 'Min', //
  ];
  static const List<String> _months = [
    'Jan', 'Feb', 'Mar', 'Apr', 'Mei', 'Jun', //
    'Jul', 'Agu', 'Sep', 'Okt', 'Nov', 'Des',
  ];

  /// `Sen`..`Min` (`DateTime.weekday` bernilai 1 untuk Senin).
  static String dayShort(DateTime date) => _days[date.weekday - 1];

  static String monthShort(DateTime date) => _months[date.month - 1];

  /// `29 Nov 2026`.
  static String dateLong(DateTime date) =>
      '${date.day} ${monthShort(date)} ${date.year}';

  /// `Sab, 29 Nov 2026`.
  static String dateWithDay(DateTime date) =>
      '${dayShort(date)}, ${dateLong(date)}';

  static bool sameDay(DateTime a, DateTime b) =>
      a.year == b.year && a.month == b.month && a.day == b.day;

  /// Angka tanpa desimal bila bulat: `29`, `29.5`.
  static String number(double value) =>
      value == value.roundToDouble()
          ? value.toStringAsFixed(0)
          : value.toStringAsFixed(1);
}
