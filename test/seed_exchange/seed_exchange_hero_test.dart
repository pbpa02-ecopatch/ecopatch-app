import 'package:ecopatch_app/seed_exchange/widgets/seed_exchange_hero.dart';
import 'package:ecopatch_app/theme/app_theme.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

Future<void> _pumpHero(
  WidgetTester tester, {
  required Size size,
  required TextScaler textScaler,
}) async {
  tester.view.physicalSize = size;
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.resetPhysicalSize);
  addTearDown(tester.view.resetDevicePixelRatio);

  await tester.pumpWidget(
    MaterialApp(
      theme: AppTheme.light(),
      home: MediaQuery(
        data: MediaQueryData(size: size, textScaler: textScaler),
        child: const Scaffold(
          body: SingleChildScrollView(child: SeedExchangeHero()),
        ),
      ),
    ),
  );
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('hero tidak overflow pada teks aksesibilitas besar', (
    tester,
  ) async {
    await _pumpHero(
      tester,
      size: const Size(320, 640),
      textScaler: const TextScaler.linear(2),
    );

    expect(tester.takeException(), isNull);
    expect(find.text('Seed Exchange'), findsOneWidget);
    expect(find.text('Buat Listing'), findsNothing);
  });

  testWidgets('hero tetap tampil normal pada ukuran teks standar', (
    tester,
  ) async {
    await _pumpHero(
      tester,
      size: const Size(390, 844),
      textScaler: TextScaler.noScaling,
    );

    expect(tester.takeException(), isNull);
    expect(find.text('Seed Exchange'), findsOneWidget);
    expect(find.text('Buat Listing'), findsNothing);
  });
}
