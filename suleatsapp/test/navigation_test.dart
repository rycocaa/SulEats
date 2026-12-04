import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:suleatsapp/main.dart';
import 'package:suleatsapp/models/food.dart';
import 'package:suleatsapp/screens/carinderia_details_screen.dart';
import 'package:suleatsapp/screens/nearby_screen.dart';
import 'package:suleatsapp/widgets/carinderia_card.dart';

void main() {
  testWidgets('Map markers and directory cards open the selected eatery', (
    tester,
  ) async {
    final navigator = await _mountRoutes(tester);
    navigator.pushNamed('/nearby');
    await tester.pumpAndSettle();

    final marker = find.byTooltip('View Lovelite');
    expect(marker, findsOneWidget);
    await tester.ensureVisible(marker);
    await tester.tap(marker);
    await tester.pumpAndSettle();
    expect(find.byType(CarinderiaDetailsScreen), findsOneWidget);
    expect(find.text('Lovelite'), findsOneWidget);
    expect(find.text('Complete meals'), findsOneWidget);

    await _backFromEatery(tester);
    expect(find.byType(NearbyScreen), findsOneWidget);
    final directory = find.text('Food directory');
    await tester.ensureVisible(directory);
    await tester.tap(directory);
    await tester.pumpAndSettle();
    expect(marker, findsNothing);

    final card = find.ancestor(
      of: find.text('Chowpoint'),
      matching: find.byType(CarinderiaCard),
    );
    final viewEatery = find.descendant(
      of: card,
      matching: find.text('View eatery'),
    );
    await tester.ensureVisible(viewEatery);
    await tester.tap(viewEatery);
    await tester.pumpAndSettle();
    expect(find.text('Chowpoint'), findsOneWidget);

    await _backFromEatery(tester);
    expect(find.byType(NearbyScreen), findsOneWidget);
    expect(marker, findsNothing);
  });

  testWidgets('Perks entry opens a directory with working amenities filters', (
    tester,
  ) async {
    final navigator = await _mountRoutes(tester);
    navigator.pushNamed('/nearby', arguments: 'perks');
    await tester.pumpAndSettle();

    expect(find.text('Food directory'), findsOneWidget);
    expect(find.byTooltip('View Lovelite'), findsNothing);
    final initialCards = tester.widgetList<CarinderiaCard>(
      find.byType(CarinderiaCard),
    );
    final initialCount = initialCards.length;
    final freeSoup = find.widgetWithText(FilterChip, 'Free soup');
    await tester.ensureVisible(freeSoup);
    await tester.tap(freeSoup);
    await tester.pumpAndSettle();

    expect(tester.widget<FilterChip>(freeSoup).selected, isTrue);
    final filteredCards = tester.widgetList<CarinderiaCard>(
      find.byType(CarinderiaCard),
    );
    expect(filteredCards, isNotEmpty);
    expect(filteredCards.length, lessThan(initialCount));
    for (final card in filteredCards) {
      expect(card.carinderia.perks, contains('Free soup'));
    }
  });

  testWidgets('Selected meal retains its budget and opens its eatery', (
    tester,
  ) async {
    final navigator = await _mountRoutes(tester);
    final meal = sampleSulitFinds[1];
    final budget = meal.price + 52;
    navigator.pushNamed(
      '/meal-builder',
      arguments: {'food': meal, 'budget': budget},
    );
    await tester.pumpAndSettle();

    expect(find.text(meal.name), findsWidgets);
    expect(
      find.text('${meal.carinderiaName} · ${meal.walkTime}'),
      findsOneWidget,
    );
    expect(find.text('₱$budget'), findsOneWidget);
    expect(find.text('Meal total'), findsOneWidget);
    expect(find.text('₱${meal.price}'), findsNWidgets(2));
    expect(find.text('Remaining budget'), findsOneWidget);
    expect(find.text('₱52'), findsOneWidget);

    final viewEatery = find.text('View eatery');
    await tester.ensureVisible(viewEatery);
    await tester.tap(viewEatery);
    await tester.pumpAndSettle();
    expect(find.text(meal.carinderiaName), findsOneWidget);

    await _backFromEatery(tester);
    expect(find.text('Remaining budget'), findsOneWidget);
    expect(find.text('₱52'), findsOneWidget);
  });

  testWidgets('Unknown eatery IDs show an error with Back available', (
    tester,
  ) async {
    final navigator = await _mountRoutes(tester);
    navigator.pushNamed('/carinderia-details', arguments: 'missing-eatery');
    await tester.pumpAndSettle();

    expect(find.text('This eatery could not be found.'), findsOneWidget);
    expect(find.text('Complete meals'), findsNothing);
    await _backFromEatery(tester);
    expect(find.text('Navigation test home'), findsOneWidget);
  });

  testWidgets('An over-budget legacy meal without an eatery shows an error', (
    tester,
  ) async {
    final navigator = await _mountRoutes(tester);
    final meal = FoodItem.fromMap('missing-eatery-meal', {
      'name': 'Legacy meal',
      'carinderiaName': 'Unknown eatery',
      'price': 90,
    });
    navigator.pushNamed(
      '/meal-builder',
      arguments: {'food': meal, 'budget': 75},
    );
    await tester.pumpAndSettle();
    expect(find.text('Over budget'), findsOneWidget);
    expect(find.text('₱15'), findsOneWidget);

    final viewEatery = find.text('View eatery');
    await tester.ensureVisible(viewEatery);
    await tester.tap(viewEatery);
    await tester.pumpAndSettle();
    expect(
      find.text('Could not find a unique eatery for Legacy meal.'),
      findsOneWidget,
    );
  });
}

Future<void> _backFromEatery(WidgetTester tester) async {
  await tester.tap(find.text('Back'));
  await tester.pumpAndSettle();
}

Future<NavigatorState> _mountRoutes(WidgetTester tester) async {
  final navigator = GlobalKey<NavigatorState>();
  await tester.pumpWidget(
    Builder(
      builder: (context) {
        // Use the app's route table without initializing Firebase or AuthGate.
        final app = const SulEatsApp().build(context) as MaterialApp;
        return MaterialApp(
          navigatorKey: navigator,
          theme: app.theme,
          routes: app.routes!,
          home: const Scaffold(body: Text('Navigation test home')),
        );
      },
    ),
  );
  return navigator.currentState!;
}
