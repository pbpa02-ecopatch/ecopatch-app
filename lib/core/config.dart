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
