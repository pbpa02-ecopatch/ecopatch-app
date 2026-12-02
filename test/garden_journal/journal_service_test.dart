import 'dart:convert';
import 'package:flutter_test/flutter_test.dart';

import 'journal_test_helpers.dart';

void main() {
  test('fetchBooks membaca daftar buku tanaman dari endpoint books', () async {
    final api = FakeJournalApi((_) async => jsonResponse({
          'status': 'success',
          'total_books': 1,
          'books': [journalBookJson()],
        }));

    final books = await api.service.fetchBooks(sort: 'oldest');

    expect(api.requests.single.url.queryParameters, {'sort': 'oldest'});
    expect(books.length, 1);
    expect(books.first.plantName, 'Monstera Deliciosa');
    expect(books.first.totalEntries, 3);
    expect(books.first.latestCondition, 'healthy');
  });

  test('fetchEntries mengirim parameter query plant_name dan sort', () async {
    final api = FakeJournalApi((_) async => jsonResponse({
          'count': 1,
          'results': [journalEntryJson()],
        }));

    final entries = await api.service.fetchEntries(
      plantName: 'Monstera',
      sort: 'oldest',
    );

    final req = api.requests.single;
    expect(req.url.queryParameters, {
      'plant_name': 'Monstera',
      'sort': 'oldest',
    });
    expect(entries.single.title, 'Daun baru mulai merekah');
    expect(entries.single.plantHeight, 24.5);
  });

  test('createEntry mengirim JSON yang benar', () async {
    final api = FakeJournalApi((_) async => jsonResponse(journalEntryJson(id: 42), 201));

    final entry = await api.service.createEntry(
      plantName: 'Tomat Ceri',
      date: DateTime(2026, 11, 25),
      title: 'Bunga pertama muncul',
      notes: 'Bunga kuning cerah sudah mekar.',
      plantCondition: 'flowering',
      plantHeight: 30.0,
      ecopatchName: 'Teras Depan',
      coverPattern: 'flowers',
    );

    final req = api.requests.single;
    expect(req.method, 'POST');
    final body = jsonDecode(req.body) as Map<String, dynamic>;
    expect(body['plant_name'], 'Tomat Ceri');
    expect(body['date'], '2026-11-25');
    expect(body['title'], 'Bunga pertama muncul');
    expect(body['plant_condition'], 'flowering');
    expect(body['plant_height'], '30.0');
    expect(entry.id, 42);
  });

  test('deleteEntry mengirim request DELETE ke endpoint id', () async {
    final api = FakeJournalApi((_) async => jsonResponse({}, 204));

    await api.service.deleteEntry(10);

    final req = api.requests.single;
    expect(req.method, 'DELETE');
    expect(req.url.path, contains('10/'));
  });
}
