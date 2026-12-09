import 'dart:convert';
import 'dart:typed_data';

import 'package:ecopatch_app/core/api_client.dart';
import 'package:ecopatch_app/seed_exchange/models/seed_exchange.dart';
import 'package:ecopatch_app/seed_exchange/services/seed_exchange_service.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

const Map<String, String> _jsonHeaders = {
  'content-type': 'application/json',
};

Map<String, dynamic> _listingJson({
  int id = 1,
  String status = 'available',
}) =>
    {
      'id': id,
      'title': 'Bibit Mint',
      'item_type': 'seedling',
      'item_type_display': 'Seedling',
      'plant_name': 'Mint',
      'city': 'Depok',
      'transaction_type': 'swap',
      'transaction_type_display': 'Swap',
      'status': status,
      'status_display': 'Available',
      'description': 'Stek sehat siap tanam.',
      'image': null,
      'owner': 'rheina',
      'owner_contact': '',
      'is_owner': false,
      'created_at': '2026-11-20T10:15:00Z',
      'updated_at': '2026-11-20T10:15:00Z',
    };

SeedExchangeService _service(
  Future<http.Response> Function(http.Request request) handler,
) {
  final client = MockClient(handler);
  return SeedExchangeService(
    client: ApiClient(client: client, baseUrl: 'https://example.test/api/'),
  );
}

String? _authorization(http.Request request) {
  for (final entry in request.headers.entries) {
    if (entry.key.toLowerCase() == 'authorization') return entry.value;
  }
  return null;
}

void main() {
  group('SeedExchangeService membaca', () {
    test('mengirim filter dan membaca hasil pagination', () async {
      late http.Request captured;
      final service = _service((request) async {
        captured = request;
        return http.Response(
          jsonEncode({
            'count': 1,
            'next': null,
            'previous': null,
            'results': [_listingJson()],
          }),
          200,
          headers: _jsonHeaders,
        );
      });

      final page = await service.fetchListings(
        filter: const SeedExchangeFilter(
          itemType: 'seedling',
          city: 'Depok',
          search: 'mint',
          mine: true,
        ),
        page: 2,
      );

      expect(captured.method, 'GET');
      expect(captured.url.path, '/api/seeds/');
      expect(captured.url.queryParameters, {
        'item_type': 'seedling',
        'city': 'Depok',
        'search': 'mint',
        'mine': 'true',
        'page': '2',
      });
      expect(page.count, 1);
      expect(page.results.single.title, 'Bibit Mint');
    });

    test('detail memakai id dan token dikirim sebagai Authorization', () async {
      late http.Request captured;
      final service = _service((request) async {
        captured = request;
        return http.Response(
          jsonEncode(_listingJson(id: 4)),
          200,
          headers: _jsonHeaders,
        );
      });
      service.token = 'abc123';

      final listing = await service.fetchListing(4);

      expect(captured.url.path, '/api/seeds/4/');
      expect(_authorization(captured), 'Token abc123');
      expect(listing.id, 4);
    });

    test('guest tidak mengirim header Authorization', () async {
      late http.Request captured;
      final service = _service((request) async {
        captured = request;
        return http.Response(
          jsonEncode({
            'count': 0,
            'next': null,
            'previous': null,
            'results': <dynamic>[],
          }),
          200,
          headers: _jsonHeaders,
        );
      });

      await service.fetchListings();

      expect(_authorization(captured), isNull);
    });
  });

  group('SeedExchangeService menulis', () {
    test('createListing mengirim multipart beserta foto', () async {
      late http.Request captured;
      final service = _service((request) async {
        captured = request;
        return http.Response(
          jsonEncode(_listingJson()),
          201,
          headers: _jsonHeaders,
        );
      });
      service.token = 'abc123';

      final listing = await service.createListing(
        title: 'Bibit Mint',
        itemType: 'seedling',
        city: 'Depok',
        transactionType: 'swap',
        plantName: 'Mint',
        description: 'Stek sehat siap tanam.',
        image: Uint8List.fromList([137, 80, 78, 71]),
        imageName: 'mint.png',
      );

      final body = utf8.decode(captured.bodyBytes, allowMalformed: true);

      expect(captured.method, 'POST');
      expect(captured.url.path, '/api/seeds/');
      expect(_authorization(captured), 'Token abc123');
      expect(captured.headers['content-type'], contains('multipart/form-data'));
      expect(body, contains('name="title"'));
      expect(body, contains('Bibit Mint'));
      expect(body, contains('name="plant_name"'));
      expect(body, contains('name="image"'));
      expect(body, contains('filename="mint.png"'));
      expect(body, contains('content-type: image/png'));
      expect(listing.title, 'Bibit Mint');
    });

    test('updateListing memakai PATCH ke detail', () async {
      late http.Request captured;
      final service = _service((request) async {
        captured = request;
        return http.Response(
          jsonEncode(_listingJson(id: 9)),
          200,
          headers: _jsonHeaders,
        );
      });
      service.token = 'abc123';

      await service.updateListing(
        9,
        title: 'Bibit Mint Baru',
        itemType: 'cutting',
        city: 'Bogor',
        transactionType: 'giveaway',
      );

      final body = utf8.decode(captured.bodyBytes, allowMalformed: true);

      expect(captured.method, 'PATCH');
      expect(captured.url.path, '/api/seeds/9/');
      expect(body, contains('Bibit Mint Baru'));
      expect(body, contains('cutting'));
    });

    test('book mengirim POST ke sub-URL aksi', () async {
      late http.Request captured;
      final service = _service((request) async {
        captured = request;
        return http.Response(
          jsonEncode(_listingJson(id: 7, status: 'requested')),
          200,
          headers: _jsonHeaders,
        );
      });
      service.token = 'abc123';

      final listing = await service.book(7);

      expect(captured.method, 'POST');
      expect(captured.url.path, '/api/seeds/7/book/');
      expect(listing.isRequested, isTrue);
      expect(service.hasBooked(7), isTrue);
    });

    test('cancel melepas penanda booking sesi', () async {
      var requests = 0;
      final service = _service((request) async {
        requests += 1;
        return http.Response(
          jsonEncode(
            _listingJson(
              id: 7,
              status: requests == 1 ? 'requested' : 'available',
            ),
          ),
          200,
          headers: _jsonHeaders,
        );
      });
      service.token = 'abc123';

      await service.book(7);
      expect(service.hasBooked(7), isTrue);

      final listing = await service.cancel(7);

      expect(service.hasBooked(7), isFalse);
      expect(listing.isAvailable, isTrue);
    });

    test('clearBookings mengosongkan snapshot sesi', () {
      final service = _service(
        (request) async => http.Response('{}', 200),
      );
      service.rememberBooking(
        SeedExchange.fromJson(_listingJson(id: 7, status: 'requested')),
      );

      expect(service.hasBooked(7), isTrue);
      expect(service.bookedListings, hasLength(1));

      service.clearBookings();

      expect(service.hasBooked(7), isFalse);
      expect(service.bookedListings, isEmpty);
    });

    test('deleteListing mengirim DELETE ke detail', () async {
      late http.Request captured;
      final service = _service((request) async {
        captured = request;
        return http.Response('', 204);
      });
      service.token = 'abc123';

      await service.deleteListing(7);

      expect(captured.method, 'DELETE');
      expect(captured.url.path, '/api/seeds/7/');
      expect(_authorization(captured), 'Token abc123');
    });
  });

  group('SeedExchangeService error', () {
    test('request yang menggantung berhenti dengan ApiException 408', () async {
      final service = SeedExchangeService(
        client: ApiClient(
          client: MockClient((request) async {
            await Future<void>.delayed(const Duration(milliseconds: 50));
            return http.Response('{}', 200, headers: _jsonHeaders);
          }),
          baseUrl: 'https://example.test/api/',
          timeout: const Duration(milliseconds: 10),
        ),
      );

      await expectLater(
        service.fetchListings(),
        throwsA(
          isA<ApiException>()
              .having((error) => error.statusCode, 'statusCode', 408)
              .having(
                (error) => error.message,
                'message',
                contains('terlalu lama'),
              ),
        ),
      );
    });

    test('error validasi per field menjadi ApiException', () async {
      final service = _service(
        (request) async => http.Response(
          jsonEncode({
            'title': ['Judul wajib diisi.'],
          }),
          400,
          headers: _jsonHeaders,
        ),
      );
      service.token = 'abc123';

      await expectLater(
        service.createListing(
          title: '',
          itemType: 'seed',
          city: 'Depok',
          transactionType: 'swap',
        ),
        throwsA(
          isA<ApiException>()
              .having((error) => error.statusCode, 'statusCode', 400)
              .having((error) => error.message, 'message', 'Judul wajib diisi.')
              .having((error) => error.fields['title'], 'title', [
            'Judul wajib diisi.',
          ]),
        ),
      );
    });

    test('pesan detail dipakai dan 403 ditandai unauthorized', () async {
      final service = _service(
        (request) async => http.Response(
          jsonEncode({'detail': 'Tidak bisa memesan listing sendiri.'}),
          403,
          headers: _jsonHeaders,
        ),
      );
      service.token = 'abc123';

      await expectLater(
        service.book(7),
        throwsA(
          isA<ApiException>()
              .having((error) => error.statusCode, 'statusCode', 403)
              .having(
                (error) => error.message,
                'message',
                'Tidak bisa memesan listing sendiri.',
              )
              .having(
                (error) => error.isAuthError,
                'isAuthError',
                isTrue,
              ),
        ),
      );
    });
  });
}
