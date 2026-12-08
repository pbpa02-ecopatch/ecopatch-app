import 'dart:convert';

import 'package:ecopatch_app/core/api_client.dart';
import 'package:ecopatch_app/core/auth_provider.dart';
import 'package:ecopatch_app/core/token_store.dart';
import 'package:ecopatch_app/plant_library/models/plant.dart';
import 'package:ecopatch_app/plant_library/screens/plant_detail_page.dart';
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
}
