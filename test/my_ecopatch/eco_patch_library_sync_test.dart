import 'dart:convert';

import 'package:ecopatch_app/core/api_client.dart';
import 'package:ecopatch_app/my_ecopatch/screens/my_ecopatch_page.dart';
import 'package:ecopatch_app/my_ecopatch/services/eco_patch_service.dart';
import 'package:ecopatch_app/plant_library/services/plant_service.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

void main() {
  testWidgets('kartu dan hero ikut berubah setelah Library menambah tanaman',
      (tester) async {
    tester.view.physicalSize = const Size(1000, 1000);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    var added = false;
    var reads = 0;
    final client = ApiClient(
      baseUrl: 'https://ecopatch.example/api',
      token: 'widget-test',
      client: MockClient((request) async {
        if (request.method == 'POST') {
          expect(request.url.path, '/api/ecopatches/7/plants/');
          added = true;
          return http.Response('{}', 201);
        }
        if (request.url.path == '/api/ecopatches/') {
          reads++;
          return http.Response(
              jsonEncode([
                {
                  'id': 7,
                  'name': 'Kebun Teras',
                  'space_type': 'terrace',
                  'plant_count': added ? 3 : 0,
                  'status_counts': added ? {'planned': 1} : {},
                },
              ]),
              200);
        }
        return http.Response('[]', 200);
      }),
    );
    await tester.pumpWidget(MaterialApp(
      home: Scaffold(
          body: MyEcoPatchPage(service: EcoPatchService(client: client))),
    ));
    await tester.pumpAndSettle();
    expect(find.text('0 tanaman', findRichText: true), findsOneWidget);
    expect(reads, 1);
    expect(find.byKey(const ValueKey('garden-plant-planned')), findsNothing);

    await PlantService(client: client).addToEcoPatch(
      patchId: 7,
      plantId: 2,
      quantity: 3,
    );
    await tester.pumpAndSettle();
    expect(reads, 2);
    expect(find.text('3 tanaman', findRichText: true), findsOneWidget);
    expect(find.text('1 rencana'), findsOneWidget);
    expect(find.byKey(const ValueKey('garden-plant-planned')), findsOneWidget);
  });
}
