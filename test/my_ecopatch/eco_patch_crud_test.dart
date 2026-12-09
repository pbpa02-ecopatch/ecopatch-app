import 'dart:convert';

import 'package:ecopatch_app/core/api_client.dart';
import 'package:ecopatch_app/my_ecopatch/screens/my_ecopatch_page.dart';
import 'package:ecopatch_app/my_ecopatch/services/eco_patch_service.dart';
import 'package:ecopatch_app/theme/app_theme.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

void main() {
  testWidgets('buat, buka, edit, batal hapus, dan hapus kebun', (tester) async {
    tester.view.physicalSize = const Size(800, 900);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    Map<String, dynamic>? patch;
    final service = EcoPatchService(
        client: ApiClient(
      baseUrl: 'https://ecopatch.example/api',
      client: MockClient((request) async {
        if (request.url.path.endsWith('/recommendations/')) {
          expect(request.url.queryParameters['patch'], '1');
          return http.Response('[{"id":7,"name":"Bayam cocok"}]', 200);
        }
        if (request.url.path.endsWith('/plants/')) {
          return http.Response('[]', 200);
        }
        final isList = request.url.path == '/api/ecopatches/';
        switch (request.method) {
          case 'POST':
            expect(isList, isTrue);
            patch = {
              'id': 1,
              ...jsonDecode(request.body) as Map<String, dynamic>
            };
            return http.Response(jsonEncode(patch), 201);
          case 'PATCH':
            expect(request.url.path, '/api/ecopatches/1/');
            patch!.addAll(jsonDecode(request.body) as Map<String, dynamic>);
            return http.Response(jsonEncode(patch), 200);
          case 'DELETE':
            expect(request.url.path, '/api/ecopatches/1/');
            patch = null;
            return http.Response('', 204);
          default:
            return http.Response(
                jsonEncode(
                  isList ? [if (patch != null) patch] : patch,
                ),
                200);
        }
      }),
    ));
    await tester.pumpWidget(MaterialApp(
      theme: AppTheme.light(),
      home: Scaffold(body: MyEcoPatchPage(service: service)),
    ));
    await tester.pumpAndSettle();

    Future<void> tapText(String label) async {
      final target = find.text(label, findRichText: true).last;
      await tester.ensureVisible(target);
      await tester.tap(target);
      await tester.pumpAndSettle();
    }

    expect(find.text('Tambah kebun'), findsNothing);
    await tester.tap(find.byTooltip('Tambah kebun'));
    await tester.pumpAndSettle();
    expect(find.text('Nama kebun *', findRichText: true), findsOneWidget);
    expect(find.text('Tipe ruang *', findRichText: true), findsOneWidget);
    await tester.enterText(find.byType(TextFormField).first, '   ');
    await tapText('Simpan kebun');
    expect(find.text('Nama kebun wajib diisi.'), findsOneWidget);
    expect(find.text('Pilih tipe ruang.'), findsOneWidget);
    expect(patch, isNull);
    await tester.enterText(find.byType(TextFormField).first, 'Kebun baru');
    await tapText('Tipe ruang *');
    await tapText('Balkon');
    await tapText('Simpan kebun');
    expect(patch?['name'], 'Kebun baru');

    await tapText('Kebun baru');
    expect(find.text('Detail kebun'), findsOneWidget);
    await tester.scrollUntilVisible(find.text('Bayam cocok'), 200);
    expect(find.text('Bayam cocok'), findsOneWidget);
    Future<void> openPatchMenu() async {
      await tester.tap(find.byTooltip('Kelola kebun'));
      await tester.pumpAndSettle();
    }

    await openPatchMenu();
    await tapText('Edit kebun');
    await tester.enterText(find.byType(TextFormField).first, 'Kebun edit');
    await tapText('Simpan kebun');
    expect(find.text('Kebun edit'), findsOneWidget);

    await openPatchMenu();
    await tapText('Hapus kebun');
    expect(find.textContaining('catatan Garden Journal'), findsOneWidget);
    expect(find.textContaining('tugas Smart Care'), findsOneWidget);
    await tapText('Batal');
    expect(patch?['name'], 'Kebun edit');
    await openPatchMenu();
    await tapText('Hapus kebun');
    await tapText('Hapus kebun');
    expect(patch, isNull);
    expect(find.text('Kamu belum punya kebun.'), findsOneWidget);
  });
}
