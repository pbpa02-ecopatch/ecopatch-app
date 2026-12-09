
import 'package:flutter/foundation.dart';

import 'package:ecopatch_app/core/api_client.dart';
import 'package:ecopatch_app/my_ecopatch/models/eco_patch.dart';
import 'package:ecopatch_app/my_ecopatch/models/patch_plant.dart';
import 'package:ecopatch_app/plant_library/models/plant.dart';
import 'package:ecopatch_app/plant_library/services/plant_service.dart';

class EcoPatchService {
  const EcoPatchService({required ApiClient client}) : _client = client;

  final ApiClient _client;

  ValueListenable<int> get revision => _client.ecoPatchRevision;

  PlantService get library => PlantService(client: _client);
  static const _path = '/ecopatches/';

  Future<EcoPatch> fetchPatch(int id) async =>
      EcoPatch.fromJson(await _client.getJson('$_path$id/'));

  Future<EcoPatch> createPatch(Map<String, dynamic> data) async {
    final result = EcoPatch.fromJson(await _client.postJson(_path, data));
    _client.ecoPatchRevision.value++;
    return result;
  }

  Future<EcoPatch> updatePatch(int id, Map<String, dynamic> data) async {
    final result =
        EcoPatch.fromJson(await _client.patchJson('$_path$id/', data));
    _client.ecoPatchRevision.value++;
    return result;
  }

  Future<void> deletePatch(int id) async {
    await _client.delete('$_path$id/');
    _client.ecoPatchRevision.value++;
  }

  Future<List<EcoPatch>> fetchPatches() => _fetchAll(_path, EcoPatch.fromJson);

  Future<List<PatchPlant>> fetchPlants(int patchId) =>
      _fetchAll('$_path$patchId/plants/', PatchPlant.fromJson);

  Future<void> addPlant(int patchId, Map<String, dynamic> data) async {
    await _client.postJson('$_path$patchId/plants/', data);
    _client.ecoPatchRevision.value++;
  }

  Future<void> updatePlantStatus(int plantId, String status) async {
    await _client.patchJson('/patch-plants/$plantId/', {'status': status});
    _client.ecoPatchRevision.value++;
  }

  Future<void> deletePlant(int plantId) async {
    await _client.delete('/patch-plants/$plantId/');
    _client.ecoPatchRevision.value++;
  }

  Future<List<Plant>> fetchCatalog() async {
    final service = library;
    final plants = <Plant>[];
    for (var page = 1;; page++) {
      final result = await service.fetchPlants(page: page);
      plants.addAll(result.results);
      if (!result.hasNext || result.results.isEmpty) return plants;
    }
  }

  Future<List<T>> _fetchAll<T>(
    String path,
    T Function(Map<String, dynamic>) decode,
  ) async {
    final token = _client.token;
    final rowsFromAllPages = <T>[];
    final visited = <String>{};
    Map<String, String>? query;

    while (true) {
      final response = await _client.getJson(path, query: query);
      if (_client.token != token) {
        throw const ApiException(401, 'Sesi sudah berubah.');
      }

      final rows = response['results'] as List<dynamic>;
      rowsFromAllPages.addAll(rows.map(
        (row) => decode(row as Map<String, dynamic>),
      ));

      final next = response['next'] as String?;
      if (next == null || next.isEmpty) return rowsFromAllPages;

      final nextUri = Uri.parse(next);
      if (!nextUri.hasQuery || !visited.add(nextUri.query)) {
        throw const FormatException('Pagination daftar kebun tidak valid.');
      }
      query = nextUri.queryParameters;
    }
  }
}
