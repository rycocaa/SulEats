import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:suleatsapp/main.dart';
import 'package:suleatsapp/screens/nearby_screen.dart';
import 'package:suleatsapp/widgets/bottom_navbar.dart';

void main() {
  testWidgets('SulEats opens Explore with its directory and primary tabs', (
    tester,
  ) async {
    await tester.pumpWidget(
      Builder(
        builder: (context) {
          final app = const SulEatsApp().build(context) as MaterialApp;
          // Exercise the app route and theme with the local catalog, bypassing AuthGate.
          return MaterialApp(
            title: app.title,
            theme: app.theme,
            home: const SizedBox.shrink(),
            routes: app.routes!,
            initialRoute: '/nearby',
          );
        },
      ),
    );
    await tester.pumpAndSettle();
    expect(find.byType(NearbyScreen), findsOneWidget);
    expect(find.text('UST Area'), findsOneWidget);
    final nav = find.byType(SulEatsBottomNavBar);
    expect(tester.widget<SulEatsBottomNavBar>(nav).currentIndex, 1);
    for (final tab in ['Home', 'Explore', 'Community', 'Profile']) {
      expect(
        find.descendant(of: nav, matching: find.text(tab)),
        findsOneWidget,
      );
    }
    final directory = find.text('Food directory');
    await tester.ensureVisible(directory);
    await tester.tap(directory);
    await tester.pumpAndSettle();
    expect(find.text('Lovelite'), findsOneWidget);
    expect(find.text('View eatery'), findsWidgets);
  });
}
