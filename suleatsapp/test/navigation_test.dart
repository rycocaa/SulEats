import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:suleatsapp/main.dart';
import 'package:suleatsapp/models/food.dart';
import 'package:suleatsapp/screens/carinderia_details_screen.dart';
import 'package:suleatsapp/screens/home_screen.dart';
import 'package:suleatsapp/screens/nearby_screen.dart';
import 'package:suleatsapp/screens/sulit_perks_screen.dart';
import 'package:suleatsapp/widgets/budget_input.dart';
import 'package:suleatsapp/widgets/carinderia_card.dart';
import 'package:suleatsapp/widgets/catalog_illustrations.dart';
import 'package:suleatsapp/widgets/home_discovery_card.dart';

void main() {
  testWidgets('Home shortcuts open Explore and a separate Sulit perks page', (
    tester,
  ) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(390, 844);
    addTearDown(tester.view.resetDevicePixelRatio);
    addTearDown(tester.view.resetPhysicalSize);
    await tester.runAsync(() async {
      final fonts = FontLoader('Plus Jakarta Sans');
      for (final weight in [
        'Regular',
        'Medium',
        'SemiBold',
        'Bold',
        'ExtraBold',
      ]) {
        fonts.addFont(
          rootBundle.load(
            'assets/fonts/plus_jakarta_sans/PlusJakartaSans-$weight.ttf',
          ),
        );
      }
      await fonts.load();
    });
    final navigator = await _mountRoutes(tester);
    navigator.pushNamed('/home');
    await tester.pumpAndSettle();
    final cards = find.byType(HomeDiscoveryCard);
    final nearby = cards.first;
    final perks = cards.last;
    expect(tester.getSize(nearby).height, tester.getSize(perks).height);
    expect(tester.getSize(nearby).height, inInclusiveRange(100, 120));
    expect(find.text('Affordable eats near you'), findsOneWidget);
    expect(find.text('Free soup, water & more'), findsOneWidget);
    final stall = find.byType(FoodStallIllustration);
    final soup = find.byType(SoupAndWaterIllustration);
    expect(tester.getSize(stall), tester.getSize(soup));
    expect(tester.getCenter(stall).dy, tester.getCenter(soup).dy);
    final stallImage = find.descendant(of: stall, matching: find.byType(Image));
    final pin = find.descendant(
      of: stall,
      matching: find.byIcon(Icons.location_on),
    );
    final image = tester.widget<Image>(stallImage);
    expect(
      (image.image as AssetImage).assetName,
      'assets/onboarding/eatery-stall.png',
    );
    expect(image.fit, BoxFit.contain);
    expect(image.alignment, Alignment.center);
    await tester.runAsync(
      () => precacheImage(image.image, tester.element(stallImage)),
    );
    await tester.pumpAndSettle();
    final rendered = tester
        .widget<RawImage>(
          find.descendant(of: stallImage, matching: find.byType(RawImage)),
        )
        .image!;
    expect(rendered.width / rendered.height, 1.5);
    expect(pin, findsNothing);
    expect(
      find.descendant(
        of: stall,
        matching: find.byIcon(Icons.storefront_outlined),
      ),
      findsNothing,
    );
    expect(tester.getRect(stallImage), tester.getRect(stall));
    await tester.tapAt(tester.getTopRight(nearby) + const Offset(-10, 10));
    await tester.pumpAndSettle();
    expect(find.byType(NearbyScreen), findsOneWidget);
    expect(find.byTooltip('View Lovelite'), findsNothing);
    expect(find.text('Food directory'), findsOneWidget);
    navigator.pop();
    await tester.pumpAndSettle();
    expect(find.byType(HomeScreen), findsOneWidget);
    await tester.ensureVisible(find.text('₱125'));
    await tester.tap(find.text('₱125'));
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.text('View perks →'));
    await tester.tap(find.text('View perks →'));
    await tester.pumpAndSettle();
    expect(find.byType(SulitPerksScreen), findsOneWidget);
    expect(find.byType(NearbyScreen), findsNothing);
    final discount = find.widgetWithText(ChoiceChip, 'Extra rice discount');
    await tester.tap(discount);
    await tester.pumpAndSettle();
    final chowpoint = find.ancestor(
      of: find.text('Chowpoint'),
      matching: find.byType(Card),
    );
    final view = find.descendant(
      of: chowpoint,
      matching: find.text('View eatery'),
    );
    await tester.ensureVisible(view);
    await tester.tap(view);
    await tester.pumpAndSettle();
    expect(find.byType(CarinderiaDetailsScreen), findsOneWidget);
    expect(find.text('Chowpoint'), findsOneWidget);
    await _backFromEatery(tester);
    expect(tester.widget<ChoiceChip>(discount).selected, isTrue);
    await tester.tap(find.byType(BackButton));
    await tester.pumpAndSettle();
    expect(find.byType(HomeScreen), findsOneWidget);
    expect(
      tester
          .widget<BudgetInputCard>(find.byType(BudgetInputCard))
          .selectedBudget,
      125,
    );
  });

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
