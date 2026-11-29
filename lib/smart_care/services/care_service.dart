import 'package:ecopatch_app/core/api_client.dart';
import 'package:ecopatch_app/smart_care/models/care_task_entry.dart';
import 'package:ecopatch_app/smart_care/models/care_task_options.dart';
import 'package:ecopatch_app/smart_care/models/weather_forecast.dart';

/// Satu halaman hasil `GET /api/care-tasks/` (pagination DRF).
class CareTaskPage {
  const CareTaskPage({
    required this.count,
    required this.hasNext,
    required this.results,
  });

  final int count;
  final bool hasNext;
  final List<CareTaskEntry> results;

  factory CareTaskPage.fromJson(Map<String, dynamic> json) {
    final raw = json['results'];
    return CareTaskPage(
      count: json['count'] as int? ?? (raw is List ? raw.length : 0),
      hasNext: json['next'] != null,
      results: raw is List
          ? raw
              .map((e) => CareTaskEntry.fromJson(e as Map<String, dynamic>))
              .toList()
          : const [],
    );
  }
}

/// Pemanggil endpoint Smart Care: `/api/care-tasks/` dan `/api/weather/`.
///
/// Semua endpoint privat dan difilter `request.user` di server, jadi klien
/// tidak pernah menyaring data milik orang lain.
class CareService {
  CareService({ApiClient? client}) : _client = client ?? ApiClient();

  final ApiClient _client;

  static const String _path = '/care-tasks/';

  /// Token DRF pengguna. Diisi oleh auth setelah login.
  String? get token => _client.token;
  set token(String? value) => _client.token = value;

  Future<CareTaskPage> fetchTasks({
    DateTime? date,
    CareStatusFilter status = CareStatusFilter.all,
    int page = 1,
  }) async {
    final json = await _client.getJson(
      _path,
      query: {
        if (date != null) 'date': formatApiDate(date),
        if (status.queryValue != null) 'completed': status.queryValue!,
        if (page > 1) 'page': '$page',
      },
    );
    return CareTaskPage.fromJson(json);
  }

  Future<CareTaskEntry> createTask({
    required String plantName,
    required String taskType,
    required DateTime dueDate,
    required bool isOutdoor,
    String notes = '',
  }) async {
    final json = await _client.postJson(
      _path,
      _body(plantName, taskType, dueDate, isOutdoor, notes),
    );
    return CareTaskEntry.fromJson(json);
  }

  Future<CareTaskEntry> updateTask(
    int id, {
    required String plantName,
    required String taskType,
    required DateTime dueDate,
    required bool isOutdoor,
    String notes = '',
  }) async {
    final json = await _client.patchJson(
      '$_path$id/',
      _body(plantName, taskType, dueDate, isOutdoor, notes),
    );
    return CareTaskEntry.fromJson(json);
  }

  Future<void> deleteTask(int id) => _client.delete('$_path$id/');

  Future<CareTaskEntry> completeTask(int id) async =>
      CareTaskEntry.fromJson(await _client.postJson('$_path$id/complete/', {}));

  Future<CareTaskEntry> undoTask(int id) async =>
      CareTaskEntry.fromJson(await _client.postJson('$_path$id/undo/', {}));

  /// Cuaca 7 hari dan saran. Server membaca kota dari profil bila [city]
  /// kosong, dan menjawab `503` saat Open-Meteo tidak tersedia.
  Future<WeatherForecast> fetchWeather({String? city}) async {
    final json = await _client.getJson(
      '/weather/',
      query: {
        if (city != null && city.trim().isNotEmpty) 'city': city.trim(),
      },
    );
    return WeatherForecast.fromJson(json);
  }

  Map<String, dynamic> _body(
    String plantName,
    String taskType,
    DateTime dueDate,
    bool isOutdoor,
    String notes,
  ) =>
      {
        'plant_name': plantName.trim(),
        'task_type': taskType,
        'due_date': formatApiDate(dueDate),
        'is_outdoor': isOutdoor,
        'notes': notes.trim(),
      };
}
