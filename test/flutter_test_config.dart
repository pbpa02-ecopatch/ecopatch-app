import 'dart:async';

import 'package:ecopatch_app/my_ecopatch/widgets/eco_patch_hero.dart';
import 'package:ecopatch_app/smart_care/widgets/care_art.dart';

/// Mematikan animasi berulang Smart Care di semua test.
Future<void> testExecutable(FutureOr<void> Function() testMain) async {
  CareArt.animateAmbient = false;
  EcoPatchHero.animateAmbient = false;
  await testMain();
}
