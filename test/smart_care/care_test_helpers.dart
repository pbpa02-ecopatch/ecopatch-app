import 'dart:convert';

import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

import 'package:ecopatch_app/core/api_client.dart';
import 'package:ecopatch_app/smart_care/services/care_service.dart';

Map<String, dynamic> taskJson({
  int id = 1,
  String plant = 'Cabai rawit',
  String type = 'watering',
  String typeDisplay = 'Penyiraman',
  String due = '2026-11-29',
  String status = 'pending',
  bool overdue = false,
  String notes = '',
}) =>
    {
      'id': id,
      'patch_plant': 3,
      'plant_name': plant,
      'patch_name': 'Balkon',
      'task_type': type,
      'task_type_display': typeDisplay,
      'due_date': due,
      'notes': notes,
      'is_outdoor': true,
      'status': status,
      'status_display': status == 'completed' ? 'Selesai' : 'Belum selesai',
      'source': 'manual',
      'completed_at': status == 'completed' ? '2026-11-29T08:00:00Z' : null,
      'created_at': '2026-11-28T08:00:00Z',
      'is_overdue': overdue,
    };

Map<String, dynamic> pageJson(List<Map<String, dynamic>> tasks,
        {bool next = false}) =>
    {
      'count': tasks.length,
      'next': next ? 'http://x/api/care-tasks/?page=2' : null,
      'previous': null,
      'results': tasks,
    };

/// Bentuk asli `weather_payload()` di repo Django (`smart_care/weather.py`).
Map<String, dynamic> weatherJson() => {
      'available': true,
      'city': 'Depok',
      'condition': 'Hujan',
      'temperature': 29,
      'humidity': 78,
      'precipitation': 1.2,
      'rain_probability': 80,
      'rain_mm': 8.0,
      'temperature_max': 31,
      'ambient': 'rain',
      'recommendation': {
        'tone': 'rain',
        'pill': 'Hujan cukup deras',
        'message': 'Sekitar 8 mm hari ini. Tanaman outdoor mungkin tidak perlu disiram.',
      },
      'hints': {'watering': 'Cek tanah dulu.'},
      'daily': [
        {
          'date': '2026-11-29',
          'rain_probability': 80,
          'rain_mm': 8.0,
          'temperature_max': 31,
          'rainy': true,
          'outlook': {'sky': 'rain', 'label': 'Hujan', 'icon': 'rain'},
          'recommendation': {'tone': 'rain', 'pill': 'Hujan', 'message': ''},
          'hints': {},
        },
      ],
    };

List<Map<String, dynamic>> plantsJson() => [
      {'id': 3, 'name': 'Cabai', 'place': 'Balkon', 'is_outdoor': true},
      {'id': 4, 'name': 'Mint', 'place': 'Kamar', 'is_outdoor': false},
    ];

http.Response jsonResponse(Object body, [int status = 200]) => http.Response(
      jsonEncode(body),
      status,
      headers: {'content-type': 'application/json'},
    );

/// Membuat [CareService] dengan klien palsu dan merekam request-nya.
class FakeApi {
  FakeApi(Future<http.Response> Function(http.Request request) handler)
      : requests = [] {
    service = CareService(
      client: ApiClient(
        baseUrl: 'http://x/api',
        token: 'abc',
        client: MockClient((request) {
          requests.add(request);
          return handler(request);
        }),
      ),
    );
  }

  late final CareService service;
  final List<http.Request> requests;
}
