import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:provider/provider.dart';

import 'package:ecopatch_app/core/api_client.dart';
import 'package:ecopatch_app/core/auth_provider.dart';
import 'package:ecopatch_app/core/token_store.dart';
import 'package:ecopatch_app/screens/login_screen.dart';
import 'package:ecopatch_app/smart_care/screens/smart_care_page.dart';
import 'package:ecopatch_app/smart_care/state/care_controller.dart';
import 'package:ecopatch_app/theme/app_theme.dart';

import 'care_test_helpers.dart';

void main() {
  testWidgets('401 menampilkan tombol Masuk; login memuat ulang tugas', (tester) async {
    tester.view.physicalSize = const Size(900, 2400);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);

    // Klien bersama: satu ApiClient dipakai AuthProvider dan CareService,
    // dan server hanya menjawab tugas bila headernya membawa token.
    final shared = ApiClient(
      baseUrl: 'http://x/api',
      client: MockClient((request) async {
        final path = request.url.path;
        if (path == '/api/auth/login/') {
          return jsonResponse({
            'token': 'tok',
            'user': {'id': 1, 'username': 'salwa', 'email': '', 'is_staff': false},
          });
        }
        if (request.headers['Authorization'] != 'Token tok') {
          return http.Response('{"detail":"Kredensial tidak diberikan."}', 401);
        }
        if (path == '/api/weather/') return jsonResponse(weatherJson());
        return jsonResponse(pageJson([taskJson(plant: 'Cabai rawit')]));
      }),
    );
    final auth = AuthProvider(client: shared, store: MemoryTokenStore());
    await auth.restore();

    await tester.pumpWidget(
      ChangeNotifierProvider<AuthProvider>.value(
        value: auth,
        child: MaterialApp(
          theme: AppTheme.light(),
          home: const Scaffold(body: SmartCarePage()),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Masuk dulu, ya'), findsOneWidget);
    expect(find.text('Cabai rawit'), findsNothing);

    await tester.tap(find.text('Masuk'));
    await tester.pumpAndSettle();
    expect(find.byType(LoginScreen), findsOneWidget);

    await tester.enterText(find.byKey(const Key('login-username')), 'salwa');
    await tester.enterText(find.byKey(const Key('login-password')), 'rahasia');
    await tester.tap(find.byKey(const Key('login-submit')));
    await tester.pumpAndSettle();

    expect(find.byType(LoginScreen), findsNothing);
    expect(find.text('Masuk dulu, ya'), findsNothing);
    expect(find.text('Cabai rawit'), findsOneWidget);
  });

  testWidgets('logout memuat ulang dan kembali ke ajakan masuk', (tester) async {
    tester.view.physicalSize = const Size(900, 2400);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);

    final shared = ApiClient(
      baseUrl: 'http://x/api',
      client: MockClient((request) async {
        final path = request.url.path;
        if (path == '/api/auth/me/') {
          return jsonResponse({'id': 1, 'username': 'salwa', 'email': '', 'is_staff': false});
        }
        if (path == '/api/auth/logout/') return http.Response('', 204);
        if (request.headers['Authorization'] != 'Token abc') {
          return http.Response('{"detail":"Kredensial tidak diberikan."}', 401);
        }
        if (path == '/api/weather/') return jsonResponse(weatherJson());
        return jsonResponse(pageJson([taskJson(plant: 'Cabai rawit')]));
      }),
    );
    final auth = AuthProvider(client: shared, store: MemoryTokenStore('abc'));
    await auth.restore();

    await tester.pumpWidget(
      ChangeNotifierProvider<AuthProvider>.value(
        value: auth,
        child: MaterialApp(
          theme: AppTheme.light(),
          home: const Scaffold(body: SmartCarePage()),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('Cabai rawit'), findsOneWidget);

    await auth.logout();
    await tester.pumpAndSettle();

    expect(find.text('Cabai rawit'), findsNothing);
    expect(find.text('Masuk dulu, ya'), findsOneWidget);
  });

  testWidgets('ganti kota di profil hanya memuat ulang cuaca', (tester) async {
    tester.view.physicalSize = const Size(900, 2400);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);

    final calls = <String>[];
    var city = 'Depok';
    final shared = ApiClient(
      baseUrl: 'http://x/api',
      client: MockClient((request) async {
        final path = request.url.path;
        calls.add('${request.method} $path');
        if (path == '/api/auth/me/') {
          return jsonResponse({
            'id': 1,
            'username': 'salwa',
            'email': '',
            'is_staff': false,
            'city': city,
          });
        }
        if (path == '/api/weather/') {
          return jsonResponse({...weatherJson(), 'city': city});
        }
        return jsonResponse(pageJson([taskJson()]));
      }),
    );
    final auth = AuthProvider(client: shared, store: MemoryTokenStore('abc'));
    await auth.restore();

    await tester.pumpWidget(
      ChangeNotifierProvider<AuthProvider>.value(
        value: auth,
        child: MaterialApp(
          theme: AppTheme.light(),
          home: const Scaffold(body: SmartCarePage()),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.textContaining('Depok'), findsOneWidget);
    calls.clear();

    city = 'Bandung';
    await auth.updateProfile({'city': 'Bandung'});
    await tester.pumpAndSettle();

    expect(find.textContaining('Bandung'), findsOneWidget);
    expect(calls, contains('GET /api/weather/'));
    expect(calls.where((c) => c == 'GET /api/care-tasks/'), isEmpty);
  });

  testWidgets('controller yang disuntikkan tetap bekerja tanpa AuthProvider', (tester) async {
    tester.view.physicalSize = const Size(900, 2400);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);

    final api = FakeApi((request) async {
      if (request.url.path == '/api/weather/') return jsonResponse(weatherJson());
      return jsonResponse(pageJson([taskJson()]));
    });
    final controller =
        CareController(service: api.service, today: DateTime(2026, 11, 29));

    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.light(),
        home: Scaffold(body: SmartCarePage(controller: controller)),
      ),
    );
    await controller.init();
    await tester.pumpAndSettle();

    expect(find.text('Cabai rawit'), findsOneWidget);
  });
}
