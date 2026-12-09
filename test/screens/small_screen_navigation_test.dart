import 'dart:convert';

import 'package:ecopatch_app/core/api_client.dart';
import 'package:ecopatch_app/core/auth_provider.dart';
import 'package:ecopatch_app/core/token_store.dart';
import 'package:ecopatch_app/screens/main_navigation_screen.dart';
import 'package:ecopatch_app/theme/app_theme.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:provider/provider.dart';

void main() {
  for (final size in [
    const Size(320, 568),
    const Size(800, 390),
    const Size(1024, 768),
  ]) {
    testWidgets('lima tab utama dapat dibuka pada $size dengan teks 1.5x',
        (tester) async {
      tester.view.physicalSize = size;
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      final auth = AuthProvider(
        store: MemoryTokenStore('test-token'),
        client: ApiClient(
          baseUrl: 'https://example.test/api',
          client: MockClient((request) async {
            final Object data = request.url.path.endsWith('/auth/me/')
                ? {'id': 1, 'username': 'penguji'}
                : [];
            return http.Response(jsonEncode(data), 200);
          }),
        ),
      );
      addTearDown(auth.dispose);
      await auth.restore();
      expect(auth.isLoggedIn, isTrue);
      await tester.pumpWidget(ChangeNotifierProvider.value(
        value: auth,
        child: MaterialApp(
          theme: AppTheme.light(),
          builder: (context, child) => MediaQuery(
            data: MediaQuery.of(context)
                .copyWith(textScaler: const TextScaler.linear(1.5)),
            child: child!,
          ),
          home: const MainNavigationScreen(),
        ),
      ));
      for (var index = 0; index < 5; index++) {
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 500));
        final navigation =
            tester.widget<NavigationBar>(find.byType(NavigationBar));
        navigation.onDestinationSelected!(index);
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 500));
        final selected =
            tester.widget<NavigationBar>(find.byType(NavigationBar));
        expect(selected.selectedIndex, index);
        expect(tester.takeException(), isNull, reason: 'Tab $index');

        final action = find.byType(FloatingActionButton);
        if (index == 0) {
          final hero = find.byKey(const Key('plant-library-hero'));
          expect(tester.getSize(hero).width, size.width);
          expect(action, findsNothing);
        } else {
          expect(action, findsOneWidget);
          final actionRect = tester.getRect(action);
          final navRect = tester.getRect(find.byType(NavigationBar));
          expect(actionRect.bottom, lessThan(navRect.top));
          expect(actionRect.right, size.width - 20);

          if (size.width == 320) {
            tester.view.viewInsets = const FakeViewPadding(bottom: 170);
            await tester.pump();
            expect(action, findsNothing);
            tester.view.resetViewInsets();
            await tester.pump();
            expect(action, findsOneWidget);
            expect(tester.takeException(), isNull,
                reason: 'Keyboard tab $index');
          }
        }
      }
    });
  }
}
