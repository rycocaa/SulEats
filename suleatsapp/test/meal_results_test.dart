import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:suleatsapp/models/food.dart';
import 'package:suleatsapp/screens/carinderia_details_screen.dart';
import 'package:suleatsapp/screens/home_screen.dart';
import 'package:suleatsapp/screens/meal_builder_screen.dart';
import 'package:suleatsapp/screens/meal_results_screen.dart';
import 'package:suleatsapp/services/food_service.dart';
import 'package:suleatsapp/widgets/food_photo.dart';
import 'package:suleatsapp/widgets/meal_find_card.dart';

Future<void> _tap(WidgetTester tester, Finder finder) async {
  await tester.ensureVisible(finder);
  await tester.pumpAndSettle();
  await tester.tap(finder);
  await tester.pumpAndSettle();
}

void main() {
  testWidgets(
    'Home Find meals opens photo results and carries budget and dietary filters',
    (tester) async {
      await tester.pumpWidget(
        MaterialApp(
          home: const HomeScreen(),
          routes: {
            '/meal-builder': (_) => const MealBuilderScreen(),
            '/carinderia-details': (_) => const CarinderiaDetailsScreen(),
          },
        ),
      );
      await _tap(tester, find.text('No pork'));
      await _tap(tester, find.text('Find meals'));
      expect(find.text('Meal results'), findsOneWidget);
      expect(find.text('Your meal budget'), findsOneWidget);
      expect(find.text('Filters (1)'), findsOneWidget);
      expect(find.text('Recommended'), findsOneWidget);

      await _tap(tester, find.text('₱125'));
      await _tap(tester, find.text('Find meals'));
      final expected = sampleSulitFinds
          .where(
            (item) => item.isCompleteMeal && !item.hasPork && item.price <= 125,
          )
          .length;
      expect(find.text('$expected meals within ₱125'), findsOneWidget);
      final dish = find.text('Beef Steak + Rice');
      await tester.scrollUntilVisible(
        dish,
        180,
        scrollable: find.byType(Scrollable).first,
      );
      final card = find.ancestor(of: dish, matching: find.byType(MealFindCard));
      expect(
        find.descendant(of: card, matching: find.byType(FoodPhoto)),
        findsOneWidget,
      );
      expect(
        find.descendant(of: card, matching: find.text('₱50 left')),
        findsOneWidget,
      );
      await _tap(tester, dish);
      expect(find.text('View eatery'), findsOneWidget);
      expect(find.text('₱50'), findsOneWidget);
      await _tap(tester, find.text('View eatery'));
      expect(find.text("J. Allen's Carinderia"), findsOneWidget);
      await _tap(tester, find.text('Back'));
      expect(find.text('₱50'), findsOneWidget);
      await _tap(tester, find.byIcon(Icons.arrow_back_ios_new));
      expect(find.byType(MealResultsScreen), findsOneWidget);
      expect(dish.hitTestable(), findsOneWidget);
      await tester.scrollUntilVisible(
        find.text('Back'),
        -220,
        scrollable: find.byType(Scrollable).first,
      );
      await _tap(tester, find.text('Back'));
      expect(find.byType(HomeScreen), findsOneWidget);
      expect(
        tester.widget<TextField>(find.byType(TextField)).controller!.text,
        '125',
      );
    },
  );

  testWidgets(
    'results apply a budget, sort by price, and exclude snacks from the count',
    (tester) async {
      final snapshots = StreamController<List<FoodItem>>();
      final catalog = FoodService.fromFoodSnapshots(snapshots.stream);
      addTearDown(() async {
        catalog.dispose();
        await snapshots.close();
      });
      FoodItem food(String name, int price, {bool pork = false}) =>
          FoodItem.fromMap(name, {
            'name': name,
            'price': price,
            'carinderiaName': 'Lovelite',
            'carinderiaId': 'lovelite',
            'hasPork': pork,
            'imageUrl': sampleSulitFinds.first.imageUrl,
          });
      await tester.pumpWidget(
        MaterialApp(
          home: MealBuilderScreen(userBudget: 100, catalog: catalog),
          routes: {'/meal-builder': (_) => MealBuilderScreen(catalog: catalog)},
        ),
      );
      snapshots.add([
        food('Tortang talong + Rice', 60),
        food('Adobo + Rice', 90, pork: true),
        food('Banana Rhum-a', 25),
        food('Chicken + Rice', 120),
      ]);
      await tester.pumpAndSettle();
      expect(find.text('2 meals within ₱100'), findsOneWidget);
      expect(find.text('Banana Rhum-a'), findsNothing);

      await _tap(tester, find.text('Recommended'));
      await _tap(tester, find.text('Price: high to low').last);
      expect(
        tester.widget<MealFindCard>(find.byType(MealFindCard).first).meal.price,
        90,
      );
      await _tap(tester, find.text('Filters'));
      await _tap(tester, find.widgetWithText(FilterChip, 'No pork'));
      await _tap(tester, find.text('Apply filters'));
      expect(find.text('1 meal within ₱100'), findsOneWidget);
      expect(
        tester.widget<MealFindCard>(find.byType(MealFindCard).first).meal.price,
        60,
      );

      final amount = find.byType(TextField);
      await tester.ensureVisible(amount);
      await tester.enterText(amount, '123');
      await _tap(tester, find.text('Find meals'));
      expect(find.text('2 meals within ₱123'), findsOneWidget);
      expect(
        tester.widget<MealFindCard>(find.byType(MealFindCard).first).meal.price,
        120,
      );
      await tester.pumpWidget(const SizedBox.shrink());
    },
  );
}
