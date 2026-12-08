import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import 'package:ecopatch_app/core/auth_provider.dart';
import 'package:ecopatch_app/onboarding/onboarding_gate.dart';
import 'package:ecopatch_app/onboarding/onboarding_store.dart';
import 'package:ecopatch_app/screens/main_navigation_screen.dart';
import 'package:ecopatch_app/theme/app_theme.dart';

void main() {
  runApp(const EcoPatchApp(onboarding: SecureOnboardingStore()));
}

class EcoPatchApp extends StatelessWidget {
  /// [auth] dipakai test untuk menyuntikkan [AuthProvider] dengan klien dan
  /// penyimpanan palsu. Di app asli dibuat di sini dan langsung memulihkan
  /// token yang tersimpan.
  const EcoPatchApp({super.key, this.auth, this.onboarding});

  final AuthProvider? auth;

  /// Jika null, onboarding dilewati (dipakai test halaman lain).
  final OnboardingStore? onboarding;

  @override
  Widget build(BuildContext context) {
    final store = onboarding;
    final app = MaterialApp(
      title: 'EcoPatch',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.light(),
      home: store == null
          ? const MainNavigationScreen()
          : OnboardingGate(store: store),
    );

    final injected = auth;
    if (injected != null) {
      return ChangeNotifierProvider<AuthProvider>.value(
        value: injected,
        child: app,
      );
    }
    return ChangeNotifierProvider<AuthProvider>(
      lazy: false,
      create: (_) => AuthProvider()..restore(),
      child: app,
    );
  }
}
