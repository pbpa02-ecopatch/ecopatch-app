import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

import 'package:ecopatch_app/core/api_client.dart';
import 'package:ecopatch_app/core/auth_provider.dart';
import 'package:ecopatch_app/core/token_store.dart';
import 'package:ecopatch_app/main.dart';
import 'package:ecopatch_app/onboarding/onboarding_screen.dart';
import 'package:ecopatch_app/onboarding/onboarding_store.dart';
import 'package:ecopatch_app/screens/main_navigation_screen.dart';
import 'package:ecopatch_app/screens/welcome_screen.dart';

AuthProvider _auth({String? token}) => AuthProvider(
      client: ApiClient(
        client: MockClient((request) async {
          if (request.url.path.endsWith('/auth/me/')) {
            return http.Response(jsonEncode({'id': 1, 'username': 'a'}), 200);
          }
          return http.Response('{}', 200);
        }),
      ),
      store: MemoryTokenStore(token),
    );

Future<void> _open(
  WidgetTester tester,
  AuthProvider auth,
  OnboardingStore store,
) async {
  await auth.restore();
  await tester.pumpWidget(EcoPatchApp(auth: auth, onboarding: store));
  await tester.pump();
}

void main() {
  testWidgets('pengguna baru: onboarding lalu layar sambutan', (tester) async {
    final store = MemoryOnboardingStore();
    await _open(tester, _auth(), store);

    for (var i = 0; i < 3; i++) {
      await tester.tap(find.byKey(const Key('onboarding-next')));
      await tester.pumpAndSettle();
    }
    expect(find.text('Panen, lalu berbagi'), findsOneWidget);
    await tester.tap(find.text('Mulai berkebun'));
    await tester.pumpAndSettle();

    expect(store.done, isTrue);
    expect(find.byType(WelcomeScreen), findsOneWidget);
    expect(find.byType(MainNavigationScreen), findsNothing);
  });

  testWidgets('belum login: aplikasi baru terbuka setelah memilih tamu',
      (tester) async {
    await _open(tester, _auth(), MemoryOnboardingStore(done: true));
    expect(find.byType(OnboardingScreen), findsNothing);
    expect(find.byType(MainNavigationScreen), findsNothing);

    await tester.ensureVisible(find.byKey(const Key('welcome-guest')));
    await tester.tap(find.byKey(const Key('welcome-guest')));
    await tester.pump();
    expect(find.byType(MainNavigationScreen), findsOneWidget);
  });

  testWidgets('sudah login langsung masuk, keluar kembali ke sambutan',
      (tester) async {
    final auth = _auth(token: 'token-uji');
    await _open(tester, auth, MemoryOnboardingStore());
    expect(find.byType(MainNavigationScreen), findsOneWidget);

    await auth.logout();
    await tester.pump();
    await tester.pump();
    expect(find.byType(MainNavigationScreen), findsNothing);
  });

  testWidgets('muat di layar kecil tanpa overflow', (tester) async {
    tester.view.physicalSize = const Size(320, 568);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);

    await _open(tester, _auth(), MemoryOnboardingStore());
    expect(tester.takeException(), isNull);
  });
}
