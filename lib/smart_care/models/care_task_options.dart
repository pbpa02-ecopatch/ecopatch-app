import 'package:ecopatch_app/smart_care/models/care_task_entry.dart';

/// Filter status daftar tugas.
enum CareStatusFilter {
  all('Semua'),
  pending('Belum selesai'),
  completed('Selesai');

  const CareStatusFilter(this.label);

  final String label;

  /// Nilai `?completed=` untuk API, atau null bila semua ditampilkan.
  String? get queryValue => switch (this) {
        CareStatusFilter.all => null,
        CareStatusFilter.pending => 'false',
        CareStatusFilter.completed => 'true',
      };
}

/// Pilihan jenis tugas di form.
///
/// Nilai `value` harus sama dengan `TASK_TYPE_CHOICES` di model `CareTask`
/// repo Django. Label tugas yang sudah ada tetap memakai `task_type_display`
/// dari server, jadi daftar ini hanya memengaruhi dropdown form.
class CareTaskType {
  const CareTaskType(this.value, this.label);

  final String value;
  final String label;

  static const List<CareTaskType> all = [
    CareTaskType('watering', 'Penyiraman'),
    CareTaskType('fertilizing', 'Pemupukan'),
    CareTaskType('pruning', 'Pemangkasan'),
    CareTaskType('pest_control', 'Pengendalian hama'),
    CareTaskType('other', 'Lainnya'),
  ];

  /// Jenis untuk tugas yang sedang diubah. Bila server memakai nilai yang
  /// belum ada di daftar, nilainya tetap dipertahankan supaya tidak berubah
  /// diam-diam saat disimpan.
  static List<CareTaskType> withCurrent(CareTaskEntry? task) {
    if (task == null || all.any((type) => type.value == task.taskType)) {
      return all;
    }
    return [...all, CareTaskType(task.taskType, task.taskTypeDisplay)];
  }
}

/// Tanggal dalam format `YYYY-MM-DD` untuk query dan body API.
String formatApiDate(DateTime date) =>
    '${date.year.toString().padLeft(4, '0')}-'
    '${date.month.toString().padLeft(2, '0')}-'
    '${date.day.toString().padLeft(2, '0')}';
