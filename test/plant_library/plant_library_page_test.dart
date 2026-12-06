import 'dart:convert';

import 'package:ecopatch_app/core/api_client.dart';
import 'package:ecopatch_app/core/auth_provider.dart';
import 'package:ecopatch_app/core/token_store.dart';
import 'package:ecopatch_app/plant_library/models/plant.dart';
import 'package:ecopatch_app/plant_library/screens/plant_detail_page.dart';
import 'package:ecopatch_app/plant_library/screens/plant_form_page.dart';
import 'package:ecopatch_app/plant_library/screens/plant_library_page.dart';
import 'package:ecopatch_app/plant_library/services/plant_service.dart';
import 'package:ecopatch_app/plant_library/state/plant_library_controller.dart';
import 'package:ecopatch_app/theme/app_theme.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:provider/provider.dart';

class _MemoryTokenStore implements TokenStore {
  String? _token;
  @override
  Future<void> clear() async => _token = null;
  @override
  Future<String?> read() async => _token;
  @override
  Future<void> write(String token) async => _token = token;
}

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
    };

Widget _wrap(Widget child, {AuthProvider? auth}) {
  final app = MaterialApp(
    theme: AppTheme.light(),
    home: Scaffold(body: child),
  );
  if (auth == null) return app;
  return ChangeNotifierProvider<AuthProvider>.value(value: auth, child: app);
}

Future<AuthProvider> _authenticatedAuth({required bool isStaff}) async {
  final store = _MemoryTokenStore();
  await store.write('user-token');
  final auth = AuthProvider(
    store: store,
    client: ApiClient(
      baseUrl: 'https://example.test/api/',
      client: MockClient((_) async {
        return http.Response(
          jsonEncode({
            'id': isStaff ? 1 : 2,
            'username': isStaff ? 'nurul' : 'budi',
            'email': 'user@example.test',
            'first_name': isStaff ? 'Nurul' : 'Budi',
            'last_name': 'Tester',
            'is_staff': isStaff,
            'city': 'Depok',
          }),
          200,
          headers: {'content-type': 'application/json'},
        );
      }),
    ),
  );
  await auth.restore();
  return auth;
}

void main() {
  testWidgets('PlantLibraryPage menampilkan daftar tanaman dari API', (
    tester,
  ) async {
    final service = PlantService(
      client: ApiClient(
        baseUrl: 'https://example.test/api/',
        client: MockClient((_) async {
          return http.Response(
            jsonEncode({
              'count': 1,
              'next': null,
              'previous': null,
              'results': [_plantJson()],
            }),
            200,
            headers: {'content-type': 'application/json'},
          );
        }),
      ),
    );
    final controller = PlantLibraryController(service: service);
    await controller.load();

    await tester.pumpWidget(_wrap(PlantLibraryPage(controller: controller)));
    await tester.pumpAndSettle();

    expect(find.text('Bayam Hijau'), findsOneWidget);
    expect(find.text('Amaranthus tricolor'), findsOneWidget);
    expect(find.text('1 tanaman tersedia'), findsOneWidget);
  });

  testWidgets('PlantLibraryPage menampilkan state error dan tombol coba lagi', (
    tester,
  ) async {
    var attempts = 0;
    final service = PlantService(
      client: ApiClient(
        baseUrl: 'https://example.test/api/',
        client: MockClient((_) async {
          attempts += 1;
          if (attempts == 1) {
            return http.Response('Server Error', 500);
          }
          return http.Response(
            jsonEncode({
              'count': 1,
              'next': null,
              'previous': null,
              'results': [_plantJson(name: 'Kemangi')],
            }),
            200,
            headers: {'content-type': 'application/json'},
          );
        }),
      ),
    );
    final controller = PlantLibraryController(service: service);
    await controller.load();

    await tester.pumpWidget(_wrap(PlantLibraryPage(controller: controller)));
    await tester.pumpAndSettle();

    expect(find.text('Gagal memuat tanaman'), findsOneWidget);
    await tester.tap(find.text('Coba lagi'));
    await tester.pumpAndSettle();

    expect(find.text('Kemangi'), findsOneWidget);
  });

  testWidgets('Tab Rekomendasi meminta guest masuk terlebih dahulu', (
    tester,
  ) async {
    final service = PlantService(
      client: ApiClient(
        baseUrl: 'https://example.test/api/',
        client: MockClient((_) async {
          return http.Response(
            jsonEncode({'count': 0, 'next': null, 'previous': null, 'results': []}),
            200,
            headers: {'content-type': 'application/json'},
          );
        }),
      ),
    );
    final controller = PlantLibraryController(service: service);

    await tester.pumpWidget(_wrap(PlantLibraryPage(controller: controller)));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Rekomendasi'));
    await tester.pumpAndSettle();

    expect(find.text('Masuk untuk rekomendasi personal'), findsOneWidget);
  });

  testWidgets('Tombol Tambah hanya tampil untuk admin is_staff', (
    tester,
  ) async {
    final store = _MemoryTokenStore();
    await store.write('admin-token');
    final auth = AuthProvider(
      store: store,
      client: ApiClient(
        baseUrl: 'https://example.test/api/',
        client: MockClient((_) async {
          return http.Response(
            jsonEncode({
              'id': 1,
              'username': 'nurul',
              'email': 'nurul@example.test',
              'first_name': 'Nurul',
              'last_name': 'Bena',
              'is_staff': true,
              'city': 'Depok',
            }),
            200,
            headers: {'content-type': 'application/json'},
          );
        }),
      ),
    );
    await auth.restore();

    final service = PlantService(
      client: ApiClient(
        baseUrl: 'https://example.test/api/',
        client: MockClient((_) async {
          return http.Response(
            jsonEncode({'count': 0, 'next': null, 'previous': null, 'results': []}),
            200,
            headers: {'content-type': 'application/json'},
          );
        }),
      ),
    );
    final controller = PlantLibraryController(service: service);

    await tester.pumpWidget(
      _wrap(PlantLibraryPage(controller: controller), auth: auth),
    );
    await tester.pumpAndSettle();

    expect(find.text('Tambah'), findsOneWidget);
  });

  testWidgets('PlantDetailPage memunculkan dialog konfirmasi saat hapus', (
    tester,
  ) async {
    final store = _MemoryTokenStore();
    await store.write('admin-token');
    final auth = AuthProvider(
      store: store,
      client: ApiClient(
        baseUrl: 'https://example.test/api/',
        client: MockClient((_) async {
          return http.Response(
            jsonEncode({
              'id': 1,
              'username': 'nurul',
              'email': 'nurul@example.test',
              'first_name': 'Nurul',
              'last_name': 'Bena',
              'is_staff': true,
              'city': 'Depok',
            }),
            200,
            headers: {'content-type': 'application/json'},
          );
        }),
      ),
    );
    await auth.restore();

    final service = PlantService(
      client: ApiClient(
        baseUrl: 'https://example.test/api/',
        client: MockClient((_) async {
          return http.Response(
            jsonEncode(_plantJson()),
            200,
            headers: {'content-type': 'application/json'},
          );
        }),
      ),
    );

    await tester.pumpWidget(
      _wrap(
        PlantDetailPage(
          plant: Plant.fromJson(_plantJson()),
          service: service,
        ),
        auth: auth,
      ),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.byTooltip('Hapus tanaman'));
    await tester.pumpAndSettle();

    expect(find.text('Hapus tanaman?'), findsOneWidget);
    expect(find.text('Batal'), findsOneWidget);
    expect(find.text('Hapus'), findsOneWidget);
  });

  testWidgets('Guest tidak melihat tombol admin dan diajak login saat tambah ke EcoPatch', (
    tester,
  ) async {
    final service = PlantService(
      client: ApiClient(
        baseUrl: 'https://example.test/api/',
        client: MockClient((_) async {
          return http.Response(
            jsonEncode({'count': 0, 'next': null, 'previous': null, 'results': []}),
            200,
            headers: {'content-type': 'application/json'},
          );
        }),
      ),
    );
    final controller = PlantLibraryController(service: service);
    await tester.pumpWidget(_wrap(PlantLibraryPage(controller: controller)));
    await tester.pumpAndSettle();

    expect(find.text('Tambah'), findsNothing);

    final detailService = PlantService(
      client: ApiClient(
        baseUrl: 'https://example.test/api/',
        client: MockClient((_) async {
          return http.Response(
            jsonEncode(_plantJson()),
            200,
            headers: {'content-type': 'application/json'},
          );
        }),
      ),
    );
    await tester.pumpWidget(
      _wrap(
        PlantDetailPage(
          plant: Plant.fromJson(_plantJson()),
          service: detailService,
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.byTooltip('Ubah tanaman'), findsNothing);
    expect(find.byTooltip('Hapus tanaman'), findsNothing);
    await tester.drag(find.byType(ListView), const Offset(0, -400));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Tambah ke EcoPatch'));
    await tester.pumpAndSettle();

    expect(find.text('Masuk untuk menanam'), findsOneWidget);
  });

  testWidgets('User biasa (is_staff false) tanpa tombol admin tapi bisa tambah ke EcoPatch', (
    tester,
  ) async {
    final auth = await _authenticatedAuth(isStaff: false);
    final listService = PlantService(
      client: ApiClient(
        baseUrl: 'https://example.test/api/',
        token: auth.token,
        client: MockClient((_) async {
          return http.Response(
            jsonEncode({'count': 0, 'next': null, 'previous': null, 'results': []}),
            200,
            headers: {'content-type': 'application/json'},
          );
        }),
      ),
    );
    final controller = PlantLibraryController(service: listService);
    await tester.pumpWidget(
      _wrap(PlantLibraryPage(controller: controller), auth: auth),
    );
    await tester.pumpAndSettle();

    expect(find.text('Tambah'), findsNothing);

    final detailService = PlantService(
      client: ApiClient(
        baseUrl: 'https://example.test/api/',
        token: auth.token,
        client: MockClient((request) async {
          if (request.url.path == '/api/ecopatches/') {
            return http.Response(
              jsonEncode({
                'count': 1,
                'next': null,
                'previous': null,
                'results': [
                  {'id': 5, 'name': 'Balkon Kos'},
                ],
              }),
              200,
              headers: {'content-type': 'application/json'},
            );
          }
          return http.Response(
            jsonEncode(_plantJson()),
            200,
            headers: {'content-type': 'application/json'},
          );
        }),
      ),
    );
    await tester.pumpWidget(
      _wrap(
        PlantDetailPage(
          plant: Plant.fromJson(_plantJson()),
          service: detailService,
        ),
        auth: auth,
      ),
    );
    await tester.pumpAndSettle();

    expect(find.byTooltip('Ubah tanaman'), findsNothing);
    expect(find.byTooltip('Hapus tanaman'), findsNothing);
    await tester.drag(find.byType(ListView), const Offset(0, -400));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Tambah ke EcoPatch'));
    await tester.pumpAndSettle();

    expect(find.text('Pilih EcoPatch'), findsOneWidget);
    expect(find.text('Balkon Kos'), findsOneWidget);
  });

  testWidgets('Error loadMore menampilkan banner coba lagi dan pagination habis', (
    tester,
  ) async {
    var page2Attempts = 0;
    final service = PlantService(
      client: ApiClient(
        baseUrl: 'https://example.test/api/',
        client: MockClient((request) async {
          final page = request.url.queryParameters['page'];
          if (page == '2') {
            page2Attempts += 1;
            if (page2Attempts == 1) {
              return http.Response('Server Error', 500);
            }
            return http.Response(
              jsonEncode({
                'count': 2,
                'next': null,
                'previous': 'https://example.test/api/plants/?page=1',
                'results': [_plantJson(id: 2, name: 'Kemangi')],
              }),
              200,
              headers: {'content-type': 'application/json'},
            );
          }
          return http.Response(
            jsonEncode({
              'count': 2,
              'next': 'https://example.test/api/plants/?page=2',
              'previous': null,
              'results': [_plantJson(id: 1, name: 'Bayam Hijau')],
            }),
            200,
            headers: {'content-type': 'application/json'},
          );
        }),
      ),
    );
    final controller = PlantLibraryController(service: service);
    await controller.load();

    await tester.pumpWidget(_wrap(PlantLibraryPage(controller: controller)));
    await tester.pumpAndSettle();

    await tester.ensureVisible(find.text('Muat lebih banyak'));
    await tester.tap(find.text('Muat lebih banyak'));
    await tester.pumpAndSettle();

    expect(find.text('Bayam Hijau'), findsOneWidget);
    expect(find.text('Coba lagi'), findsOneWidget);

    await tester.ensureVisible(find.text('Coba lagi'));
    await tester.tap(find.text('Coba lagi'));
    await tester.pumpAndSettle();

    expect(find.text('Bayam Hijau'), findsOneWidget);
    expect(find.text('Kemangi'), findsOneWidget);
    expect(find.text('Muat lebih banyak'), findsNothing);
  });

  testWidgets('Rekomendasi 401 menampilkan ajakan masuk ulang', (tester) async {
    final auth = await _authenticatedAuth(isStaff: false);
    final service = PlantService(
      client: ApiClient(
        baseUrl: 'https://example.test/api/',
        token: auth.token,
        client: MockClient((request) async {
          if (request.url.path == '/api/ecopatches/') {
            return http.Response(
              jsonEncode({'detail': 'Invalid token.'}),
              401,
              headers: {'content-type': 'application/json'},
            );
          }
          return http.Response(
            jsonEncode({'count': 0, 'next': null, 'previous': null, 'results': []}),
            200,
            headers: {'content-type': 'application/json'},
          );
        }),
      ),
    );
    final controller = PlantLibraryController(service: service);

    await tester.pumpWidget(
      _wrap(PlantLibraryPage(controller: controller), auth: auth),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.text('Rekomendasi'));
    await tester.pumpAndSettle();

    expect(find.text('Sesi telah berakhir'), findsOneWidget);
    expect(find.text('Masuk ulang'), findsOneWidget);
  });

  testWidgets('Tambah ke EcoPatch: belum punya patch dan submit gagal mempertahankan form', (
    tester,
  ) async {
    final auth = await _authenticatedAuth(isStaff: false);
    var patchFetchCount = 0;
    var submitAttempts = 0;

    final emptyPatchService = PlantService(
      client: ApiClient(
        baseUrl: 'https://example.test/api/',
        token: auth.token,
        client: MockClient((request) async {
          if (request.url.path == '/api/ecopatches/') {
            return http.Response(
              jsonEncode({'count': 0, 'next': null, 'previous': null, 'results': []}),
              200,
              headers: {'content-type': 'application/json'},
            );
          }
          return http.Response(
            jsonEncode(_plantJson()),
            200,
            headers: {'content-type': 'application/json'},
          );
        }),
      ),
    );

    await tester.pumpWidget(
      _wrap(
        PlantDetailPage(
          plant: Plant.fromJson(_plantJson()),
          service: emptyPatchService,
        ),
        auth: auth,
      ),
    );
    await tester.pumpAndSettle();

    await tester.drag(find.byType(ListView), const Offset(0, -400));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Tambah ke EcoPatch'));
    await tester.pumpAndSettle();

    expect(find.textContaining('Buat EcoPatch dulu di tab Patch'), findsOneWidget);
    await tester.tapAt(const Offset(10, 10));
    await tester.pumpAndSettle();

    final retryService = PlantService(
      client: ApiClient(
        baseUrl: 'https://example.test/api/',
        token: auth.token,
        client: MockClient((request) async {
          if (request.url.path == '/api/ecopatches/') {
            patchFetchCount += 1;
            return http.Response(
              jsonEncode({
                'count': 1,
                'next': null,
                'previous': null,
                'results': [
                  {'id': 5, 'name': 'Teras Depan'},
                ],
              }),
              200,
              headers: {'content-type': 'application/json'},
            );
          }
          if (request.url.path == '/api/ecopatches/5/plants/') {
            submitAttempts += 1;
            if (submitAttempts == 1) {
              return http.Response(
                jsonEncode({'detail': 'Jumlah melebihi kapasitas.'}),
                400,
                headers: {'content-type': 'application/json'},
              );
            }
            return http.Response(
              jsonEncode({'id': 11, 'plant': 1, 'quantity': 2}),
              201,
              headers: {'content-type': 'application/json'},
            );
          }
          return http.Response(
            jsonEncode(_plantJson()),
            200,
            headers: {'content-type': 'application/json'},
          );
        }),
      ),
    );

    await tester.pumpWidget(
      _wrap(
        PlantDetailPage(
          plant: Plant.fromJson(_plantJson()),
          service: retryService,
        ),
        auth: auth,
      ),
    );
    await tester.pumpAndSettle();

    await tester.drag(find.byType(ListView), const Offset(0, -400));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Tambah ke EcoPatch'));
    await tester.pumpAndSettle();

    await tester.tap(find.byIcon(Icons.add_circle_outline).last);
    await tester.pumpAndSettle();
    expect(find.text('2'), findsOneWidget);

    await tester.tap(find.text('Tanam di EcoPatch'));
    await tester.pumpAndSettle();

    expect(find.text('Jumlah melebihi kapasitas.'), findsOneWidget);
    expect(find.text('Teras Depan'), findsOneWidget);
    expect(find.text('2'), findsOneWidget);
    expect(patchFetchCount, 1);

    await tester.tap(find.text('Coba lagi'));
    await tester.pumpAndSettle();

    expect(submitAttempts, 2);
    expect(patchFetchCount, 1);
  });

  testWidgets('PlantFormPage memetakan error 400 ke field dan non_field_errors ke banner umum', (
    tester,
  ) async {
    final service = PlantService(
      client: ApiClient(
        baseUrl: 'https://example.test/api/',
        token: 'admin-token',
        client: MockClient((_) async {
          return http.Response(
            jsonEncode({
              'name': ['Nama sudah dipakai.'],
              'non_field_errors': ['Kombinasi tanaman tidak valid.'],
            }),
            400,
            headers: {'content-type': 'application/json'},
          );
        }),
      ),
    );

    await tester.pumpWidget(_wrap(PlantFormPage(service: service)));
    await tester.pumpAndSettle();

    await tester.enterText(
      find.widgetWithText(TextFormField, 'Nama tanaman *'),
      'Bayam Hijau',
    );
    await tester.enterText(
      find.widgetWithText(TextFormField, 'Deskripsi tanaman *'),
      'Tanaman hijau.',
    );

    await tester.drag(find.byType(ListView), const Offset(0, -600));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Simpan Tanaman'));
    await tester.pumpAndSettle();

    await tester.drag(find.byType(ListView), const Offset(0, 600));
    await tester.pumpAndSettle();
    expect(find.text('Nama sudah dipakai.'), findsOneWidget);
    expect(find.text('Kombinasi tanaman tidak valid.'), findsOneWidget);
  });

  testWidgets('PlantFormPage menangani error 401, 403, dan 404', (
    tester,
  ) async {
    for (final entry in [
      (401, 'Masuk ulang'),
      (403, 'Akses ditolak: akun ini bukan admin.'),
      (404, 'Tanaman tidak ditemukan atau sudah dihapus.'),
    ]) {
      final service = PlantService(
        client: ApiClient(
          baseUrl: 'https://example.test/api/',
          token: 'token',
          client: MockClient((_) async {
            return http.Response(
              jsonEncode({'detail': 'Error ${entry.$1}'}),
              entry.$1,
              headers: {'content-type': 'application/json'},
            );
          }),
        ),
      );

      await tester.pumpWidget(
        _wrap(
          PlantFormPage(
            service: service,
            initial: entry.$1 == 404 ? Plant.fromJson(_plantJson()) : null,
          ),
        ),
      );
      await tester.pumpAndSettle();

      if (entry.$1 != 404) {
        await tester.enterText(
          find.widgetWithText(TextFormField, 'Nama tanaman *'),
          'Bayam Hijau',
        );
        await tester.enterText(
          find.widgetWithText(TextFormField, 'Deskripsi tanaman *'),
          'Tanaman hijau.',
        );
      }

      final buttonLabel = entry.$1 == 404 ? 'Simpan Perubahan' : 'Simpan Tanaman';
      await tester.drag(find.byType(ListView), const Offset(0, -600));
      await tester.pumpAndSettle();
      await tester.tap(find.text(buttonLabel));
      await tester.pumpAndSettle();

      await tester.drag(find.byType(ListView), const Offset(0, 600));
      await tester.pumpAndSettle();
      expect(find.text(entry.$2), findsOneWidget);
    }
  });
}
