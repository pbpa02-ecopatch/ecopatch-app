import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:provider/provider.dart';

import 'package:ecopatch_app/core/api_client.dart';
import 'package:ecopatch_app/core/auth_provider.dart';
import 'package:ecopatch_app/core/token_store.dart';
import 'package:ecopatch_app/main.dart';
import 'package:ecopatch_app/screens/login_screen.dart';
import 'package:ecopatch_app/screens/register_screen.dart';
import 'package:ecopatch_app/theme/app_theme.dart';
import 'package:ecopatch_app/widgets/account_button.dart';
import 'package:ecopatch_app/widgets/google_auth_button.dart';

http.Response json(Object body, [int status = 200]) => http.Response(
      jsonEncode(body),
      status,
      headers: {'content-type': 'application/json'},
    );

const _user = {
  'id': 1,
  'username': 'salwa',
  'email': 'salwa@example.com',
  'first_name': 'Salwa',
  'last_name': 'Putri',
  'is_staff': false,
  'city': 'Depok',
};

AuthProvider makeAuth(
  Future<http.Response> Function(http.Request) handler, {
  List<http.Request>? log,
  String? saved,
  Future<String?> Function()? googleIdToken,
}) =>
    AuthProvider(
      googleIdToken: googleIdToken,
      store: MemoryTokenStore(saved),
      client: ApiClient(
        baseUrl: 'http://x/api',
        client: MockClient((request) {
          log?.add(request);
          return handler(request);
        }),
      ),
    );

/// Halaman awal dengan tombol yang membuka [screen], supaya hasil `pop` bisa dibaca.
Future<ValueNotifier<bool?>> pumpScreen(
  WidgetTester tester,
  AuthProvider auth,
  Widget screen,
) async {
  final result = ValueNotifier<bool?>(null);
  await tester.pumpWidget(
    ChangeNotifierProvider<AuthProvider>.value(
      value: auth,
      child: MaterialApp(
        theme: AppTheme.light(),
        home: Builder(
          builder: (context) => Scaffold(
            body: Center(
              child: TextButton(
                onPressed: () async =>
                    result.value = await Navigator.of(context).push<bool>(
                  MaterialPageRoute(builder: (_) => screen),
                ),
                child: const Text('buka'),
              ),
            ),
          ),
        ),
      ),
    ),
  );
  await tester.tap(find.text('buka'));
  await tester.pumpAndSettle();
  return result;
}

void main() {
  group('LoginScreen', () {
    testWidgets('field kosong ditolak di klien tanpa memanggil server',
        (tester) async {
      final log = <http.Request>[];
      final auth = makeAuth((_) async => json({}), log: log);
      await pumpScreen(tester, auth, const LoginScreen());

      await tester.tap(find.byKey(const Key('login-submit')));
      await tester.pumpAndSettle();

      expect(find.text('Username wajib diisi.'), findsOneWidget);
      expect(find.text('Password wajib diisi.'), findsOneWidget);
      expect(log, isEmpty);
    });

    testWidgets('berhasil masuk menutup layar dengan hasil true',
        (tester) async {
      final auth = makeAuth((_) async => json({'token': 't', 'user': _user}));
      final result = await pumpScreen(tester, auth, const LoginScreen());

      await tester.enterText(find.byKey(const Key('login-username')), 'salwa');
      await tester.enterText(
          find.byKey(const Key('login-password')), 'rahasia');
      await tester.tap(find.byKey(const Key('login-submit')));
      await tester.pumpAndSettle();

      expect(result.value, isTrue);
      expect(auth.isLoggedIn, isTrue);
      expect(find.byType(LoginScreen), findsNothing);
    });

    testWidgets('salah password menampilkan pesan dan layar tetap terbuka',
        (tester) async {
      final auth = makeAuth((_) async => json({
            'non_field_errors': ['Username atau password salah.'],
          }, 400));
      await pumpScreen(tester, auth, const LoginScreen());

      await tester.enterText(find.byKey(const Key('login-username')), 'salwa');
      await tester.enterText(find.byKey(const Key('login-password')), 'salah');
      await tester.tap(find.byKey(const Key('login-submit')));
      await tester.pumpAndSettle();

      expect(find.text('Username atau password salah.'), findsOneWidget);
      expect(find.byType(LoginScreen), findsOneWidget);
      expect(auth.isLoggedIn, isFalse);
    });

    testWidgets('password bisa ditampilkan lalu disembunyikan', (tester) async {
      final auth = makeAuth((_) async => json({}));
      await pumpScreen(tester, auth, const LoginScreen());

      EditableText field() => tester.widget<EditableText>(
            find.descendant(
              of: find.byKey(const Key('login-password')),
              matching: find.byType(EditableText),
            ),
          );
      expect(field().obscureText, isTrue);

      await tester.tap(find.byTooltip('Tampilkan password'));
      await tester.pump();

      expect(field().obscureText, isFalse);
    });

    testWidgets('lanjut sebagai tamu menutup layar dengan hasil false',
        (tester) async {
      final auth = makeAuth((_) async => json({}));
      final result = await pumpScreen(tester, auth, const LoginScreen());

      await tester.ensureVisible(find.byKey(const Key('continue-guest')));
      await tester.tap(find.byKey(const Key('continue-guest')));
      await tester.pumpAndSettle();

      expect(result.value, isFalse);
    });

    testWidgets('lupa password membuka halaman reset resmi', (tester) async {
      final auth = makeAuth((_) async => json({}));
      Uri? opened;
      await pumpScreen(tester, auth, LoginScreen(openResetPage: (uri) async {
        opened = uri;
        return true;
      }));
      final link = find.text('Lupa password?');
      await tester.ensureVisible(link);
      await tester.tap(link);
      await tester.pumpAndSettle();
      expect(opened?.scheme, 'https');
      expect(opened?.host, 'salwa-alifia-eco-patch.pws.cs.ui.ac.id');
      expect(opened?.path, '/lupa-password/');
    });

    testWidgets('tautan daftar membuka layar daftar', (tester) async {
      final auth = makeAuth((_) async => json({}));
      await pumpScreen(tester, auth, const LoginScreen());

      await tester.ensureVisible(find.byKey(const Key('go-register')));
      await tester.tap(find.byKey(const Key('go-register')));
      await tester.pumpAndSettle();

      expect(find.byType(RegisterScreen), findsOneWidget);
    });
  });

  group('RegisterScreen', () {
    Future<void> tapKey(WidgetTester tester, String key) async {
      await tester.scrollUntilVisible(
        find.byKey(Key(key)),
        200,
        scrollable: find.byType(Scrollable).first,
      );
      await tester.pump();
      await tester.tap(find.byKey(Key(key)));
      await tester.pumpAndSettle();
    }

    Future<void> fillAccount(WidgetTester tester,
        {String confirm = 'kebun-Hijau-2026'}) async {
      await tester.enterText(
          find.byKey(const Key('register-username')), 'salwa');
      await tester.enterText(
          find.byKey(const Key('register-email')), 'salwa@example.com');
      await tester.enterText(
          find.byKey(const Key('register-password')), 'kebun-Hijau-2026');
      await tester.enterText(
          find.byKey(const Key('register-confirm')), confirm);
      await tester.pump();
    }

    /// Nama dan kota dilewati, sampai di langkah akun.
    Future<void> skipToAccount(WidgetTester tester) async {
      for (var i = 0; i < 2; i++) {
        await tapKey(tester, 'register-next');
      }
    }

    testWidgets('urutannya nama, kota, lalu akun', (tester) async {
      final auth = makeAuth((_) async => json({}));
      await pumpScreen(tester, auth, const RegisterScreen());

      expect(find.byKey(const Key('register-first-name')), findsOneWidget);
      await tapKey(tester, 'register-next');
      expect(find.byKey(const Key('register-city-Bogor')), findsOneWidget);
      await tapKey(tester, 'register-next');
      expect(find.byKey(const Key('register-username')), findsOneWidget);
      expect(find.byKey(const Key('register-whatsapp')), findsNothing);
    });

    testWidgets('nama yang diisi dipakai menyapa di langkah berikutnya',
        (tester) async {
      final auth = makeAuth((_) async => json({}));
      await pumpScreen(tester, auth, const RegisterScreen());

      await tester.enterText(
          find.byKey(const Key('register-first-name')), 'Salwa');
      await tapKey(tester, 'register-next');

      expect(find.bySemanticsLabel('Salwa, kebunmu di kota mana?'),
          findsOneWidget);
    });

    testWidgets('checklist password mengikuti ketikan', (tester) async {
      tester.view.physicalSize = const Size(800, 2400);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      final auth = makeAuth((_) async => json({}));
      await pumpScreen(tester, auth, const RegisterScreen());
      await skipToAccount(tester);

      await tester.enterText(
          find.byKey(const Key('register-password')), '12345678');
      await tester.pump();
      // Panjang cukup, tetapi hanya angka dan belum sama.
      expect(find.byIcon(Icons.check_circle_rounded), findsOneWidget);

      await tester.enterText(
          find.byKey(const Key('register-password')), 'kebun-Hijau-2026');
      await tester.enterText(
          find.byKey(const Key('register-confirm')), 'kebun-Hijau-2026');
      await tester.pump();
      expect(find.byIcon(Icons.check_circle_rounded), findsNWidgets(3));
    });

    testWidgets('password tidak sama ditolak di klien', (tester) async {
      final log = <http.Request>[];
      final auth = makeAuth((_) async => json({}), log: log);
      await pumpScreen(tester, auth, const RegisterScreen());
      await skipToAccount(tester);

      await fillAccount(tester, confirm: 'beda');
      await tapKey(tester, 'register-submit');

      expect(find.text('Password tidak sama.'), findsOneWidget);
      expect(log, isEmpty);
    });

    testWidgets('password hanya angka tidak dikirim ke server', (tester) async {
      final log = <http.Request>[];
      final auth = makeAuth((_) async => json({}), log: log);
      await pumpScreen(tester, auth, const RegisterScreen());
      await skipToAccount(tester);

      await fillAccount(tester);
      await tester.enterText(
          find.byKey(const Key('register-password')), '12345678');
      await tester.enterText(
          find.byKey(const Key('register-confirm')), '12345678');
      await tapKey(tester, 'register-submit');

      expect(log, isEmpty);
    });

    testWidgets('email tanpa @ ditolak di klien', (tester) async {
      final auth = makeAuth((_) async => json({}));
      await pumpScreen(tester, auth, const RegisterScreen());
      await skipToAccount(tester);

      await tester.enterText(find.byKey(const Key('register-email')), 'salwa');
      await tapKey(tester, 'register-submit');

      expect(find.text('Format email belum benar.'), findsOneWidget);
    });

    testWidgets('tombol kembali memulihkan isian langkah sebelumnya',
        (tester) async {
      final auth = makeAuth((_) async => json({}));
      await pumpScreen(tester, auth, const RegisterScreen());

      await tester.enterText(
          find.byKey(const Key('register-first-name')), 'Salwa');
      await tapKey(tester, 'register-next');
      await tapKey(tester, 'register-back');

      expect(find.byType(RegisterScreen), findsOneWidget);
      expect(find.text('Salwa'), findsOneWidget);
    });

    testWidgets('error server tampil di field akun dan layar tetap terbuka',
        (tester) async {
      final auth = makeAuth((_) async => json({
            'username': ['Username ini sudah dipakai.'],
          }, 400));
      await pumpScreen(tester, auth, const RegisterScreen());
      await skipToAccount(tester);

      await fillAccount(tester);
      await tapKey(tester, 'register-submit');

      expect(find.text('Username ini sudah dipakai.'), findsOneWidget);
      expect(find.byKey(const Key('register-error')), findsNothing);
      expect(find.byKey(const Key('register-username')), findsOneWidget);
      expect(auth.isLoggedIn, isFalse);
    });

    testWidgets('daftar tanpa profil: layar penutup lalu "Nanti saja"',
        (tester) async {
      final log = <http.Request>[];
      final auth = makeAuth(
        (_) async => json({'token': 'baru', 'user': _user}, 201),
        log: log,
      );
      final result = await pumpScreen(tester, auth, const RegisterScreen());

      await skipToAccount(tester);
      await fillAccount(tester);
      await tapKey(tester, 'register-submit');

      expect(find.byKey(const Key('register-finale-title')), findsOneWidget);
      expect(auth.isLoggedIn, isTrue);
      expect(log.map((r) => r.method), ['POST']);
      expect(result.value, isNull);

      await tapKey(tester, 'register-later');
      expect(result.value, isTrue);
      expect(auth.takeMyPatchTabRequest(), isFalse);
    });

    testWidgets('profil yang diisi tersimpan setelah akun dibuat',
        (tester) async {
      final log = <http.Request>[];
      final auth = makeAuth((request) async {
        if (request.method == 'PATCH') {
          return json({..._user, 'city': 'Bogor', 'first_name': 'Salwa'});
        }
        return json({'token': 'baru', 'user': _user}, 201);
      }, log: log);
      await pumpScreen(tester, auth, const RegisterScreen());

      await tester.enterText(
          find.byKey(const Key('register-first-name')), 'Salwa');
      await tapKey(tester, 'register-next');
      await tapKey(tester, 'register-city-Bogor');
      await tapKey(tester, 'register-next');
      await fillAccount(tester);
      await tapKey(tester, 'register-submit');

      expect(log.map((r) => r.method), ['POST', 'PATCH']);
      final body = jsonDecode(log.last.body) as Map<String, dynamic>;
      expect(body, {'first_name': 'Salwa', 'city': 'Bogor'});
      expect(auth.user?.city, 'Bogor');
      expect(find.text('Siap, Salwa!'), findsOneWidget);
    });

    testWidgets('"Buat kebun pertamaku" meminta tab EcoPatch-ku',
        (tester) async {
      final auth =
          makeAuth((_) async => json({'token': 'baru', 'user': _user}, 201));
      final result = await pumpScreen(tester, auth, const RegisterScreen());

      await skipToAccount(tester);
      await fillAccount(tester);
      await tapKey(tester, 'register-submit');
      await tapKey(tester, 'register-create-patch');

      expect(result.value, isTrue);
      expect(auth.takeMyPatchTabRequest(), isTrue);
      expect(auth.takeMyPatchTabRequest(), isFalse);
    });

    testWidgets('profil gagal tersimpan: akun tetap jadi dan ada pemberitahuan',
        (tester) async {
      final auth = makeAuth((request) async {
        if (request.method == 'PATCH') {
          return json({
            'city': ['Kota tidak valid.']
          }, 400);
        }
        return json({'token': 'baru', 'user': _user}, 201);
      });
      await pumpScreen(tester, auth, const RegisterScreen());

      await tapKey(tester, 'register-next');
      await tapKey(tester, 'register-city-Bogor');
      await tapKey(tester, 'register-next');
      await fillAccount(tester);
      await tapKey(tester, 'register-submit');

      expect(auth.isLoggedIn, isTrue);
      expect(find.textContaining('Profil belum tersimpan'), findsOneWidget);
      await tester.scrollUntilVisible(
        find.byKey(const Key('register-create-patch')),
        200,
        scrollable: find.byType(Scrollable).first,
      );
      expect(find.byKey(const Key('register-create-patch')), findsOneWidget);
    });

    group('interaksi', () {
      void tallScreen(WidgetTester tester) {
        tester.view.physicalSize = const Size(800, 2400);
        tester.view.devicePixelRatio = 1;
        addTearDown(tester.view.reset);
      }

      String says(WidgetTester tester) => tester
          .widget<Text>(find.byKey(const Key('register-petak-says')))
          .data!;

      testWidgets('Petak menyapa nama yang sedang diketik', (tester) async {
        final auth = makeAuth((_) async => json({}));
        await pumpScreen(tester, auth, const RegisterScreen());
        expect(says(tester), 'Hai! Aku Petak.');

        await tester.enterText(
            find.byKey(const Key('register-first-name')), 'Salwa');
        await tester.pumpAndSettle();

        expect(says(tester), 'Halo, Salwa!');
      });

      testWidgets('Petak menanggapi kota yang dipilih dan dibatalkan',
          (tester) async {
        final auth = makeAuth((_) async => json({}));
        await pumpScreen(tester, auth, const RegisterScreen());
        await tapKey(tester, 'register-next');
        expect(says(tester), 'Pilih kotamu, ya.');

        await tapKey(tester, 'register-city-Bogor');
        expect(says(tester), 'Bogor? Keren!');

        await tapKey(tester, 'register-city-Bogor');
        expect(says(tester), 'Pilih kotamu, ya.');
      });

      testWidgets('meter kekuatan password naik mengikuti isian',
          (tester) async {
        tallScreen(tester);
        final auth = makeAuth((_) async => json({}));
        await pumpScreen(tester, auth, const RegisterScreen());
        await skipToAccount(tester);

        Future<void> type(String value) async {
          await tester.enterText(
              find.byKey(const Key('register-password')), value);
          await tester.pumpAndSettle();
        }

        expect(find.text('Lemah'), findsNothing);
        await type('abcdefgh');
        expect(find.text('Lemah'), findsOneWidget);
        await type('kebun2026');
        expect(find.text('Cukup'), findsOneWidget);
        await type('kebun-Hijau-2026');
        expect(find.text('Sangat kuat'), findsOneWidget);
      });

      testWidgets(
          'Petak di langkah akun: siap dibuat bila semua syarat terpenuhi',
          (tester) async {
        tallScreen(tester);
        final auth = makeAuth((_) async => json({}));
        await pumpScreen(tester, auth, const RegisterScreen());
        await skipToAccount(tester);
        expect(says(tester), 'Tinggal buat akunmu.');

        await fillAccount(tester);
        await tester.pumpAndSettle();

        expect(says(tester), 'Siap dibuat!');
      });

      testWidgets('maju dan mundur: hanya satu langkah yang tersisa',
          (tester) async {
        final auth = makeAuth((_) async => json({}));
        await pumpScreen(tester, auth, const RegisterScreen());

        await tapKey(tester, 'register-next');
        expect(find.byKey(const Key('register-first-name')), findsNothing);
        expect(find.byKey(const Key('register-city-Bogor')), findsOneWidget);

        await tapKey(tester, 'register-back');
        expect(find.byKey(const Key('register-first-name')), findsOneWidget);
        expect(find.byKey(const Key('register-city-Bogor')), findsNothing);
      });

      testWidgets('layar penutup: confetti berjalan lalu selesai tanpa galat',
          (tester) async {
        final auth =
            makeAuth((_) async => json({'token': 'baru', 'user': _user}, 201));
        await pumpScreen(tester, auth, const RegisterScreen());
        await skipToAccount(tester);
        await fillAccount(tester);
        await tapKey(tester, 'register-submit');

        expect(find.byKey(const Key('register-finale-title')), findsOneWidget);
        await tester.pump(const Duration(milliseconds: 700));
        expect(tester.takeException(), isNull);
        await tester.pump(const Duration(seconds: 3));
        expect(tester.takeException(), isNull);
      });

      testWidgets('animasi dimatikan: layar penutup tetap tampil',
          (tester) async {
        tester.platformDispatcher.accessibilityFeaturesTestValue =
            const FakeAccessibilityFeatures(disableAnimations: true);
        addTearDown(
            tester.platformDispatcher.clearAccessibilityFeaturesTestValue);
        final auth =
            makeAuth((_) async => json({'token': 'baru', 'user': _user}, 201));
        await pumpScreen(tester, auth, const RegisterScreen());
        await skipToAccount(tester);
        await fillAccount(tester);
        await tapKey(tester, 'register-submit');

        expect(find.byKey(const Key('register-finale-title')), findsOneWidget);
        expect(tester.takeException(), isNull);
      });
    });
  });

  group('Login dengan Google', () {
    test('tidak tersedia tanpa konfigurasi', () async {
      final auth = makeAuth((_) async => json({}));
      expect(auth.googleAvailable, isFalse);
      final result = await auth.loginWithGoogle();
      expect(result.success, isFalse);
      expect(result.cancelled, isFalse);
    });

    test('ID token dikirim ke server dan akun masuk', () async {
      final log = <http.Request>[];
      final auth = makeAuth(
        (_) async => json({'token': 'g-token', 'user': _user}, 201),
        log: log,
        googleIdToken: () async => 'id-token-google',
      );
      final result = await auth.loginWithGoogle();

      expect(result.success, isTrue);
      expect(auth.isLoggedIn, isTrue);
      expect(auth.token, 'g-token');
      expect(log.single.url.path, '/api/auth/google/');
      expect(jsonDecode(log.single.body), {'id_token': 'id-token-google'});
    });

    test('dibatalkan: tidak memanggil server dan tidak dianggap galat',
        () async {
      final log = <http.Request>[];
      final auth = makeAuth((_) async => json({}),
          log: log, googleIdToken: () async => null);
      final result = await auth.loginWithGoogle();

      expect(result.cancelled, isTrue);
      expect(result.success, isFalse);
      expect(result.message, isNull);
      expect(log, isEmpty);
    });

    test('plugin Google melempar galat: pesan ramah, bukan crash', () async {
      final auth = makeAuth((_) async => json({}),
          googleIdToken: () async => throw StateError('plugin'));
      final result = await auth.loginWithGoogle();

      expect(result.success, isFalse);
      expect(result.message, contains('Google'));
    });

    test('ditolak server (email belum terverifikasi) menampilkan pesannya',
        () async {
      final auth = makeAuth(
        (_) async => json({
          'non_field_errors': ['Email Google ini sudah dipakai.'],
        }, 400),
        googleIdToken: () async => 'id-token-google',
      );
      final result = await auth.loginWithGoogle();

      expect(result.message, 'Email Google ini sudah dipakai.');
      expect(auth.isLoggedIn, isFalse);
    });

    Future<ValueNotifier<bool?>> pumpLogin(
            WidgetTester tester, AuthProvider auth) =>
        pumpScreen(tester, auth, const LoginScreen());

    testWidgets('tombol tersembunyi bila Google belum dikonfigurasi',
        (tester) async {
      final auth = makeAuth((_) async => json({}));
      await pumpLogin(tester, auth);
      expect(find.byKey(const Key('google-auth')), findsNothing);
    });

    testWidgets('di layar masuk: berhasil menutup layar dengan hasil true',
        (tester) async {
      final auth = makeAuth(
        (_) async => json({'token': 'g', 'user': _user}, 201),
        googleIdToken: () async => 'id-token-google',
      );
      final result = await pumpLogin(tester, auth);

      await tester.scrollUntilVisible(find.byKey(const Key('google-auth')), 200,
          scrollable: find.byType(Scrollable).first);
      await tester.tap(find.byKey(const Key('google-auth')));
      await tester.pumpAndSettle();

      expect(result.value, isTrue);
      expect(auth.isLoggedIn, isTrue);
    });

    testWidgets('dibatalkan: layar tetap terbuka tanpa pesan galat',
        (tester) async {
      final auth =
          makeAuth((_) async => json({}), googleIdToken: () async => null);
      final result = await pumpLogin(tester, auth);

      await tester.scrollUntilVisible(find.byKey(const Key('google-auth')), 200,
          scrollable: find.byType(Scrollable).first);
      await tester.tap(find.byKey(const Key('google-auth')));
      await tester.pumpAndSettle();

      expect(result.value, isNull);
      expect(find.byType(LoginScreen), findsOneWidget);
      expect(find.byKey(const Key('google-auth-error')), findsNothing);
    });

    testWidgets('ditolak server: pesan tampil di bawah tombol', (tester) async {
      final auth = makeAuth(
        (_) async => json({
          'non_field_errors': ['Token Google tidak valid.'],
        }, 400),
        googleIdToken: () async => 'id-token-google',
      );
      await pumpLogin(tester, auth);

      await tester.scrollUntilVisible(find.byKey(const Key('google-auth')), 200,
          scrollable: find.byType(Scrollable).first);
      await tester.tap(find.byKey(const Key('google-auth')));
      await tester.pumpAndSettle();

      expect(find.text('Token Google tidak valid.'), findsOneWidget);
      expect(auth.isLoggedIn, isFalse);
    });

    testWidgets('layar daftar menawarkan "Daftar dengan Google"',
        (tester) async {
      final auth =
          makeAuth((_) async => json({}), googleIdToken: () async => null);
      await pumpScreen(tester, auth, const RegisterScreen());

      await tester.scrollUntilVisible(find.byKey(const Key('google-auth')), 200,
          scrollable: find.byType(Scrollable).first);
      expect(find.text('Daftar dengan Google'), findsOneWidget);
      expect(find.byType(GoogleAuthButton), findsOneWidget);
    });
  });

  group('AccountButton', () {
    Future<void> pumpButton(WidgetTester tester, AuthProvider? auth) async {
      Widget app = MaterialApp(
        theme: AppTheme.light(),
        home: const Scaffold(body: Center(child: AccountButton())),
      );
      if (auth != null) {
        app =
            ChangeNotifierProvider<AuthProvider>.value(value: auth, child: app);
      }
      await tester.pumpWidget(app);
      await tester.pump();
    }

    testWidgets('tidak menampilkan apa pun tanpa AuthProvider', (tester) async {
      await pumpButton(tester, null);
      expect(find.byType(FilledButton), findsNothing);
      expect(find.byKey(const Key('account-avatar')), findsNothing);
    });

    testWidgets('tamu melihat tombol Masuk yang membuka layar masuk',
        (tester) async {
      final auth = makeAuth((_) async => json({}));
      await auth.restore();
      await pumpButton(tester, auth);

      await tester.tap(find.byKey(const Key('account-login')));
      await tester.pumpAndSettle();

      expect(find.byType(LoginScreen), findsOneWidget);
    });

    testWidgets(
        'pengguna masuk melihat avatar dan bisa keluar setelah konfirmasi',
        (tester) async {
      final auth = makeAuth((request) async {
        if (request.url.path.endsWith('/auth/logout/')) {
          return http.Response('', 204);
        }
        return json(_user);
      }, saved: 'abc');
      await auth.restore();
      await pumpButton(tester, auth);
      expect(find.text('S'), findsOneWidget);

      await tester.tap(find.byKey(const Key('account-avatar')));
      await tester.pumpAndSettle();
      expect(find.text('Salwa Putri'), findsOneWidget);
      expect(find.text('Depok'), findsOneWidget);

      await tester.tap(find.byKey(const Key('logout')));
      await tester.pumpAndSettle();
      expect(find.text('Keluar dari akun?'), findsOneWidget);
      await tester.tap(find.byKey(const Key('confirm-logout')));
      await tester.pumpAndSettle();

      expect(auth.isLoggedIn, isFalse);
      expect(find.byKey(const Key('account-login')), findsOneWidget);
    });

    testWidgets('batal pada konfirmasi tidak keluar', (tester) async {
      final auth = makeAuth((_) async => json(_user), saved: 'abc');
      await auth.restore();
      await pumpButton(tester, auth);

      await tester.tap(find.byKey(const Key('account-avatar')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('logout')));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Batal'));
      await tester.pumpAndSettle();

      expect(auth.isLoggedIn, isTrue);
    });
  });

  testWidgets('EcoPatchApp: bar atas menampilkan Masuk untuk tamu',
      (tester) async {
    final auth = makeAuth((_) async => json({}));
    await auth.restore();

    await tester.pumpWidget(EcoPatchApp(auth: auth));
    await tester.pump();

    expect(find.byKey(const Key('account-login')), findsOneWidget);
    expect(find.text('EcoPatch'), findsWidgets);
  });
}
