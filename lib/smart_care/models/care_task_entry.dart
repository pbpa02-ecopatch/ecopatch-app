import 'dart:convert';

/// Model Dart untuk representasi tugas perawatan dari REST API DRF (`/smart-care/api/care-tasks/`).
class CareTaskEntry {
  final int id;

  /// Id tanaman di My EcoPatch. Null untuk tugas lama yang belum tertaut.
  final int? patchPlant;
  final String plantName;

  /// Nama EcoPatch tempat tanaman berada (kosong bila tugas belum tertaut).
  final String patchName;
  final String taskType;
  final String taskTypeDisplay;
  final DateTime dueDate;
  final String notes;
  final bool isOutdoor;
  final String status;
  final String statusDisplay;
  final String source;
  final DateTime? completedAt;
  final DateTime? createdAt;
  final bool isOverdue;

  CareTaskEntry({
    required this.id,
    this.patchPlant,
    required this.plantName,
    this.patchName = '',
    required this.taskType,
    required this.taskTypeDisplay,
    required this.dueDate,
    required this.notes,
    required this.isOutdoor,
    required this.status,
    required this.statusDisplay,
    required this.source,
    this.completedAt,
    this.createdAt,
    required this.isOverdue,
  });

  bool get isCompleted => status == 'completed';

  /// Salinan dengan status selesai atau belum, untuk menampilkan hasil lebih
  /// dulu sebelum server menjawab (optimistic update). Server tetap yang
  /// menentukan nilai akhirnya.
  CareTaskEntry withCompleted(bool completed, {required DateTime today}) {
    final due = DateTime(dueDate.year, dueDate.month, dueDate.day);
    return CareTaskEntry(
      id: id,
      patchPlant: patchPlant,
      plantName: plantName,
      patchName: patchName,
      taskType: taskType,
      taskTypeDisplay: taskTypeDisplay,
      dueDate: dueDate,
      notes: notes,
      isOutdoor: isOutdoor,
      status: completed ? 'completed' : 'pending',
      statusDisplay: completed ? 'Selesai' : 'Belum selesai',
      source: source,
      completedAt: completed ? DateTime.now() : null,
      createdAt: createdAt,
      isOverdue: !completed && due.isBefore(today),
    );
  }

  factory CareTaskEntry.fromJson(Map<String, dynamic> json) {
    return CareTaskEntry(
      id: json['id'] as int,
      patchPlant: json['patch_plant'] as int?,
      plantName: json['plant_name'] as String? ?? '',
      patchName: json['patch_name'] as String? ?? '',
      taskType: json['task_type'] as String? ?? 'watering',
      taskTypeDisplay: json['task_type_display'] as String? ?? 'Penyiraman',
      dueDate: DateTime.parse(json['due_date'] as String),
      notes: json['notes'] as String? ?? '',
      isOutdoor: json['is_outdoor'] as bool? ?? true,
      status: json['status'] as String? ?? 'pending',
      statusDisplay: json['status_display'] as String? ?? 'Belum selesai',
      source: json['source'] as String? ?? 'manual',
      completedAt: json['completed_at'] != null
          ? DateTime.tryParse(json['completed_at'] as String)
          : null,
      createdAt: json['created_at'] != null
          ? DateTime.tryParse(json['created_at'] as String)
          : null,
      isOverdue: json['is_overdue'] as bool? ?? false,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'patch_plant': patchPlant,
      'plant_name': plantName,
      'task_type': taskType,
      'due_date': "${dueDate.year.toString().padLeft(4, '0')}-${dueDate.month.toString().padLeft(2, '0')}-${dueDate.day.toString().padLeft(2, '0')}",
      'notes': notes,
    };
  }

  static List<CareTaskEntry> fromJsonList(String str) {
    final List<dynamic> data = json.decode(str) as List<dynamic>;
    return data.map((x) => CareTaskEntry.fromJson(x as Map<String, dynamic>)).toList();
  }
}
