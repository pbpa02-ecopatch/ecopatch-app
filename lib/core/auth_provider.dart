import 'package:flutter/foundation.dart';

import 'package:ecopatch_app/core/api_client.dart';
import 'package:ecopatch_app/core/config.dart';
import 'package:ecopatch_app/core/google_sign_in_service.dart';
import 'package:ecopatch_app/core/token_store.dart';

/// Data akun dari `GET /api/auth/me/`.
class AuthUser {
  const AuthUser({
    required this.id,
    required this.username,
    required this.email,
    required this.firstName,
    required this.lastName,
    required this.isStaff,
    required this.city,
    this.bio = '',
    this.whatsapp = '',
    this.instagram = '',
  });

  final int id;
  final String username;
  final String email;
  final String firstName;
  final String lastName;

  /// Admin: dipakai untuk menampilkan tombol kelola.
  final bool isStaff;

  /// Kota profil, dipakai server untuk cuaca Smart Care.
  final String city;
  final String bio;

  /// Nomor WhatsApp dalam bentuk angka internasional tanpa +, misalnya `6281234567890`.
  final String whatsapp;

  /// Username Instagram tanpa `@`.
  final String instagram;

  /// Nama yang ditampilkan: nama lengkap bila ada, selain itu username.
  String get displayName {
    final full = '$firstName $lastName'.trim();
    return full.isEmpty ? username : full;
  }

  factory AuthUser.fromJson(Map<String, dynamic> json) => AuthUser(
        id: json['id'] as int? ?? 0,
        username: json['username'] as String? ?? '',
        email: json['email'] as String? ?? '',
        firstName: json['first_name'] as String? ?? '',
        lastName: json['last_name'] as String? ?? '',
        isStaff: json['is_staff'] as bool? ?? false,
        city: json['city'] as String? ?? '',
        bio: json['bio'] as String? ?? '',
        whatsapp: json['whatsapp'] as String? ?? '',
        instagram: json['instagram'] as String? ?? '',
      );
}

/// Hasil login atau daftar: pesan umum dan error per field dari server.
class AuthResult {
  const AuthResult.ok()
      : message = null,
        cancelled = false,
        fields = const {};
  const AuthResult.failed(this.message, [this.fields = const {}])
      : cancelled = false;

  /// Pengguna menutup pemilih akun Google: bukan sukses, tetapi juga bukan galat.
  const AuthResult.cancelled()
      : message = null,
        cancelled = true,
        fields = const {};

  final String? message;
  final Map<String, List<String>> fields;
  final bool cancelled;

  bool get success => message == null && !cancelled;
}

enum AuthStatus { unknown, guest, authenticated }

/// Token dan akun yang sedang masuk.
///
/// Memiliki satu [ApiClient] bersama. Semua service modul sebaiknya memakai
/// [client] ini (`context.read<AuthProvider>().client`) supaya token otomatis
/// ikut terkirim, dan berubah sendiri saat login atau logout.
class AuthProvider extends ChangeNotifier {
  /// [googleIdToken] mengambil ID token Google. Bawaannya aktif hanya bila
  /// `GOOGLE_SERVER_CLIENT_ID` diisi dan bukan di web (tombol Google bawaan
  /// plugin belum dipakai di sana).
  AuthProvider({
    ApiClient? client,
    TokenStore? store,
    GoogleIdTokenFetcher? googleIdToken,
  })  : client = client ?? ApiClient(),
        _store = store ?? SecureTokenStore(),
        _googleIdToken = googleIdToken ??
            (googleServerClientId.isNotEmpty && !kIsWeb
                ? fetchGoogleIdToken
                : null);

  final ApiClient client;
  final TokenStore _store;
  final GoogleIdTokenFetcher? _googleIdToken;

  /// Apakah tombol "Lanjut dengan Google" boleh ditampilkan.
  bool get googleAvailable => _googleIdToken != null;

  AuthStatus _status = AuthStatus.unknown;
  AuthUser? _user;
  bool _busy = false;
  int _sessionGeneration = 0;
  Future<void>? _tokenClear;

  AuthStatus get status => _status;
  AuthUser? get user => _user;
  bool get isLoggedIn => _status == AuthStatus.authenticated;
  bool get isBusy => _busy;

  /// Token saat ini, untuk mendeteksi perubahan akun (jangan ditampilkan).
  String? get token => client.token;

  bool _cityPrompt = false;

  /// Pengguna yang baru masuk dengan Google dan belum punya kota perlu ditanya
  /// satu pertanyaan itu saja (nama sudah diberi Google).
  bool get needsCityPrompt =>
      _cityPrompt &&
      _status == AuthStatus.authenticated &&
      (_user?.city.isEmpty ?? false);

  void dismissCityPrompt() {
    if (!_cityPrompt) return;
    _cityPrompt = false;
    notifyListeners();
  }

  bool _wantsMyPatchTab = false;

  /// Meminta halaman utama membuka tab EcoPatch-ku, misalnya setelah daftar
  /// supaya pengguna baru langsung diarahkan membuat kebun pertamanya.
  void requestMyPatchTab() {
    _wantsMyPatchTab = true;
    notifyListeners();
  }

  /// Mengambil permintaan di atas sekali saja; setelahnya kembali `false`.
  bool takeMyPatchTabRequest() {
    final wanted = _wantsMyPatchTab;
    _wantsMyPatchTab = false;
    return wanted;
  }

  /// Membaca token tersimpan dan memeriksanya ke server. Token yang sudah
  /// tidak berlaku (401) dihapus; gangguan jaringan tidak menghapusnya.
  Future<void> restore() async {
    if (_busy) return;
    final generation = ++_sessionGeneration;
    final pendingClear = _tokenClear;
    if (pendingClear != null) await pendingClear;
    if (generation != _sessionGeneration) return;

    String? saved;
    try {
      saved = await _store.read();
    } catch (_) {
      saved = null; // penyimpanan tidak tersedia: lanjut sebagai tamu
    }
    if (generation != _sessionGeneration) return;
    if (saved == null || saved.isEmpty) {
      _setGuest();
      return;
    }

    client.token = saved;
    try {
      final json =
          await client.getJson('/auth/me/').timeout(const Duration(seconds: 8));
      if (generation != _sessionGeneration) return;
      _user = AuthUser.fromJson(json);
      _status = AuthStatus.authenticated;
      notifyListeners();
    } on ApiException catch (error) {
      if (generation != _sessionGeneration) return;
      if (error.statusCode == 401) {
        await _forgetToken(generation);
      } else {
        _setGuest();
      }
    } catch (_) {
      if (generation != _sessionGeneration) return;
      // Server belum terjangkau: token tetap tersimpan, dicoba lagi saat app dibuka.
      _setGuest();
    }
  }

  Future<AuthResult> login(String username, String password) {
    return _authenticate('/auth/login/', {
      'username': username.trim(),
      'password': password,
    });
  }

  /// Masuk atau daftar dengan akun Google. Server membuat akun baru bila perlu.
  Future<AuthResult> loginWithGoogle() async {
    final fetch = _googleIdToken;
    if (fetch == null) {
      return const AuthResult.failed('Login dengan Google belum tersedia.');
    }
    if (_busy) return const AuthResult.failed('Sedang memproses.');
    final String? idToken;
    try {
      idToken = await fetch();
    } catch (_) {
      return const AuthResult.failed(
        'Tidak bisa masuk dengan Google. Coba lagi atau pakai username dan password.',
      );
    }
    if (idToken == null || idToken.isEmpty) return const AuthResult.cancelled();
    return _authenticate('/auth/google/', {'id_token': idToken},
        promptCity: true);
  }

  Future<AuthResult> register({
    required String username,
    required String email,
    required String password,
  }) {
    return _authenticate('/auth/register/', {
      'username': username.trim(),
      'email': email.trim(),
      'password': password,
    });
  }

  /// Mengubah profil lewat `PATCH /api/auth/me/`. Hanya field yang dikirim yang
  /// berubah; server memvalidasi dan merapikan isinya (misalnya nomor WhatsApp).
  Future<AuthResult> updateProfile(Map<String, String> changes) async {
    if (_busy) return const AuthResult.failed('Sedang memproses.');
    final generation = ++_sessionGeneration;
    _busy = true;
    notifyListeners();
    try {
      final json = await client.patchJson('/auth/me/', changes);
      _user = AuthUser.fromJson(json);
      return const AuthResult.ok();
    } on ApiException catch (error) {
      if (error.statusCode == 401) {
        // Token sudah tidak berlaku (misalnya dicabut dari situs): keluar.
        await _forgetToken(generation);
        return AuthResult.failed(_messageFor(error));
      }
      return AuthResult.failed(_messageFor(error), error.fields);
    } catch (_) {
      return const AuthResult.failed(
        'Tidak bisa terhubung ke server. Periksa koneksimu lalu coba lagi.',
      );
    } finally {
      _busy = false;
      notifyListeners();
    }
  }

  /// Keluar. Token di perangkat selalu dihapus, walau server tidak terjangkau.
  Future<void> logout() async {
    if (_busy) return;
    final generation = ++_sessionGeneration;
    _busy = true;
    notifyListeners();
    try {
      await client.postJson('/auth/logout/', {});
    } catch (_) {
      // Token lokal tetap dihapus di bawah.
    }
    try {
      await _forgetToken(generation);
    } finally {
      _busy = false;
      notifyListeners();
    }
  }

  Future<AuthResult> _authenticate(
    String path,
    Map<String, dynamic> body, {
    bool promptCity = false,
  }) async {
    if (_busy) return const AuthResult.failed('Sedang memproses.');
    ++_sessionGeneration;
    _busy = true;
    notifyListeners();
    try {
      final json = await client.postJson(path, body);
      final token = json['token'] as String?;
      final user = json['user'];
      if (token == null || user is! Map<String, dynamic>) {
        return const AuthResult.failed('Respons server tidak dikenali.');
      }
      // A prior 401 may already have started deleting the stored token.
      final pendingClear = _tokenClear;
      if (pendingClear != null) await pendingClear;
      await _store.write(token);
      client.token = token;
      _user = AuthUser.fromJson(user);
      _status = AuthStatus.authenticated;
      _cityPrompt = promptCity && _user!.city.isEmpty;
      return const AuthResult.ok();
    } on ApiException catch (error) {
      return AuthResult.failed(_messageFor(error), error.fields);
    } catch (_) {
      return const AuthResult.failed(
        'Tidak bisa terhubung ke server. Periksa koneksimu lalu coba lagi.',
      );
    } finally {
      _busy = false;
      notifyListeners();
    }
  }

  String _messageFor(ApiException error) {
    final general = error.fields['non_field_errors'];
    if (general != null && general.isNotEmpty) return general.join('\n');
    return error.message;
  }

  /// Tamu: token di memori dibuang. Token di penyimpanan tidak disentuh di
  /// sini, jadi gangguan jaringan saat [restore] tidak membuat pengguna keluar.
  void _setGuest() {
    _cityPrompt = false;
    client.token = null;
    _user = null;
    _status = AuthStatus.guest;
    notifyListeners();
  }

  Future<void> _forgetToken(int generation) async {
    final clear = _tokenClear ??= _clearStoredToken();
    await clear;
    if (identical(_tokenClear, clear)) _tokenClear = null;
    if (generation == _sessionGeneration) _setGuest();
  }

  Future<void> _clearStoredToken() async {
    try {
      await _store.clear();
    } catch (_) {
      // Tidak ada yang bisa dilakukan; token di memori tetap dibuang.
    }
  }
}
