import 'dart:async';
import 'dart:convert';
import 'dart:ui' show Tristate;

import 'package:ecopatch_app/core/api_client.dart';
import 'package:ecopatch_app/core/auth_provider.dart';
import 'package:ecopatch_app/core/token_store.dart';
import 'package:ecopatch_app/plant_library/models/plant.dart';
import 'package:ecopatch_app/plant_library/models/plant_options.dart';
import 'package:ecopatch_app/plant_library/screens/plant_detail_page.dart';
import 'package:ecopatch_app/plant_library/screens/plant_form_page.dart';
import 'package:ecopatch_app/plant_library/screens/plant_library_page.dart';
import 'package:ecopatch_app/plant_library/services/plant_service.dart';
import 'package:ecopatch_app/plant_library/state/plant_library_controller.dart';
import 'package:ecopatch_app/plant_library/widgets/plant_card.dart';
import 'package:ecopatch_app/plant_library/widgets/add_to_patch_sheet.dart';
import 'package:ecopatch_app/theme/app_theme.dart';
import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:flutter/services.dart';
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

http.Response _json(Object payload, [int status = 200]) =>
    http.Response(jsonEncode(payload), status,
        headers: {'content-type': 'application/json'});

void main() {
  testWidgets('Rekomendasi: pilih patch kedua setelah error lalu tanam di sana',
      (tester) async {
    final auth = await _authenticatedAuth(isStaff: false);
    addTearDown(auth.dispose);
    final requested = <String?>[];
    final posts = <http.Request>[];
    final service = PlantService(
        client: ApiClient(
      baseUrl: 'https://example.test/api',
      token: auth.token,
      client: MockClient((request) async {
        if (request.url.path == '/api/ecopatches/') {
          return _json([
            {'id': 5, 'name': 'Balkon'},
            {'id': 7, 'name': 'Teras'},
          ]);
        }
        if (request.url.path == '/api/plants/recommendations/') {
          final patch = request.url.queryParameters['patch'];
          requested.add(patch);
          if (patch == '5') return _json({'detail': 'Gangguan sementara'}, 503);
          return _json([
            {..._plantJson(), 'reason': 'Cocok untuk teras terang'}
          ]);
        }
        if (request.url.path == '/api/plants/1/') {
          return _json(_plantJson());
        }
        if (request.method == 'POST') {
          posts.add(request);
          return _json({'id': 10}, 201);
        }
        return _json([]);
      }),
    ));
    final controller = PlantLibraryController(service: service);
    addTearDown(controller.dispose);
    await tester.pumpWidget(
        _wrap(PlantLibraryPage(controller: controller), auth: auth));
    await tester.tap(find.text('Rekomendasi'));
    await tester.pumpAndSettle();
    expect(find.text('Gagal memuat rekomendasi'), findsOneWidget);
    expect(find.text('Balkon'), findsOneWidget);

    await tester.tap(find.byType(DropdownButtonFormField<int>));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Teras').last);
    await tester.pumpAndSettle();
    expect(requested, ['5', '7']);
    expect(find.text('Cocok untuk teras terang'), findsOneWidget);

    await tester.ensureVisible(find.text('Bayam Hijau'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Bayam Hijau'));
    await tester.pumpAndSettle();
    await tester.scrollUntilVisible(
      find.text('Tambah ke EcoPatch'),
      200,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('Tambah ke EcoPatch'));
    await tester.pumpAndSettle();
    final sheetDropdown = find.byType(DropdownButtonFormField<int>).last;
    expect(tester.state<FormFieldState<int>>(sheetDropdown).value, 7);
    await tester.tap(find.text('Tanam di EcoPatch'));
    await tester.pumpAndSettle();

    expect(posts.single.url.path, '/api/ecopatches/7/plants/');
    expect(jsonDecode(posts.single.body)['plant'], 1);
    expect(posts.single.headers['authorization'], 'Token ${auth.token}');
  });

  testWidgets('Timeout POST hanya dapat diperiksa melalui GET', (tester) async {
    final auth = await _authenticatedAuth(isStaff: false);
    addTearDown(auth.dispose);
    final pendingPost = Completer<http.Response>();
    var posts = 0;
    var checks = 0;
    Map<String, dynamic>? payload;
    final service = PlantService(
      timeout: const Duration(seconds: 1),
      client: ApiClient(
        baseUrl: 'https://example.test/api',
        token: auth.token,
        client: MockClient((request) async {
          if (request.method == 'POST') {
            posts += 1;
            payload = jsonDecode(request.body) as Map<String, dynamic>;
            return pendingPost.future;
          }
          if (request.url.path == '/api/ecopatches/5/plants/') {
            checks += 1;
            return _json([
              if (checks > 1) {'id': 10, ...payload!},
            ]);
          }
          return _json([
            {'id': 5, 'name': 'Balkon'}
          ]);
        }),
      ),
    );
    await tester.pumpWidget(_wrap(
        Builder(
            builder: (context) => TextButton(
                  onPressed: () => showAddToPatch(
                      context, Plant.fromJson(_plantJson()), service),
                  child: const Text('Buka sheet'),
                )),
        auth: auth));
    await tester.tap(find.text('Buka sheet'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Tanam di EcoPatch'));
    await tester.pump();
    await tester.pump(const Duration(seconds: 2));
    await tester.pumpAndSettle();

    expect(find.textContaining('Catatan yang cocok belum terlihat'),
        findsOneWidget);
    final submit = find.widgetWithText(FilledButton, 'Tanam di EcoPatch');
    expect(tester.widget<FilledButton>(submit).onPressed, isNull);
    expect(posts, 1);
    expect(checks, 1);

    pendingPost.complete(_json({'id': 10}, 201));
    await tester.tap(find.text('Periksa status'));
    await tester.pumpAndSettle();
    expect(find.textContaining('Ada catatan dengan tanaman'), findsOneWidget);
    expect(posts, 1);
    expect(checks, 2);
  });

  testWidgets('Masuk ulang dari sheet bisa dibatalkan tanpa request logout',
      (tester) async {
    final store = _MemoryTokenStore();
    await store.write('expired');
    var logoutRequests = 0;
    final client = ApiClient(
      baseUrl: 'https://example.test/api',
      client: MockClient((request) async {
        if (request.url.path == '/api/auth/me/') {
          return _json({'id': 1, 'username': 'nurul'});
        }
        if (request.url.path == '/api/auth/logout/') {
          logoutRequests += 1;
          return Completer<http.Response>().future;
        }
        return _json({'detail': 'Expired'}, 401);
      }),
    );
    final auth = AuthProvider(client: client, store: store);
    addTearDown(auth.dispose);
    await auth.restore();
    final service = PlantService(client: client);
    await tester.pumpWidget(_wrap(
        Builder(
            builder: (context) => TextButton(
                  onPressed: () => showAddToPatch(
                      context, Plant.fromJson(_plantJson()), service),
                  child: const Text('Buka sheet'),
                )),
        auth: auth));
    await tester.tap(find.text('Buka sheet'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Masuk ulang'));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('continue-guest')));
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Tutup'));
    await tester.pumpAndSettle();
    expect(logoutRequests, 0);
    expect(find.text('Tambah ke EcoPatch'), findsNothing);
    expect(find.text('Buka sheet'), findsOneWidget);
  });

  testWidgets('Masuk ulang membersihkan header token yang ditolak Django',
      (tester) async {
    final store = _MemoryTokenStore();
    await store.write('expired');
    var profileRequests = 0;
    var logins = 0;
    final client = ApiClient(
      baseUrl: 'https://example.test/api',
      client: MockClient((request) async {
        if (request.url.path == '/api/auth/me/') {
          profileRequests += 1;
          return profileRequests == 1
              ? _json({'id': 1, 'username': 'nurul'})
              : _json({'detail': 'Invalid token'}, 401);
        }
        if (request.url.path == '/api/auth/login/') {
          logins += 1;
          expect(request.headers['authorization'], isNull);
          return _json({
            'token': 'new-token',
            'user': {'id': 1, 'username': 'nurul'},
          });
        }
        if (request.headers['authorization'] == 'Token new-token') {
          return _json([
            {'id': 5, 'name': 'Balkon'}
          ]);
        }
        return _json({'detail': 'Invalid token'}, 401);
      }),
    );
    final auth = AuthProvider(client: client, store: store);
    addTearDown(auth.dispose);
    await auth.restore();
    final service = PlantService(client: client);
    await tester.pumpWidget(_wrap(
        Builder(
            builder: (context) => TextButton(
                  onPressed: () => showAddToPatch(
                      context, Plant.fromJson(_plantJson()), service),
                  child: const Text('Buka sheet'),
                )),
        auth: auth));
    await tester.tap(find.text('Buka sheet'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Masuk ulang'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byKey(const Key('login-username')), 'nurul');
    await tester.enterText(
        find.byKey(const Key('login-password')), 'example-password');
    await tester.tap(find.byKey(const Key('login-submit')));
    await tester.pumpAndSettle();

    expect(logins, 1);
    expect(find.text('Balkon'), findsOneWidget);
  });

  testWidgets('Detail 404 saat dibuka menghapus tanaman dari katalog',
      (tester) async {
    var catalogLoads = 0;
    final controller = PlantLibraryController(
        service: PlantService(
            client: ApiClient(
      baseUrl: 'https://example.test/api',
      client: MockClient((request) async {
        if (request.url.path == '/api/plants/1/') {
          return _json({'detail': 'Not found'}, 404);
        }
        catalogLoads += 1;
        return _json(catalogLoads == 1 ? [_plantJson()] : []);
      }),
    )));
    addTearDown(controller.dispose);
    await controller.load();
    await tester.pumpWidget(_wrap(PlantLibraryPage(controller: controller)));
    await tester.ensureVisible(find.text('Bayam Hijau'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Bayam Hijau'));
    await tester.pumpAndSettle();
    expect(find.text('Tanaman tidak tersedia'), findsOneWidget);
    expect(find.text('Tambah ke EcoPatch'), findsNothing);
    expect(controller.plants, isEmpty);

    await tester.pageBack();
    await tester.pumpAndSettle();
    expect(catalogLoads, 2);
    expect(find.text('Tanaman tidak ditemukan'), findsOneWidget);
  });

  testWidgets('Kartu katalog membuka detail tanpa aksi tambah langsung',
      (tester) async {
    final controller = PlantLibraryController(
        service: PlantService(
      client: ApiClient(
        baseUrl: 'https://example.test/api',
        client: MockClient((request) async => http.Response(
              jsonEncode([_plantJson()]),
              200,
              headers: {'content-type': 'application/json'},
            )),
      ),
    ));
    addTearDown(controller.dispose);
    await controller.load();
    await tester.pumpWidget(_wrap(PlantLibraryPage(controller: controller)));
    await tester.pumpAndSettle();
    expect(
      find.descendant(
        of: find.byType(PlantCard),
        matching: find.text('Tambah ke EcoPatch'),
      ),
      findsNothing,
    );

    await tester.ensureVisible(find.text('Bayam Hijau'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Bayam Hijau'));
    await tester.pumpAndSettle();
    expect(find.text('Detail Tanaman'), findsOneWidget);
  });

  test('Pagination melanjutkan halaman setelah refresh gagal', () async {
    final pages = <int>[];
    final controller = PlantLibraryController(
        service: PlantService(
      client: ApiClient(
        baseUrl: 'https://example.test/api',
        client: MockClient((request) async {
          final page =
              int.tryParse(request.url.queryParameters['page'] ?? '') ?? 1;
          pages.add(page);
          if (pages.length == 3) return http.Response('', 503);
          return http.Response(
              jsonEncode({
                'count': 3,
                'next': page < 3 ? '?page=${page + 1}' : null,
                'results': [_plantJson(id: page)],
              }),
              200,
              headers: {'content-type': 'application/json'});
        }),
      ),
    ));
    addTearDown(controller.dispose);
    await controller.load();
    await controller.loadMore();
    await controller.load(refresh: true);
    expect(controller.plants.map((plant) => plant.id), [1, 2]);
    await controller.loadMore();
    expect(pages, [1, 2, 1, 3]);
    expect(controller.plants.map((plant) => plant.id), [1, 2, 3]);
  });

  test('Mutasi menyegarkan katalog dan rekomendasi aktif', () async {
    var plant = _plantJson();
    final controller = PlantLibraryController(
        service: PlantService(
      client: ApiClient(
        baseUrl: 'https://example.test/api',
        token: 'user-token',
        client: MockClient((request) async {
          final results = request.url.path == '/api/ecopatches/'
              ? [
                  {'id': 1, 'name': 'Balkon'}
                ]
              : [plant];
          return http.Response(jsonEncode(results), 200,
              headers: {'content-type': 'application/json'});
        }),
      ),
    ));
    addTearDown(controller.dispose);
    await controller.setTab(PlantLibraryTab.recommendations);
    plant = _plantJson(name: 'Bayam Segar');
    await controller.refreshAfterMutation();
    expect(controller.recommendations.single.name, 'Bayam Segar');
    expect(controller.plants.single.name, 'Bayam Segar');
  });

  testWidgets('Filter mempertahankan teks pencarian yang sedang diketik',
      (tester) async {
    final queries = <Map<String, String>>[];
    final controller = PlantLibraryController(
        service: PlantService(
      client: ApiClient(
        baseUrl: 'https://example.test/api',
        client: MockClient((request) async {
          queries.add(request.url.queryParameters);
          return http.Response('[]', 200,
              headers: {'content-type': 'application/json'});
        }),
      ),
    ));
    addTearDown(controller.dispose);
    await tester.pumpWidget(_wrap(PlantLibraryPage(controller: controller)));
    await tester.enterText(find.byType(TextField), 'bayam');
    await tester.tap(find.text('Semua kategori'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Sayuran'));
    await tester.pumpAndSettle();
    expect(queries.last, {'search': 'bayam', 'category': 'vegetables'});
    await tester.tap(find.text('Reset'));
    await tester.pumpAndSettle();
    expect(queries.last, isEmpty);
    expect(find.text('bayam'), findsNothing);
    expect(find.text('Semua kategori'), findsOneWidget);
  });

  testWidgets('Form admin membatasi nama dan menerima deskripsi kosong',
      (tester) async {
    await tester.binding.setSurfaceSize(const Size(800, 1300));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    Map<String, dynamic>? payload;
    final service = PlantService(
      client: ApiClient(
        baseUrl: 'https://example.test/api',
        client: MockClient((request) async {
          payload = jsonDecode(request.body) as Map<String, dynamic>;
          return http.Response(jsonEncode(_plantJson()), 201,
              headers: {'content-type': 'application/json'});
        }),
      ),
    );
    final auth = await _authenticatedAuth(isStaff: true);
    addTearDown(auth.dispose);
    await tester.pumpWidget(_wrap(PlantFormPage(service: service), auth: auth));
    final name = find.widgetWithText(TextFormField, 'Nama tanaman *');
    final save = find.text('Simpan Tanaman');

    await tester.enterText(name, List.filled(101, 'a').join());
    await tester.pumpAndSettle();
    await tester.tap(save);
    await tester.pumpAndSettle();
    expect(payload, isNull);
    expect(find.text('Maksimal 100 karakter.'), findsOneWidget);

    await tester.ensureVisible(name);
    await tester.enterText(name, '  Bayam Hijau  ');
    await tester.pumpAndSettle();
    await tester.tap(save);
    await tester.pumpAndSettle();
    expect(payload?['name'], 'Bayam Hijau');
    expect(payload?['description'], '');
  });

  test('Rekomendasi memilih patch yang masih dimiliki saat patch lama hilang',
      () async {
    final requestedPatches = <String?>[];
    var ownedPatch = 1;
    final controller = PlantLibraryController(
        service: PlantService(
      client: ApiClient(
        baseUrl: 'https://example.test/api',
        token: 'user-token',
        client: MockClient((request) async {
          final isPatchList = request.url.path == '/api/ecopatches/';
          if (!isPatchList) {
            requestedPatches.add(request.url.queryParameters['patch']);
          }
          return http.Response(
            jsonEncode(isPatchList
                ? [
                    {'id': ownedPatch, 'name': 'Balkon'}
                  ]
                : [_plantJson()]),
            200,
            headers: {'content-type': 'application/json'},
          );
        }),
      ),
    ));
    addTearDown(controller.dispose);
    await controller.setTab(PlantLibraryTab.recommendations);
    ownedPatch = 2;
    await controller.loadRecommendations(patchId: 1);
    expect(controller.selectedPatchId, 2);
    expect(requestedPatches, ['1', '2']);
  });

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
    await tester.ensureVisible(find.text('Coba lagi'));
    await tester.pumpAndSettle();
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
            jsonEncode(
                {'count': 0, 'next': null, 'previous': null, 'results': []}),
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
            jsonEncode(
                {'count': 0, 'next': null, 'previous': null, 'results': []}),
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

    final add = find.byTooltip('Tambah tanaman');
    expect(add, findsOneWidget);
    await tester.tap(add);
    await tester.pumpAndSettle();
    expect(find.byType(PlantFormPage), findsOneWidget);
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

  testWidgets(
      'Guest tidak melihat tombol admin dan diajak login saat tambah ke EcoPatch',
      (
    tester,
  ) async {
    final service = PlantService(
      client: ApiClient(
        baseUrl: 'https://example.test/api/',
        client: MockClient((_) async {
          return http.Response(
            jsonEncode(
                {'count': 0, 'next': null, 'previous': null, 'results': []}),
            200,
            headers: {'content-type': 'application/json'},
          );
        }),
      ),
    );
    final controller = PlantLibraryController(service: service);
    await tester.pumpWidget(_wrap(PlantLibraryPage(controller: controller)));
    await tester.pumpAndSettle();

    expect(find.byTooltip('Tambah tanaman'), findsNothing);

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
    await tester.scrollUntilVisible(
      find.text('Tambah ke EcoPatch'),
      200,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('Tambah ke EcoPatch'));
    await tester.pumpAndSettle();

    expect(find.text('Masuk untuk menanam'), findsOneWidget);
  });

  testWidgets(
      'User biasa (is_staff false) tanpa tombol admin tapi bisa tambah ke EcoPatch',
      (
    tester,
  ) async {
    final auth = await _authenticatedAuth(isStaff: false);
    final listService = PlantService(
      client: ApiClient(
        baseUrl: 'https://example.test/api/',
        token: auth.token,
        client: MockClient((_) async {
          return http.Response(
            jsonEncode(
                {'count': 0, 'next': null, 'previous': null, 'results': []}),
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

    expect(find.byTooltip('Tambah tanaman'), findsNothing);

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
    await tester.scrollUntilVisible(
      find.text('Tambah ke EcoPatch'),
      200,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('Tambah ke EcoPatch'));
    await tester.pumpAndSettle();

    expect(find.text('Pilih EcoPatch'), findsOneWidget);
    expect(find.text('Balkon Kos'), findsOneWidget);
  });

  testWidgets(
      'Error loadMore menampilkan banner coba lagi dan pagination habis', (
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
    await tester.pumpAndSettle();
    await tester.tap(find.text('Muat lebih banyak'));
    await tester.pumpAndSettle();

    expect(find.text('Bayam Hijau'), findsOneWidget);
    final retry = find.text('Coba lagi');
    await tester.scrollUntilVisible(retry, -160,
        scrollable: find.byType(Scrollable).first);
    await tester.pumpAndSettle();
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
            jsonEncode(
                {'count': 0, 'next': null, 'previous': null, 'results': []}),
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

  testWidgets(
      'Tambah ke EcoPatch: belum punya patch dan submit gagal mempertahankan form',
      (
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
              jsonEncode(
                  {'count': 0, 'next': null, 'previous': null, 'results': []}),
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

    await tester.scrollUntilVisible(
      find.text('Tambah ke EcoPatch'),
      200,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('Tambah ke EcoPatch'));
    await tester.pumpAndSettle();

    expect(
        find.textContaining('Buat EcoPatch dulu di tab Patch'), findsOneWidget);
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

    await tester.scrollUntilVisible(
      find.text('Tambah ke EcoPatch'),
      200,
      scrollable: find.byType(Scrollable).first,
    );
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

  testWidgets(
      'PlantFormPage memetakan error 400 ke field dan non_field_errors ke banner umum',
      (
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
      find.widgetWithText(TextFormField, 'Deskripsi tanaman'),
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
          find.widgetWithText(TextFormField, 'Deskripsi tanaman'),
          'Tanaman hijau.',
        );
      }

      final buttonLabel =
          entry.$1 == 404 ? 'Simpan Perubahan' : 'Simpan Tanaman';
      await tester.drag(find.byType(ListView), const Offset(0, -600));
      await tester.pumpAndSettle();
      await tester.tap(find.text(buttonLabel));
      await tester.pumpAndSettle();

      await tester.drag(find.byType(ListView), const Offset(0, 600));
      await tester.pumpAndSettle();
      expect(find.text(entry.$2), findsOneWidget);
    }
  });

  testWidgets('Gambar kartu dan detail membatasi cacheWidth decode memori', (
    tester,
  ) async {
    final plant = Plant.fromJson({
      ..._plantJson(),
      'image_url': 'https://example.test/plant.jpg',
    });
    await tester.pumpWidget(_wrap(PlantCard(plant: plant, onTap: () {})));
    final thumbImage = tester.widget<Image>(find.byType(Image));
    expect((thumbImage.image as ResizeImage).width, 240);

    final service = PlantService(
      client: ApiClient(
        baseUrl: 'https://example.test/api/',
        client: MockClient((_) async => http.Response('{}', 500)),
      ),
    );
    await tester.pumpWidget(
      _wrap(PlantDetailPage(plant: plant, service: service)),
    );
    final heroImage = tester.widget<Image>(find.byType(Image));
    expect((heroImage.image as ResizeImage).width, 960);
  });

  testWidgets('Layar sempit 320dp dengan TextScaler 1.3 tidak overflow', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(320, 640);
    tester.view.devicePixelRatio = 1.0;
    tester.platformDispatcher.textScaleFactorTestValue = 1.3;
    addTearDown(tester.view.reset);
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);

    final auth = await _authenticatedAuth(isStaff: true);
    final service = PlantService(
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
                  {'id': 5, 'name': 'Balkon Apartemen Sangat Panjang Sekali'},
                ],
              }),
              200,
              headers: {'content-type': 'application/json'},
            );
          }
          if (request.url.path == '/api/plants/1/') {
            return http.Response(
              jsonEncode(_plantJson()),
              200,
              headers: {'content-type': 'application/json'},
            );
          }
          return http.Response(
            jsonEncode({
              'count': 1,
              'next': null,
              'previous': null,
              'results': [_plantJson(name: 'Lidah Mertua Kuning Panjang')],
            }),
            200,
            headers: {'content-type': 'application/json'},
          );
        }),
      ),
    );
    final controller = PlantLibraryController(service: service);
    await controller.load();

    Widget scaleWrap(Widget child) => KeyedSubtree(
          key: UniqueKey(),
          child: _wrap(child, auth: auth),
        );

    // 1. Hero dan filter katalog di layar sempit.
    await tester
        .pumpWidget(scaleWrap(PlantLibraryPage(controller: controller)));
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);

    final hero = find.byKey(const Key('plant-library-hero'));
    final decoration =
        tester.widget<Container>(hero).decoration! as BoxDecoration;
    expect(decoration.borderRadius, isNull);
    expect(find.descendant(of: hero, matching: find.byType(SvgPicture)),
        findsNWidgets(3));
    expect(find.descendant(of: hero, matching: find.byType(FilledButton)),
        findsNothing);

    final space = find.text('Semua ruang');
    await tester.scrollUntilVisible(space, 160,
        scrollable: find.byType(Scrollable).first);
    await tester.pumpAndSettle();
    await tester.tap(space);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Balkon'));
    await tester.pumpAndSettle();
    expect(controller.filter.space, 'balcony');
    expect(tester.takeException(), isNull);

    // 2. Bottom sheet tambah ke EcoPatch
    await tester.pumpWidget(
      scaleWrap(
        PlantDetailPage(
          plant: Plant.fromJson(_plantJson()),
          service: service,
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
    await tester.scrollUntilVisible(
      find.text('Tambah ke EcoPatch'),
      200,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('Tambah ke EcoPatch'));
    await tester.pumpAndSettle();
    expect(find.text('Pilih EcoPatch'), findsOneWidget);
    expect(tester.takeException(), isNull);

    // 3. Form admin
    await tester.pumpWidget(scaleWrap(PlantFormPage(service: service)));
    await tester.pumpAndSettle();
    expect(find.text('Nama tanaman *'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets(
      'Aksesibilitas: TabSwitcher >= 48dp dengan Semantics dan tombol jumlah ber-tooltip',
      (
    tester,
  ) async {
    final auth = await _authenticatedAuth(isStaff: false);
    final service = PlantService(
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
                  {'id': 5, 'name': 'Balkon'},
                ],
              }),
              200,
              headers: {'content-type': 'application/json'},
            );
          }
          return http.Response(
            jsonEncode(
                {'count': 0, 'next': null, 'previous': null, 'results': []}),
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

    final catalog = find.byKey(const ValueKey(PlantLibraryTab.catalog));
    final recommendation =
        find.byKey(const ValueKey(PlantLibraryTab.recommendations));
    final semantics = tester.getSemantics(find.text('Semua Tanaman'));
    expect(semantics.flagsCollection.isButton, isTrue);
    expect(semantics.flagsCollection.isSelected, Tristate.isTrue);
    expect(tester.getSize(catalog).height, greaterThanOrEqualTo(48));
    expect(tester.getSize(recommendation).height, greaterThanOrEqualTo(48));

    bool tabHasFocus(Finder tab) {
      final target = tester.element(tab);
      var focused = false;
      FocusManager.instance.primaryFocus?.context
          ?.visitAncestorElements((element) {
        focused = element == target;
        return !focused;
      });
      return focused;
    }

    await tester.sendKeyEvent(LogicalKeyboardKey.tab);
    await tester.pump();
    expect(tabHasFocus(catalog), isTrue);
    await tester.sendKeyEvent(LogicalKeyboardKey.tab);
    await tester.pump();
    expect(tabHasFocus(recommendation), isTrue);
    await tester.sendKeyEvent(LogicalKeyboardKey.enter);
    await tester.pumpAndSettle();
    expect(controller.tab, PlantLibraryTab.recommendations);
    expect(
      tester.getSemantics(find.text('Rekomendasi')).flagsCollection.isSelected,
      Tristate.isTrue,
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
    await tester.scrollUntilVisible(
      find.text('Tambah ke EcoPatch'),
      200,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('Tambah ke EcoPatch'));
    await tester.pumpAndSettle();

    expect(find.byTooltip('Kurangi jumlah'), findsOneWidget);
    expect(find.byTooltip('Tambah jumlah'), findsOneWidget);
  });

  test('Respons usang rekomendasi diabaikan setelah onAuthChanged logout',
      () async {
    final patchCompleter = Completer<http.Response>();
    final service = PlantService(
      client: ApiClient(
        baseUrl: 'https://example.test/api/',
        token: 'user-token',
        client: MockClient((request) async {
          if (request.url.path == '/api/ecopatches/') {
            return patchCompleter.future;
          }
          return http.Response(
            jsonEncode(
                {'count': 0, 'next': null, 'previous': null, 'results': []}),
            200,
            headers: {'content-type': 'application/json'},
          );
        }),
      ),
    );
    final controller = PlantLibraryController(service: service);

    final pending = controller.loadRecommendations();
    service.token = null;
    await controller.onAuthChanged();

    patchCompleter.complete(
      http.Response(
        jsonEncode({
          'count': 1,
          'next': null,
          'previous': null,
          'results': [
            {'id': 5, 'name': 'Balkon Lama'},
          ],
        }),
        200,
        headers: {'content-type': 'application/json'},
      ),
    );
    await pending;

    expect(controller.patches, isEmpty);
    expect(controller.recommendations, isEmpty);
  });

  testWidgets(
      'Image.network mengirim header User-Agent deskriptif untuk Wikimedia', (
    tester,
  ) async {
    final plant = Plant.fromJson({
      ..._plantJson(),
      'image_url': 'https://upload.wikimedia.org/wikipedia/commons/test.jpg',
    });
    await tester.pumpWidget(_wrap(PlantCard(plant: plant, onTap: () {})));
    final thumbImage = tester.widget<Image>(find.byType(Image));
    final thumbProvider = thumbImage.image as ResizeImage;
    final thumbNetwork = thumbProvider.imageProvider as NetworkImage;
    expect(thumbNetwork.headers?['User-Agent'], PlantOptions.imageUserAgent);

    final service = PlantService(
      client: ApiClient(
        baseUrl: 'https://example.test/api/',
        client: MockClient((_) async => http.Response('{}', 500)),
      ),
    );
    await tester.pumpWidget(
      _wrap(PlantDetailPage(plant: plant, service: service)),
    );
    final heroImage = tester.widget<Image>(find.byType(Image));
    final heroProvider = heroImage.image as ResizeImage;
    final heroNetwork = heroProvider.imageProvider as NetworkImage;
    expect(heroNetwork.headers?['User-Agent'], PlantOptions.imageUserAgent);
  });

  test('loadMore diabaikan saat load(refresh: true) sedang berjalan', () async {
    var requestCount = 0;
    final refreshCompleter = Completer<http.Response>();
    final service = PlantService(
      client: ApiClient(
        baseUrl: 'https://example.test/api/',
        client: MockClient((request) async {
          requestCount += 1;
          if (requestCount == 1) {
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
          }
          return refreshCompleter.future;
        }),
      ),
    );
    final controller = PlantLibraryController(service: service);
    await controller.load();
    expect(controller.hasNext, isTrue);

    final pendingRefresh = controller.load(refresh: true);
    await Future<void>.delayed(Duration.zero);
    await controller.loadMore();
    expect(requestCount, 2);

    refreshCompleter.complete(
      http.Response(
        jsonEncode({
          'count': 1,
          'next': null,
          'previous': null,
          'results': [_plantJson(id: 1, name: 'Bayam Segar')],
        }),
        200,
        headers: {'content-type': 'application/json'},
      ),
    );
    await pendingRefresh;
    expect(controller.plants.single.name, 'Bayam Segar');
  });

  testWidgets(
      'PlantFormPage memvalidasi URL gambar dan mengosongkan image_url saat edit',
      (
    tester,
  ) async {
    Map<String, dynamic>? sentPayload;
    final service = PlantService(
      client: ApiClient(
        baseUrl: 'https://example.test/api/',
        token: 'admin-token',
        client: MockClient((request) async {
          sentPayload = jsonDecode(request.body) as Map<String, dynamic>;
          return http.Response(
            jsonEncode(_plantJson()),
            200,
            headers: {'content-type': 'application/json'},
          );
        }),
      ),
    );

    final initial = Plant.fromJson({
      ..._plantJson(),
      'image_url': 'https://example.test/old.jpg',
    });
    await tester.pumpWidget(
      _wrap(PlantFormPage(service: service, initial: initial)),
    );
    await tester.pumpAndSettle();

    await tester.enterText(
      find.widgetWithText(TextFormField, 'URL gambar'),
      'bukan-url',
    );
    await tester.drag(find.byType(ListView), const Offset(0, -600));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Simpan Perubahan'));
    await tester.pumpAndSettle();

    expect(
      find.text('URL gambar harus diawali http:// atau https:// yang valid.'),
      findsOneWidget,
    );
    expect(sentPayload, isNull);

    await tester.enterText(
      find.widgetWithText(TextFormField, 'URL gambar'),
      '',
    );
    await tester.drag(find.byType(ListView), const Offset(0, -600));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Simpan Perubahan'));
    await tester.pumpAndSettle();

    expect(sentPayload?['image_url'], '');
  });

  testWidgets('Detail 404 menonaktifkan aksi dan memberi tahu daftar induk', (
    tester,
  ) async {
    var calls = 0;
    var unavailable = false;
    final service = PlantService(
      client: ApiClient(
        baseUrl: 'https://example.test/api/',
        client: MockClient((_) async {
          calls += 1;
          if (calls == 1) {
            return http.Response(
              jsonEncode(_plantJson()),
              200,
              headers: {'content-type': 'application/json'},
            );
          }
          return http.Response(
            jsonEncode({'detail': 'Not found.'}),
            404,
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
          onUnavailable: () => unavailable = true,
        ),
      ),
    );
    await tester.pumpAndSettle();

    await tester.fling(find.byType(ListView), const Offset(0, 300), 1000);
    await tester.pumpAndSettle();

    expect(
      find.text('Tanaman tidak ditemukan atau sudah dihapus.'),
      findsOneWidget,
    );
    expect(unavailable, isTrue);
    expect(find.text('Tambah ke EcoPatch'), findsNothing);
  });

  testWidgets('Tanggal tanam dan jumlah bertahan ketika patch dihapus',
      (tester) async {
    await tester.binding.setSurfaceSize(const Size(320, 740));
    tester.platformDispatcher.textScaleFactorTestValue = 2;
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
    addTearDown(() => tester.binding.setSurfaceSize(null));
    final auth = await _authenticatedAuth(isStaff: false);
    addTearDown(auth.dispose);
    var patchAvailable = true;
    final submissions = <({String path, Map<String, dynamic> body})>[];
    final service = PlantService(
      client: ApiClient(
        baseUrl: 'https://example.test/api/',
        token: auth.token,
        client: MockClient((request) async {
          if (request.method == 'POST') {
            submissions.add((
              path: request.url.path,
              body: jsonDecode(request.body) as Map<String, dynamic>,
            ));
            if (patchAvailable) {
              patchAvailable = false;
              return _json({'detail': 'Not found'}, 404);
            }
            return _json({'id': 10}, 201);
          }
          if (request.url.path == '/api/ecopatches/') {
            return _json([
              if (patchAvailable) {'id': 5, 'name': 'Balkon'},
              {'id': 7, 'name': 'Teras'},
            ]);
          }
          return _json(_plantJson());
        }),
      ),
    );

    await tester.pumpWidget(_wrap(
      Builder(
          builder: (context) => TextButton(
                onPressed: () => showAddToPatch(
                    context, Plant.fromJson(_plantJson()), service),
                child: const Text('Buka sheet'),
              )),
      auth: auth,
    ));
    await tester.tap(find.text('Buka sheet'));
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Tambah jumlah'));
    await tester.tap(find.byIcon(Icons.calendar_today_outlined));
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Switch to input'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextFormField), '06/15/2026');
    await tester.tap(find.text('OK'));
    await tester.pumpAndSettle();
    expect(find.text('2026-06-15'), findsOneWidget);
    expect(tester.takeException(), isNull);

    final submit = find.text('Tanam di EcoPatch');
    await tester.ensureVisible(submit);
    await tester.tap(submit);
    await tester.pumpAndSettle();
    expect(find.text('Teras'), findsOneWidget);
    expect(find.text('2'), findsOneWidget);
    expect(find.text('2026-06-15'), findsOneWidget);

    await tester.ensureVisible(submit);
    await tester.tap(submit);
    await tester.pumpAndSettle();
    expect(submissions.map((entry) => entry.path),
        ['/api/ecopatches/5/plants/', '/api/ecopatches/7/plants/']);
    expect(submissions.map((entry) => entry.body), [
      {'plant': 1, 'quantity': 2, 'planted_at': '2026-06-15'},
      {'plant': 1, 'quantity': 2, 'planted_at': '2026-06-15'},
    ]);
  });

  testWidgets('PlantDetailPage langsung membuka sheet setelah guest login', (
    tester,
  ) async {
    final store = _MemoryTokenStore();
    final auth = AuthProvider(
      store: store,
      client: ApiClient(
        baseUrl: 'https://example.test/api/',
        client: MockClient((request) async {
          if (request.url.path == '/api/auth/login/') {
            return http.Response(
              jsonEncode({
                'token': 'new-token',
                'user': {
                  'id': 2,
                  'username': 'budi',
                  'email': 'budi@example.test',
                  'first_name': 'Budi',
                  'last_name': '',
                  'is_staff': false,
                  'city': 'Depok',
                },
              }),
              200,
              headers: {'content-type': 'application/json'},
            );
          }
          if (request.url.path == '/api/ecopatches/') {
            return http.Response(
              jsonEncode({
                'count': 1,
                'next': null,
                'previous': null,
                'results': [
                  {'id': 5, 'name': 'Kebun Baru'},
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
    await auth.restore();

    final service = PlantService(client: auth.client);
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

    await tester.drag(find.byType(ListView), const Offset(0, -400));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Tambah ke EcoPatch'));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Masuk'));
    await tester.pumpAndSettle();

    await tester.enterText(
      find.widgetWithText(TextFormField, 'Username'),
      'budi',
    );
    await tester.enterText(
      find.widgetWithText(TextFormField, 'Password'),
      'rahasia123',
    );
    await tester.tap(find.widgetWithText(FilledButton, 'Masuk'));
    await tester.pumpAndSettle();

    expect(find.text('Pilih EcoPatch'), findsOneWidget);
    expect(find.text('Kebun Baru'), findsOneWidget);
  });
}
