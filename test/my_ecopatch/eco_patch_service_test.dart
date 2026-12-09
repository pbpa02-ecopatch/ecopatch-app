import 'dart:convert';

import 'package:ecopatch_app/core/api_client.dart';
import 'package:ecopatch_app/my_ecopatch/services/eco_patch_service.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

void main() {
  test('membaca seluruh halaman kebun dengan token dari klien bersama',
      () async {
    final requests = <http.Request>[];
    final service = EcoPatchService(
        client: ApiClient(
      baseUrl: 'https://ecopatch.example/api',
      token: 'token-test',
      client: MockClient((request) async {
        requests.add(request);
        final first = request.url.queryParameters['page'] == null;
        return http.Response(
            jsonEncode({
              'results': [
                {
                  'id': first ? 1 : 2,
                  'name': first ? 'Balkon' : 'Teras',
                  'size_m2': first ? '2.50' : 4,
                },
              ],
              'next': first
                  ? 'https://ecopatch.example/api/ecopatches/?page=2'
                  : null,
            }),
            200);
      }),
    ));

    final patches = await service.fetchPatches();
    expect(patches.map((patch) => patch.name), ['Balkon', 'Teras']);
    expect(patches.map((patch) => patch.sizeM2), [2.5, 4.0]);
    expect(requests.map((request) => request.url.path),
        ['/api/ecopatches/', '/api/ecopatches/']);
    expect(
        requests.every((request) =>
            request.headers['Authorization'] == 'Token token-test'),
        isTrue);
  });
}
