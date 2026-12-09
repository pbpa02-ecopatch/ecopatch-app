import 'package:ecopatch_app/core/api_client.dart';
import 'package:ecopatch_app/my_ecopatch/screens/my_ecopatch_page.dart';
import 'package:ecopatch_app/my_ecopatch/services/eco_patch_service.dart';
import 'package:ecopatch_app/theme/app_theme.dart';
import 'package:ecopatch_app/my_ecopatch/widgets/eco_patch_hero.dart';
import 'package:ecopatch_app/seed_exchange/widgets/seed_exchange_hero.dart';
import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

void main() {
  testWidgets(
      'tinggi hero sejalan dengan Seed Exchange dan muat saat teks besar',
      (tester) async {
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);

    for (final size in [const Size(390, 844), const Size(800, 390)]) {
      tester.view.physicalSize = size;
      await tester.pumpWidget(MaterialApp(
        theme: AppTheme.light(),
        builder: (context, child) => MediaQuery(
          data: MediaQuery.of(context).copyWith(
            textScaler: TextScaler.linear(size.width < 800 ? 1.5 : 1),
          ),
          child: child!,
        ),
        home: const Scaffold(
          body: SingleChildScrollView(
            child: Column(
              children: [
                SeedExchangeHero(),
                EcoPatchHero(patches: []),
              ],
            ),
          ),
        ),
      ));
      final reference = tester.getSize(find.byType(SeedExchangeHero));
      final patch = tester.getSize(find.byType(EcoPatchHero));
      expect(patch.width, size.width);
      if (size.width >= 800) {
        expect(patch.height, closeTo(reference.height, 1));
      } else {
        expect(patch.height, greaterThanOrEqualTo(reference.height));
      }
      expect(tester.takeException(), isNull);
    }
  });

  testWidgets(
      'hero mengisi lebar dan filter nama/kota serta tipe ruang bekerja',
      (tester) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(1200, 800);
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    final service = EcoPatchService(
        client: ApiClient(
      baseUrl: 'https://ecopatch.example/api',
      client: MockClient((request) async => http.Response(
            request.url.path.endsWith('/ecopatches/')
                ? '[{"id":1,"name":"Kebun Atap","space_type":"rooftop","city":"Depok"},'
                    '{"id":2,"name":"Kebun Teras","space_type":"terrace","city":"Depok"},'
                    '{"id":3,"name":"Kebun Rindang","space_type":"rooftop","city":"Bogor"}]'
                : '[{"id":1,"name":"Bayam","difficulty":"easy"}]',
            200,
          )),
    ));
    await tester.pumpWidget(MaterialApp(
      theme: AppTheme.light(),
      home: Scaffold(body: MyEcoPatchPage(service: service)),
    ));
    await tester.pumpAndSettle();
    final scene = find.byKey(const Key('ecopatch-hero-landscape'));
    expect(tester.getSize(scene).width, closeTo(1200, 3));
    expect(tester.widget<SvgPicture>(scene).fit, BoxFit.cover);
    await tester.scrollUntilVisible(find.text('Bayam'), 160,
        scrollable: find.byType(Scrollable).first);
    expect(find.text('Selanjutnya, mau menanam apa?'), findsOneWidget);
    await tester.scrollUntilVisible(find.byType(TextField).first, -160,
        scrollable: find.byType(Scrollable).first);
    await tester.enterText(find.byType(TextField).first, '  DEPOK ');
    await tester.pumpAndSettle();
    expect(find.text('Kebun Rindang'), findsNothing);
    await tester.tap(find.text('Semua tempat'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Atap').last);
    await tester.pumpAndSettle();
    expect(find.text('Kebun Atap'), findsOneWidget);
    expect(find.text('Kebun Teras'), findsNothing);
    expect(find.text('Kebun Rindang'), findsNothing);
    await tester.enterText(find.byType(TextField).first, 'Rindang');
    await tester.pumpAndSettle();
    expect(find.text('Kebun Rindang'), findsOneWidget);
    await tester.enterText(find.byType(TextField).first, 'tidak ada');
    await tester.pumpAndSettle();
    expect(find.text('Tidak ada kebun yang cocok.'), findsOneWidget);
    await tester.tap(find.text('Reset filter'));
    await tester.pumpAndSettle();
    expect(find.text('Kebun Atap'), findsOneWidget);
    expect(find.text('Kebun Teras'), findsOneWidget);
    for (final size in [const Size(800, 390), const Size(320, 640)]) {
      tester.view.physicalSize = size;
      await tester.pumpAndSettle();
      expect(tester.getSize(scene).width, closeTo(size.width, 3));
      expect(tester.takeException(), isNull);
    }
  });
}
