import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:provider/provider.dart';

import 'package:ecopatch_app/core/api_client.dart';
import 'package:ecopatch_app/core/auth_provider.dart';
import 'package:ecopatch_app/core/token_store.dart';
import 'package:ecopatch_app/screens/profile_screen.dart';
import 'package:ecopatch_app/theme/app_theme.dart';
import 'package:ecopatch_app/widgets/account_button.dart';

http.Response json(Object body, [int status = 200]) => http.Response(
      jsonEncode(body),
      status,
      headers: {'content-type': 'application/json'},
    );

Map<String, dynamic> me({String email = 'salwa@example.com', String city = 'Depok'}) => {
      'id': 1,
      'username': 'salwa',
      'email': email,
      'first_name': 'Salwa',
      'last_name': '',
      'is_staff': false,
      'city': city,
      'bio': '',
      'whatsapp': '',
      'instagram': '',
    };

Future<AuthProvider> loggedIn(
  Map<String, dynamic> account,
  Future<http.Response> Function(http.Request) onPatch,
  List<http.Request> log,
) async {
  final auth = AuthProvider(
    store: MemoryTokenStore('abc'),
    client: ApiClient(
      baseUrl: 'http://x/api',
      client: MockClient((request) async {
        log.add(request);
        return request.method == 'PATCH' ? onPatch(request) : json(account);
      }),
    ),
  );
  await auth.restore();
  return auth;
}

/// Membuka layar profil lewat menu akun, seperti yang dilakukan pengguna.
Future<void> openProfile(WidgetTester tester, AuthProvider auth) async {
  tester.view.physicalSize = const Size(900, 2600);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);

  await tester.pumpWidget(
    ChangeNotifierProvider<AuthProvider>.value(
      value: auth,
      child: MaterialApp(
        theme: AppTheme.light(),
        home: const Scaffold(body: Center(child: AccountButton())),
      ),
    ),
  );
  await tester.tap(find.byKey(const Key('account-avatar')));
  await tester.pumpAndSettle();
  await tester.tap(find.byKey(const Key('edit-profile')));
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('menampilkan data akun dan kota saat ini', (tester) async {
    final auth = await loggedIn(me(), (_) async => json(me()), []);
    await openProfile(tester, auth);

    expect(find.text('@salwa'), findsOneWidget);
    expect(find.widgetWithText(TextFormField, 'Salwa'), findsOneWidget);
    expect(find.text('Depok'), findsOneWidget);
  });

  testWidgets('ganti kota hanya mengirim field kota', (tester) async {
    final log = <http.Request>[];
    final auth = await loggedIn(me(), (_) async => json(me(city: 'Bandung')), log);
    await openProfile(tester, auth);

    await tester.tap(find.byKey(const Key('profile-city')));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Bandung').last);
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('profile-save')));
    await tester.pumpAndSettle();

    final patch = log.where((r) => r.method == 'PATCH').single;
    expect(jsonDecode(patch.body), {'city': 'Bandung'});
    expect(auth.user?.city, 'Bandung');
    expect(find.byType(ProfileScreen), findsNothing);
  });

  testWidgets('tanpa perubahan tidak memanggil server dan menutup layar', (tester) async {
    final log = <http.Request>[];
    final auth = await loggedIn(me(), (_) async => json(me()), log);
    await openProfile(tester, auth);

    await tester.tap(find.byKey(const Key('profile-save')));
    await tester.pumpAndSettle();

    expect(log.where((r) => r.method == 'PATCH'), isEmpty);
    expect(find.byType(ProfileScreen), findsNothing);
  });

  testWidgets('akun tanpa email tetap bisa mengganti kota', (tester) async {
    final log = <http.Request>[];
    final auth = await loggedIn(
      me(email: ''),
      (_) async => json(me(email: '', city: 'Bogor')),
      log,
    );
    await openProfile(tester, auth);

    await tester.tap(find.byKey(const Key('profile-city')));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Bogor').last);
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('profile-save')));
    await tester.pumpAndSettle();

    final patch = log.where((r) => r.method == 'PATCH').single;
    expect(jsonDecode(patch.body), {'city': 'Bogor'});
    expect(find.text('Email wajib diisi.'), findsNothing);
  });

  testWidgets('mengosongkan email yang sudah ada ditolak di klien', (tester) async {
    final log = <http.Request>[];
    final auth = await loggedIn(me(), (_) async => json(me()), log);
    await openProfile(tester, auth);

    await tester.enterText(find.byKey(const Key('profile-email')), '');
    await tester.tap(find.byKey(const Key('profile-save')));
    await tester.pumpAndSettle();

    expect(find.text('Email wajib diisi.'), findsOneWidget);
    expect(log.where((r) => r.method == 'PATCH'), isEmpty);
  });

  testWidgets('error server tampil di bawah field dan layar tetap terbuka', (tester) async {
    final auth = await loggedIn(
      me(),
      (_) async => json({
        'whatsapp': ['Nomor hanya boleh berisi angka, spasi, tanda + atau -.'],
      }, 400),
      [],
    );
    await openProfile(tester, auth);

    await tester.enterText(find.byKey(const Key('profile-whatsapp')), 'abc');
    await tester.ensureVisible(find.byKey(const Key('profile-save')));
    await tester.tap(find.byKey(const Key('profile-save')));
    await tester.pumpAndSettle();

    expect(
      find.text('Nomor hanya boleh berisi angka, spasi, tanda + atau -.'),
      findsOneWidget,
    );
    expect(find.byType(ProfileScreen), findsOneWidget);
    expect(find.byKey(const Key('profile-error')), findsNothing);
  });

  testWidgets('kota di luar daftar (diubah dari situs) tetap tampil', (tester) async {
    final auth = await loggedIn(me(city: 'Palembang'), (_) async => json(me()), []);
    await openProfile(tester, auth);

    expect(find.text('Palembang'), findsOneWidget);
  });
}
