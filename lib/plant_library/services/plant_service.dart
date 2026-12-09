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
    final json = await _client
        .getJson('${_plantsPath}recommendations/', query: {'patch': '$patchId'})
        .timeout(timeout);
    return PlantPageResult.fromJson(json).results;
  }

  Future<List<EcoPatchSummary>> fetchUserPatches() async {
    final json = await _client.getJson(_patchesPath).timeout(timeout);
    final raw = json['results'];
    if (raw is! List) return const [];
    return raw
        .whereType<Map<String, dynamic>>()
        .map(EcoPatchSummary.fromJson)
        .toList();
  }

  Future<void> addToEcoPatch({
    required int patchId,
    required int plantId,
    int quantity = 1,
    DateTime? plantedAt,
  }) async {
    final date = (plantedAt ?? DateTime.now()).toIso8601String().substring(0, 10);
    await _client.postJson('$_patchesPath$patchId/plants/', {
      'plant': plantId,
      'quantity': quantity,
      'planted_at': date,
    }).timeout(timeout);
  }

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
