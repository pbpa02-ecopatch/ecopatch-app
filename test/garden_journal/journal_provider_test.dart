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
}
