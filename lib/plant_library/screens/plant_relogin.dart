import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import 'package:ecopatch_app/core/auth_provider.dart';
import 'package:ecopatch_app/screens/login_screen.dart';

Future<bool> reloginForPlantLibrary(BuildContext context) async {
  final auth = context.read<AuthProvider?>();
  if (auth == null) return false;
  final route = ModalRoute.of(context);

  // DRF authenticates even AllowAny login requests if they carry a token.
  // Revalidate locally stored credentials without waiting for remote logout.
  await auth.restore();
  if (!context.mounted || route?.isCurrent == false) return false;

  return await Navigator.of(context).push<bool>(
        MaterialPageRoute<bool>(builder: (_) => const LoginScreen()),
      ) ==
      true;
}
