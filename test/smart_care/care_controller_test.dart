import 'package:flutter_test/flutter_test.dart';

import 'package:ecopatch_app/smart_care/models/care_task_options.dart';
import 'package:ecopatch_app/smart_care/state/care_controller.dart';

import 'care_test_helpers.dart';

final _today = DateTime(2026, 11, 29);

void main() {
  test('init memuat tugas hari ini dan cuaca', () async {
    final api = FakeApi((request) async {
      if (request.url.path == '/api/weather/') {
        return jsonResponse(weatherJson());
      }
      return jsonResponse(pageJson([taskJson(), taskJson(id: 2)]));
    });
    final controller = CareController(service: api.service, today: _today);

    await controller.init();

    final taskRequest =
        api.requests.firstWhere((r) => r.url.path == '/api/care-tasks/');
    expect(taskRequest.url.queryParameters['date'], '2026-11-29');
    expect(controller.tasks, hasLength(2));
    expect(controller.weatherStatus, WeatherStatus.ready);
    expect(controller.weather?.city, 'Depok');
    expect(controller.error, isNull);
  });

  test('cuaca 503 hanya menyembunyikan cuaca, tugas tetap tampil', () async {
    final api = FakeApi((request) async {
      if (request.url.path == '/api/weather/') {
        return jsonResponse({'detail': 'Open-Meteo down'}, 503);
      }
      return jsonResponse(pageJson([taskJson()]));
    });
    final controller = CareController(service: api.service, today: _today);

    await controller.init();

    expect(controller.weatherStatus, WeatherStatus.unavailable);
    expect(controller.weather, isNull);
    expect(controller.tasks, hasLength(1));
    expect(controller.error, isNull);
  });

  test('401 menandai perlu login', () async {
    final api = FakeApi(
      (_) async => jsonResponse({'detail': 'Kredensial tidak diberikan.'}, 401),
    );
    final controller = CareController(service: api.service, today: _today);

    await controller.load();

    expect(controller.needsLogin, isTrue);
    expect(controller.tasks, isEmpty);
    expect(controller.isLoading, isFalse);
  });

  test('setDate(null) memuat semua tanggal, setStatus menambah filter', () async {
    final api = FakeApi((_) async => jsonResponse(pageJson([taskJson()])));
    final controller = CareController(service: api.service, today: _today);

    await controller.setDate(null);
    await controller.setStatus(CareStatusFilter.completed);

    expect(api.requests[0].url.queryParameters, isEmpty);
    expect(api.requests[1].url.queryParameters, {'completed': 'true'});
    expect(controller.date, isNull);
  });

  test('setDate dengan tanggal yang sama tidak memuat ulang', () async {
    final api = FakeApi((_) async => jsonResponse(pageJson([])));
    final controller = CareController(service: api.service, today: _today);

    await controller.setDate(DateTime(2026, 11, 29, 15, 30));

    expect(api.requests, isEmpty);
  });

  test('toggleComplete memperbarui tugas di daftar', () async {
    final api = FakeApi((request) async {
      if (request.method == 'POST') {
        return jsonResponse(taskJson(status: 'completed'));
      }
      return jsonResponse(pageJson([taskJson()]));
    });
    final controller = CareController(service: api.service, today: _today);
    await controller.load();

    final error = await controller.toggleComplete(controller.tasks.single);

    expect(error, isNull);
    expect(controller.tasks.single.isCompleted, isTrue);
    expect(controller.isBusy(1), isFalse);
  });

  test('menyelesaikan tugas pada filter Belum selesai menghapusnya dari daftar', () async {
    final api = FakeApi((request) async {
      if (request.method == 'POST') {
        return jsonResponse(taskJson(status: 'completed'));
      }
      return jsonResponse(pageJson([taskJson()]));
    });
    final controller = CareController(service: api.service, today: _today);
    await controller.setStatus(CareStatusFilter.pending);

    await controller.toggleComplete(controller.tasks.single);

    expect(controller.tasks, isEmpty);
    expect(controller.total, 0);
  });

  test('toggleComplete gagal mengembalikan pesan dan daftar tidak berubah', () async {
    final api = FakeApi((request) async {
      if (request.method == 'POST') {
        return jsonResponse({'detail': 'Tidak ditemukan.'}, 404);
      }
      return jsonResponse(pageJson([taskJson()]));
    });
    final controller = CareController(service: api.service, today: _today);
    await controller.load();

    final error = await controller.toggleComplete(controller.tasks.single);

    expect(error, 'Tidak ditemukan.');
    expect(controller.tasks.single.isCompleted, isFalse);
  });

  test('delete menghapus tugas dari daftar', () async {
    final api = FakeApi((request) async {
      if (request.method == 'DELETE') return jsonResponse({}, 204);
      return jsonResponse(pageJson([taskJson(), taskJson(id: 2)]));
    });
    final controller = CareController(service: api.service, today: _today);
    await controller.load();

    final error = await controller.delete(controller.tasks.first);

    expect(error, isNull);
    expect(controller.tasks.map((t) => t.id), [2]);
    expect(controller.total, 1);
  });

  test('loadMore menambahkan halaman berikutnya', () async {
    final api = FakeApi((request) async {
      final page = request.url.queryParameters['page'];
      return page == '2'
          ? jsonResponse(pageJson([taskJson(id: 2)]))
          : jsonResponse(pageJson([taskJson()], next: true));
    });
    final controller = CareController(service: api.service, today: _today);
    await controller.load();
    expect(controller.hasNext, isTrue);

    await controller.loadMore();

    expect(controller.tasks.map((t) => t.id), [1, 2]);
    expect(controller.hasNext, isFalse);
  });

  test('refresh yang gagal mempertahankan daftar lama', () async {
    var fail = false;
    final api = FakeApi((_) async => fail
        ? jsonResponse({'detail': 'Server error'}, 500)
        : jsonResponse(pageJson([taskJson()])));
    final controller = CareController(service: api.service, today: _today);
    await controller.load();

    fail = true;
    await controller.load(refresh: true);

    expect(controller.tasks, hasLength(1));
    expect(controller.error, 'Server error');
  });
}
