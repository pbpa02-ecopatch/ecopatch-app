import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';

import 'package:ecopatch_app/core/api_client.dart';
import 'package:ecopatch_app/smart_care/models/care_task_options.dart';

import 'care_test_helpers.dart';

void main() {
  test('fetchTasks mengirim token, tanggal, dan filter status', () async {
    final api = FakeApi((_) async => jsonResponse(pageJson([taskJson()])));

    final page = await api.service.fetchTasks(
      date: DateTime(2026, 11, 9),
      status: CareStatusFilter.pending,
    );

    final request = api.requests.single;
    expect(request.url.path, '/api/care-tasks/');
    expect(request.url.queryParameters, {
      'date': '2026-11-09',
      'completed': 'false',
    });
    expect(request.headers['Authorization'], 'Token abc');
    expect(page.results.single.plantName, 'Cabai rawit');
    expect(page.hasNext, isFalse);
  });

  test('fetchTasks tanpa filter tidak mengirim query dan membaca halaman 2', () async {
    final api = FakeApi(
      (_) async => jsonResponse(pageJson([taskJson()], next: true)),
    );

    final page = await api.service.fetchTasks(page: 2);

    expect(api.requests.single.url.queryParameters, {'page': '2'});
    expect(page.hasNext, isTrue);
  });

  test('createTask mengirim body JSON sesuai field API', () async {
    final api = FakeApi((_) async => jsonResponse(taskJson(id: 7), 201));

    final task = await api.service.createTask(
      plantName: '  Selada ',
      taskType: 'fertilizing',
      dueDate: DateTime(2026, 12, 1),
      isOutdoor: false,
      notes: ' pupuk cair ',
    );

    final request = api.requests.single;
    expect(request.method, 'POST');
    expect(request.url.path, '/api/care-tasks/');
    expect(jsonDecode(request.body), {
      'plant_name': 'Selada',
      'task_type': 'fertilizing',
      'due_date': '2026-12-01',
      'is_outdoor': false,
      'notes': 'pupuk cair',
    });
    expect(task.id, 7);
  });

  test('updateTask memakai PATCH ke detail tugas', () async {
    final api = FakeApi((_) async => jsonResponse(taskJson(id: 3)));

    await api.service.updateTask(
      3,
      plantName: 'Mint',
      taskType: 'pruning',
      dueDate: DateTime(2026, 11, 30),
      isOutdoor: true,
    );

    expect(api.requests.single.method, 'PATCH');
    expect(api.requests.single.url.path, '/api/care-tasks/3/');
  });

  test('completeTask dan undoTask memanggil sub-URL aksi', () async {
    final api = FakeApi(
      (request) async => jsonResponse(taskJson(
        id: 4,
        status: request.url.path.endsWith('/complete/') ? 'completed' : 'pending',
      )),
    );

    final done = await api.service.completeTask(4);
    final undone = await api.service.undoTask(4);

    expect(api.requests[0].method, 'POST');
    expect(api.requests[0].url.path, '/api/care-tasks/4/complete/');
    expect(api.requests[1].url.path, '/api/care-tasks/4/undo/');
    expect(done.isCompleted, isTrue);
    expect(undone.isCompleted, isFalse);
  });

  test('deleteTask memanggil DELETE', () async {
    final api = FakeApi((_) async => jsonResponse({}, 204));

    await api.service.deleteTask(9);

    expect(api.requests.single.method, 'DELETE');
    expect(api.requests.single.url.path, '/api/care-tasks/9/');
  });

  test('fetchWeather membaca cuaca, saran, dan prakiraan harian', () async {
    final api = FakeApi((_) async => jsonResponse(weatherJson()));

    final forecast = await api.service.fetchWeather(city: 'Depok');

    expect(api.requests.single.url.path, '/api/weather/');
    expect(api.requests.single.url.queryParameters, {'city': 'Depok'});
    expect(forecast.city, 'Depok');
    expect(forecast.today.rainProbability, 80);
    expect(forecast.advice.title, 'Hujan cukup deras');
    expect(forecast.daily.single.tempMax, 31);
  });

  test('fetchWeather tanpa daily atau today tidak error', () async {
    final api = FakeApi((_) async => jsonResponse({'city': 'Depok'}));

    final forecast = await api.service.fetchWeather();

    expect(forecast.daily, isEmpty);
    expect(forecast.today.temperature, 0);
    expect(api.requests.single.url.queryParameters, isEmpty);
  });

  test('error 400 membawa pesan per field', () async {
    final api = FakeApi((_) async => jsonResponse({
          'plant_name': ['Nama tanaman wajib diisi.'],
        }, 400));

    await expectLater(
      api.service.createTask(
        plantName: '',
        taskType: 'watering',
        dueDate: DateTime(2026, 11, 29),
        isOutdoor: true,
      ),
      throwsA(
        isA<ApiException>()
            .having((e) => e.statusCode, 'statusCode', 400)
            .having((e) => e.fields['plant_name'], 'fields',
                ['Nama tanaman wajib diisi.']),
      ),
    );
  });

  test('weather 503 dilempar sebagai ApiException', () async {
    final api = FakeApi(
      (_) async => jsonResponse({'detail': 'Cuaca tidak tersedia.'}, 503),
    );

    await expectLater(
      api.service.fetchWeather(),
      throwsA(isA<ApiException>().having((e) => e.statusCode, 'status', 503)),
    );
  });
}
