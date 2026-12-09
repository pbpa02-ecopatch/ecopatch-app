import 'package:ecopatch_app/core/api_client.dart';
import 'package:ecopatch_app/plant_library/models/plant.dart';

/// Pemanggil endpoint Plant Library di `/api/plants/` serta integrasi
/// EcoPatch (`/api/ecopatches/`) untuk rekomendasi dan tambah tanaman.
class PlantService {
  PlantService({ApiClient? client}) : _client = client ?? ApiClient();

  final ApiClient _client;

  static const String _plantsPath = '/plants/';
  static const String _patchesPath = '/ecopatches/';

  String? get token => _client.token;
  set token(String? value) => _client.token = value;

  Future<PlantPageResult> fetchPlants({
    PlantFilter filter = const PlantFilter(),
    int page = 1,
  }) async {
    final json = await _client.getJson(
      _plantsPath,
      query: filter.toQuery(page: page),
    );
    return PlantPageResult.fromJson(json);
  }

  Future<Plant> fetchPlant(int id) async {
    final json = await _client.getJson('$_plantsPath$id/');
    return Plant.fromJson(json);
  }

  Future<List<Plant>> fetchRecommendations(int patchId) async {
    final json = await _client.getJson(
      '${_plantsPath}recommendations/',
      query: {'patch': '$patchId'},
    );
    return PlantPageResult.fromJson(json).results;
  }

  Future<List<EcoPatchSummary>> fetchUserPatches() async {
    final session = token;
    final patches = <EcoPatchSummary>[];
    final seen = <String>{};
    Map<String, String>? query;
    while (true) {
      final json = await _client.getJson(_patchesPath, query: query);
      if (token != session) {
        throw const ApiException(401, 'Sesi sudah berubah.');
      }
      final raw = json['results'];
      if (raw is! List) {
        throw const FormatException('Daftar kebun tidak valid.');
      }
      patches.addAll(
          raw.whereType<Map<String, dynamic>>().map(EcoPatchSummary.fromJson));

      final next = json['next'] as String?;
      if (next == null || next.isEmpty) return patches;
      final uri = Uri.parse(next);
      if (!uri.hasQuery || !seen.add(uri.query)) {
        throw const FormatException('Pagination daftar kebun tidak valid.');
      }
      query = uri.queryParameters;
    }
  }

  Future<void> addToEcoPatch({
    required int patchId,
    required int plantId,
    int quantity = 1,
    DateTime? plantedAt,
  }) async {
    final session = token;
    final date =
        (plantedAt ?? DateTime.now()).toIso8601String().substring(0, 10);
    await _client.postJson('$_patchesPath$patchId/plants/', {
      'plant': plantId,
      'quantity': quantity,
      'planted_at': date,
    });
    if (token == session) _client.ecoPatchRevision.value++;
  }

  Future<Plant> createPlant(Map<String, dynamic> payload) async {
    final json = await _client.postJson(_plantsPath, payload);
    return Plant.fromJson(json);
  }

  Future<Plant> updatePlant(int id, Map<String, dynamic> payload) async {
    final json = await _client.patchJson('$_plantsPath$id/', payload);
    return Plant.fromJson(json);
  }

  Future<void> deletePlant(int id) => _client.delete('$_plantsPath$id/');
}
