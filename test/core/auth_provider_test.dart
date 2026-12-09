import 'dart:async';
import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

import 'package:ecopatch_app/core/api_client.dart';
import 'package:ecopatch_app/core/auth_provider.dart';
import 'package:ecopatch_app/core/token_store.dart';

Map<String, dynamic> userJson({String username = 'salwa'}) => {
      'id': 1,
      'username': username,
      'email': 'salwa@example.com',
      'first_name': '',
      'last_name': '',
      'is_staff': false,
      'city': 'Depok',
    };

http.Response json(Object body, [int status = 200]) => http.Response(
      jsonEncode(body),
      status,
      headers: {'content-type': 'application/json'},
    );

class Harness {
  Harness(this.handler, {String? saved, MemoryTokenStore? tokenStore})
      : store = tokenStore ?? MemoryTokenStore(saved) {
    auth = AuthProvider(
      store: store,
      client: ApiClient(
        baseUrl: 'http://x/api',
        client: MockClient((request) {
          requests.add(request);
          return handler(request);
        }),
      ),
    );
  }

  final Future<http.Response> Function(http.Request) handler;
  final MemoryTokenStore store;
  final List<http.Request> requests = [];
  late final AuthProvider auth;
}

class _DelayedTokenRead extends MemoryTokenStore {
  _DelayedTokenRead() : super('old-token');

  final readStarted = Completer<void>();
  final releaseRead = Completer<void>();

  @override
  Future<String?> read() async {
    final saved = await super.read();
    if (!readStarted.isCompleted) {
      readStarted.complete();
      await releaseRead.future;
    }
    return saved;
  }
}

class _DelayedTokenClear extends MemoryTokenStore {
  _DelayedTokenClear() : super('old-token');

  final clearStarted = Completer<void>();
  final releaseClear = Completer<void>();

  @override
  Future<void> clear() async {
    clearStarted.complete();
    await releaseClear.future;
    await super.clear();
  }
}

void main() {
  group('restore', () {
    for (final status in [200, 401, 503]) {
      test('respons restore lama $status tidak mengubah sesi login baru',
          () async {
        final started = Completer<void>();
        final response = Completer<http.Response>();
        final h = Harness((request) async {
          if (request.url.path.endsWith('/auth/me/')) {
            started.complete();
            return response.future;
          }
          return json(
              {'token': 'new-token', 'user': userJson(username: 'nurul')});
        }, saved: 'old-token');
        addTearDown(h.auth.dispose);

        final restore = h.auth.restore();
        await started.future;
        expect(h.requests.single.headers['Authorization'], 'Token old-token');
        expect((await h.auth.login('nurul', 'password')).success, isTrue);

        response.complete(json(userJson(username: 'akun-lama'), status));
        await restore;

        expect(h.auth.isLoggedIn, isTrue);
        expect(h.auth.user?.username, 'nurul');
        expect(h.auth.token, 'new-token');
        expect(await h.store.read(), 'new-token');
      });
    }

    test('hasil baca token lama tidak dipasang setelah register berhasil',
        () async {
      final store = _DelayedTokenRead();
      final h = Harness(
        (_) async => json(
            {'token': 'new-token', 'user': userJson(username: 'nurul')}, 201),
        tokenStore: store,
      );
      addTearDown(h.auth.dispose);

      final restore = h.auth.restore();
      await store.readStarted.future;
      final result = await h.auth.register(
        username: 'nurul',
        email: 'nurul@example.test',
        password: 'password',
      );
      expect(result.success, isTrue);
      store.releaseRead.complete();
      await restore;

      expect(h.requests.single.url.path, '/api/auth/register/');
      expect(h.auth.user?.username, 'nurul');
      expect(h.auth.token, 'new-token');
      expect(await h.store.read(), 'new-token');
    });

    test('penulisan token login menunggu penghapusan yang sudah berjalan',
        () async {
      final store = _DelayedTokenClear();
      final loginRequested = Completer<void>();
      final h = Harness((request) async {
        if (request.url.path.endsWith('/auth/me/')) {
          return json({'detail': 'Token lama tidak valid.'}, 401);
        }
        loginRequested.complete();
        return json(
            {'token': 'new-token', 'user': userJson(username: 'nurul')});
      }, tokenStore: store);
      addTearDown(h.auth.dispose);

      final restore = h.auth.restore();
      await store.clearStarted.future;
      final login = h.auth.login('nurul', 'password');
      await loginRequested.future;
      await Future<void>.delayed(Duration.zero);
      expect(await store.read(), 'old-token');

      store.releaseClear.complete();
      await restore;
      expect((await login).success, isTrue);
      expect(h.auth.user?.username, 'nurul');
      expect(h.auth.token, 'new-token');
      expect(await store.read(), 'new-token');
    });

    test('respons restore lama tidak menghidupkan kembali sesi setelah logout',
        () async {
      final started = Completer<void>();
      final response = Completer<http.Response>();
      final h = Harness((request) async {
        if (request.url.path.endsWith('/auth/me/')) {
          started.complete();
          return response.future;
        }
        return http.Response('', 204);
      }, saved: 'old-token');
      addTearDown(h.auth.dispose);

      final restore = h.auth.restore();
      await started.future;
      await h.auth.logout();
      response.complete(json(userJson(username: 'akun-lama')));
      await restore;

      expect(h.auth.status, AuthStatus.guest);
      expect(h.auth.user, isNull);
      expect(h.auth.token, isNull);
      expect(await h.store.read(), isNull);
    });

    test('tanpa token tersimpan menjadi tamu tanpa memanggil server', () async {
      final h = Harness((_) async => json({}));

      await h.auth.restore();

      expect(h.auth.status, AuthStatus.guest);
      expect(h.requests, isEmpty);
    });

    test('token valid memulihkan akun dan mengirim header Token', () async {
      final h = Harness((_) async => json(userJson()), saved: 'abc');

      await h.auth.restore();

      expect(h.auth.isLoggedIn, isTrue);
      expect(h.auth.user?.username, 'salwa');
      expect(h.auth.user?.city, 'Depok');
      expect(h.requests.single.url.path, '/api/auth/me/');
      expect(h.requests.single.headers['Authorization'], 'Token abc');
    });

    test('token kedaluwarsa (401) dihapus dari penyimpanan', () async {
      final h = Harness(
        (_) async => json({'detail': 'Token tidak valid.'}, 401),
        saved: 'basi',
      );

      await h.auth.restore();

      expect(h.auth.status, AuthStatus.guest);
      expect(h.auth.token, isNull);
      expect(await h.store.read(), isNull);
    });

    test('server tidak terjangkau: tamu, tetapi token tetap tersimpan',
        () async {
      final h = Harness((_) async => throw Exception('offline'), saved: 'abc');

      await h.auth.restore();

      expect(h.auth.status, AuthStatus.guest);
      expect(h.auth.token, isNull);
      expect(await h.store.read(), 'abc');
    });

    test('server error 500 tidak menghapus token tersimpan', () async {
      final h =
          Harness((_) async => json({'detail': 'oops'}, 500), saved: 'abc');

      await h.auth.restore();

      expect(h.auth.status, AuthStatus.guest);
      expect(await h.store.read(), 'abc');
    });
  });

  group('login', () {
    test('berhasil: token disimpan dan dipasang ke klien bersama', () async {
      final h = Harness(
        (_) async => json({'token': 'tok123', 'user': userJson()}),
      );

      final result = await h.auth.login(' salwa ', 'rahasia');

      expect(result.success, isTrue);
      expect(h.auth.isLoggedIn, isTrue);
      expect(h.auth.client.token, 'tok123');
      expect(await h.store.read(), 'tok123');
      expect(jsonDecode(h.requests.single.body), {
        'username': 'salwa',
        'password': 'rahasia',
      });
    });

    test('salah password: pesan server dikembalikan, tidak ada token',
        () async {
      final h = Harness((_) async => json({
            'non_field_errors': ['Username atau password salah.'],
          }, 400));

      final result = await h.auth.login('salwa', 'salah');

      expect(result.success, isFalse);
      expect(result.message, 'Username atau password salah.');
      expect(h.auth.status, isNot(AuthStatus.authenticated));
      expect(h.auth.token, isNull);
      expect(await h.store.read(), isNull);
    });

    test('jaringan gagal memberi pesan yang bisa dibaca', () async {
      final h = Harness((_) async => throw Exception('offline'));

      final result = await h.auth.login('salwa', 'x');

      expect(result.success, isFalse);
      expect(result.message, contains('Tidak bisa terhubung'));
    });

    test('isBusy menyala selama request dan padam setelahnya', () async {
      final h = Harness(
        (_) async => json({'token': 't', 'user': userJson()}),
      );
      final busy = <bool>[];
      h.auth.addListener(() => busy.add(h.auth.isBusy));

      await h.auth.login('salwa', 'x');

      expect(busy.first, isTrue);
      expect(h.auth.isBusy, isFalse);
    });
  });

  group('register', () {
    test('berhasil langsung masuk', () async {
      final h = Harness(
        (_) async => json({'token': 'baru', 'user': userJson()}, 201),
      );

      final result = await h.auth.register(
        username: 'salwa',
        email: ' salwa@example.com ',
        password: 'kebun-Hijau-2026',
      );

      expect(result.success, isTrue);
      expect(h.requests.single.url.path, '/api/auth/register/');
      expect(jsonDecode(h.requests.single.body)['email'], 'salwa@example.com');
      expect(h.auth.isLoggedIn, isTrue);
    });

    test('error validasi dikembalikan per field', () async {
      final h = Harness((_) async => json({
            'username': ['Username ini sudah dipakai.'],
            'password': ['Password terlalu pendek.'],
          }, 400));

      final result = await h.auth.register(
        username: 'salwa',
        email: 'a@b.c',
        password: '1',
      );

      expect(result.success, isFalse);
      expect(result.fields['username'], ['Username ini sudah dipakai.']);
      expect(result.fields['password'], ['Password terlalu pendek.']);
      expect(h.auth.isLoggedIn, isFalse);
    });
  });

  group('logout', () {
    test('memanggil server lalu menghapus token lokal', () async {
      final h = Harness((request) async {
        if (request.url.path.endsWith('/auth/logout/')) {
          return http.Response('', 204);
        }
        return json(userJson());
      }, saved: 'abc');
      await h.auth.restore();

      await h.auth.logout();

      final call = h.requests.last;
      expect(call.method, 'POST');
      expect(call.url.path, '/api/auth/logout/');
      expect(call.headers['Authorization'], 'Token abc');
      expect(h.auth.status, AuthStatus.guest);
      expect(h.auth.user, isNull);
      expect(h.auth.token, isNull);
      expect(await h.store.read(), isNull);
    });

    test('server gagal: token lokal tetap dihapus', () async {
      final h = Harness((request) async {
        if (request.url.path.endsWith('/auth/logout/')) {
          throw Exception('offline');
        }
        return json(userJson());
      }, saved: 'abc');
      await h.auth.restore();

      await h.auth.logout();

      expect(h.auth.isLoggedIn, isFalse);
      expect(await h.store.read(), isNull);
    });
  });

  group('updateProfile', () {
    Future<Harness> loggedIn(
      Future<http.Response> Function(http.Request) onPatch,
    ) async {
      final h = Harness((request) async {
        if (request.method == 'PATCH') return onPatch(request);
        return json(userJson());
      }, saved: 'abc');
      await h.auth.restore();
      return h;
    }

    test('mengirim hanya field yang diubah dan memperbarui akun', () async {
      final h = await loggedIn((_) async => json({
            ...userJson(),
            'city': 'Bandung',
            'whatsapp': '6281234567890',
            'instagram': 'kebunku',
            'bio': 'Suka cabai',
          }));

      final result = await h.auth.updateProfile({'city': 'Bandung'});

      final patch = h.requests.last;
      expect(patch.method, 'PATCH');
      expect(patch.url.path, '/api/auth/me/');
      expect(patch.headers['Authorization'], 'Token abc');
      expect(jsonDecode(patch.body), {'city': 'Bandung'});
      expect(result.success, isTrue);
      expect(h.auth.user?.city, 'Bandung');
      expect(h.auth.user?.whatsapp, '6281234567890');
      expect(h.auth.user?.instagram, 'kebunku');
      expect(h.auth.user?.bio, 'Suka cabai');
    });

    test('error validasi dikembalikan per field dan akun tidak berubah',
        () async {
      final h = await loggedIn((_) async => json({
            'whatsapp': ['Nomor hanya boleh berisi angka.'],
          }, 400));

      final result = await h.auth.updateProfile({'whatsapp': 'abc'});

      expect(result.success, isFalse);
      expect(result.fields['whatsapp'], ['Nomor hanya boleh berisi angka.']);
      expect(h.auth.user?.city, 'Depok');
      expect(h.auth.isLoggedIn, isTrue);
    });

    test('401: token tidak berlaku lagi, pengguna dikeluarkan', () async {
      final h = await loggedIn(
        (_) async => json({'detail': 'Token tidak valid.'}, 401),
      );

      final result = await h.auth.updateProfile({'city': 'Bogor'});

      expect(result.success, isFalse);
      expect(h.auth.isLoggedIn, isFalse);
      expect(h.auth.isBusy, isFalse);
      expect(await h.store.read(), isNull);
    });

    test('jaringan gagal: pesan terbaca, tetap masuk', () async {
      final h = await loggedIn((_) async => throw Exception('offline'));

      final result = await h.auth.updateProfile({'city': 'Bogor'});

      expect(result.message, contains('Tidak bisa terhubung'));
      expect(h.auth.isLoggedIn, isTrue);
      expect(h.auth.isBusy, isFalse);
    });
  });

  test('AuthUser.displayName memakai nama lengkap bila ada', () {
    final named = AuthUser.fromJson(
        {...userJson(), 'first_name': 'Salwa', 'last_name': 'Putri'});
    expect(named.displayName, 'Salwa Putri');
    expect(AuthUser.fromJson(userJson()).displayName, 'salwa');
  });
}
