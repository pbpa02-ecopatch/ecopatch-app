const String ecoPatchWebUrl = 'https://salwa-alifia-eco-patch.pws.cs.ui.ac.id';

/// Alamat API Django EcoPatch.
///
/// Nilai bawaan menunjuk ke server PWS. Saat pengembangan lokal, arahkan ke
/// server Django lewat `--dart-define`:
///
/// ```bash
/// flutter run --dart-define=API_BASE_URL=http://10.0.2.2:8000/api
/// ```
///
/// `10.0.2.2` adalah localhost komputer saat aplikasi berjalan di emulator
/// Android. Di Chrome, gunakan `http://localhost:8000/api`.
const String apiBaseUrl = String.fromEnvironment(
  'API_BASE_URL',
  defaultValue: '$ecoPatchWebUrl/api',
);

/// Web client ID Google OAuth yang sama dengan `GOOGLE_CLIENT_ID` di server.
///
/// Dipakai sebagai `serverClientId` supaya ID token dari Google ditujukan ke
/// server EcoPatch. Kosong berarti tombol "Lanjut dengan Google" disembunyikan:
///
/// ```bash
/// flutter run --dart-define=GOOGLE_SERVER_CLIENT_ID=xxxx.apps.googleusercontent.com
/// ```
const String googleServerClientId = String.fromEnvironment(
  'GOOGLE_SERVER_CLIENT_ID',
);
