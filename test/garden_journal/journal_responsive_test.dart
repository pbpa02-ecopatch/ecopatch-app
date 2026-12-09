import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:ecopatch_app/garden_journal/models/garden_journal_book.dart';
import 'package:ecopatch_app/garden_journal/providers/journal_provider.dart';
import 'package:ecopatch_app/garden_journal/widgets/book_cover_tile.dart';
import 'package:ecopatch_app/garden_journal/widgets/journal_hero_banner.dart';
import 'package:ecopatch_app/garden_journal/widgets/journal_stats_pills.dart';
import 'package:ecopatch_app/garden_journal/widgets/journal_week_calendar.dart';
import 'journal_test_helpers.dart';

void main() {
  testWidgets(
    'Komponen Garden Journal tidak overflow pada layar 240x585',
    (tester) async {
      tester.view.physicalSize = const Size(240, 585);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      final api = FakeJournalApi((request) async {
        if (request.url.path.contains('books/')) {
          return jsonResponse({
            'status': 'success',
            'total_books': 2,
            'books': [
              journalBookJson(plantName: 'Bunga Kenop (Gomphrena)', date: '2026-10-29'),
              journalBookJson(plantName: 'Kangkung', date: '2026-12-09'),
            ],
            'user_plants': [
              {'plant_name': 'Kangkung', 'ecopatch_name': 'SMAN 1 SUKATANI'},
            ],
          });
        }
        return jsonResponse({
          'count': 2,
          'results': [
            journalEntryJson(id: 1, plantName: 'Kangkung', date: '2026-12-09'),
            journalEntryJson(
              id: 2,
              plantName: 'Bunga Kenop (Gomphrena)',
              date: '2026-10-29',
            ),
          ],
        });
      });

      final provider = JournalProvider(service: api.service);
      await provider.loadData();

      const sampleBook = GardenJournalBook(
        plantName: 'Bunga Kenop (Gomphrena)',
        ecopatchName: 'SMAN 1 SUKATANI',
        totalEntries: 4,
        latestCondition: 'ready_to_harvest',
        latestConditionDisplay: 'Ready to Harvest',
        latestDate: '2026-10-29',
        coverPattern: 'dots',
        coverColor: '',
      );

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: SingleChildScrollView(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  JournalHeroBanner(
                    provider: provider,
                    onCreateTap: () {},
                    onOpenMyEcoPatch: () {},
                  ),
                  const SizedBox(height: 16),
                  const JournalStatsPills(
                    totalBooks: 7,
                    totalEntries: 10,
                    daysWritten: 4,
                  ),
                  const SizedBox(height: 12),
                  JournalWeekCalendar(days: provider.last7Days),
                  const SizedBox(height: 16),
                  Center(
                    child: SizedBox(
                      width: 168,
                      height: 168 / 0.64,
                      child: BookCoverTile(book: sampleBook, onTap: () {}),
                    ),
                  ),
                  const SizedBox(height: 16),
                  // Uji juga lebar kartu sempit (< 155px)
                  Center(
                    child: SizedBox(
                      width: 135,
                      height: 135 / 0.64,
                      child: BookCoverTile(book: sampleBook, onTap: () {}),
                    ),
                  ),
                  const SizedBox(height: 16),
                  Center(
                    child: SizedBox(
                      width: 168,
                      height: 168 / 0.64,
                      child: AddBookCoverTile(onTap: () {}),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      );

      await tester.pump();
      expect(tester.takeException(), isNull);
    },
  );
}
