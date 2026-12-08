import 'dart:convert';

import 'package:ecopatch_app/core/api_client.dart';
import 'package:ecopatch_app/my_ecopatch/services/eco_patch_service.dart';
import 'package:ecopatch_app/my_ecopatch/widgets/patch_plants_panel.dart';
import 'package:ecopatch_app/theme/app_theme.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

void main() {
  testWidgets('tambah tanaman, ubah status, batal hapus, lalu hapus',
      (tester) async {
    tester.view.physicalSize = const Size(320, 720);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    Map<String, dynamic>? plant;
    final service = EcoPatchService(
        client: ApiClient(
      baseUrl: 'https://ecopatch.example/api',
      client: MockClient((request) async {
        final path = request.url.path;
        if (path == '/api/plants/') {
          return http.Response('[{"id":7,"name":"Bayam"}]', 200);
        }
        if (path == '/api/ecopatches/1/plants/') {
          if (request.method == 'GET') {
            return http.Response(jsonEncode([if (plant != null) plant]), 200);
          }
          expect(request.method, 'POST');
          final data = jsonDecode(request.body) as Map<String, dynamic>;
          expect(data, {
            'plant': 7,
            'quantity': 2,
            'status': 'planned',
            'planted_at': null
          });
          plant = {'id': 8, 'plant_name': 'Bayam', ...data};
          return http.Response(jsonEncode(plant), 201);
        }
        expect(path, '/api/patch-plants/8/');
        if (request.method == 'PATCH') {
          plant!.addAll(jsonDecode(request.body) as Map<String, dynamic>);
          return http.Response(jsonEncode(plant), 200);
        }
        expect(request.method, 'DELETE');
        plant = null;
        return http.Response('', 204);
      }),
    ));
    await tester.pumpWidget(MaterialApp(
      theme: AppTheme.light(),
      home: Scaffold(
          body: ListView(children: [
        PatchPlantsPanel(patchId: 1, service: service),
      ])),
    ));
    await tester.pumpAndSettle();

    Future<void> tapText(String text) async {
      final target = find.text(text).last;
      await tester.ensureVisible(target);
      await tester.tap(target);
      await tester.pumpAndSettle();
    }

    await tapText('Tambah tanaman');
    await tapText('Pilih tanaman');
    await tapText('Bayam');
    await tester.enterText(find.byType(TextFormField), '2');
    await tapText('Simpan tanaman');
    expect(find.text('Bayam'), findsOneWidget);
    expect(find.text('Jumlah 2'), findsOneWidget);
    await tapText('Rencana');
    await tapText('Sedang tumbuh');
    expect(plant?['status'], 'growing');
    await tapText('Hapus tanaman');
    await tapText('Batal');
    expect(plant, isNotNull);
    await tapText('Hapus tanaman');
    await tapText('Hapus tanaman');
    expect(plant, isNull);
    expect(find.text('Belum ada tanaman di kebun ini.'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
