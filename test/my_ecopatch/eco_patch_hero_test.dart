import 'package:ecopatch_app/my_ecopatch/widgets/eco_patch_hero.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets('hero bergerak dan menghormati pengaturan kurangi animasi',
      (tester) async {
    EcoPatchHero.animateAmbient = true;
    addTearDown(() => EcoPatchHero.animateAmbient = false);

    Future<void> showHero({required bool still}) async {
      await tester.pumpWidget(MaterialApp(
        home: MediaQuery(
          data: MediaQueryData(disableAnimations: still),
          child: Scaffold(
            body: EcoPatchHero(patches: const [], onCreate: () {}),
          ),
        ),
      ));
    }

    List<double> translations() => tester
        .widgetList<Transform>(find.descendant(
          of: find.byType(EcoPatchHero),
          matching: find.byType(Transform),
        ))
        .expand((widget) =>
            [widget.transform.storage[12], widget.transform.storage[13]])
        .toList();

    await showHero(still: false);
    await tester.pump();
    final first = translations();
    await tester.pump(const Duration(milliseconds: 600));
    expect(translations(), isNot(orderedEquals(first)));

    await showHero(still: true);
    await tester.pump();
    final stationary = translations();
    await tester.pump(const Duration(milliseconds: 600));
    expect(translations(), orderedEquals(stationary));
  });
}
