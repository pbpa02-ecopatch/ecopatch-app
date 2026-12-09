import 'package:ecopatch_app/core/api_client.dart';
import 'package:ecopatch_app/my_ecopatch/screens/my_ecopatch_page.dart';
import 'package:ecopatch_app/my_ecopatch/services/eco_patch_service.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

void main() {
  testWidgets('menawarkan coba lagi setelah gagal, lalu menampilkan kebun',
      (tester) async {
    tester.view.physicalSize = const Size(320, 640);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    var calls = 0;
    final service = EcoPatchService(
        client: ApiClient(
      baseUrl: 'https://ecopatch.example/api',
      client: MockClient((request) async {
        if (request.url.path.endsWith('/plants/')) {
          return http.Response('[]', 200);
        }
        if (++calls == 1) return http.Response('{}', 503);
        return http.Response(
          '[{"id":1,"name":"Kebun Balkon","space_type":"balcony","city":"Depok","size_m2":2,"plant_count":5,"growing_count":3,"stage":"grow"}]',
          200,
        );
      }),
    ));

    await tester.pumpWidget(MaterialApp(
      home: Scaffold(body: MyEcoPatchPage(service: service)),
    ));
    expect(find.byType(CircularProgressIndicator), findsOneWidget);
    await tester.pumpAndSettle();
    expect(find.text('Daftar kebun belum bisa dimuat.'), findsOneWidget);

    await tester.scrollUntilVisible(find.text('Coba lagi'), 150,
        scrollable: find.byType(Scrollable).first);
    await tester.tap(find.text('Coba lagi'));
    await tester.pumpAndSettle();
    expect(find.text('3 sedang tumbuh', findRichText: true), findsOneWidget);
    await tester.scrollUntilVisible(find.text('Kebun Balkon'), 150,
        scrollable: find.byType(Scrollable).first);
    expect(find.text('Kebun Balkon'), findsOneWidget);
    expect(find.text('Balkon · Depok · 2 m²'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('menampilkan kondisi kosong saat belum ada kebun',
      (tester) async {
    final service = EcoPatchService(
        client: ApiClient(
      baseUrl: 'https://ecopatch.example/api',
      client: MockClient((_) async => http.Response('[]', 200)),
    ));

    await tester.pumpWidget(MaterialApp(
      home: Scaffold(body: MyEcoPatchPage(service: service)),
    ));
    await tester.pumpAndSettle();
    expect(find.text('Kamu belum punya kebun.'), findsOneWidget);
  });
}
