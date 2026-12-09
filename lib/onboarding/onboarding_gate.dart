import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:provider/provider.dart';

import 'package:ecopatch_app/core/auth_provider.dart';
import 'package:ecopatch_app/onboarding/city_prompt_screen.dart';
import 'package:ecopatch_app/onboarding/onboarding_screen.dart';
import 'package:ecopatch_app/onboarding/onboarding_store.dart';
import 'package:ecopatch_app/screens/login_screen.dart';
import 'package:ecopatch_app/screens/main_navigation_screen.dart';
import 'package:ecopatch_app/screens/register_screen.dart';
import 'package:ecopatch_app/screens/welcome_screen.dart';

/// Alur awal aplikasi:
/// onboarding sekali (slide terakhirnya sudah berisi pilihan masuk) → halaman
/// utama. Pengguna lama yang belum login melihat layar sambutan singkat, dan
/// pengguna baru dari Google ditanya kota dulu.
class OnboardingGate extends StatefulWidget {
  const OnboardingGate({super.key, required this.store});

  final OnboardingStore store;

  @override
  State<OnboardingGate> createState() => _OnboardingGateState();
}

class _OnboardingGateState extends State<OnboardingGate> {
  bool? _onboarded;
  bool _guest = false;
  bool _wasLoggedIn = false;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    var done = true;
    try {
      done = await widget.store.isDone();
    } catch (_) {
      // Penyimpanan bermasalah: jangan menahan pengguna di layar kosong.
    }
    if (mounted) setState(() => _onboarded = done);
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final loggedIn = context.watch<AuthProvider>().isLoggedIn;
    if (_wasLoggedIn && !loggedIn) {
      // Keluar akun: kembali ke sambutan dan tutup halaman milik akun lama.
      _guest = false;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) {
          Navigator.of(context).popUntil((route) => route.isFirst);
        }
      });
    }
    _wasLoggedIn = loggedIn;
  }

  /// Mencatat onboarding selesai di penyimpanan tanpa mengganti layar, supaya
  /// tidak ada kilasan layar lain di belakang transisi halaman.
  Future<void> _rememberOnboarded() async {
    try {
      await widget.store.markDone();
    } catch (_) {
      // Paling buruk onboarding muncul lagi saat app dibuka berikutnya.
    }
  }

  Future<void> _openRegisterFromOnboarding() async {
    unawaited(_rememberOnboarded());
    await Navigator.of(context).push(
      MaterialPageRoute<bool>(builder: (_) => const RegisterScreen()),
    );
    if (mounted) setState(() => _onboarded = true);
  }

  Future<void> _openLoginFromOnboarding() async {
    unawaited(_rememberOnboarded());
    final result = await Navigator.of(context).push<bool>(
      MaterialPageRoute<bool>(builder: (_) => const LoginScreen()),
    );
    if (!mounted) return;
    setState(() {
      _onboarded = true;
      if (result == false) _guest = true;
    });
  }

  void _guestFromOnboarding() {
    unawaited(_rememberOnboarded());
    setState(() {
      _onboarded = true;
      _guest = true;
    });
  }

  void _googleFromOnboarding() {
    unawaited(_rememberOnboarded());
    setState(() => _onboarded = true);
  }

  void _openRegister() {
    Navigator.of(context).push(
      MaterialPageRoute<bool>(builder: (_) => const RegisterScreen()),
    );
  }

  Future<void> _openLogin() async {
    final result = await Navigator.of(context).push<bool>(
      MaterialPageRoute<bool>(builder: (_) => const LoginScreen()),
    );
    // `false` berarti tombol "Lanjut sebagai tamu" di layar masuk.
    if (result == false && mounted) setState(() => _guest = true);
  }

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthProvider>();
    final status = auth.status;

    if (_onboarded == null || status == AuthStatus.unknown) {
      return Scaffold(
        body: Center(
          child: SvgPicture.asset('assets/images/logo.svg', height: 96),
        ),
      );
    }
    if (status == AuthStatus.authenticated) {
      if (auth.needsCityPrompt) return const CityPromptScreen();
      return const MainNavigationScreen();
    }
    if (_onboarded == false) {
      return OnboardingScreen(
        onRegister: _openRegisterFromOnboarding,
        onLogin: _openLoginFromOnboarding,
        onGuest: _guestFromOnboarding,
        onGoogleSignedIn: _googleFromOnboarding,
      );
    }
    if (_guest) return const MainNavigationScreen();
    return WelcomeScreen(
      onRegister: _openRegister,
      onLogin: _openLogin,
      onGuest: () => setState(() => _guest = true),
    );
  }
}
