import 'dart:convert';

import 'package:ecopatch_app/core/api_client.dart';
import 'package:ecopatch_app/core/auth_provider.dart';
import 'package:ecopatch_app/core/token_store.dart';
import 'package:ecopatch_app/seed_exchange/models/seed_exchange.dart';
import 'package:ecopatch_app/seed_exchange/screens/seed_exchange_detail_page.dart';
import 'package:ecopatch_app/seed_exchange/services/seed_exchange_service.dart';
import 'package:ecopatch_app/seed_exchange/utils/seed_exchange_format.dart';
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
  String title = 'Bibit Mint',
  String status = 'available',
  String statusDisplay = 'Available',
  String ownerContact = '',
  bool isOwner = false,
  bool isRequester = false,
}) =>
    {
      'id': 1,
      'title': title,
      'item_type': 'seed',
      'item_type_display': 'Seed',
      'plant_name': 'Mint',
      'city': 'Depok',
      'transaction_type': 'swap',
      'transaction_type_display': 'Swap',
      'status': status,
      'status_display': statusDisplay,
      'description': 'Stek sehat siap tanam.',
      'image': null,
      'owner': 'rheina',
      'owner_contact': ownerContact,
      'is_owner': isOwner,
      'is_requester': isRequester,
      'created_at': '2026-11-20T10:15:00Z',
      'updated_at': '2026-11-21T08:00:00Z',
    };

SeedExchangeService _service(
  Future<http.Response> Function(http.Request request) handler,
) {
  return SeedExchangeService(
    client: ApiClient(
      client: MockClient(handler),
      baseUrl: 'https://example.test/api',
    ),
  );
}

Future<void> _pumpDetail(
  WidgetTester tester,
  SeedExchange listing, {
  SeedExchangeService? service,
}) async {
  // Layar tinggi supaya seluruh isi detail ikut dibangun oleh ListView.
  tester.view.physicalSize = const Size(900, 2400);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.resetPhysicalSize);
  addTearDown(tester.view.resetDevicePixelRatio);

  await tester.pumpWidget(
    MaterialApp(
      theme: AppTheme.light(),
      home: SeedExchangeDetailPage(listing: listing, service: service),
    ),
  );
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('menampilkan seluruh informasi listing', (tester) async {
    final listing = SeedExchange.fromJson(_listingJson());

    await _pumpDetail(tester, listing);

    expect(find.text('Seed Exchange'), findsOneWidget);
    expect(find.text('Bibit Mint'), findsOneWidget);
    expect(find.text('Depok · Mint'), findsOneWidget);
    expect(find.text('@rheina'), findsOneWidget);
    expect(find.text('Pemilik listing'), findsOneWidget);
    expect(find.text('Available'), findsOneWidget);
    expect(find.text('Seed'), findsOneWidget);
    expect(find.text('Swap'), findsOneWidget);
    expect(find.text('Stek sehat siap tanam.'), findsOneWidget);
    expect(find.text('Catatan'), findsOneWidget);
    expect(find.text('Informasi listing'), findsNothing);
    expect(find.text('Tanaman'), findsNothing);
    expect(find.text('Diperbarui 21 Nov 2026'), findsOneWidget);

    // Pemilik tampil paling atas, lalu judul, lokasi, baru foto.
    final ownerTop = tester.getTopLeft(find.text('Pemilik listing')).dy;
    final titleTop = tester.getTopLeft(find.text('Bibit Mint')).dy;
    final imageTop = tester.getTopLeft(find.byType(AspectRatio)).dy;
    expect(ownerTop, lessThan(titleTop));
    expect(titleTop, lessThan(imageTop));
    expect(tester.getTopLeft(find.text('Depok · Mint')).dy, lessThan(imageTop));

    // Ada garis pemisah di bawah blok akun pemilik.
    final dividerTop = tester.getTopLeft(find.byType(Divider)).dy;
    expect(dividerTop, greaterThan(ownerTop));
    expect(dividerTop, lessThan(titleTop));
  });

  testWidgets('pemilik melihat kontak listing', (tester) async {
    final owner = SeedExchange.fromJson(
      _listingJson(ownerContact: '08123456789', isOwner: true),
    );

    await _pumpDetail(tester, owner);

    expect(find.text('08123456789'), findsOneWidget);
  });

  testWidgets('guest tidak melihat kontak listing', (tester) async {
    final guest = SeedExchange.fromJson(
      _listingJson(ownerContact: '08123456789'),
    );

    await _pumpDetail(tester, guest);

    expect(find.text('08123456789'), findsNothing);
  });

  testWidgets('listing milik sendiri memakai penanda Milikmu', (tester) async {
    final listing = SeedExchange.fromJson(_listingJson(isOwner: true));

    await _pumpDetail(tester, listing);

    expect(find.text('Milikmu'), findsOneWidget);
    expect(
      find.text(
        'Ini listing punyamu. Pastikan kontakmu benar agar peminat bisa menghubungimu.',
      ),
      findsOneWidget,
    );
  });

  testWidgets('tombol muat ulang mengambil data terbaru', (tester) async {
    final listing = SeedExchange.fromJson(_listingJson());
    final service = _service(
      (request) async => http.Response(
        jsonEncode(_listingJson(title: 'Bibit Mint Baru')),
        200,
        headers: _jsonHeaders,
      ),
    );

    await _pumpDetail(tester, listing, service: service);
    await tester.tap(find.byTooltip('Muat ulang'));
    await tester.pumpAndSettle();

    expect(find.text('Bibit Mint Baru'), findsOneWidget);
    expect(find.text('Bibit Mint'), findsNothing);
  });

  testWidgets('muat ulang melepas booking sesi saat listing kembali available',
      (tester) async {
    final service = _service(
      (request) async => http.Response(
        jsonEncode(_listingJson(status: 'available')),
        200,
        headers: _jsonHeaders,
      ),
    );
    final listing = SeedExchange.fromJson(
      _listingJson(status: 'requested', isRequester: false),
    );
    // Simulasi snapshot booking sesi: server tidak mengirim is_requester.
    service.rememberBooking(listing);

    await _pumpDetail(tester, listing, service: service);
    expect(find.text('Batalkan booking saya'), findsOneWidget);

    await tester.tap(find.byTooltip('Muat ulang'));
    await tester.pumpAndSettle();

    expect(service.hasBooked(1), isFalse);
    expect(find.text('Booking listing ini'), findsOneWidget);
  });

  testWidgets('gagal muat ulang menampilkan banner dan data lama',
      (tester) async {
    final listing = SeedExchange.fromJson(_listingJson());
    final service = _service(
      (request) async => http.Response(
        jsonEncode({'detail': 'Server sedang sibuk.'}),
        500,
        headers: _jsonHeaders,
      ),
    );

    await _pumpDetail(tester, listing, service: service);
    await tester.tap(find.byTooltip('Muat ulang'));
    await tester.pumpAndSettle();

    expect(find.text('Server sedang sibuk.'), findsOneWidget);
    expect(find.text('Coba lagi'), findsOneWidget);
    expect(find.text('Bibit Mint'), findsOneWidget);
  });

  testWidgets('pemilik melihat aksi ubah dan hapus di menu titik tiga', (
    tester,
  ) async {
    final owner = SeedExchange.fromJson(_listingJson(isOwner: true));
    await _pumpDetail(tester, owner);

    await tester.tap(find.byTooltip('Aksi listing'));
    await tester.pumpAndSettle();

    expect(find.text('Ubah listing'), findsOneWidget);
    expect(find.text('Hapus listing'), findsOneWidget);
  });

  testWidgets('guest tidak melihat menu aksi pemilik', (tester) async {
    final guest = SeedExchange.fromJson(_listingJson());
    await _pumpDetail(tester, guest);

    expect(find.byTooltip('Aksi listing'), findsNothing);
    expect(find.text('Ubah listing'), findsNothing);
    expect(find.text('Hapus listing'), findsNothing);
  });

  testWidgets('menu ubah membuka form dengan data listing', (tester) async {
    final service = _service(
      (request) async => http.Response(
        jsonEncode(_listingJson()),
        200,
        headers: _jsonHeaders,
      ),
    );
    final listing = SeedExchange.fromJson(_listingJson(isOwner: true));

    await _pumpDetail(tester, listing, service: service);
    await tester.tap(find.byTooltip('Aksi listing'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Ubah listing'));
    await tester.pumpAndSettle();

    expect(find.text('Ubah Listing'), findsWidgets);
    expect(find.text('Bibit Mint'), findsOneWidget);
    expect(find.text('Simpan perubahan'), findsOneWidget);
  });

  testWidgets('pemilik menghapus listing lewat dialog konfirmasi', (
    tester,
  ) async {
    late http.Request captured;
    final service = _service((request) async {
      captured = request;
      return http.Response('', 204);
    });
    final listing = SeedExchange.fromJson(_listingJson(isOwner: true));

    tester.view.physicalSize = const Size(900, 2400);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    bool? result;
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.light(),
        home: Builder(
          builder: (context) => Scaffold(
            body: Center(
              child: ElevatedButton(
                onPressed: () async {
                  result = await Navigator.of(context).push<bool>(
                    MaterialPageRoute<bool>(
                      builder: (_) => SeedExchangeDetailPage(
                        listing: listing,
                        service: service,
                      ),
                    ),
                  );
                },
                child: const Text('Buka detail'),
              ),
            ),
          ),
        ),
      ),
    );
    await tester.tap(find.text('Buka detail'));
    await tester.pumpAndSettle();

    await tester.tap(find.byTooltip('Aksi listing'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Hapus listing'));
    await tester.pumpAndSettle();

    expect(find.text('Yakin mau hapus?'), findsOneWidget);
    expect(
      find.text(
        'Listing ini akan hilang dari kebunmu dan tidak bisa dikembalikan.',
      ),
      findsOneWidget,
    );

    await tester.tap(find.widgetWithText(FilledButton, 'Hapus'));
    await tester.pumpAndSettle();

    expect(captured.method, 'DELETE');
    expect(captured.url.path, '/api/seeds/1/');
    expect(result, isTrue);
    expect(find.text('Buka detail'), findsOneWidget);
  });

  testWidgets('guest melihat tombol booking dan diminta masuk saat menekan', (
    tester,
  ) async {
    final listing = SeedExchange.fromJson(_listingJson());

    await _pumpDetail(tester, listing);

    expect(find.text('Booking listing ini'), findsOneWidget);

    await tester.tap(find.text('Booking listing ini'));
    await tester.pumpAndSettle();

    expect(
      find.text('Kamu perlu masuk dulu untuk booking listing ini.'),
      findsOneWidget,
    );
  });

  testWidgets('guest yang booking dengan akun diarahkan ke layar masuk', (
    tester,
  ) async {
    final listing = SeedExchange.fromJson(_listingJson());
    final auth = AuthProvider(
      store: MemoryTokenStore(),
      client: ApiClient(
        baseUrl: 'https://example.test/api',
        client: MockClient((request) async => http.Response('{}', 200)),
      ),
    );
    addTearDown(auth.dispose);

    tester.view.physicalSize = const Size(900, 2400);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(
      ChangeNotifierProvider<AuthProvider>.value(
        value: auth,
        child: MaterialApp(
          theme: AppTheme.light(),
          home: SeedExchangeDetailPage(listing: listing),
        ),
      ),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.text('Booking listing ini'));
    await tester.pumpAndSettle();

    expect(find.text('Selamat datang kembali'), findsOneWidget);
  });

  testWidgets('booking mengirim POST dan menampilkan tombol batal', (
    tester,
  ) async {
    late http.Request captured;
    final service = _service((request) async {
      captured = request;
      return http.Response(
        jsonEncode(
          _listingJson(
            status: 'requested',
            statusDisplay: 'Menunggu konfirmasi',
          ),
        ),
        200,
        headers: _jsonHeaders,
      );
    });
    service.token = 'abc123';
    final listing = SeedExchange.fromJson(_listingJson());

    await _pumpDetail(tester, listing, service: service);
    await tester.tap(find.text('Booking listing ini'));
    await tester.pumpAndSettle();

    expect(captured.method, 'POST');
    expect(captured.url.path, '/api/seeds/1/book/');
    expect(service.hasBooked(1), isTrue);
    expect(find.text('Batalkan booking saya'), findsOneWidget);
    expect(find.text('Booking-mu menunggu konfirmasi'), findsOneWidget);
  });

  testWidgets('pemilik menerima booking', (tester) async {
    late http.Request captured;
    final service = _service((request) async {
      captured = request;
      return http.Response(
        jsonEncode(
          _listingJson(
            status: 'reserved',
            statusDisplay: 'Reserved',
            isOwner: true,
          ),
        ),
        200,
        headers: _jsonHeaders,
      );
    });
    service.token = 'abc123';
    final listing = SeedExchange.fromJson(
      _listingJson(
        status: 'requested',
        statusDisplay: 'Menunggu konfirmasi',
        isOwner: true,
      ),
    );

    await _pumpDetail(tester, listing, service: service);

    expect(find.text('Terima'), findsOneWidget);
    expect(find.text('Tolak'), findsOneWidget);

    await tester.tap(find.text('Terima'));
    await tester.pumpAndSettle();

    expect(captured.url.path, '/api/seeds/1/accept/');
    expect(find.text('Tandai selesai'), findsOneWidget);
    expect(find.text('Buka kembali'), findsOneWidget);
  });

  testWidgets('pemilik menandai listing selesai', (tester) async {
    late http.Request captured;
    final service = _service((request) async {
      captured = request;
      return http.Response(
        jsonEncode(
          _listingJson(
            status: 'completed',
            statusDisplay: 'Completed',
            isOwner: true,
          ),
        ),
        200,
        headers: _jsonHeaders,
      );
    });
    service.token = 'abc123';
    final listing = SeedExchange.fromJson(
      _listingJson(
        status: 'reserved',
        statusDisplay: 'Reserved',
        isOwner: true,
      ),
    );

    await _pumpDetail(tester, listing, service: service);
    await tester.tap(find.text('Tandai selesai'));
    await tester.pumpAndSettle();

    expect(captured.url.path, '/api/seeds/1/complete/');
    expect(find.text('Buka kembali'), findsOneWidget);
    expect(find.text('Tandai selesai'), findsNothing);
  });

  testWidgets('pemilik membuka kembali listing selesai', (tester) async {
    late http.Request captured;
    final service = _service((request) async {
      captured = request;
      return http.Response(
        jsonEncode(_listingJson(status: 'available', isOwner: true)),
        200,
        headers: _jsonHeaders,
      );
    });
    service.token = 'abc123';
    final listing = SeedExchange.fromJson(
      _listingJson(
        status: 'completed',
        statusDisplay: 'Completed',
        isOwner: true,
      ),
    );

    await _pumpDetail(tester, listing, service: service);
    await tester.tap(find.text('Buka kembali'));
    await tester.pumpAndSettle();

    expect(captured.url.path, '/api/seeds/1/reopen/');
    expect(find.text('Tandai selesai'), findsNothing);
    expect(find.byTooltip('Aksi listing'), findsOneWidget);
  });

  testWidgets('pemesan membatalkan booking', (tester) async {
    late http.Request captured;
    final service = _service((request) async {
      captured = request;
      return http.Response(
        jsonEncode(_listingJson(status: 'available')),
        200,
        headers: _jsonHeaders,
      );
    });
    service.token = 'abc123';
    final listing = SeedExchange.fromJson(
      _listingJson(
        status: 'requested',
        statusDisplay: 'Menunggu konfirmasi',
        isRequester: true,
      ),
    );

    await _pumpDetail(tester, listing, service: service);
    await tester.tap(find.text('Batalkan booking saya'));
    await tester.pumpAndSettle();

    expect(captured.url.path, '/api/seeds/1/cancel/');
    expect(service.hasBooked(1), isFalse);
    expect(find.text('Booking listing ini'), findsOneWidget);
  });

  testWidgets('aksi booking gagal menampilkan pesan', (tester) async {
    final service = _service(
      (request) async => http.Response(
        jsonEncode({'detail': 'Listing sudah tidak available.'}),
        400,
        headers: _jsonHeaders,
      ),
    );
    service.token = 'abc123';
    final listing = SeedExchange.fromJson(_listingJson());

    await _pumpDetail(tester, listing, service: service);
    await tester.tap(find.text('Booking listing ini'));
    await tester.pumpAndSettle();

    expect(find.text('Listing sudah tidak available.'), findsOneWidget);
  });

  group('formatSeedExchangeDate', () {
    test('memakai bulan singkat Indonesia', () {
      expect(
        formatSeedExchangeDate(DateTime(2026, 11, 20)),
        '20 Nov 2026',
      );
    });

    test('null menjadi tanda hubung', () {
      expect(formatSeedExchangeDate(null), '-');
    });
  });
}
