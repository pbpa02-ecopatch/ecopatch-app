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
  testWidgets('tombol detail membuka tab Smart Care pada navigasi utama',
      (tester) async {
    tester.view.physicalSize = const Size(1100, 920);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    final patch = {'id': 1, 'name': 'Kebun Uji', 'space_type': 'balcony'};
    final auth = AuthProvider(
      store: MemoryTokenStore('test-token'),
      client: ApiClient(
        baseUrl: 'https://ecopatch.example/api',
        client: MockClient((request) async {
          final Object body = switch (request.url.path) {
            '/api/auth/me/' => {'id': 1, 'username': 'penguji'},
            '/api/ecopatches/' => [patch],
            '/api/ecopatches/1/' => patch,
            _ => [],
          };
          return http.Response(jsonEncode(body), 200);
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
        home: const MainNavigationScreen(initialIndex: 1),
      ),
    ));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 500));
    await tester.pump();
    final card = find.text('Kebun Uji');
    await tester.ensureVisible(card);
    await tester.tap(card);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 500));
    await tester.pump();
    final link = find.text('Buka Smart Care');
    await tester.ensureVisible(link);
    await tester.tap(link);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 500));
    final navigation = tester.widget<NavigationBar>(find.byType(NavigationBar));
    expect(navigation.selectedIndex, 2);
    expect(find.text('Detail kebun'), findsNothing);
  });
}
