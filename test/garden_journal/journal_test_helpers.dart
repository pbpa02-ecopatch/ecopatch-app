import 'dart:convert';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

import 'package:ecopatch_app/core/api_client.dart';
import 'package:ecopatch_app/garden_journal/services/journal_service.dart';

Map<String, dynamic> journalEntryJson({
  int id = 1,
  String plantName = 'Monstera Deliciosa',
  String ecopatchName = 'Balkon Timur',
  String date = '2026-11-20',
  String title = 'Daun baru mulai merekah',
  String notes = 'Tumbuh sehat dan segar.',
  String condition = 'healthy',
  String conditionDisplay = 'Healthy',
  double height = 24.5,
  String coverPattern = 'flowers',
  String coverColor = '',
  String? image,
}) =>
    {
      'id': id,
      'username': 'azizah',
      'ecopatch': 1,
      'ecopatch_name': ecopatchName,
      'plant_name': plantName,
      'date': date,
      'title': title,
      'notes': notes,
      'plant_condition': condition,
      'plant_condition_display': conditionDisplay,
      'plant_height': height,
      'cover_pattern': coverPattern,
      'cover_pattern_display': 'Flowers',
      'cover_color': coverColor,
      'image': image,
      'badge_color': 'success',
      'created_at': '2026-11-20T08:00:00Z',
      'updated_at': '2026-11-20T08:00:00Z',
    };

Map<String, dynamic> journalBookJson({
  String plantName = 'Monstera Deliciosa',
  int totalEntries = 3,
  String condition = 'healthy',
  String conditionDisplay = 'Healthy',
  String date = '2026-11-20',
  double height = 24.5,
  String ecopatchName = 'Balkon Timur',
  String coverPattern = 'flowers',
  String coverColor = '',
  String? imageUrl,
}) =>
    {
      'plant_name': plantName,
      'total_entries': totalEntries,
      'latest_condition': condition,
      'latest_condition_display': conditionDisplay,
      'latest_date': date,
      'latest_height': height,
      'ecopatch_name': ecopatchName,
      'cover_pattern': coverPattern,
      'cover_color': coverColor,
      'image_url': imageUrl,
    };

http.Response jsonResponse(Object data, [int status = 200]) => http.Response(
      jsonEncode(data),
      status,
      headers: {'content-type': 'application/json; charset=utf-8'},
    );

class FakeJournalApi {
  FakeJournalApi(this.handler) {
    client = MockClient((request) async {
      requests.add(request);
      return handler(request);
    });
    service = JournalService(
      client: ApiClient(
        client: client,
        baseUrl: 'https://salwa-alifia-eco-patch.pws.cs.ui.ac.id/api',
        token: 'test_token',
      ),
    );
  }

  final Future<http.Response> Function(http.Request request) handler;
  final List<http.Request> requests = [];
  late final MockClient client;
  late final JournalService service;
}
