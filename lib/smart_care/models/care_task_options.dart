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
/// Nilainya sama dengan `CareTask.TaskType` di repo Django. Label tugas yang
/// sudah ada tetap memakai `task_type_display` dari server.
class CareTaskType {
  const CareTaskType(this.value, this.label);

  final String value;
  final String label;

  static const List<CareTaskType> all = [
    CareTaskType('watering', 'Penyiraman'),
    CareTaskType('fertilizing', 'Pemupukan'),
    CareTaskType('pruning', 'Pemangkasan'),
    CareTaskType('repotting', 'Ganti pot'),
    CareTaskType('harvesting', 'Panen'),
    CareTaskType('inspection', 'Pemeriksaan'),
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

/// Tanaman di My EcoPatch yang bisa diberi tugas (`GET /api/care-tasks/plants/`).
class CarePlant {
  const CarePlant({
    required this.id,
    required this.name,
    required this.place,
    required this.isOutdoor,
  });

  final int id;
  final String name;

  /// Nama EcoPatch tempat tanaman ini berada.
  final String place;
  final bool isOutdoor;

  /// `Cabai (Balkon)`, supaya tanaman sama di dua tempat tetap bisa dibedakan.
  String get label => place.isEmpty ? name : '$name ($place)';

  factory CarePlant.fromJson(Map<String, dynamic> json) => CarePlant(
        id: json['id'] as int,
        name: json['name'] as String? ?? '',
        place: json['place'] as String? ?? '',
        isOutdoor: json['is_outdoor'] as bool? ?? true,
      );
}

/// Tanggal dalam format `YYYY-MM-DD` untuk query dan body API.
String formatApiDate(DateTime date) =>
    '${date.year.toString().padLeft(4, '0')}-'
    '${date.month.toString().padLeft(2, '0')}-'
    '${date.day.toString().padLeft(2, '0')}';

/// Server hanya menerima tanggal tugas dalam jendela ini dari hari ini.
const int careDateWindowDays = 30;
