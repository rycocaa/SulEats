import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:suleatsapp/models/catalog_filters.dart';
import 'package:suleatsapp/models/community_post.dart';
import 'package:suleatsapp/models/food.dart';
import 'package:suleatsapp/screens/home_screen.dart';
import 'package:suleatsapp/screens/meal_builder_screen.dart';
import 'package:suleatsapp/screens/nearby_screen.dart';
import 'package:suleatsapp/widgets/carinderia_card.dart';
import 'package:suleatsapp/widgets/meal_find_card.dart';
import 'package:suleatsapp/widgets/review_rating_scope.dart';

void main() {
  test('Dietary filters do not treat unrecorded information as safe', () {
    final unknown = FoodItem.fromMap('unknown', {
      'name': 'Chicken + Rice',
      'price': 90,
    });
    expect(MealDiet.noPork.accepts(unknown), isFalse);
    expect(MealDiet.vegetarian.accepts(unknown), isFalse);
    expect(MealDiet.noSeafood.accepts(unknown), isFalse);
    expect(MealDiet.noPork.accepts(sampleSulitFinds.first), isTrue);
    expect(MealDiet.noSeafood.accepts(sampleSulitFinds.first), isFalse);
    expect(
      const CatalogFilters().matchesPerks(['Dine-in'], requireAny: true),
      isFalse,
    );
  });

  testWidgets('Home retains and clears filters without changing its budget', (
    tester,
  ) async {
    await tester.pumpWidget(
      MaterialApp(
        home: const HomeScreen(),
        routes: {'/meal-builder': (_) => const MealBuilderScreen()},
      ),
    );
    await _tap(tester, find.text('₱125'));
    await _tap(tester, find.text('No pork'));
    await _tap(tester, find.text('More filters'));
    final price = find.byType(TextFormField);
    expect(tester.widget<TextFormField>(price).controller!.text, '125');
    final noPork = find.widgetWithText(FilterChip, 'No pork');
    final freeSoup = find.widgetWithText(FilterChip, 'Free soup');
    final highPrice = find.widgetWithText(FilterChip, 'Price: high to low');
    expect(tester.widget<FilterChip>(noPork).selected, isTrue);
    await _tap(tester, freeSoup);
    await tester.ensureVisible(price);
    await tester.enterText(price, '95');
    await _tap(tester, highPrice);
    await _tap(tester, find.text('Show matching results'));

    final cards = tester.widgetList<MealFindCard>(find.byType(MealFindCard));
    final meals = cards.map((card) => card.meal).toList();
    expect(meals, isNotEmpty);
    expect(
      meals.every(
        (meal) =>
            meal.isCompleteMeal &&
            !meal.hasPork &&
            meal.price <= 95 &&
            meal.perk == 'Free soup',
      ),
      isTrue,
    );
    expect(
      meals.map((meal) => meal.price),
      orderedEquals(
        meals.map((meal) => meal.price).toList()
          ..sort((a, b) => b.compareTo(a)),
      ),
    );
    await _tap(tester, find.text('Find meals'));
    expect(find.text('Meal results'), findsOneWidget);
    expect(find.text('Filters (3)'), findsOneWidget);
    expect(find.text('Price: high to low'), findsOneWidget);
    await _tap(tester, find.text('Back'));
    await _tap(tester, find.text('More filters'));
    expect(tester.widget<FilterChip>(freeSoup).selected, isTrue);
    expect(tester.widget<FilterChip>(highPrice).selected, isTrue);
    expect(tester.widget<TextFormField>(price).controller!.text, '95');
    await _tap(tester, find.text('Clear all'));
    expect(tester.widget<TextFormField>(price).controller!.text, isEmpty);
    expect(
      tester
          .widget<FilterChip>(find.widgetWithText(FilterChip, 'Recommended'))
          .selected,
      isTrue,
    );
    await _tap(tester, find.text('Show matching results'));
    expect(
      tester.widget<TextField>(find.byType(TextField)).controller!.text,
      '125',
    );
    expect(
      tester.widgetList<MealFindCard>(find.byType(MealFindCard)).length,
      sampleSulitFinds.length,
    );
    await _tap(tester, find.text('More filters'));
    expect(tester.widget<TextFormField>(price).controller!.text, isEmpty);
    expect(tester.widget<FilterChip>(noPork).selected, isFalse);
  });

  testWidgets('Explore uses establishment perks and matching complete meals', (
    tester,
  ) async {
    await tester.pumpWidget(
      const MaterialApp(home: NearbyScreen(startInDirectory: true)),
    );
    await _tap(tester, find.text('Filters'));
    final freeSoup = find.widgetWithText(FilterChip, 'Free soup');
    await _tap(tester, freeSoup);
    final price = find.byType(TextFormField);
    await tester.ensureVisible(price);
    await tester.enterText(price, '75');
    await _tap(tester, find.text('Show matching results'));
    final cards = tester.widgetList<CarinderiaCard>(
      find.byType(CarinderiaCard),
    );
    expect(cards, isNotEmpty);
    for (final card in cards) {
      expect(card.carinderia.perks, contains('Free soup'));
      expect(
        card.carinderia.meals.any(
          (meal) => meal.isCompleteMeal && meal.price > 0 && meal.price <= 75,
        ),
        isTrue,
      );
    }
  });

  testWidgets('Highest rated uses the displayed review averages', (
    tester,
  ) async {
    final topMeal = sampleSulitFinds.last;
    await tester.pumpWidget(
      MaterialApp(
        home: ReviewRatingScope(
          previewReviews: Stream.value([
            CommunityPost(
              id: 'review',
              author: 'Student',
              area: 'UST Area',
              tag: 'Review',
              body: '',
              type: 'review',
              foodId: topMeal.id,
              rating: 5,
            ),
          ]),
          child: const HomeScreen(),
        ),
      ),
    );
    await _tap(tester, find.text('More filters'));
    await _tap(tester, find.text('Clear all'));
    await _tap(tester, find.widgetWithText(FilterChip, 'Highest rated'));
    await _tap(tester, find.text('Show matching results'));
    final first = tester.widget<MealFindCard>(find.byType(MealFindCard).first);
    expect(first.meal.id, topMeal.id);
  });
}

Future<void> _tap(WidgetTester tester, Finder finder) async {
  await tester.ensureVisible(finder);
  await tester.pumpAndSettle();
  await tester.tap(finder);
  await tester.pumpAndSettle();
}
