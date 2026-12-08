import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';

import 'package:ecopatch_app/garden_journal/models/journal_image.dart';
import 'package:ecopatch_app/garden_journal/providers/journal_provider.dart';
import 'journal_test_helpers.dart';

void main() {
  test('JournalProvider memuat data dan menghitung statistik dengan benar', () async {
    final api = FakeJournalApi((request) async {
      if (request.url.path.contains('books/')) {
        return jsonResponse({
          'status': 'success',
          'total_books': 2,
          'books': [
            journalBookJson(plantName: 'Monstera', date: '2026-11-22'),
            journalBookJson(plantName: 'Tomat Ceri', date: '2026-11-20'),
          ],
        });
      } else {
        return jsonResponse({
          'count': 3,
          'results': [
            journalEntryJson(id: 1, plantName: 'Monstera', date: '2026-11-20'),
            journalEntryJson(id: 2, plantName: 'Monstera', date: '2026-11-22'),
            journalEntryJson(id: 3, plantName: 'Tomat Ceri', date: '2026-11-22'),
          ],
        });
      }
    });

    final provider = JournalProvider(service: api.service);
    await provider.loadData();

    expect(provider.isLoading, isFalse);
    expect(provider.totalBooks, 2);
    expect(provider.totalEntries, 3);
    // 2 tanggal unik: 2026-11-20 dan 2026-11-22
    expect(provider.daysWrittenCount, 2);
    expect(provider.last7Days.length, 7);

    // Filter per tanaman
    final monsteraEntries = provider.getEntriesForPlant('Monstera');
    expect(monsteraEntries.length, 2);

    // Sorting rak buku (newest vs oldest vs z_a)
    expect(provider.filteredBooks.first.plantName, 'Monstera');
    provider.setSort('oldest');
    expect(provider.filteredBooks.first.plantName, 'Tomat Ceri');
    provider.setSort('z_a');
    expect(provider.filteredBooks.first.plantName, 'Tomat Ceri');
    provider.setSort('a_z');
    expect(provider.filteredBooks.first.plantName, 'Monstera');

    // Search query filter
    provider.setSearchQuery('Tomat');
    expect(provider.filteredEntries.length, 1);
    expect(provider.filteredEntries.first.plantName, 'Tomat Ceri');
    expect(provider.filteredBooks.length, 1);

    // Reset filter
    provider.resetFilters();
    expect(provider.filteredEntries.length, 3);
    expect(provider.selectedSort, 'newest');
  });

  test('JournalImage memvalidasi ukuran maksimal 5 MB dan format foto', () {
    final validJpeg = JournalImage(
      bytes: Uint8List.fromList([0xFF, 0xD8, 0xFF, 0xE0, 0x00]),
      filename: 'foto.HEIC',
    );
    expect(validJpeg.error, isNull);
    expect(validJpeg.contentType, 'image/jpeg');
    expect(validJpeg.uploadFilename, 'foto.jpg');

    final invalidType = JournalImage(
      bytes: Uint8List.fromList([0x25, 0x50, 0x44, 0x46]), // %PDF
      filename: 'doc.pdf',
    );
    expect(invalidType.error, isNotNull);

    final oversized = JournalImage(
      bytes: Uint8List(JournalImage.maxBytes + 1),
      filename: 'big.jpg',
    );
    expect(oversized.error, 'Ukuran foto maksimal 5 MB.');

    expect(
      JournalImage.resolveUrl('/media/journal_photos/a.jpg'),
      startsWith('http'),
    );
  });

  test('canWriteJournal bernilai false saat belum punya EcoPatch/tanaman', () async {
    final api = FakeJournalApi((request) async {
      if (request.url.path.contains('books/')) {
        return jsonResponse({
          'status': 'success',
          'total_books': 0,
          'books': [],
          'has_ecopatch': false,
          'has_user_plants': false,
          'has_planned_plants': false,
          'user_plants': [],
        });
      }
      return jsonResponse({'count': 0, 'results': []});
    });

    final provider = JournalProvider(service: api.service);
    await provider.loadData();

    expect(provider.hasEcoPatch, isFalse);
    expect(provider.hasUserPlants, isFalse);
    expect(provider.hasPlannedPlants, isFalse);
    expect(provider.userPlants, isEmpty);
    expect(provider.canWriteJournal, isFalse);
  });

  test('canWriteJournal bernilai true dan mendeteksi tanaman planned', () async {
    final api = FakeJournalApi((request) async {
      if (request.url.path.contains('books/')) {
        return jsonResponse({
          'status': 'success',
          'total_books': 0,
          'books': [],
          'has_ecopatch': true,
          'has_user_plants': true,
          'has_planned_plants': true,
          'user_plants': [
            {
              'plant_name': 'Belimbing Wuluh',
              'ecopatch_id': 1,
              'ecopatch_name': 'Teras',
              'status': 'planned',
            },
          ],
        });
      }
      return jsonResponse({'count': 0, 'results': []});
    });

    final provider = JournalProvider(service: api.service);
    await provider.loadData();

    expect(provider.hasEcoPatch, isTrue);
    expect(provider.hasUserPlants, isTrue);
    expect(provider.hasPlannedPlants, isTrue);
    expect(provider.canWriteJournal, isTrue);
    expect(provider.userPlants.length, 1);
    expect(provider.userPlants.first.plantName, 'Belimbing Wuluh');
  });

  test('Filter EcoPatch, Foto (Ada Foto / Tanpa Foto), dan resetFilters bekerja', () async {
    final api = FakeJournalApi((request) async {
      if (request.url.path.contains('books/')) {
        return jsonResponse({
          'status': 'success',
          'total_books': 2,
          'books': [
            {
              ...journalBookJson(plantName: 'Monstera', date: '2026-11-22'),
              'ecopatch_name': 'Balkon',
              'image_url': '/media/a.jpg',
            },
            {
              ...journalBookJson(plantName: 'Tomat Ceri', date: '2026-11-20'),
              'ecopatch_name': 'Teras',
              'image_url': null,
            },
          ],
          'has_ecopatch': true,
          'has_user_plants': true,
        });
      }
      return jsonResponse({
        'count': 2,
        'results': [
          {
            ...journalEntryJson(id: 1, plantName: 'Monstera', date: '2026-11-22'),
            'ecopatch_name': 'Balkon',
            'image': '/media/a.jpg',
          },
          {
            ...journalEntryJson(id: 2, plantName: 'Tomat Ceri', date: '2026-11-20'),
            'ecopatch_name': 'Teras',
            'image': null,
          },
        ],
      });
    });

    final provider = JournalProvider(service: api.service);
    await provider.loadData();

    expect(provider.availableEcopatches, ['Balkon', 'Teras']);
    expect(provider.hasActiveFilters, isFalse);

    provider.setEcopatch('Teras');
    expect(provider.hasActiveFilters, isTrue);
    expect(provider.filteredBooks.map((b) => b.plantName), ['Tomat Ceri']);
    expect(provider.filteredEntries.map((e) => e.plantName), ['Tomat Ceri']);

    provider.setEcopatch(null);
    provider.setPhotoFilter('with_photo');
    expect(provider.filteredBooks.map((b) => b.plantName), ['Monstera']);
    expect(provider.filteredEntries.map((e) => e.plantName), ['Monstera']);

    provider.setPhotoFilter('without_photo');
    expect(provider.filteredBooks.map((b) => b.plantName), ['Tomat Ceri']);
    expect(provider.filteredEntries.map((e) => e.plantName), ['Tomat Ceri']);

    provider.resetFilters();
    expect(provider.hasActiveFilters, isFalse);
    expect(provider.filteredBooks.length, 2);
  });

  test('Fallback EcoPatchService memuat semua tanaman saat books/ belum mengembalikan user_plants', () async {
    final api = FakeJournalApi((request) async {
      final path = request.url.path;
      if (path.contains('books/')) {
        return jsonResponse({
          'status': 'success',
          'total_books': 0,
          'books': [],
        });
      }
      if (path.endsWith('/ecopatches/')) {
        return jsonResponse({
          'count': 1,
          'results': [
            {
              'id': 10,
              'name': 'kakaka',
              'space_type': 'balcony',
              'sunlight': 'full',
              'city': 'Jakarta',
              'goal': '',
            },
          ],
        });
      }
      if (path.endsWith('/ecopatches/10/plants/')) {
        return jsonResponse({
          'count': 2,
          'results': [
            {'id': 1, 'plant_name': 'Belimbing Wuluh', 'quantity': 1, 'status': 'planned'},
            {'id': 2, 'plant_name': 'Bayam Hijau', 'quantity': 2, 'status': 'planted'},
          ],
        });
      }
      return jsonResponse({'count': 0, 'results': []});
    });

    final provider = JournalProvider(service: api.service);
    await provider.loadData();

    expect(provider.hasEcoPatch, isTrue);
    expect(provider.hasUserPlants, isTrue);
    expect(provider.hasPlannedPlants, isTrue);
    expect(provider.canWriteJournal, isTrue);
    expect(provider.userPlants.map((p) => p.plantName).toList(), [
      'Belimbing Wuluh',
      'Bayam Hijau',
    ]);
  });

  test('Tanaman sama di EcoPatch berbeda menghasilkan buku terpisah', () async {
    final api = FakeJournalApi((request) async {
      if (request.url.path.contains('books/')) {
        return jsonResponse({
          'status': 'success',
          'total_books': 2,
          'books': [
            {
              ...journalBookJson(plantName: 'Cabe', date: '2026-12-08'),
              'ecopatch_name': 'Teras',
            },
            {
              ...journalBookJson(plantName: 'Cabe', date: '2026-12-09'),
              'ecopatch_name': 'Balkon',
            },
          ],
          'has_ecopatch': true,
          'has_user_plants': true,
        });
      }
      return jsonResponse({
        'count': 1,
        'results': [
          {
            ...journalEntryJson(id: 1, plantName: 'Cabe', date: '2026-12-08'),
            'ecopatch_name': 'Teras',
          },
        ],
      });
    });

    final provider = JournalProvider(service: api.service);
    await provider.loadData();

    expect(provider.books.length, 2);
    expect(provider.getEntriesForPlant('Cabe', ecopatchName: 'Teras').length, 1);
    expect(provider.getEntriesForPlant('Cabe', ecopatchName: 'Balkon'), isEmpty);
  });
}
