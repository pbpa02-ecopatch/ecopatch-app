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

  static const List<String> _daysLong = [
    'Senin', 'Selasa', 'Rabu', 'Kamis', 'Jumat', 'Sabtu', 'Minggu', //
  ];
  static const List<String> _monthsLong = [
    'Januari', 'Februari', 'Maret', 'April', 'Mei', 'Juni', //
    'Juli', 'Agustus', 'September', 'Oktober', 'November', 'Desember',
  ];

  /// `Senin`..`Minggu`.
  static String dayLong(DateTime date) => _daysLong[date.weekday - 1];

  static String monthLong(DateTime date) => _monthsLong[date.month - 1];

  /// `Jumat, 4 Desember 2026`.
  static String dateFull(DateTime date) =>
      '${dayLong(date)}, ${date.day} ${monthLong(date)} ${date.year}';

  /// `Jumat 4 Des`, untuk kota dan tanggal di atas adegan.
  static String dayAndMonth(DateTime date) =>
      '${dayLong(date)} ${date.day} ${monthShort(date)}';

  /// Milimeter dengan koma Indonesia: `5,5`, dan `5` untuk angka bulat.
  static String mm(double value) =>
      value.toStringAsFixed(1).replaceAll('.', ',').replaceAll(',0', '');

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
