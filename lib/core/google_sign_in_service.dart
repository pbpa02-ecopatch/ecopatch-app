import 'package:google_sign_in/google_sign_in.dart';

import 'package:ecopatch_app/core/config.dart';

/// Mengambil ID token Google. `null` berarti pengguna membatalkan.
typedef GoogleIdTokenFetcher = Future<String?> Function();

bool _initialized = false;

/// Membuka pemilih akun Google lalu mengembalikan ID token untuk server.
///
/// Token ini dikirim ke `POST /api/auth/google/`; server yang memeriksanya ke
/// Google, jadi aplikasi tidak pernah memegang rahasia apa pun.
Future<String?> fetchGoogleIdToken() async {
  final google = GoogleSignIn.instance;
  if (!_initialized) {
    await google.initialize(serverClientId: googleServerClientId);
    _initialized = true;
  }
  try {
    final account = await google.authenticate();
    return account.authentication.idToken;
  } on GoogleSignInException catch (error) {
    if (error.code == GoogleSignInExceptionCode.canceled) return null;
    rethrow;
  }
}
