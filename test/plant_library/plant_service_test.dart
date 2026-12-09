import 'dart:async';
import 'dart:convert';

import 'package:ecopatch_app/core/api_client.dart';
import 'package:ecopatch_app/plant_library/models/plant.dart';
import 'package:ecopatch_app/plant_library/services/plant_service.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

const Map<String, String> _jsonHeaders = {
  'content-type': 'application/json',
};

Map<String, dynamic> _plantJson({int id = 1, String name = 'Bayam Hijau'}) => {
      'id': id,
      'name': name,
      'scientific_name': 'Amaranthus tricolor',
      'category': 'vegetables',
      'sunlight': 'full',
      'difficulty': 'easy',
      'indoor_outdoor': 'outdoor',
      'space_requirement': 'balcony',
      'watering': 'high',
      'description': 'Cepat panen.',
      'image_url': null,
    };

PlantService _service(
  Future<http.Response> Function(http.Request request) handler, {
  String? token,
  Duration timeout = const Duration(seconds: 15),
}) {
  return PlantService(
    timeout: timeout,
    client: ApiClient(
      client: MockClient(handler),
      baseUrl: 'https://example.test/api/',
      token: token,
    ),
  );
}

void main() {
  group('PlantService', () {
    test('fetchUserPatches mengikuti pagination melalui origin API', () async {
      final pages = <String?>[];
      final service = _service((request) async {
        expect(request.url.host, 'example.test');
        expect(request.url.path, '/api/ecopatches/');
        expect(request.headers['authorization'], 'Token token-user');
        final page = request.url.queryParameters['page'];
        pages.add(page);
        return http.Response(
            jsonEncode({
              'results': [
                {'id': page == null ? 1 : 2, 'name': 'Balkon'},
              ],
              'next': page == null
                  ? 'http://legacy.example/api/ecopatches/?page=2'
                  : null,
            }),
            200,
            headers: _jsonHeaders);
      }, token: 'token-user');

      expect(
          (await service.fetchUserPatches()).map((patch) => patch.id), [1, 2]);
      expect(pages, [null, '2']);
    });

    test('fetchUserPatches berhenti jika token berubah saat request', () async {
      final response = Completer<http.Response>();
      final service = _service((_) => response.future, token: 'first');
      final pending = service.fetchUserPatches();
      final assertion = expectLater(
        pending,
        throwsA(isA<ApiException>()
            .having((error) => error.statusCode, 'status', 401)),
      );
      service.token = 'second';
      response.complete(http.Response(
        '{"results":[],"next":"?page=2"}',
        200,
        headers: _jsonHeaders,
      ));
      await assertion;
    });

    test('fetchPlants menolak respons tanpa daftar results', () async {
      final service = _service((_) async =>
          http.Response('{"count":0}', 200, headers: _jsonHeaders));
      await expectLater(service.fetchPlants(), throwsFormatException);
    });

    test('fetchPlants mengirim query filter dan membaca pagination', () async {
      late http.Request captured;
      final service = _service((request) async {
        captured = request;
        return http.Response(
          jsonEncode({
            'count': 1,
            'next': 'https://example.test/api/plants/?page=2',
            'previous': null,
            'results': [_plantJson()],
          }),
          200,
          headers: _jsonHeaders,
        );
      });

      final page = await service.fetchPlants(
        filter: const PlantFilter(
          search: 'bayam',
          category: 'vegetables',
          sunlight: 'full',
          difficulty: 'easy',
          indoorOutdoor: 'outdoor',
          space: 'balcony',
        ),
      );

      expect(captured.url.path, '/api/plants/');
      expect(captured.url.queryParameters, {
        'search': 'bayam',
        'category': 'vegetables',
        'sunlight': 'full',
        'difficulty': 'easy',
        'indoor_outdoor': 'outdoor',
        'space_requirement': 'balcony',
      });
      expect(page.count, 1);
      expect(page.hasNext, isTrue);
      expect(page.results.single.name, 'Bayam Hijau');
    });

    test('fetchRecommendations mengirim token dan query patch', () async {
      late http.Request captured;
      final service = _service(
        (request) async {
          captured = request;
          return http.Response(
            jsonEncode([
              {
                'reason': 'Sesuai ruang sempit',
                'plant': _plantJson(id: 3, name: 'Mint'),
              },
            ]),
            200,
            headers: _jsonHeaders,
          );
        },
        token: 'tok-123',
      );

      final recs = await service.fetchRecommendations(12);

      expect(captured.url.path, '/api/plants/recommendations/');
      expect(captured.url.queryParameters, {'patch': '12'});
      expect(captured.headers['Authorization'], 'Token tok-123');
      expect(recs.single.name, 'Mint');
      expect(recs.single.recommendationReason, 'Sesuai ruang sempit');
    });

    test('addToEcoPatch mengirim POST ke /ecopatches/<id>/plants/', () async {
      late http.Request captured;
      final service = _service(
        (request) async {
          captured = request;
          return http.Response(
            jsonEncode({'id': 9, 'plant': 1, 'quantity': 3}),
            201,
            headers: _jsonHeaders,
          );
        },
        token: 'tok-123',
      );

      await service.addToEcoPatch(
        patchId: 5,
        plantId: 1,
        quantity: 3,
        plantedAt: DateTime(2026, 11, 30),
      );

      expect(captured.method, 'POST');
      expect(captured.url.path, '/api/ecopatches/5/plants/');
      expect(jsonDecode(captured.body), {
        'plant': 1,
        'quantity': 3,
        'planted_at': '2026-11-30',
      });
    });

    test('createPlant meneruskan validasi 400 DRF sebagai ApiException',
        () async {
      final service = _service(
        (_) async => http.Response(
          jsonEncode({
            'name': ['Nama tanaman wajib diisi.'],
          }),
          400,
          headers: _jsonHeaders,
        ),
        token: 'admin-tok',
      );

      expect(
        () => service.createPlant({'name': ''}),
        throwsA(
          isA<ApiException>()
              .having((e) => e.statusCode, 'statusCode', 400)
              .having(
            (e) => e.fields['name'],
            'fields[name]',
            ['Nama tanaman wajib diisi.'],
          ),
        ),
      );
    });

    test('fetchPlants melempar TimeoutException bila server menggantung',
        () async {
      final neverCompletes = Completer<http.Response>();
      final service = _service(
        (_) => neverCompletes.future,
        timeout: const Duration(milliseconds: 50),
      );

      await expectLater(
        service.fetchPlants(),
        throwsA(isA<TimeoutException>()),
      );
    });
  });
}
