import 'package:ecopatch_app/core/api_client.dart';
import 'package:ecopatch_app/plant_library/models/plant.dart';

/// Pemanggil endpoint Plant Library di `/api/plants/` serta integrasi
/// EcoPatch (`/api/ecopatches/`) untuk rekomendasi dan tambah tanaman.
class PlantService {
  PlantService({
    ApiClient? client,
    this.timeout = const Duration(seconds: 15),
  }) : _client = client ?? ApiClient();

  final ApiClient _client;
  final Duration timeout;

  static const String _plantsPath = '/plants/';
  static const String _patchesPath = '/ecopatches/';

  String? get token => _client.token;
  set token(String? value) => _client.token = value;

  Future<PlantPageResult> fetchPlants({
    PlantFilter filter = const PlantFilter(),
    int page = 1,
  }) async {
    final json = await _client
        .getJson(_plantsPath, query: filter.toQuery(page: page))
        .timeout(timeout);
    return PlantPageResult.fromJson(json);
  }

  Future<Plant> fetchPlant(int id) async {
    final json = await _client.getJson('$_plantsPath$id/').timeout(timeout);
    return Plant.fromJson(json);
  }

  Future<List<Plant>> fetchRecommendations(int patchId) async {
    final json = await _client.getJson('${_plantsPath}recommendations/',
        query: {'patch': '$patchId'}).timeout(timeout);
    return PlantPageResult.fromJson(json).results;
  }

  Future<List<EcoPatchSummary>> fetchUserPatches() async {
    final patches = <int, EcoPatchSummary>{};
    await for (final item in _patchRows(_patchesPath, sessionToken: token)) {
      final patch = EcoPatchSummary.fromJson(item);
      if (patch.id > 0) patches[patch.id] = patch;
    }
    return patches.values.toList();
  }

  /// A matching row is evidence for the user, but can predate the POST.
  Future<bool> hasMatchingPatchPlant({
    required int patchId,
    required int plantId,
    required int quantity,
    required DateTime plantedAt,
  }) async {
    final date = _dateOnly(plantedAt);
    await for (final row
        in _patchRows('$_patchesPath$patchId/plants/', sessionToken: token)) {
      if (row['plant'] == plantId &&
          row['quantity'] == quantity &&
          row['planted_at'] == date) {
        return true;
      }
    }
    return false;
  }

  Stream<Map<String, dynamic>> _patchRows(
    String path, {
    required String? sessionToken,
  }) async* {
    var page = 1;
    while (true) {
      if (token != sessionToken) {
        throw const ApiException(401, 'Sesi telah berubah.');
      }
      final json = await _client
          .getJson(path, query: page == 1 ? null : {'page': '$page'})
          .timeout(timeout);

      if (token != sessionToken) {
        throw const ApiException(401, 'Sesi telah berubah.');
      }
      final raw = json['results'];
      if (raw is! List) {
        throw const FormatException('Daftar EcoPatch tidak valid.');
      }
      for (final item in raw.whereType<Map<String, dynamic>>()) {
        if (token != sessionToken) {
          throw const ApiException(401, 'Sesi telah berubah.');
        }
        yield item;
      }
      final next = json['next'];
      if (next == null || next == '') return;

      // Gunakan nomor halaman saja agar token tetap dikirim ke base URL app.
      final nextPage = next is String
          ? int.tryParse(Uri.tryParse(next)?.queryParameters['page'] ?? '')
          : null;
      if (nextPage == null || nextPage <= page) {
        throw const FormatException('Halaman EcoPatch berikutnya tidak valid.');
      }
      page = nextPage;
    }
  }

  Future<void> addToEcoPatch({
    required int patchId,
    required int plantId,
    int quantity = 1,
    DateTime? plantedAt,
  }) async {
    final date = _dateOnly(plantedAt ?? DateTime.now());
    await _client.postJson('$_patchesPath$patchId/plants/', {
      'plant': plantId,
      'quantity': quantity,
      'planted_at': date,
    }).timeout(timeout);

    _client.ecoPatchRevision.value++;
  }

  String _dateOnly(DateTime value) => value.toIso8601String().substring(0, 10);

  Future<Plant> createPlant(Map<String, dynamic> payload) async {
    final json = await _client.postJson(_plantsPath, payload).timeout(timeout);
    return Plant.fromJson(json);
  }

  Future<Plant> updatePlant(int id, Map<String, dynamic> payload) async {
    final json =
        await _client.patchJson('$_plantsPath$id/', payload).timeout(timeout);
    return Plant.fromJson(json);
  }

  Future<void> deletePlant(int id) =>
      _client.delete('$_plantsPath$id/').timeout(timeout);
}
