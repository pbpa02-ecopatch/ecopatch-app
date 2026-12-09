import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

import 'package:ecopatch_app/core/api_client.dart';
import 'package:ecopatch_app/core/auth_provider.dart';
import 'package:ecopatch_app/core/token_store.dart';
import 'package:ecopatch_app/main.dart';
import 'package:ecopatch_app/onboarding/city_prompt_screen.dart';
import 'package:ecopatch_app/onboarding/onboarding_screen.dart';
import 'package:ecopatch_app/onboarding/onboarding_store.dart';
import 'package:ecopatch_app/screens/login_screen.dart';
import 'package:ecopatch_app/screens/main_navigation_screen.dart';
import 'package:ecopatch_app/screens/register_screen.dart';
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

AuthProvider _authWith(
  Future<http.Response> Function(http.Request) handler, {
  Future<String?> Function()? googleIdToken,
  List<http.Request>? log,
}) =>
    AuthProvider(
      googleIdToken: googleIdToken,
      client: ApiClient(
        client: MockClient((request) {
          log?.add(request);
          return handler(request);
        }),
      ),
      store: MemoryTokenStore(),
    );

http.Response _json(Object body, [int status = 200]) => http.Response(
      jsonEncode(body),
      status,
      headers: {'content-type': 'application/json'},
    );

/// Mengetuk widget yang mungkin di bawah lipatan layar (ListView malas).
Future<void> _tapScrolled(WidgetTester tester, String key) async {
  await tester.scrollUntilVisible(
    find.byKey(Key(key)),
    200,
    scrollable: find.byType(Scrollable).first,
  );
  await tester.pump();
  await tester.tap(find.byKey(Key(key)));
}

Future<void> _finishOnboarding(WidgetTester tester) async {
  await tester.tap(find.byKey(const Key('onboarding-skip')));
  await tester.pumpAndSettle();
}

Future<void> _open(
  WidgetTester tester,
  AuthProvider auth,
  OnboardingStore store,
) async {
  tester.view.physicalSize = const Size(390, 844);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  await auth.restore();
  await tester.pumpWidget(EcoPatchApp(auth: auth, onboarding: store));
  await tester.pump();
}

void main() {
  group('tahap panen adalah pintu masuk', () {
    testWidgets('berisi pilihan masuk, tanpa layar sambutan tambahan',
        (tester) async {
      await _open(tester, _auth(), MemoryOnboardingStore());
      expect(find.byKey(const Key('onboarding-register')), findsNothing);

      await _finishOnboarding(tester);

      expect(find.text('bagi.'), findsOneWidget);
      expect(find.byKey(const Key('onboarding-register')), findsOneWidget);
      expect(find.byKey(const Key('onboarding-login')), findsOneWidget);
      expect(find.byKey(const Key('onboarding-guest')), findsOneWidget);
      expect(find.byKey(const Key('onboarding-next')), findsNothing);
      expect(find.byType(WelcomeScreen), findsNothing);
    });

    testWidgets('Lewati membawa langsung ke pilihan masuk', (tester) async {
      await _open(tester, _auth(), MemoryOnboardingStore());

      await tester.tap(find.byKey(const Key('onboarding-skip')));
      await tester.pumpAndSettle();

      expect(find.byKey(const Key('onboarding-register')), findsOneWidget);
    });

    testWidgets('Buat akun membuka pendaftaran dan mencatat onboarding selesai',
        (tester) async {
      final store = MemoryOnboardingStore();
      await _open(tester, _auth(), store);
      await _finishOnboarding(tester);

      await tester.tap(find.byKey(const Key('onboarding-register')));
      await tester.pumpAndSettle();

      expect(find.byType(RegisterScreen), findsOneWidget);
      expect(store.done, isTrue);
    });

    testWidgets('Masuk membuka layar masuk', (tester) async {
      await _open(tester, _auth(), MemoryOnboardingStore());
      await _finishOnboarding(tester);

      await tester.tap(find.byKey(const Key('onboarding-login')));
      await tester.pumpAndSettle();

      expect(find.byType(LoginScreen), findsOneWidget);
    });

    testWidgets('Lihat-lihat dulu langsung ke aplikasi sebagai tamu',
        (tester) async {
      final store = MemoryOnboardingStore();
      await _open(tester, _auth(), store);
      await _finishOnboarding(tester);

      await tester.tap(find.byKey(const Key('onboarding-guest')));
      await tester.pumpAndSettle();

      expect(store.done, isTrue);
      expect(find.byType(MainNavigationScreen), findsOneWidget);
      expect(find.byType(WelcomeScreen), findsNothing);
    });

    testWidgets('tombol Google tersembunyi bila belum dikonfigurasi',
        (tester) async {
      await _open(tester, _auth(), MemoryOnboardingStore());
      await _finishOnboarding(tester);
      expect(find.byKey(const Key('google-auth')), findsNothing);
    });
  });

  group('empat langkah dengan Petak', () {
    testWidgets('Lanjut berpindah langkah, Petak berbicara, kartu modul tampil',
        (tester) async {
      await _open(tester, _auth(), MemoryOnboardingStore());
      expect(find.text('Hai! Aku Petak.'), findsOneWidget);
      expect(find.text('mudah.'), findsOneWidget);
      expect(find.byKey(const Key('onboarding-back')), findsNothing);

      await tester.tap(find.byKey(const Key('onboarding-next')));
      await tester.pumpAndSettle();
      expect(find.text('pas.'), findsOneWidget);
      expect(find.text('Aglaonema'), findsOneWidget);

      await tester.tap(find.byKey(const Key('onboarding-next')));
      await tester.pumpAndSettle();
      expect(find.text('waktu.'), findsOneWidget);
      expect(find.text('Siram hari ini'), findsOneWidget);
    });

    testWidgets('tombol kembali mengulang langkah sebelumnya', (tester) async {
      await _open(tester, _auth(), MemoryOnboardingStore());
      await tester.tap(find.byKey(const Key('onboarding-next')));
      await tester.pumpAndSettle();

      await tester.tap(find.byKey(const Key('onboarding-back')));
      await tester.pumpAndSettle();

      expect(find.text('mudah.'), findsOneWidget);
    });

    testWidgets(
        'tiga kali Lanjut membuka pilihan masuk dan menyembunyikan Lewati',
        (tester) async {
      await _open(tester, _auth(), MemoryOnboardingStore());
      for (var i = 0; i < 3; i++) {
        await tester.tap(find.byKey(const Key('onboarding-next')));
        await tester.pumpAndSettle();
      }

      expect(find.byKey(const Key('onboarding-register')), findsOneWidget);
      expect(find.byKey(const Key('onboarding-next')), findsNothing);
      expect(find.byKey(const Key('onboarding-skip')), findsNothing);
      expect(find.text('Bibit cabai'), findsOneWidget);
    });

    testWidgets('layar kecil 320x568 tetap bisa digulir tanpa overflow',
        (tester) async {
      await _open(tester, _auth(), MemoryOnboardingStore());
      tester.view.physicalSize = const Size(320, 568);
      await tester.pump();
      await tester.tap(find.byKey(const Key('onboarding-skip')));
      await tester.pumpAndSettle();

      expect(tester.takeException(), isNull);
      await tester.scrollUntilVisible(
        find.byKey(const Key('onboarding-guest')),
        200,
        scrollable: find.byType(Scrollable).first,
      );
      expect(tester.takeException(), isNull);
      expect(find.byKey(const Key('onboarding-guest')), findsOneWidget);
    });
  });

  group('masuk dengan Google dari onboarding', () {
    Future<http.Response> googleOk(http.Request request,
        {String city = ''}) async {
      if (request.url.path.endsWith('/auth/google/')) {
        return _json({
          'token': 'g',
          'user': {
            'id': 1,
            'username': 'salwa',
            'first_name': 'Salwa',
            'city': city,
          },
        }, 201);
      }
      if (request.method == 'PATCH') {
        return _json({'id': 1, 'username': 'salwa', 'city': 'Bogor'});
      }
      return _json({});
    }

    testWidgets('tombol tampil setelah pilihan daftar', (tester) async {
      final auth = _authWith(googleOk, googleIdToken: () async => 'tok');
      await _open(tester, auth, MemoryOnboardingStore());
      await _finishOnboarding(tester);

      final google = tester.getTopLeft(find.byKey(const Key('google-auth')));
      final register =
          tester.getTopLeft(find.byKey(const Key('onboarding-register')));
      expect(google.dy, greaterThan(register.dy));
    });

    testWidgets('tanpa kota: ditanya kota dulu, lalu ke tab kebun',
        (tester) async {
      final log = <http.Request>[];
      final auth =
          _authWith(googleOk, googleIdToken: () async => 'tok', log: log);
      final store = MemoryOnboardingStore();
      await _open(tester, auth, store);
      await _finishOnboarding(tester);

      await tester.tap(find.byKey(const Key('google-auth')));
      await tester.pumpAndSettle();

      expect(store.done, isTrue);
      expect(find.byType(CityPromptScreen), findsOneWidget);
      expect(find.text('Selamat datang, Salwa!'), findsOneWidget);
      expect(find.byType(MainNavigationScreen), findsNothing);
      // Nama tidak ditanya lagi.
      expect(find.byKey(const Key('register-first-name')), findsNothing);

      await tester.tap(find.byKey(const Key('register-city-Bogor')));
      await tester.pump();
      await _tapScrolled(tester, 'city-prompt-save');
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 600));

      final patch = log.where((r) => r.method == 'PATCH').single;
      expect(jsonDecode(patch.body), {'city': 'Bogor'});
      expect(find.byType(CityPromptScreen), findsNothing);
      expect(find.byType(MainNavigationScreen), findsOneWidget);
    });

    testWidgets('kota boleh dilewati', (tester) async {
      final auth = _authWith(googleOk, googleIdToken: () async => 'tok');
      await _open(tester, auth, MemoryOnboardingStore());
      await _finishOnboarding(tester);
      await tester.tap(find.byKey(const Key('google-auth')));
      await tester.pumpAndSettle();

      await _tapScrolled(tester, 'city-prompt-skip');
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 600));

      expect(find.byType(MainNavigationScreen), findsOneWidget);
    });

    testWidgets('sudah punya kota: langsung ke aplikasi', (tester) async {
      final auth = _authWith((r) => googleOk(r, city: 'Depok'),
          googleIdToken: () async => 'tok');
      await _open(tester, auth, MemoryOnboardingStore());
      await _finishOnboarding(tester);

      await tester.tap(find.byKey(const Key('google-auth')));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 600));

      expect(find.byType(CityPromptScreen), findsNothing);
      expect(find.byType(MainNavigationScreen), findsOneWidget);
    });

    testWidgets('simpan kota gagal: pesan tampil dan layar tetap',
        (tester) async {
      final auth = _authWith((request) async {
        if (request.method == 'PATCH') {
          return _json({
            'city': ['Kota tidak valid.']
          }, 400);
        }
        return googleOk(request);
      }, googleIdToken: () async => 'tok');
      await _open(tester, auth, MemoryOnboardingStore());
      await _finishOnboarding(tester);
      await tester.tap(find.byKey(const Key('google-auth')));
      await tester.pumpAndSettle();

      await tester.tap(find.byKey(const Key('register-city-Bogor')));
      await tester.pump();
      await _tapScrolled(tester, 'city-prompt-save');
      await tester.pumpAndSettle();

      await tester.scrollUntilVisible(
          find.byKey(const Key('city-prompt-error')), 200,
          scrollable: find.byType(Scrollable).first);
      expect(find.byKey(const Key('city-prompt-error')), findsOneWidget);
      expect(find.byType(CityPromptScreen), findsOneWidget);
    });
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

    tester.platformDispatcher.textScaleFactorTestValue = 1.5;
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
    await _open(tester, _auth(), MemoryOnboardingStore());
    expect(tester.takeException(), isNull);
  });

  testWidgets('tahap panen dengan Google tetap muat di layar kecil',
      (tester) async {
    tester.view.physicalSize = const Size(320, 568);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);

    final auth =
        _authWith((_) async => _json({}), googleIdToken: () async => 'tok');
    await _open(tester, auth, MemoryOnboardingStore());
    await _finishOnboarding(tester);

    expect(tester.takeException(), isNull);
    expect(find.byKey(const Key('onboarding-register')), findsOneWidget);
  });
}
