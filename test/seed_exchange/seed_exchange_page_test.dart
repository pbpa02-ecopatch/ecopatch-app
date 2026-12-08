import 'dart:convert';

import 'package:ecopatch_app/core/api_client.dart';
import 'package:ecopatch_app/core/auth_provider.dart';
import 'package:ecopatch_app/core/token_store.dart';
import 'package:ecopatch_app/seed_exchange/models/seed_exchange.dart';
import 'package:ecopatch_app/seed_exchange/screens/seed_exchange_page.dart';
import 'package:ecopatch_app/seed_exchange/services/seed_exchange_service.dart';
import 'package:ecopatch_app/seed_exchange/state/seed_exchange_controller.dart';
import 'package:ecopatch_app/theme/app_theme.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:provider/provider.dart';

const Map<String, String> _jsonHeaders = {
  'content-type': 'application/json',
};

Map<String, dynamic> _listingJson({
  int id = 1,
  String title = 'Bibit Mint',
  String itemType = 'seed',
  String itemTypeDisplay = 'Seed',
}) =>
    {
      'id': id,
      'title': title,
      'item_type': itemType,
      'item_type_display': itemTypeDisplay,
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
}) {
  return http.Response(
    jsonEncode({
      'count': count ?? items.length,
      'next': next ? 'https://example.test/api/seeds/?page=2' : null,
      'previous': null,
      'results': items,
    }),
    200,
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

Future<void> _pumpPage(
  WidgetTester tester,
  SeedExchangeController controller, {
  Size size = const Size(900, 2000),
}) async {
  // Layar tinggi supaya hero dan kartu di bawahnya ikut dibangun.
  tester.view.physicalSize = size;
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.resetPhysicalSize);
  addTearDown(tester.view.resetDevicePixelRatio);

  await tester.pumpWidget(
    MaterialApp(
      theme: AppTheme.light(),
      home: Scaffold(body: SeedExchangePage(controller: controller)),
    ),
  );
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('menampilkan header, pencarian, filter, dan kartu listing', (
    tester,
  ) async {
    final controller = _controller(
      (request) async => _page(
        [_listingJson(), _listingJson(id: 2, title: 'Stek Rosemary')],
        count: 2,
        next: true,
      ),
    );
    addTearDown(controller.dispose);
    await controller.load();

    await _pumpPage(tester, controller);

    expect(find.text('Seed Exchange'), findsOneWidget);
    expect(
      find.text(
        'Temukan bibit, stek, dan biji untuk ditukar atau dibagikan '
        'bersama tetangga.',
      ),
      findsOneWidget,
    );
    expect(find.text('EcoPatch'), findsNothing);
    expect(find.text('Bibit, stek & biji dari tetangga'), findsNothing);
    expect(find.byTooltip('Buat Listing'), findsOneWidget);
    expect(find.byType(TextField), findsOneWidget);
    expect(find.text('Semua jenis'), findsOneWidget);
    expect(find.text('Semua kota'), findsOneWidget);
    expect(find.text('Semua transaksi'), findsOneWidget);
    expect(find.text('Semua status'), findsOneWidget);
    expect(find.text('Reset'), findsOneWidget);
    expect(find.text('Listing Saya'), findsOneWidget);
    expect(find.text('Booking Saya'), findsOneWidget);
    expect(find.text('Jelajahi'), findsOneWidget);
    expect(find.text('Jelajahi Listing'), findsOneWidget);
    expect(find.text('2 listing ditemukan'), findsOneWidget);
    expect(find.text('Bibit Mint'), findsOneWidget);
    expect(find.text('Stek Rosemary'), findsOneWidget);
    expect(find.text('Depok · Mint'), findsNWidgets(2));

    await tester.scrollUntilVisible(
      find.text('Muat lebih banyak'),
      300,
      scrollable: find.byType(Scrollable).first,
    );
    expect(find.text('Muat lebih banyak'), findsOneWidget);
    // Tombol buat listing mengambang dan tetap terlihat setelah discroll.
    expect(find.byTooltip('Buat Listing').hitTestable(), findsOneWidget);
  });

  testWidgets('pencarian dikirim setelah jeda dan bisa dihapus',
      (tester) async {
    final urls = <Uri>[];
    final controller = _controller((request) async {
      urls.add(request.url);
      return _page([_listingJson()]);
    });
    addTearDown(controller.dispose);
    await controller.load();

    await _pumpPage(tester, controller);
    await tester.enterText(find.byType(TextField), 'mint');
    await tester.pump(const Duration(milliseconds: 450));
    await tester.pumpAndSettle();

    expect(urls.last.queryParameters['search'], 'mint');

    await tester.tap(find.byTooltip('Hapus pencarian'));
    await tester.pumpAndSettle();

    expect(urls.last.queryParameters.containsKey('search'), isFalse);
  });

  testWidgets('memilih filter jenis mengirim item_type', (tester) async {
    final urls = <Uri>[];
    final controller = _controller((request) async {
      urls.add(request.url);
      return _page([_listingJson()]);
    });
    addTearDown(controller.dispose);
    await controller.load();

    await _pumpPage(tester, controller);
    await tester.tap(find.text('Semua jenis'));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Seedling'));
    await tester.pumpAndSettle();

    expect(urls.last.queryParameters['item_type'], 'seedling');
    expect(find.text('Seedling'), findsOneWidget);
  });

  testWidgets('menampilkan keadaan kosong', (tester) async {
    final controller = _controller((request) async => _page([]));
    addTearDown(controller.dispose);
    await controller.load();

    await _pumpPage(tester, controller);

    expect(find.text('Belum ada listing yang cocok.'), findsOneWidget);
    expect(
      find.text(
        'Belum ada listing dari tetangga. Yuk, jadi yang pertama berbagi bibit.',
      ),
      findsOneWidget,
    );
  });

  testWidgets('kegagalan memuat bisa dicoba lagi', (tester) async {
    var requests = 0;
    final controller = _controller((request) async {
      requests += 1;
      if (requests == 1) {
        return http.Response(
          jsonEncode({'detail': 'Server sedang sibuk.'}),
          500,
          headers: _jsonHeaders,
        );
      }
      return _page([_listingJson()]);
    });
    addTearDown(controller.dispose);
    await controller.load();

    await _pumpPage(tester, controller);

    expect(find.text('Gagal memuat listing'), findsOneWidget);
    expect(find.text('Server sedang sibuk.'), findsOneWidget);

    await tester.tap(find.text('Coba lagi'));
    await tester.pumpAndSettle();

    expect(find.text('Bibit Mint'), findsOneWidget);
  });

  testWidgets('tombol buat listing tampil untuk guest dan meminta masuk', (
    tester,
  ) async {
    final controller = _controller((request) async => _page([_listingJson()]));
    addTearDown(controller.dispose);
    await controller.load();

    await _pumpPage(tester, controller);

    expect(find.byTooltip('Buat Listing'), findsOneWidget);

    await tester.tap(find.byTooltip('Buat Listing'));
    await tester.pumpAndSettle();

    expect(
      find.text('Kamu perlu masuk dulu untuk membuat listing.'),
      findsOneWidget,
    );
  });

  testWidgets('tombol buat listing membuka form saat punya token', (
    tester,
  ) async {
    final controller = _controller((request) async => _page([_listingJson()]));
    addTearDown(controller.dispose);
    controller.service.token = 'abc123';
    await controller.load();

    await _pumpPage(tester, controller);

    expect(find.byTooltip('Buat Listing'), findsOneWidget);

    await tester.tap(find.byTooltip('Buat Listing'));
    await tester.pumpAndSettle();

    expect(find.text('Buat Listing'), findsWidgets);
    expect(find.text('Detail bibit'), findsOneWidget);
  });

  testWidgets('menekan kartu membuka detail listing', (tester) async {
    final controller = _controller((request) async => _page([_listingJson()]));
    addTearDown(controller.dispose);
    await controller.load();

    await _pumpPage(tester, controller);
    await tester.tap(find.text('Bibit Mint'));
    await tester.pumpAndSettle();

    expect(find.text('Seed Exchange'), findsOneWidget);
    expect(find.text('Bibit Mint'), findsOneWidget);
  });

  testWidgets('tombol muat lebih banyak mengambil halaman berikutnya', (
    tester,
  ) async {
    final pages = <int>[];
    final controller = _controller((request) async {
      final page = int.parse(request.url.queryParameters['page'] ?? '1');
      pages.add(page);
      if (page == 1) {
        return _page([_listingJson()], count: 2, next: true);
      }
      return _page(
        [_listingJson(id: 2, title: 'Stek Rosemary')],
        count: 2,
      );
    });
    addTearDown(controller.dispose);
    await controller.load();

    await _pumpPage(tester, controller);
    expect(find.text('Stek Rosemary'), findsNothing);

    final loadMore = find.text('Muat lebih banyak');
    await tester.scrollUntilVisible(
      loadMore,
      300,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.ensureVisible(loadMore);
    await tester.pumpAndSettle();
    await tester.tap(loadMore);
    await tester.pumpAndSettle();

    expect(pages, [1, 2]);
    expect(find.text('Stek Rosemary'), findsOneWidget);
    expect(find.text('Muat lebih banyak'), findsNothing);
  });

  testWidgets('tombol Reset tetap terlihat di layar sempit', (tester) async {
    final controller = _controller((request) async => _page([_listingJson()]));
    addTearDown(controller.dispose);
    await controller.load();

    await _pumpPage(tester, controller, size: const Size(360, 800));

    expect(find.text('Reset').hitTestable(), findsOneWidget);
    expect(tester.getRect(find.text('Reset')).right, lessThanOrEqualTo(360));
  });

  testWidgets('tab Listing Saya memakai filter mine dan empty state guest', (
    tester,
  ) async {
    final controller = _controller((request) async {
      if (request.url.queryParameters['mine'] == 'true') return _page([]);
      return _page([_listingJson()]);
    });
    addTearDown(controller.dispose);
    await controller.load();

    await _pumpPage(tester, controller);
    await tester.tap(find.text('Listing Saya'));
    await tester.pumpAndSettle();

    expect(find.text('Belum ada listing yang cocok.'), findsOneWidget);
    expect(
      find.textContaining('Masuk dulu untuk melihat listing yang kamu buat'),
      findsOneWidget,
    );
  });

  testWidgets('tab Booking Saya kosong bisa kembali ke Jelajahi', (
    tester,
  ) async {
    final controller = _controller((request) async => _page([_listingJson()]));
    addTearDown(controller.dispose);
    controller.service.token = 'token';
    await controller.load();

    await _pumpPage(tester, controller);
    await tester.tap(find.text('Booking Saya'));
    await tester.pumpAndSettle();

    expect(find.text('Belum ada booking yang cocok.'), findsOneWidget);

    await tester.tap(find.text('Jelajahi Listing'));
    await tester.pumpAndSettle();

    expect(find.text('Bibit Mint'), findsOneWidget);
    expect(find.text('Jelajahi Listing'), findsOneWidget);
  });

  testWidgets('tamu di tab Booking Saya diarahkan masuk', (tester) async {
    final controller = _controller((request) async => _page([_listingJson()]));
    addTearDown(controller.dispose);
    await controller.load();

    await _pumpPage(tester, controller);
    await tester.tap(find.text('Booking Saya'));
    await tester.pumpAndSettle();

    expect(find.text('Belum ada booking yang cocok.'), findsOneWidget);
    expect(find.text('Jelajahi Listing'), findsNothing);
    expect(find.widgetWithText(FilledButton, 'Masuk'), findsOneWidget);

    await tester.tap(find.text('Masuk'));
    await tester.pump();

    // Tanpa AuthProvider (test) cukup menampilkan pesan.
    expect(
      find.text('Masuk dulu untuk melihat listing dan booking kamu.'),
      findsOneWidget,
    );
  });

  testWidgets('tab Booking Saya menampilkan listing yang dibooking', (
    tester,
  ) async {
    final controller = _controller((request) async => _page([_listingJson()]));
    addTearDown(controller.dispose);
    await controller.load();
    controller.service.rememberBooking(
      SeedExchange.fromJson(_listingJson(id: 7, title: 'Bibit Mint')),
    );

    await _pumpPage(tester, controller);
    await tester.tap(find.text('Booking Saya'));
    await tester.pumpAndSettle();

    expect(find.text('Booking Saya'), findsNWidgets(2));
    expect(find.text('1 booking'), findsOneWidget);
    expect(find.text('Bibit Mint'), findsOneWidget);
  });

  testWidgets('tamu yang membuat listing diarahkan ke layar masuk', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(900, 2000);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    final auth = AuthProvider(
      store: MemoryTokenStore(),
      client: ApiClient(
        baseUrl: 'https://example.test/api',
        client: MockClient((request) async => _page([])),
      ),
    );
    addTearDown(auth.dispose);

    final controller = _controller((request) async => _page([_listingJson()]));
    addTearDown(controller.dispose);
    await controller.load();

    await tester.pumpWidget(
      ChangeNotifierProvider<AuthProvider>.value(
        value: auth,
        child: MaterialApp(
          theme: AppTheme.light(),
          home: Scaffold(body: SeedExchangePage(controller: controller)),
        ),
      ),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.byTooltip('Buat Listing'));
    await tester.pumpAndSettle();

    expect(find.text('Selamat datang kembali'), findsOneWidget);
  });

  testWidgets('logout mengosongkan snapshot booking sesi', (tester) async {
    tester.view.physicalSize = const Size(900, 2000);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    final auth = AuthProvider(
      store: MemoryTokenStore(),
      client: ApiClient(
        baseUrl: 'https://example.test/api',
        client: MockClient((request) async => _page([])),
      ),
    );
    addTearDown(auth.dispose);
    auth.client.token = 'abc123';

    final controller = _controller((request) async => _page([_listingJson()]));
    addTearDown(controller.dispose);
    await controller.load();
    controller.service.rememberBooking(
      SeedExchange.fromJson(_listingJson(id: 7)),
    );

    await tester.pumpWidget(
      ChangeNotifierProvider<AuthProvider>.value(
        value: auth,
        child: MaterialApp(
          theme: AppTheme.light(),
          home: Scaffold(body: SeedExchangePage(controller: controller)),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(controller.service.hasBooked(7), isTrue);

    await auth.logout();
    await tester.pumpAndSettle();

    expect(controller.service.hasBooked(7), isFalse);
  });
}
