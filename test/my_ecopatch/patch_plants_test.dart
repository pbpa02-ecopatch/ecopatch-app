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
    final queries = <String?>[];
    final service = EcoPatchService(
        client: ApiClient(
      baseUrl: 'https://ecopatch.example/api',
      client: MockClient((request) async {
        final path = request.url.path;
        if (path == '/api/plants/') {
          final query = request.url.queryParameters['search'];
          queries.add(query);
          final page = request.url.queryParameters['page'];
          if (query == 'Bayam' && page == null) {
            return http.Response(
                '{"results":[{"id":6,"name":"Bayam Merah"}],"next":"?page=2"}',
                200);
          }
          return http.Response(
              query == 'Bayam' ? '[{"id":7,"name":"Bayam"}]' : '[]', 200);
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

    Future<void> tapTarget(Finder target) async {
      await tester.ensureVisible(target);
      await tester.tap(target);
      await tester.pumpAndSettle();
    }

    Future<void> tapText(String text) => tapTarget(find.text(text).last);

    await tapText('Tambah tanaman');
    await tapText('Pilih tanaman');
    expect(find.text('Tidak ada tanaman yang cocok.'), findsOneWidget);
    await tester.enterText(find.byType(TextField), 'Bayam');
    await tester.pump(const Duration(milliseconds: 350));
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Halaman berikutnya'));
    await tester.pumpAndSettle();
    expect(queries, [null, 'Bayam', 'Bayam']);
    await tapText('Bayam');
    await tester.enterText(find.byType(TextFormField), '2');
    await tapText('Simpan tanaman');
    expect(find.text('Bayam'), findsOneWidget);
    expect(find.text('Jumlah 2'), findsOneWidget);
    await tapTarget(find.byTooltip('Ubah status tanaman'));
    await tapText('Sedang tumbuh');
    expect(plant?['status'], 'growing');
    List<String> progressLabels() => tester
        .widgetList<Semantics>(find.byType(Semantics))
        .map((widget) => widget.properties.label ?? '')
        .where((label) => label.startsWith('Tahap tumbuh'))
        .toList();
    expect(progressLabels(), ['Tahap tumbuh 3 dari 4: Sedang tumbuh']);
    await tapTarget(find.byTooltip('Ubah status tanaman'));
    await tapText('Sudah dicabut');
    expect(plant?['status'], 'removed');
    expect(progressLabels(), isEmpty);
    await tapTarget(find.byTooltip('Kelola tanaman'));
    await tapText('Hapus tanaman');
    await tapText('Batal');
    expect(plant, isNotNull);
    await tapTarget(find.byTooltip('Kelola tanaman'));
    await tapText('Hapus tanaman');
    await tapText('Hapus tanaman');
    expect(plant, isNull);
    expect(find.text('Belum ada tanaman di kebun ini.'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
