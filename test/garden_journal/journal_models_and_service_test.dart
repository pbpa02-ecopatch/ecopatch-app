import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;

import 'package:ecopatch_app/garden_journal/models/garden_journal_book.dart';
import 'package:ecopatch_app/garden_journal/models/garden_journal_entry.dart';
import 'package:ecopatch_app/garden_journal/models/garden_journal_options.dart';
import 'package:ecopatch_app/garden_journal/providers/journal_provider.dart';
import 'journal_test_helpers.dart';

void main() {
  group('Model Garden Journal', () {
    test('GardenJournalEntry fromJson dan toJson memetakan field dengan benar',
        () {
      final entry = GardenJournalEntry.fromJson({
        'id': 42,
        'username': 'azizah',
        'ecopatch': 5,
        'ecopatch_name': 'Teras Rumah',
        'plant_name': 'Tomat Ceri',
        'date': '2026-12-01',
        'title': 'Mulai berbuah',
        'notes': 'Muncul 3 buah kecil',
        'plant_condition': 'fruiting',
        'plant_condition_display': 'Berbuah',
        'plant_height': 24.5,
        'cover_pattern': 'solid',
        'cover_pattern_display': 'Polos',
        'cover_color': '#1f9142',
        'image': 'https://example.com/foto.jpg',
        'created_at': '2026-12-01T08:30:00Z',
        'updated_at': '2026-12-01T09:00:00Z',
      });

      expect(entry.id, 42);
      expect(entry.ecopatchName, 'Teras Rumah');
      expect(entry.plantHeight, 24.5);
      expect(entry.coverColor, '#1f9142');
      expect(entry.date, DateTime(2026, 12, 1));

      final json = entry.toJson();
      expect(json['date'], '2026-12-01');
      expect(json['plant_name'], 'Tomat Ceri');
      expect(json['ecopatch_name'], 'Teras Rumah');
      expect(json['cover_pattern'], 'solid');
      expect(json['cover_color'], '#1f9142');
    });

    test('GardenJournalBook dan opsi kondisi/sampul menangani fallback aman',
        () {
      final book = GardenJournalBook.fromJson({
        'plant_name': 'Cabai Rawit',
        'ecopatch_name': 'Balkon',
        'total_entries': 3,
        'latest_condition': 'flowering',
        'latest_condition_display': 'Berbunga',
        'latest_date': '2026-12-05',
        'cover_pattern': 'leaves',
        'cover_color': '',
      });
      expect(book.plantName, 'Cabai Rawit');
      expect(book.ecopatchName, 'Balkon');
      expect(book.totalEntries, 3);

      expect(PlantConditionOption.fromValue('unknown_val').value, 'healthy');
      expect(PlantConditionOption.fromValue('wilting').label, 'Wilting');
      expect(CoverPatternOption.fromValue('unknown_pattern').value, 'brushes');
      expect(CoverPatternOption.all.length, greaterThanOrEqualTo(12));
    });
  });

  group('JournalService lanjutan', () {
    test('fetchEntries melakukan paginasi hingga next == null', () async {
      var requestedPages = <String>[];
      final api = FakeJournalApi((request) async {
        requestedPages.add(request.url.queryParameters['page'] ?? '1');
        final page = request.url.queryParameters['page'] ?? '1';
        if (page == '1') {
          return jsonResponse({
            'count': 2,
            'next': 'https://example.com/api/journals/?page=2',
            'results': [journalEntryJson(id: 1, plantName: 'Cabai')],
          });
        }
        return jsonResponse({
          'count': 2,
          'next': null,
          'results': [journalEntryJson(id: 2, plantName: 'Tomat')],
        });
      });

      final entries = await api.service.fetchEntries();
      expect(requestedPages, ['1', '2']);
      expect(entries.length, 2);
      expect(entries.map((e) => e.id).toList(), [1, 2]);
    });

    test('fetchEntryDetail, createEntry multipart, dan updateEntry mengirim request sesuai',
        () async {
      String? lastMethod;
      String? lastPath;
      bool sawMultipart = false;

      final api = FakeJournalApi((request) async {
        lastMethod = request.method;
        lastPath = request.url.path;
        final contentType = request.headers['content-type'] ?? '';
        if (contentType.contains('multipart/form-data')) {
          sawMultipart = true;
        }
        if (request.method == 'GET') {
          return jsonResponse(journalEntryJson(id: 7, plantName: 'Basil'));
        }
        if (request.method == 'POST') {
          return jsonResponse(
            journalEntryJson(id: 8, plantName: 'Basil'),
            201,
          );
        }
        final decoded = jsonDecode(request.body) as Map<String, dynamic>;
        return jsonResponse(
          journalEntryJson(id: 8, plantName: decoded['plant_name'] as String),
        );
      });

      final detail = await api.service.fetchEntryDetail(7);
      expect(detail.id, 7);
      expect(lastPath, endsWith('/journals/7/'));

      final created = await api.service.createEntry(
        plantName: 'Basil',
        date: DateTime(2026, 12, 8),
        title: 'Foto hari ke-1',
        notes: 'Daun segar',
        ecopatchName: 'Teras',
        image: Uint8List.fromList([1, 2, 3, 4]),
        imageName: 'basil.jpg',
      );
      expect(created.id, 8);
      expect(sawMultipart, isTrue);

      final updated = await api.service.updateEntry(
        8,
        plantName: 'Basil',
        date: DateTime(2026, 12, 9),
        title: 'Revisi',
        notes: 'Sudah dipangkas',
        plantHeight: 15.0,
      );
      expect(lastMethod, 'PATCH');
      expect(lastPath, endsWith('/journals/8/'));
      expect(updated.plantName, 'Basil');
    });
  });

  group('JournalProvider CRUD & error state', () {
    test('createEntry, updateEntry, deleteEntry, dan bookFor memperbarui state',
        () async {
      var entriesStore = <Map<String, dynamic>>[
        journalEntryJson(
          id: 1,
          plantName: 'Cabai',
          ecopatchName: 'Teras',
          date: '2026-12-01',
        ),
      ];
      var booksStore = <Map<String, dynamic>>[
        journalBookJson(
          plantName: 'Cabai',
          ecopatchName: 'Teras',
          date: '2026-12-01',
          totalEntries: 1,
        ),
      ];

      final api = FakeJournalApi((request) async {
        if (request.url.path.contains('books/')) {
          return jsonResponse({
            'status': 'success',
            'total_books': booksStore.length,
            'books': booksStore,
            'user_plants': [
              {'plant_name': 'Cabai', 'ecopatch_name': 'Teras', 'status': 'growing'},
              {'plant_name': 'Cabai', 'ecopatch_name': 'Balkon', 'status': 'growing'},
            ],
            'ecopatch_names': ['Teras', 'Balkon'],
          });
        }
        if (request.method == 'GET') {
          return jsonResponse({'count': entriesStore.length, 'results': entriesStore});
        }
        if (request.method == 'POST') {
          final created = journalEntryJson(
            id: 2,
            plantName: 'Cabai',
            ecopatchName: 'Balkon',
            date: '2026-12-09',
          );
          entriesStore.add(created);
          booksStore.add(journalBookJson(
            plantName: 'Cabai',
            ecopatchName: 'Balkon',
            date: '2026-12-09',
            totalEntries: 1,
          ));
          return jsonResponse(created, 201);
        }
        if (request.method == 'PATCH') {
          entriesStore[0] = journalEntryJson(
            id: 1,
            plantName: 'Cabai',
            ecopatchName: 'Teras',
            title: 'Judul Baru',
            date: '2026-12-01',
          );
          return jsonResponse(entriesStore[0]);
        }
        if (request.method == 'DELETE') {
          entriesStore.removeWhere((e) => e['id'] == 2);
          booksStore.removeWhere((b) => b['ecopatch_name'] == 'Balkon');
          return http.Response('', 204);
        }
        return jsonResponse({});
      });

      final provider = JournalProvider(service: api.service);
      await provider.loadData();

      expect(
        provider.books.any(
          (b) => b.plantName == 'Cabai' && b.ecopatchName == 'Teras',
        ),
        isTrue,
      );
      expect(
        provider.books.any(
          (b) => b.plantName == 'Cabai' && b.ecopatchName == 'Balkon',
        ),
        isFalse,
      );

      await provider.createEntry(
        plantName: 'Cabai',
        date: DateTime(2026, 12, 9),
        title: 'Cabai Balkon',
        notes: 'Baru tanam',
        ecopatchName: 'Balkon',
      );
      expect(provider.totalBooks, 2);
      expect(
        provider.books.any(
          (b) => b.plantName == 'Cabai' && b.ecopatchName == 'Balkon',
        ),
        isTrue,
      );

      await provider.updateEntry(
        1,
        plantName: 'Cabai',
        date: DateTime(2026, 12, 1),
        title: 'Judul Baru',
        notes: 'Catatan edit',
        ecopatchName: 'Teras',
      );
      expect(
        provider.getEntriesForPlant('Cabai', ecopatchName: 'Teras').first.title,
        'Judul Baru',
      );

      await provider.deleteEntry(2);
      expect(provider.totalBooks, 1);
      expect(
        provider.books.any(
          (b) => b.plantName == 'Cabai' && b.ecopatchName == 'Balkon',
        ),
        isFalse,
      );
    });

    test('loadData mengisi errorMessage ketika server gagal merespons',
        () async {
      final api = FakeJournalApi((request) async {
        return jsonResponse({'detail': 'Server error'}, 500);
      });

      final provider = JournalProvider(service: api.service);
      await provider.loadData();

      expect(provider.isLoading, isFalse);
      expect(provider.errorMessage, isNotNull);
    });
  });
}
