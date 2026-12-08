import 'package:ecopatch_app/core/api_client.dart';
import 'package:ecopatch_app/my_ecopatch/models/eco_patch.dart';

class EcoPatchService {
  const EcoPatchService({required ApiClient client}) : _client = client;

  final ApiClient _client;

  Future<List<EcoPatch>> fetchPatches() async {
    const path = '/ecopatches/';
    final token = _client.token;
    final patches = <EcoPatch>[];
    final visited = <String>{};
    Map<String, String>? query;

    while (true) {
      final response = await _client.getJson(path, query: query);
      if (_client.token != token) {
        throw const ApiException(401, 'Sesi sudah berubah.');
      }

      final rows = response['results'] as List<dynamic>;
      patches.addAll(rows.map(
        (row) => EcoPatch.fromJson(row as Map<String, dynamic>),
      ));

      final next = response['next'] as String?;
      if (next == null || next.isEmpty) return patches;

      // Pakai parameter pagination saja agar token tetap dikirim ke API EcoPatch.
      final nextUri = Uri.parse(next);
      if (!nextUri.hasQuery || !visited.add(nextUri.query)) {
        throw const FormatException('Pagination daftar kebun tidak valid.');
      }
      query = nextUri.queryParameters;
    }
  }
}
