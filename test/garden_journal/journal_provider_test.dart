import 'package:flutter_test/flutter_test.dart';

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
            journalBookJson(plantName: 'Monstera'),
            journalBookJson(plantName: 'Tomat Ceri'),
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

    // Search query filter
    provider.setSearchQuery('Tomat');
    expect(provider.filteredEntries.length, 1);
    expect(provider.filteredEntries.first.plantName, 'Tomat Ceri');

    // Reset filter
    provider.resetFilters();
    expect(provider.filteredEntries.length, 3);
  });
}
