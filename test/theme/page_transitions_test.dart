import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:ecopatch_app/theme/app_theme.dart';

void main() {
  test('tema memasang transisi halaman untuk semua platform', () {
    final builders = AppTheme.light().pageTransitionsTheme.builders;

    for (final platform in TargetPlatform.values) {
      expect(builders[platform], isNotNull, reason: '$platform');
    }
    expect(
      builders[TargetPlatform.android],
      isA<FadeForwardsPageTransitionsBuilder>(),
    );
  });

  testWidgets('halaman baru bergerak, bukan langsung muncul', (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.light(),
        home: Builder(
          builder: (context) => Scaffold(
            body: TextButton(
              onPressed: () => Navigator.of(context).push(
                MaterialPageRoute<void>(
                  builder: (_) => const Scaffold(body: Text('halaman dua')),
                ),
              ),
              child: const Text('buka'),
            ),
          ),
        ),
      ),
    );

    await tester.tap(find.text('buka'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 60));

    // Di tengah transisi dua halaman ada bersamaan.
    expect(find.text('halaman dua'), findsOneWidget);
    expect(find.text('buka'), findsOneWidget);

    await tester.pumpAndSettle();
    expect(find.text('halaman dua'), findsOneWidget);
  });
}
