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
}) =>
    AuthProvider(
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
    Future<void> fill(WidgetTester tester,
        {String confirm = 'kebun-Hijau-2026'}) async {
      await tester.enterText(
          find.byKey(const Key('register-username')), 'salwa');
      await tester.enterText(
          find.byKey(const Key('register-email')), 'salwa@example.com');
      await tester.enterText(
          find.byKey(const Key('register-password')), 'kebun-Hijau-2026');
      await tester.enterText(
          find.byKey(const Key('register-confirm')), confirm);
    }

    testWidgets('password tidak sama ditolak di klien', (tester) async {
      final log = <http.Request>[];
      final auth = makeAuth((_) async => json({}), log: log);
      await pumpScreen(tester, auth, const RegisterScreen());

      await fill(tester, confirm: 'beda');
      await tester.ensureVisible(find.byKey(const Key('register-submit')));
      await tester.tap(find.byKey(const Key('register-submit')));
      await tester.pumpAndSettle();

      expect(find.text('Password tidak sama.'), findsOneWidget);
      expect(log, isEmpty);
    });

    testWidgets('email tanpa @ ditolak di klien', (tester) async {
      final auth = makeAuth((_) async => json({}));
      await pumpScreen(tester, auth, const RegisterScreen());

      await tester.enterText(find.byKey(const Key('register-email')), 'salwa');
      await tester.ensureVisible(find.byKey(const Key('register-submit')));
      await tester.tap(find.byKey(const Key('register-submit')));
      await tester.pumpAndSettle();

      expect(find.text('Format email belum benar.'), findsOneWidget);
    });

    testWidgets('error server tampil di bawah field yang bersangkutan',
        (tester) async {
      final auth = makeAuth((_) async => json({
            'username': ['Username ini sudah dipakai.'],
          }, 400));
      await pumpScreen(tester, auth, const RegisterScreen());

      await fill(tester);
      await tester.ensureVisible(find.byKey(const Key('register-submit')));
      await tester.tap(find.byKey(const Key('register-submit')));
      await tester.pumpAndSettle();

      expect(find.text('Username ini sudah dipakai.'), findsOneWidget);
      expect(find.byKey(const Key('register-error')), findsNothing);
      expect(find.byType(RegisterScreen), findsOneWidget);
    });

    testWidgets('berhasil daftar langsung masuk dan menutup layar',
        (tester) async {
      final auth =
          makeAuth((_) async => json({'token': 'baru', 'user': _user}, 201));
      final result = await pumpScreen(tester, auth, const RegisterScreen());

      await fill(tester);
      await tester.ensureVisible(find.byKey(const Key('register-submit')));
      await tester.tap(find.byKey(const Key('register-submit')));
      await tester.pumpAndSettle();

      expect(result.value, isTrue);
      expect(auth.isLoggedIn, isTrue);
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
