/// Tanggal listing dalam format `28 Nov 2026`.
String formatSeedExchangeDate(DateTime? value) {
  if (value == null) return '-';

  const months = [
    'Jan',
    'Feb',
    'Mar',
    'Apr',
    'Mei',
    'Jun',
    'Jul',
    'Agu',
    'Sep',
    'Okt',
    'Nov',
    'Des',
  ];

  final local = value.toLocal();
  return '${local.day} ${months[local.month - 1]} ${local.year}';
}
