import 'package:ecopatch_app/core/api_client.dart';
import 'package:ecopatch_app/my_ecopatch/screens/my_ecopatch_page.dart';
import 'package:ecopatch_app/my_ecopatch/screens/patch_plant_form_page.dart';
import 'package:ecopatch_app/my_ecopatch/services/eco_patch_service.dart';
import 'package:ecopatch_app/theme/app_theme.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

void main() {
  testWidgets('daftar kosong dan galat simpan muat di 320x568 dengan teks 1.5x',
      (tester) async {
    tester.view.physicalSize = const Size(320, 568);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final service = EcoPatchService(
        client: ApiClient(
      baseUrl: 'https://example.test/api',
      client: MockClient((request) async {
        if (request.method == 'POST') {
          return http.Response('{"detail":"Server sedang sibuk."}', 503);
        }
        if (request.url.path == '/api/plants/') {
          return http.Response('[{"id":1,"name":"Bayam"}]', 200);
        }
        return http.Response('[]', 200);
      }),
    ));

    Future<void> show(Widget screen) async {
      await tester.pumpWidget(MaterialApp(
        theme: AppTheme.light(),
        builder: (context, child) => MediaQuery(
          data: MediaQuery.of(context)
              .copyWith(textScaler: const TextScaler.linear(1.5)),
          child: child!,
        ),
        home: screen,
      ));
      await tester.pumpAndSettle();
    }

    await show(Scaffold(body: MyEcoPatchPage(service: service)));
    final empty = find.text('Kamu belum punya kebun.');
    await tester.scrollUntilVisible(empty, 160,
        scrollable: find.byType(Scrollable).first);
    expect(empty, findsOneWidget);
    expect(tester.takeException(), isNull);

    await show(PatchPlantFormPage(patchId: 7, service: service));
    await tester.tap(find.text('Pilih tanaman'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Bayam'));
    await tester.pumpAndSettle();
    final save = find.text('Simpan tanaman');
    await tester.scrollUntilVisible(save, 160,
        scrollable: find.byType(Scrollable).first);
    await tester.ensureVisible(save);
    await tester.pumpAndSettle();
    await tester.tap(save);
    await tester.pumpAndSettle();
    expect(find.text('Server sedang sibuk.'), findsOneWidget);
    expect(find.byType(PatchPlantFormPage), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
