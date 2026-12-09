import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:ecopatch_app/garden_journal/models/garden_journal_entry.dart';
import 'package:ecopatch_app/garden_journal/providers/journal_provider.dart';
import 'package:ecopatch_app/garden_journal/screens/journal_detail_page.dart';
import 'package:ecopatch_app/garden_journal/screens/journal_form_page.dart';
import 'package:ecopatch_app/garden_journal/screens/plant_book_screen.dart';
import 'package:ecopatch_app/garden_journal/widgets/cover_picker_sheet.dart';
import 'package:ecopatch_app/garden_journal/widgets/height_chart.dart';
import 'journal_test_helpers.dart';

Future<JournalProvider> _buildLoadedProvider() async {
  final api = FakeJournalApi((request) async {
    if (request.url.path.contains('books/')) {
      return jsonResponse({
        'status': 'success',
        'total_books': 1,
        'books': [
          journalBookJson(
            plantName: 'Tomat Ceri',
            ecopatchName: 'Teras',
            date: '2026-12-05',
            totalEntries: 2,
          ),
        ],
        'user_plants': [
          {
            'plant_name': 'Tomat Ceri',
            'ecopatch_name': 'Teras',
            'status': 'growing',
          },
          {
            'plant_name': 'Tomat Ceri',
            'ecopatch_name': 'Balkon',
            'status': 'growing',
          },
        ],
        'ecopatch_names': ['Teras', 'Balkon'],
      });
    }
    return jsonResponse({
      'count': 2,
      'results': [
        journalEntryJson(
          id: 1,
          plantName: 'Tomat Ceri',
          ecopatchName: 'Teras',
          date: '2026-12-01',
          title: 'Hari Pertama',
          height: 12.0,
        ),
        journalEntryJson(
          id: 2,
          plantName: 'Tomat Ceri',
          ecopatchName: 'Teras',
          date: '2026-12-05',
          title: 'Mulai Tumbuh',
          height: 18.5,
        ),
      ],
    });
  });

  final provider = JournalProvider(service: api.service);
  await provider.loadData();
  return provider;
}

void main() {
  testWidgets('JournalFormPage menampilkan alur 2 tahap saat buat baru',
      (tester) async {
    final provider = await _buildLoadedProvider();

    await tester.pumpWidget(
      MaterialApp(
        home: JournalFormPage(provider: provider),
      ),
    );
    await tester.pump();

    expect(find.text('Tulis Jurnal Baru'), findsOneWidget);
    expect(find.text('1. Setup Buku & Kebun'), findsOneWidget);
    expect(find.text('2. Lembar Catatan'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('JournalFormPage langsung ke form catatan saat mode edit',
      (tester) async {
    final provider = await _buildLoadedProvider();
    final existing = provider.allEntries.first;

    await tester.pumpWidget(
      MaterialApp(
        home: JournalFormPage(
          provider: provider,
          existingEntry: existing,
        ),
      ),
    );
    await tester.pump();

    expect(find.text('Edit Catatan Jurnal'), findsOneWidget);
    expect(find.text('1. Setup Buku & Kebun'), findsNothing);
    expect(find.text('Hari Pertama'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('PlantBookScreen menampilkan catatan dan HeightChart',
      (tester) async {
    final provider = await _buildLoadedProvider();

    await tester.pumpWidget(
      MaterialApp(
        home: PlantBookScreen(
          plantName: 'Tomat Ceri',
          ecopatchName: 'Teras',
          provider: provider,
        ),
      ),
    );
    await tester.pump();

    expect(find.text('Tomat Ceri'), findsWidgets);
    expect(find.byType(HeightChart), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('JournalDetailPage menampilkan detail dan dialog konfirmasi hapus',
      (tester) async {
    final provider = await _buildLoadedProvider();
    final entry = GardenJournalEntry(
      id: 2,
      ecopatchName: 'Teras',
      plantName: 'Tomat Ceri',
      date: DateTime(2026, 12, 5),
      title: 'Mulai Tumbuh',
      notes: 'Tinggi bertambah 6.5 cm',
      plantCondition: 'healthy',
      plantConditionDisplay: 'Healthy',
      plantHeight: 18.5,
      coverPattern: 'flowers',
      coverPatternDisplay: 'Flowers',
      coverColor: '',
    );

    await tester.pumpWidget(
      MaterialApp(
        home: JournalDetailPage(entry: entry, provider: provider),
      ),
    );
    await tester.pump();

    expect(find.text('Mulai Tumbuh'), findsWidgets);
    expect(find.text('Tinggi bertambah 6.5 cm'), findsOneWidget);

    await tester.tap(find.byTooltip('Hapus Catatan'));
    await tester.pumpAndSettle();
    expect(find.text('Hapus Catatan?'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('CoverPickerSheet menampilkan tab Motif dan Warna Polos',
      (tester) async {
    await tester.pumpWidget(
      const MaterialApp(
        home: Scaffold(
          body: CoverPickerSheet(
            initialPattern: 'flowers',
            initialColor: '',
          ),
        ),
      ),
    );
    await tester.pump();

    expect(find.text('Motif'), findsOneWidget);
    expect(find.text('Warna polos'), findsOneWidget);

    await tester.tap(find.text('Warna polos'));
    await tester.pumpAndSettle();
    expect(find.text('WARNA KUSTOM'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
