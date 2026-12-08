import 'dart:convert';

import 'package:ecopatch_app/core/api_client.dart';
import 'package:ecopatch_app/plant_library/services/plant_service.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

void main() {
  test('pemilih Plant Library mendapat kebun ke-21', () async {
    final pages = <String?>[];
    final service = PlantService(
        client: ApiClient(
      baseUrl: 'https://ecopatch.example/api',
      token: 'test-token',
      client: MockClient((request) async {
        expect(request.url.path, '/api/ecopatches/');
        expect(request.headers['Authorization'], 'Token test-token');
        final page = request.url.queryParameters['page'];
        pages.add(page);
        final ids = page == '2' ? [21] : List.generate(20, (i) => i + 1);
        return http.Response(
            jsonEncode({
              'results': [
                for (final id in ids) {'id': id, 'name': 'Kebun $id'}
              ],
              'next': page == null ? '/api/ecopatches/?page=2' : null,
            }),
            200);
      }),
    ));
    final patches = await service.fetchUserPatches();
    expect(patches.map((patch) => patch.id), List.generate(21, (i) => i + 1));
    expect(pages, [null, '2']);
  });
}
