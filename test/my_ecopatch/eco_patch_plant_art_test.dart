import 'dart:convert';

import 'package:ecopatch_app/core/api_client.dart';
import 'package:ecopatch_app/my_ecopatch/screens/eco_patch_detail_page.dart';
import 'package:ecopatch_app/my_ecopatch/services/eco_patch_service.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

void main() {
  testWidgets('detail illustration follows saved plant status and deletion',
      (tester) async {
    tester.view.physicalSize = const Size(1100, 1050);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);

    String? status = 'planned';
    final service = EcoPatchService(
        client: ApiClient(
      baseUrl: 'https://ecopatch.example/api',
      client: MockClient((request) async {
        switch (request.url.path) {
          case '/api/ecopatches/1/':
            return http.Response(
                jsonEncode({
                  'id': 1,
                  'name': 'Kebun Sayuran dan Tanaman Obat di Balkon Rumah',
                  'space_type': 'balcony',
                  'size_m2': 2.5,
                  'plant_count': status == null ? 0 : 2,
                  'growing_count': status == 'growing' ? 2 : 0,
                  'status_counts': {if (status != null) status!: 1},
                }),
                200);
          case '/api/ecopatches/1/plants/':
            return http.Response(
                jsonEncode([
                  if (status != null)
                    {
                      'id': 4,
                      'plant_name': 'Bayam',
                      'quantity': 2,
                      'status': status
                    },
                ]),
                200);
          case '/api/patch-plants/4/':
            if (request.method == 'PATCH') {
              status = jsonDecode(request.body)['status'] as String;
              return http.Response(jsonEncode({'status': status}), 200);
            }
            expect(request.method, 'DELETE');
            status = null;
            return http.Response('', 204);
          default:
            return http.Response('[]', 200);
        }
      }),
    ));
    await tester.pumpWidget(MaterialApp(
      home: EcoPatchDetailPage(patchId: 1, service: service),
    ));
    await tester.pumpAndSettle();
    final planned = find.byKey(const ValueKey('garden-plant-planned'));
    final growing = find.byKey(const ValueKey('garden-plant-growing'));
    expect(planned, findsOneWidget);
    expect(find.textContaining('2.5 m²'), findsOneWidget);
    expect(find.text('Rencana · 1'), findsOneWidget);
    final plants = find.text('Tanaman di kebun');
    final suggestions = find.text('Tanaman yang cocok untuk kebun ini');
    expect(tester.getTopLeft(suggestions).dx,
        greaterThan(tester.getTopLeft(plants).dx));
    await tester.tap(find.byTooltip('Ubah status tanaman'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Sedang tumbuh').last);
    await tester.pumpAndSettle();
    expect(planned, findsNothing);
    expect(growing, findsOneWidget);
    expect(find.text('Sedang tumbuh · 1'), findsOneWidget);

    tester.view.physicalSize = const Size(320, 568);
    tester.platformDispatcher.textScaleFactorTestValue = 1.5;
    await tester.pumpAndSettle();
    final plantMenu = find.byTooltip('Kelola tanaman');
    await tester.scrollUntilVisible(plantMenu, 200);
    await tester.ensureVisible(plantMenu);
    await tester.pumpAndSettle();
    await tester.tap(plantMenu);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Hapus tanaman'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Hapus tanaman').last);
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
    tester.view.physicalSize = const Size(1100, 1050);
    tester.platformDispatcher.clearTextScaleFactorTestValue();
    await tester.pumpAndSettle();
    expect(find.textContaining('2.5 m²'), findsOneWidget);
    expect(growing, findsNothing);
    expect(tester.takeException(), isNull);
  });
}
