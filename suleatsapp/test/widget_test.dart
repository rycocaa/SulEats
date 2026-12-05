import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:suleatsapp/main.dart';
import 'package:suleatsapp/screens/nearby_screen.dart';
import 'package:suleatsapp/widgets/bottom_navbar.dart';

void main() {
  testWidgets(
    'Global typography resolves the bundled Plus Jakarta Sans weights',
    (tester) async {
      const family = 'Plus Jakarta Sans';
      const fontDir = 'assets/fonts/plus_jakarta_sans';
      final loader = FontLoader(family);
      for (final name in [
        'Regular',
        'Medium',
        'SemiBold',
        'Bold',
        'ExtraBold',
      ]) {
        loader.addFont(rootBundle.load('$fontDir/PlusJakartaSans-$name.ttf'));
      }
      await tester.runAsync(loader.load);
      expect(
        await rootBundle.loadString('$fontDir/OFL.txt'),
        contains('SIL Open Font License'),
      );

      final app = const SulEatsApp();
      await tester.pumpWidget(
        Builder(
          builder: (context) => MaterialApp(
            theme: (app.build(context) as MaterialApp).theme,
            home: Scaffold(
              body: Builder(
                builder: (context) {
                  final text = Theme.of(context).textTheme;
                  expect(text.headlineSmall?.fontFamily, family);
                  expect(text.headlineSmall?.fontWeight, FontWeight.w700);
                  expect(text.bodyMedium?.fontFamily, family);
                  expect(text.bodyMedium?.fontWeight, FontWeight.w400);
                  expect(text.labelLarge?.fontFamily, family);
                  expect(text.labelLarge?.fontWeight, FontWeight.w600);
                  expect(text.labelMedium?.fontWeight, FontWeight.w500);
                  return const Text('SulEats');
                },
              ),
            ),
          ),
        ),
      );
      expect(find.text('SulEats'), findsOneWidget);
    },
  );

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
