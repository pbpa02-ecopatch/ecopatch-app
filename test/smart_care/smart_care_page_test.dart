import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;

import 'package:ecopatch_app/smart_care/screens/smart_care_page.dart';
import 'package:ecopatch_app/smart_care/state/care_controller.dart';
import 'package:ecopatch_app/theme/app_theme.dart';

import 'care_test_helpers.dart';

Future<CareController> pumpPage(WidgetTester tester, FakeApi api) async {
  tester.view.physicalSize = const Size(900, 2400);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);

  final controller =
      CareController(service: api.service, today: DateTime(2026, 11, 29));
  await tester.pumpWidget(
    MaterialApp(
      theme: AppTheme.light(),
      home: Scaffold(body: SmartCarePage(controller: controller)),
    ),
  );
  await controller.init();
  await tester.pumpAndSettle();
  return controller;
}

void main() {
  testWidgets('menampilkan kartu cuaca dan daftar tugas', (tester) async {
    final api = FakeApi((request) async {
      if (request.url.path == '/api/weather/') {
        return jsonResponse(weatherJson());
      }
      return jsonResponse(pageJson([
        taskJson(plant: 'Cabai rawit', overdue: true),
        taskJson(id: 2, plant: 'Selada'),
      ]));
    });

    await pumpPage(tester, api);

    expect(find.byKey(const Key('scene-bubble')), findsOneWidget);
    expect(find.text('Hujan cukup deras'), findsOneWidget);
    expect(find.text('Cabai rawit'), findsOneWidget);
    expect(find.text('Selada'), findsOneWidget);
    expect(find.textContaining('Terlambat'), findsOneWidget);
  });

  testWidgets('cuaca 503 menyembunyikan kartu cuaca tapi tugas tetap tampil',
      (tester) async {
    final api = FakeApi((request) async {
      if (request.url.path == '/api/weather/') {
        return jsonResponse({'detail': 'down'}, 503);
      }
      return jsonResponse(pageJson([taskJson()]));
    });

    await pumpPage(tester, api);

    expect(find.byKey(const Key('weather-card')), findsNothing);
    expect(find.text('Cabai rawit'), findsOneWidget);
  });

  testWidgets('keadaan kosong menawarkan tombol tambah tugas', (tester) async {
    final api = FakeApi((request) async {
      if (request.url.path == '/api/weather/') {
        return jsonResponse(weatherJson());
      }
      return jsonResponse(pageJson([]));
    });

    await pumpPage(tester, api);

    expect(find.text('Belum ada tugas di tanggal ini'), findsOneWidget);
    expect(find.byKey(const Key('add-task-empty')), findsOneWidget);
    expect(find.text('Tambah Care Task'), findsOneWidget);
  });

  testWidgets('gagal memuat menampilkan tombol coba lagi yang berfungsi',
      (tester) async {
    var fail = true;
    final api = FakeApi((request) async {
      if (request.url.path == '/api/weather/') {
        return jsonResponse(weatherJson());
      }
      return fail
          ? jsonResponse({'detail': 'Server error'}, 500)
          : jsonResponse(pageJson([taskJson()]));
    });

    await pumpPage(tester, api);
    expect(find.text('Gagal memuat tugas'), findsOneWidget);
    expect(find.text('Server error'), findsOneWidget);

    fail = false;
    await tester.tap(find.text('Coba lagi'));
    await tester.pumpAndSettle();

    expect(find.text('Gagal memuat tugas'), findsNothing);
    expect(find.text('Cabai rawit'), findsOneWidget);
  });

  testWidgets('401 menampilkan ajakan masuk dan menyembunyikan tombol tambah',
      (tester) async {
    final api = FakeApi((request) async => jsonResponse({'detail': 'x'}, 401));

    await pumpPage(tester, api);

    expect(find.text('Masuk dulu, ya'), findsOneWidget);
    expect(find.byKey(const Key('add-task')), findsNothing);
  });

  testWidgets('mengetuk lingkaran menandai tugas selesai', (tester) async {
    final api = FakeApi((request) async {
      if (request.url.path == '/api/weather/') {
        return jsonResponse(weatherJson());
      }
      if (request.method == 'POST') {
        return jsonResponse(taskJson(status: 'completed'));
      }
      return jsonResponse(pageJson([taskJson()]));
    });

    final semantics = tester.ensureSemantics();
    await pumpPage(tester, api);
    expect(find.bySemanticsLabel('Tandai selesai'), findsOneWidget);

    await tester.tap(find.byKey(const Key('toggle-1')));
    await tester.pumpAndSettle();

    expect(find.bySemanticsLabel('Batalkan selesai'), findsOneWidget);
    expect(
      api.requests.any((r) => r.url.path == '/api/care-tasks/1/complete/'),
      isTrue,
    );
    semantics.dispose();
  });

  testWidgets('hapus meminta konfirmasi dan batal tidak menghapus',
      (tester) async {
    final api = FakeApi((request) async {
      if (request.url.path == '/api/weather/') {
        return jsonResponse(weatherJson());
      }
      return jsonResponse(pageJson([taskJson()]));
    });

    await pumpPage(tester, api);
    await tester.tap(find.byKey(const Key('menu-1')));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Hapus'));
    await tester.pumpAndSettle();

    expect(find.text('Hapus tugas?'), findsOneWidget);
    await tester.tap(find.text('Batal'));
    await tester.pumpAndSettle();

    expect(api.requests.where((r) => r.method == 'DELETE'), isEmpty);
    expect(find.text('Cabai rawit'), findsOneWidget);
  });

  testWidgets('konfirmasi hapus menghapus tugas', (tester) async {
    final api = FakeApi((request) async {
      if (request.url.path == '/api/weather/') {
        return jsonResponse(weatherJson());
      }
      if (request.method == 'DELETE') return jsonResponse({}, 204);
      return jsonResponse(pageJson([taskJson()]));
    });

    await pumpPage(tester, api);
    await tester.tap(find.byKey(const Key('menu-1')));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Hapus'));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('confirm-delete')));
    await tester.pumpAndSettle();

    expect(find.text('Cabai rawit'), findsNothing);
    expect(find.text('Tugas dihapus.'), findsOneWidget);
  });

  testWidgets('memilih hari dan pindah minggu mengirim tanggalnya ke API',
      (tester) async {
    final api = FakeApi((request) async {
      if (request.url.path == '/api/weather/') {
        return jsonResponse(weatherJson());
      }
      return jsonResponse(pageJson([]));
    });

    await pumpPage(tester, api);
    List<http.Request> taskRequests() =>
        api.requests.where((r) => r.url.path == '/api/care-tasks/').toList();

    await tester.tap(find.byKey(const Key('date-2026-11-27')));
    await tester.pumpAndSettle();
    expect(taskRequests().last.url.queryParameters, {'date': '2026-11-27'});

    await tester.tap(find.byKey(const Key('week-next')));
    await tester.pumpAndSettle();
    expect(taskRequests().last.url.queryParameters, {'date': '2026-12-04'});

    await tester.tap(find.byKey(const Key('go-today')));
    await tester.pumpAndSettle();
    expect(taskRequests().last.url.queryParameters, {'date': '2026-11-29'});
  });

  group('form', () {
    /// [plants] bawaannya dua tanaman; [plantsFail] membuat endpoint-nya 500.
    Future<FakeApi> openForm(
      WidgetTester tester,
      Future<http.Response> Function(Map<String, dynamic> body) onPost, {
      List<Map<String, dynamic>>? plants,
      bool plantsFail = false,
    }) async {
      final api = FakeApi((request) async {
        if (request.url.path == '/api/weather/') {
          return jsonResponse(weatherJson());
        }
        if (request.url.path == '/api/care-tasks/plants/') {
          return plantsFail
              ? jsonResponse({'detail': 'Gagal memuat.'}, 500)
              : jsonResponse(plants ?? plantsJson());
        }
        if (request.method == 'POST') {
          return onPost(jsonDecode(request.body) as Map<String, dynamic>);
        }
        return jsonResponse(pageJson([]));
      });
      await pumpPage(tester, api);
      await tester.tap(find.byKey(const Key('add-task')));
      await tester.pumpAndSettle();
      final card = find.byKey(const Key('care-task-form-card'));
      expect(card, findsOneWidget);
      expect(
          find.descendant(
              of: card, matching: find.byKey(const Key('field-notes'))),
          findsOneWidget);
      return api;
    }

    Future<void> choosePlant(WidgetTester tester, String label) async {
      await tester.tap(find.byKey(const Key('field-plant')));
      await tester.pumpAndSettle();
      await tester.tap(find.text(label).last);
      await tester.pumpAndSettle();
    }

    testWidgets('tanaman belum dipilih ditolak di klien', (tester) async {
      final api = await openForm(tester, (_) async => jsonResponse({}, 201));

      await tester.tap(find.byKey(const Key('submit')));
      await tester.pumpAndSettle();

      expect(find.text('Pilih tanamannya dulu.'), findsOneWidget);
      expect(api.requests.where((r) => r.method == 'POST'), isEmpty);
    });

    testWidgets('belum punya tanaman: form menjelaskan dan tombol simpan mati',
        (tester) async {
      await openForm(tester, (_) async => jsonResponse({}, 201), plants: []);

      expect(find.byKey(const Key('plants-empty')), findsOneWidget);
      expect(
        tester.widget<FilledButton>(find.byKey(const Key('submit'))).onPressed,
        isNull,
      );
    });

    testWidgets('gagal memuat tanaman bisa dicoba lagi', (tester) async {
      await openForm(tester, (_) async => jsonResponse({}, 201),
          plantsFail: true);
      expect(find.byKey(const Key('plants-error')), findsOneWidget);
      expect(find.text('Gagal memuat.'), findsOneWidget);
      expect(
        tester.widget<FilledButton>(find.byKey(const Key('submit'))).onPressed,
        isNull,
      );
    });

    testWidgets('error 400 dari server tampil di bawah field', (tester) async {
      await openForm(
        tester,
        (_) async => jsonResponse({
          'due_date': ['Tanggal harus dalam rentang 30 hari dari hari ini.'],
        }, 400),
      );

      await choosePlant(tester, 'Cabai (Balkon)');
      await tester.tap(find.byKey(const Key('submit')));
      await tester.pumpAndSettle();

      expect(
        find.text('Tanggal harus dalam rentang 30 hari dari hari ini.'),
        findsOneWidget,
      );
    });

    testWidgets('simpan berhasil menutup form dan memuat ulang daftar',
        (tester) async {
      Map<String, dynamic>? sent;
      final api = await openForm(tester, (body) async {
        sent = body;
        return jsonResponse(taskJson(id: 5, plant: 'Mint'), 201);
      });

      await choosePlant(tester, 'Mint (Kamar)');
      await tester.tap(find.byKey(const Key('submit')));
      await tester.pumpAndSettle();

      expect(sent?['patch_plant'], 4);
      expect(sent?['task_type'], 'watering');
      expect(sent?['due_date'], '2026-11-29');
      expect(sent?.containsKey('plant_name'), isFalse);
      expect(find.byKey(const Key('submit')), findsNothing);
      final listCalls = api.requests
          .where((r) => r.method == 'GET' && r.url.path == '/api/care-tasks/');
      expect(listCalls.length, greaterThanOrEqualTo(2));
    });
  });
}
