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

Future<void> _toLastSlide(WidgetTester tester) async {
  for (var i = 0; i < 3; i++) {
    await tester.tap(find.byKey(const Key('onboarding-next')));
    await tester.pumpAndSettle();
  }
}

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
  group('slide terakhir adalah pintu masuk', () {
    testWidgets('berisi pilihan masuk, tanpa layar sambutan tambahan',
        (tester) async {
      await _open(tester, _auth(), MemoryOnboardingStore());
      expect(find.byKey(const Key('onboarding-register')), findsNothing);

      await _toLastSlide(tester);

      expect(find.text('Panen, lalu berbagi'), findsOneWidget);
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

    testWidgets('titik halaman bisa diketuk untuk melompat', (tester) async {
      await _open(tester, _auth(), MemoryOnboardingStore());

      await tester.tap(find.byKey(const Key('onboarding-dot-2')));
      await tester.pumpAndSettle();

      expect(find.text('Catat tiap perubahan'), findsOneWidget);
    });

    testWidgets('Buat akun membuka pendaftaran dan mencatat onboarding selesai',
        (tester) async {
      final store = MemoryOnboardingStore();
      await _open(tester, _auth(), store);
      await _toLastSlide(tester);

      await tester.tap(find.byKey(const Key('onboarding-register')));
      await tester.pumpAndSettle();

      expect(find.byType(RegisterScreen), findsOneWidget);
      expect(store.done, isTrue);
    });

    testWidgets('Masuk membuka layar masuk', (tester) async {
      await _open(tester, _auth(), MemoryOnboardingStore());
      await _toLastSlide(tester);

      await tester.tap(find.byKey(const Key('onboarding-login')));
      await tester.pumpAndSettle();

      expect(find.byType(LoginScreen), findsOneWidget);
    });

    testWidgets('Lihat-lihat dulu langsung ke aplikasi sebagai tamu',
        (tester) async {
      final store = MemoryOnboardingStore();
      await _open(tester, _auth(), store);
      await _toLastSlide(tester);

      await tester.tap(find.byKey(const Key('onboarding-guest')));
      await tester.pumpAndSettle();

      expect(store.done, isTrue);
      expect(find.byType(MainNavigationScreen), findsOneWidget);
      expect(find.byType(WelcomeScreen), findsNothing);
    });

    testWidgets('tombol Google tersembunyi bila belum dikonfigurasi',
        (tester) async {
      await _open(tester, _auth(), MemoryOnboardingStore());
      await _toLastSlide(tester);
      expect(find.byKey(const Key('google-auth')), findsNothing);
    });
  });

  group('panggung bisa diajak main', () {
    testWidgets('ketuk panggung: Petak menjawab lalu diam lagi',
        (tester) async {
      await _open(tester, _auth(), MemoryOnboardingStore());
      expect(find.byKey(const Key('onboarding-bubble')), findsNothing);

      await tester.tap(find.byKey(const Key('onboarding-stage')));
      await tester.pump(const Duration(milliseconds: 300));
      expect(find.text('Siram aku dong!'), findsOneWidget);

      await tester.pump(const Duration(seconds: 3));
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('onboarding-bubble')), findsNothing);
    });

    testWidgets('ketukan berikutnya memberi ucapan lain', (tester) async {
      await _open(tester, _auth(), MemoryOnboardingStore());

      await tester.tap(find.byKey(const Key('onboarding-stage')));
      await tester.pump(const Duration(milliseconds: 300));
      await tester.tap(find.byKey(const Key('onboarding-stage')));
      await tester.pump(const Duration(milliseconds: 300));

      expect(find.text('Balkon kecil pun cukup.'), findsOneWidget);
    });

    testWidgets('ucapan mengikuti slide yang sedang tampil', (tester) async {
      await _open(tester, _auth(), MemoryOnboardingStore());
      await tester.tap(find.byKey(const Key('onboarding-next')));
      await tester.pumpAndSettle();

      await tester.tap(find.byKey(const Key('onboarding-stage')));
      await tester.pump(const Duration(milliseconds: 300));

      expect(find.text('Segarnya!'), findsOneWidget);
    });

    testWidgets('geseran tetap berpindah halaman walau ada lapisan ketuk',
        (tester) async {
      await _open(tester, _auth(), MemoryOnboardingStore());

      await tester.drag(
          find.byKey(const Key('onboarding-stage')), const Offset(-520, 0));
      await tester.pumpAndSettle();

      expect(find.text('Rawat tepat waktu'), findsOneWidget);
    });

    testWidgets('animasi dimatikan: tetap menjawab tanpa tetesan',
        (tester) async {
      tester.platformDispatcher.accessibilityFeaturesTestValue =
          const FakeAccessibilityFeatures(disableAnimations: true);
      addTearDown(
          tester.platformDispatcher.clearAccessibilityFeaturesTestValue);

      await _open(tester, _auth(), MemoryOnboardingStore());
      await tester.tap(find.byKey(const Key('onboarding-stage')));
      await tester.pump(const Duration(milliseconds: 300));

      expect(find.text('Siram aku dong!'), findsOneWidget);
      expect(tester.takeException(), isNull);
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

    testWidgets('tombol tampil di atas pilihan lain', (tester) async {
      final auth = _authWith(googleOk, googleIdToken: () async => 'tok');
      await _open(tester, auth, MemoryOnboardingStore());
      await _toLastSlide(tester);

      final google = tester.getTopLeft(find.byKey(const Key('google-auth')));
      final register =
          tester.getTopLeft(find.byKey(const Key('onboarding-register')));
      expect(google.dy, lessThan(register.dy));
    });

    testWidgets('tanpa kota: ditanya kota dulu, lalu ke tab kebun',
        (tester) async {
      final log = <http.Request>[];
      final auth =
          _authWith(googleOk, googleIdToken: () async => 'tok', log: log);
      final store = MemoryOnboardingStore();
      await _open(tester, auth, store);
      await _toLastSlide(tester);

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
      await _toLastSlide(tester);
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
      await _toLastSlide(tester);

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
      await _toLastSlide(tester);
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

    await _open(tester, _auth(), MemoryOnboardingStore());
    expect(tester.takeException(), isNull);
  });

  testWidgets('slide terakhir dengan Google tetap muat di layar kecil',
      (tester) async {
    tester.view.physicalSize = const Size(320, 568);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);

    final auth =
        _authWith((_) async => _json({}), googleIdToken: () async => 'tok');
    await _open(tester, auth, MemoryOnboardingStore());
    await _toLastSlide(tester);

    expect(tester.takeException(), isNull);
    expect(find.byKey(const Key('onboarding-register')), findsOneWidget);
  });
}
