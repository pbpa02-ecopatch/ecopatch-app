import 'package:flutter_secure_storage/flutter_secure_storage.dart';

/// Menyimpan apakah pengguna sudah melewati onboarding.
abstract class OnboardingStore {
  Future<bool> isDone();
  Future<void> markDone();
}

/// Memakai secure storage yang sudah jadi dependensi, tanpa paket tambahan.
class SecureOnboardingStore implements OnboardingStore {
  const SecureOnboardingStore([this._storage = const FlutterSecureStorage()]);

  final FlutterSecureStorage _storage;

  static const String _key = 'onboarding_done';

  @override
  Future<bool> isDone() async => await _storage.read(key: _key) == 'true';

  @override
  Future<void> markDone() => _storage.write(key: _key, value: 'true');
}

/// Penyimpanan di memori untuk test.
class MemoryOnboardingStore implements OnboardingStore {
  MemoryOnboardingStore({this.done = false});

  bool done;

  @override
  Future<bool> isDone() async => done;

  @override
  Future<void> markDone() async => done = true;
}
