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
      'plant_name': plant,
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

Map<String, dynamic> weatherJson() => {
      'city': 'Depok',
      'today': {
        'temperature': 29,
        'humidity': 78,
        'rain_probability': 80,
        'precipitation': 8.0,
      },
      'advice': {
        'title': 'Hujan cukup deras',
        'message': 'Tanaman outdoor mungkin tidak perlu disiram.',
      },
      'daily': [
        {
          'date': '2026-11-29',
          'temp_max': 31,
          'temp_min': 24,
          'rain_probability': 80,
        },
      ],
    };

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
