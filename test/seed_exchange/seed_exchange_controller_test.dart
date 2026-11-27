import 'dart:convert';

import 'package:ecopatch_app/core/api_client.dart';
import 'package:ecopatch_app/seed_exchange/services/seed_exchange_service.dart';
import 'package:ecopatch_app/seed_exchange/state/seed_exchange_controller.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

const Map<String, String> _jsonHeaders = {
  'content-type': 'application/json',
};

Map<String, dynamic> _listingJson({int id = 1, String title = 'Bibit Mint'}) =>
    {
      'id': id,
      'title': title,
      'item_type': 'seed',
      'item_type_display': 'Seed',
      'plant_name': 'Mint',
      'city': 'Depok',
      'transaction_type': 'swap',
      'transaction_type_display': 'Swap',
      'status': 'available',
      'status_display': 'Available',
      'description': 'Stek sehat siap tanam.',
      'image': null,
      'owner': 'rheina',
      'owner_contact': '',
      'is_owner': false,
      'created_at': '2026-11-20T10:15:00Z',
      'updated_at': '2026-11-20T10:15:00Z',
    };

http.Response _page(
  List<Map<String, dynamic>> items, {
  int? count,
  bool next = false,
  int statusCode = 200,
  Map<String, dynamic>? error,
}) {
  if (error != null) {
    return http.Response(
      jsonEncode(error),
      statusCode,
      headers: _jsonHeaders,
    );
  }

  return http.Response(
    jsonEncode({
      'count': count ?? items.length,
      'next': next ? 'https://example.test/api/seeds/?page=2' : null,
      'previous': null,
      'results': items,
    }),
    statusCode,
    headers: _jsonHeaders,
  );
}

SeedExchangeController _controller(
  Future<http.Response> Function(http.Request request) handler,
) {
  return SeedExchangeController(
    service: SeedExchangeService(
      client: ApiClient(
        client: MockClient(handler),
        baseUrl: 'https://example.test/api',
      ),
    ),
  );
}

void main() {
  group('SeedExchangeController memuat', () {
    test('halaman pertama mengisi list dan total', () async {
      final controller = _controller(
        (request) async => _page([_listingJson()], count: 1),
      );
      addTearDown(controller.dispose);

      await controller.load();

      expect(controller.isLoading, isFalse);
      expect(controller.error, isNull);
      expect(controller.listings.single.title, 'Bibit Mint');
      expect(controller.total, 1);
      expect(controller.hasNext, isFalse);
    });

    test('filter mengirim query dan mengganti list', () async {
      final urls = <Uri>[];
      final controller = _controller((request) async {
        urls.add(request.url);
        return _page([_listingJson()]);
      });
      addTearDown(controller.dispose);

      await controller.load();
      await controller.setItemType('seedling');
      await controller.setCity('Depok');
      await controller.setTransactionType('swap');
      await controller.setStatus('available');
      await controller.setSearch('  mint  ');

      expect(urls.last.queryParameters, {
        'item_type': 'seedling',
        'city': 'Depok',
        'transaction_type': 'swap',
        'status': 'available',
        'search': 'mint',
      });
    });

    test('filter yang sama tidak memicu request ulang', () async {
      var requests = 0;
      final controller = _controller((request) async {
        requests += 1;
        return _page([]);
      });
      addTearDown(controller.dispose);

      await controller.load();
      await controller.setCity('Depok');
      await controller.setCity('Depok');

      expect(requests, 2);
    });

    test('reset mengosongkan semua filter', () async {
      final urls = <Uri>[];
      final controller = _controller((request) async {
        urls.add(request.url);
        return _page([]);
      });
      addTearDown(controller.dispose);

      await controller.load();
      await controller.setCity('Depok');
      await controller.resetFilters();

      expect(controller.filter.hasActiveFilters, isFalse);
      expect(urls.last.queryParameters, isEmpty);
    });
  });

  group('SeedExchangeController pagination', () {
    test('loadMore menambah halaman berikutnya', () async {
      final urls = <Uri>[];
      final controller = _controller((request) async {
        urls.add(request.url);
        if (request.url.queryParameters['page'] == '2') {
          return _page(
            [_listingJson(id: 2), _listingJson(id: 3)],
            count: 3,
          );
        }
        return _page([_listingJson()], count: 3, next: true);
      });
      addTearDown(controller.dispose);

      await controller.load();
      await controller.loadMore();

      expect(urls.last.queryParameters['page'], '2');
      expect(controller.listings.map((item) => item.id), [1, 2, 3]);
      expect(controller.hasNext, isFalse);
    });

    test('loadMore tidak jalan tanpa halaman berikutnya', () async {
      var requests = 0;
      final controller = _controller((request) async {
        requests += 1;
        return _page([_listingJson()]);
      });
      addTearDown(controller.dispose);

      await controller.load();
      await controller.loadMore();

      expect(requests, 1);
    });
  });

  group('SeedExchangeController error', () {
    test('kegagalan memuat mengosongkan list dan menyimpan pesan', () async {
      final controller = _controller(
        (request) async => _page(
          [],
          statusCode: 500,
          error: {'detail': 'Server sedang sibuk.'},
        ),
      );
      addTearDown(controller.dispose);

      await controller.load();

      expect(controller.listings, isEmpty);
      expect(controller.error, 'Server sedang sibuk.');
      expect(controller.isLoading, isFalse);
    });

    test('refresh gagal mempertahankan list lama', () async {
      var requests = 0;
      final controller = _controller((request) async {
        requests += 1;
        if (requests == 1) return _page([_listingJson()]);
        return _page(
          [],
          statusCode: 500,
          error: {'detail': 'Koneksi terputus.'},
        );
      });
      addTearDown(controller.dispose);

      await controller.load();
      await controller.load(refresh: true);

      expect(controller.listings.single.title, 'Bibit Mint');
      expect(controller.error, 'Koneksi terputus.');
    });
  });
}
