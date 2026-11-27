import 'dart:convert';

import 'package:ecopatch_app/core/api_client.dart';
import 'package:ecopatch_app/seed_exchange/models/seed_exchange.dart';
import 'package:ecopatch_app/seed_exchange/screens/seed_exchange_detail_page.dart';
import 'package:ecopatch_app/seed_exchange/services/seed_exchange_service.dart';
import 'package:ecopatch_app/seed_exchange/utils/seed_exchange_format.dart';
import 'package:ecopatch_app/theme/app_theme.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

const Map<String, String> _jsonHeaders = {
  'content-type': 'application/json',
};

Map<String, dynamic> _listingJson({
  String title = 'Bibit Mint',
  String status = 'available',
  String statusDisplay = 'Available',
  String ownerContact = '',
  bool isOwner = false,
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

    expect(find.text('Detail Listing'), findsOneWidget);
    expect(find.text('Bibit Mint'), findsOneWidget);
    expect(find.text('Depok · Mint'), findsOneWidget);
    expect(find.text('@rheina'), findsOneWidget);
    expect(find.text('Pemilik listing'), findsOneWidget);
    expect(find.text('Available'), findsNWidgets(2));
    expect(find.text('Seed'), findsOneWidget);
    expect(find.text('Swap'), findsOneWidget);
    expect(find.text('Listing ini masih tersedia.'), findsOneWidget);
    expect(find.text('Stek sehat siap tanam.'), findsOneWidget);
    expect(find.text('Catatan'), findsOneWidget);
    expect(find.text('Kontak pemilik'), findsOneWidget);
    expect(
      find.text(
        'Kontak hanya terlihat setelah masuk. Hubungi pemilik lewat akun EcoPatch-nya.',
      ),
      findsOneWidget,
    );
    expect(find.text('Tanaman'), findsOneWidget);
    expect(find.text('Kota'), findsOneWidget);
    expect(find.text('Diperbarui'), findsOneWidget);
    expect(find.text('Ditambahkan'), findsOneWidget);
  });

  testWidgets('menampilkan kontak saat tersedia', (tester) async {
    final listing = SeedExchange.fromJson(
      _listingJson(ownerContact: '08123456789'),
    );

    await _pumpDetail(tester, listing);

    expect(find.text('08123456789'), findsOneWidget);
  });

  testWidgets('listing milik sendiri memakai penanda Milikmu', (tester) async {
    final listing = SeedExchange.fromJson(_listingJson(isOwner: true));

    await _pumpDetail(tester, listing);

    expect(find.text('Milikmu'), findsOneWidget);
    expect(
        find.text('Ini listing punyamu dan masih tersedia.'), findsOneWidget);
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
