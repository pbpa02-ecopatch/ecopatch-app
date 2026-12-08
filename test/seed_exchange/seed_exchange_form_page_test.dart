import 'dart:convert';
import 'dart:typed_data';

import 'package:ecopatch_app/core/api_client.dart';
import 'package:ecopatch_app/seed_exchange/models/seed_exchange.dart';
import 'package:ecopatch_app/seed_exchange/models/seed_exchange_image.dart';
import 'package:ecopatch_app/seed_exchange/screens/seed_exchange_form_page.dart';
import 'package:ecopatch_app/seed_exchange/services/seed_exchange_service.dart';
import 'package:ecopatch_app/seed_exchange/widgets/seed_dropdown_field.dart';
import 'package:ecopatch_app/theme/app_theme.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

const Map<String, String> _jsonHeaders = {
  'content-type': 'application/json',
};

/// PNG 1x1 transparan, cukup untuk pratinjau di test.
final Uint8List _pngBytes = base64Decode(
  'iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAYAAAAfFcSJAAAADUlEQVR42mP8z8BQDwAEhQGAhKmMIQAAAABJRU5ErkJggg==',
);

/// GIF yang isinya benar-benar GIF, untuk menguji penolakan format.
final Uint8List _gifBytes = Uint8List.fromList(utf8.encode('GIF89a'));

SeedExchangeImage _image({String filename = 'foto.png'}) =>
    SeedExchangeImage(bytes: _pngBytes, filename: filename);

SeedExchangeImage _gifImage({String filename = 'foto.gif'}) =>
    SeedExchangeImage(bytes: _gifBytes, filename: filename);

Map<String, dynamic> _listingJson({
  int id = 9,
  String title = 'Bibit Mint',
  String? image,
}) =>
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
      'image': image,
      'owner': 'rheina',
      'owner_contact': '08123456789',
      'is_owner': true,
      'created_at': '2026-11-20T10:15:00Z',
      'updated_at': '2026-11-20T10:15:00Z',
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

Future<void> _pumpForm(
  WidgetTester tester, {
  SeedExchange? listing,
  SeedExchangeService? service,
  SeedExchangePickImage? pickImage,
}) async {
  tester.view.physicalSize = const Size(900, 2400);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.resetPhysicalSize);
  addTearDown(tester.view.resetDevicePixelRatio);

  await tester.pumpWidget(
    MaterialApp(
      theme: AppTheme.light(),
      home: SeedExchangeFormPage(
        listing: listing,
        service: service,
        pickImage: pickImage,
      ),
    ),
  );
  await tester.pumpAndSettle();
}

Future<void> _select(
  WidgetTester tester,
  int index,
  String label,
) async {
  await tester.tap(find.byType(SeedDropdownField).at(index));
  await tester.pumpAndSettle();
  await tester.tap(find.text(label).last);
  await tester.pumpAndSettle();
}

Future<void> _fillRequired(
  WidgetTester tester, {
  String title = 'Bibit Cabai',
  String itemType = 'Seed',
  String transaction = 'Swap',
  String city = 'Depok',
}) async {
  await tester.enterText(
    find.widgetWithText(TextFormField, 'Judul listing'),
    title,
  );
  await _select(tester, 0, itemType);
  await _select(tester, 1, transaction);
  await _select(tester, 2, city);
}

Future<void> _submit(WidgetTester tester, String label) async {
  await tester.ensureVisible(find.text(label));
  await tester.tap(find.text(label));
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('menampilkan field dan menolak form kosong', (tester) async {
    await _pumpForm(tester);

    expect(find.text('Buat Listing'), findsWidgets);
    expect(find.text('Komunitas · listing baru'), findsOneWidget);
    expect(find.text('Detail bibit'), findsOneWidget);
    expect(find.text('Lokasi & kontak'), findsOneWidget);
    expect(find.text('Foto & catatan'), findsOneWidget);
    expect(find.text('* wajib diisi'), findsOneWidget);

    await _submit(tester, 'Simpan listing');

    expect(find.text('Judul listing wajib diisi.'), findsOneWidget);
    expect(find.text('Pilih jenis item.'), findsOneWidget);
    expect(find.text('Pilih jenis transaksi.'), findsOneWidget);
    expect(find.text('Pilih kota.'), findsOneWidget);
    expect(find.text('Foto listing wajib diunggah.'), findsOneWidget);
  });

  testWidgets('foto pilihan tampil sebagai pratinjau', (tester) async {
    await _pumpForm(tester, pickImage: (source) async => _image());

    await tester.tap(find.text('Galeri'));
    await tester.pumpAndSettle();

    expect(find.text('foto.png'), findsOneWidget);
    expect(find.byType(Image), findsWidgets);
  });

  testWidgets('foto lebih dari 5 MB ditolak', (tester) async {
    await _pumpForm(
      tester,
      pickImage: (source) async => SeedExchangeImage(
        bytes: Uint8List(SeedExchangeImage.maxBytes + 1),
        filename: 'foto.png',
      ),
    );

    await tester.tap(find.text('Galeri'));
    await tester.pumpAndSettle();

    expect(find.text('Ukuran foto maksimal 5 MB.'), findsOneWidget);
  });

  testWidgets('format foto selain JPG/PNG/WebP ditolak', (tester) async {
    await _pumpForm(
      tester,
      pickImage: (source) async => _gifImage(),
    );

    await tester.tap(find.text('Galeri'));
    await tester.pumpAndSettle();

    expect(
      find.text('Format foto harus JPG, PNG, atau WebP.'),
      findsOneWidget,
    );
  });

  testWidgets('foto tidak valid menghalangi pengiriman', (tester) async {
    var requests = 0;
    final service = _service((request) async {
      requests += 1;
      return http.Response(
        jsonEncode(_listingJson()),
        201,
        headers: _jsonHeaders,
      );
    });

    await _pumpForm(
      tester,
      service: service,
      pickImage: (source) async => _gifImage(),
    );
    await _fillRequired(tester);
    await tester.tap(find.text('Galeri'));
    await tester.pumpAndSettle();
    await _submit(tester, 'Simpan listing');

    expect(requests, 0);
    expect(
      find.text('Format foto harus JPG, PNG, atau WebP.'),
      findsOneWidget,
    );
  });

  testWidgets('membuat listing mengirim multipart dan menutup halaman', (
    tester,
  ) async {
    late http.Request captured;
    final service = _service((request) async {
      captured = request;
      return http.Response(
        jsonEncode(_listingJson(title: 'Bibit Cabai')),
        201,
        headers: _jsonHeaders,
      );
    });

    tester.view.physicalSize = const Size(900, 2400);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    SeedExchange? result;
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.light(),
        home: Builder(
          builder: (context) => Scaffold(
            body: Center(
              child: ElevatedButton(
                onPressed: () async {
                  result = await Navigator.of(context).push<SeedExchange>(
                    MaterialPageRoute<SeedExchange>(
                      builder: (_) => SeedExchangeFormPage(
                        service: service,
                        pickImage: (source) async => _image(),
                      ),
                    ),
                  );
                },
                child: const Text('Buka form'),
              ),
            ),
          ),
        ),
      ),
    );

    await tester.tap(find.text('Buka form'));
    await tester.pumpAndSettle();

    await _fillRequired(tester, title: 'Bibit Cabai');
    await tester.tap(find.text('Galeri'));
    await tester.pumpAndSettle();
    await _submit(tester, 'Simpan listing');

    final body = utf8.decode(captured.bodyBytes, allowMalformed: true);

    expect(captured.method, 'POST');
    expect(captured.url.path, '/api/seeds/');
    expect(captured.headers['content-type'], contains('multipart/form-data'));
    expect(body, contains('name="title"'));
    expect(body, contains('Bibit Cabai'));
    expect(body, contains('name="city"'));
    expect(body, contains('Depok'));
    expect(body, contains('name="image"'));
    expect(body, contains('filename="foto.png"'));
    expect(body, contains('content-type: image/png'));
    expect(result?.title, 'Bibit Cabai');
    expect(find.text('Buka form'), findsOneWidget);
  });

  testWidgets('mode ubah memuat data lama dan mengirim PATCH', (tester) async {
    late http.Request captured;
    final service = _service((request) async {
      captured = request;
      return http.Response(
        jsonEncode(_listingJson(title: 'Bibit Mint Baru')),
        200,
        headers: _jsonHeaders,
      );
    });
    final listing = SeedExchange.fromJson(
      _listingJson(image: 'https://example.test/media/mint.png'),
    );

    await _pumpForm(tester, listing: listing, service: service);

    expect(find.text('Ubah Listing'), findsWidgets);
    expect(find.text('Komunitas · ubah listing'), findsOneWidget);
    expect(find.text('Bibit Mint'), findsOneWidget);
    expect(find.text('Lokasi & kontak'), findsOneWidget);
    expect(find.text('Ganti foto listing'), findsOneWidget);

    await tester.enterText(
      find.widgetWithText(TextFormField, 'Judul listing'),
      'Bibit Mint Baru',
    );
    await _submit(tester, 'Simpan perubahan');

    final body = utf8.decode(captured.bodyBytes, allowMalformed: true);

    expect(captured.method, 'PATCH');
    expect(captured.url.path, '/api/seeds/9/');
    expect(body, contains('Bibit Mint Baru'));
    expect(body, contains('name="city"'));
    expect(body, isNot(contains('name="image"')));
  });

  testWidgets('mode ubah dengan foto baru tidak valid tidak mengirim PATCH', (
    tester,
  ) async {
    var requests = 0;
    final service = _service((request) async {
      requests += 1;
      return http.Response(
        jsonEncode(_listingJson()),
        200,
        headers: _jsonHeaders,
      );
    });
    final listing = SeedExchange.fromJson(
      _listingJson(image: 'https://example.test/media/mint.png'),
    );

    await _pumpForm(
      tester,
      listing: listing,
      service: service,
      pickImage: (source) async => _gifImage(),
    );

    await tester.tap(find.text('Galeri'));
    await tester.pumpAndSettle();
    await _submit(tester, 'Simpan perubahan');

    expect(requests, 0);
    expect(
      find.text('Format foto harus JPG, PNG, atau WebP.'),
      findsOneWidget,
    );
  });

  testWidgets('galat validasi server tampil sebagai banner', (tester) async {
    final service = _service(
      (request) async => http.Response(
        jsonEncode({
          'title': ['Judul sudah dipakai.'],
        }),
        400,
        headers: _jsonHeaders,
      ),
    );

    await _pumpForm(
      tester,
      service: service,
      pickImage: (source) async => _image(),
    );
    await _fillRequired(tester);
    await tester.tap(find.text('Galeri'));
    await tester.pumpAndSettle();
    await _submit(tester, 'Simpan listing');

    expect(find.text('Judul sudah dipakai.'), findsOneWidget);
    expect(find.text('Simpan listing'), findsOneWidget);
  });

  testWidgets('sesi berakhir memberi pesan masuk dulu', (tester) async {
    final service = _service(
      (request) async => http.Response(
        jsonEncode({'detail': 'Authentication credentials were not provided.'}),
        401,
        headers: _jsonHeaders,
      ),
    );

    await _pumpForm(
      tester,
      service: service,
      pickImage: (source) async => _image(),
    );
    await _fillRequired(tester);
    await tester.tap(find.text('Galeri'));
    await tester.pumpAndSettle();
    await _submit(tester, 'Simpan listing');

    expect(
      find.text('Kamu perlu masuk dulu untuk menyimpan listing.'),
      findsOneWidget,
    );
  });
}
