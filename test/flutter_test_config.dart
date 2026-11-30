import 'dart:async';

import 'package:ecopatch_app/smart_care/widgets/care_art.dart';

/// Mematikan animasi berulang Smart Care di semua test.
Future<void> testExecutable(FutureOr<void> Function() testMain) async {
  CareArt.animateAmbient = false;
  await testMain();
}
