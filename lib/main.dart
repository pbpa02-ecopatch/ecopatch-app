import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import 'package:ecopatch_app/core/auth_provider.dart';
import 'package:ecopatch_app/screens/main_navigation_screen.dart';
import 'package:ecopatch_app/theme/app_theme.dart';

void main() {
  runApp(const EcoPatchApp());
}

class EcoPatchApp extends StatelessWidget {
  /// [auth] dipakai test untuk menyuntikkan [AuthProvider] dengan klien dan
  /// penyimpanan palsu. Di app asli dibuat di sini dan langsung memulihkan
  /// token yang tersimpan.
  const EcoPatchApp({super.key, this.auth});

  final AuthProvider? auth;

  @override
  Widget build(BuildContext context) {
    final app = MaterialApp(
      title: 'EcoPatch',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.light(),
      home: const MainNavigationScreen(),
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
