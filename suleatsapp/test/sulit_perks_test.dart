import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:suleatsapp/models/carinderia.dart';
import 'package:suleatsapp/models/food.dart';
import 'package:suleatsapp/screens/sulit_perks_screen.dart';
import 'package:suleatsapp/services/food_service.dart';
import 'package:suleatsapp/theme/community_theme.dart';

void main() {
  testWidgets(
    'Perks shows live catalog prices, category counts, and empty states',
    (tester) async {
      const eatery = Carinderia(
        id: 'one',
        name: 'Sample Soup Eatery',
        startingPrice: 50,
        rating: 0,
        reviewCount: 0,
        walkingMinutes: 0,
        perks: ['Free soup', 'Free service water'],
      );
      const noPerks = Carinderia(
        id: 'two',
        name: 'Eatery without perks',
        startingPrice: 50,
        rating: 0,
        reviewCount: 0,
        walkingMinutes: 0,
        perks: [],
      );
      final snapshots = StreamController<List<FoodItem>>();
      final catalog = _TestCatalog(snapshots.stream, [eatery, noPerks]);
      addTearDown(() async {
        catalog.dispose();
        await snapshots.close();
      });

      await tester.pumpWidget(
        MaterialApp(home: SulitPerksScreen(catalog: catalog)),
      );
      expect(find.bySemanticsLabel('Loading eateries'), findsOneWidget);
      snapshots.add([
        FoodItem.fromMap('tied-meal', {
          'name': 'Chicken + Rice',
          'carinderiaId': eatery.id,
          'price': 85,
        }),
      ]);
      await tester.pumpAndSettle();
      expect(find.text('Little extras. Bigger savings.'), findsOneWidget);
      expect(find.text('1 matching eatery'), findsOneWidget);
      expect(find.text(eatery.name), findsOneWidget);
      expect(find.text(noPerks.name), findsNothing);
      final card = find.ancestor(
        of: find.text(eatery.name),
        matching: find.byType(Card),
      );
      expect(
        find.descendant(of: card, matching: find.text('From ₱85')),
        findsOneWidget,
      );
      expect(
        find.descendant(of: card, matching: find.text('Free soup')),
        findsOneWidget,
      );
      expect(
        find.descendant(of: card, matching: find.text('Free service water')),
        findsOneWidget,
      );

      final discount = find.widgetWithText(ChoiceChip, 'Extra rice discount');
      await tester.tap(discount);
      await tester.pumpAndSettle();
      final chip = tester.widget<ChoiceChip>(discount);
      expect(chip.selected, isTrue);
      expect(chip.selectedColor, CommunityTheme.peach);
      expect(chip.side?.color, CommunityTheme.brand);
      expect(find.text('0 matching eateries'), findsOneWidget);
      expect(
        find.text('No eateries currently list this perk.'),
        findsOneWidget,
      );

      await tester.tap(find.widgetWithText(ChoiceChip, 'Free service water'));
      await tester.pumpAndSettle();
      expect(find.text('1 matching eatery'), findsOneWidget);
      snapshots.add([]);
      await tester.pumpAndSettle();
      expect(find.text('From ₱50'), findsOneWidget);

      snapshots.addError(StateError('Catalog test error'));
      await tester.pumpAndSettle();
      expect(find.text('Could not load eateries with perks.'), findsOneWidget);
      expect(find.text('0 matching eateries'), findsNothing);
    },
  );
}

class _TestCatalog extends FoodService {
  _TestCatalog(super.snapshots, this.carinderias) : super.fromFoodSnapshots();

  @override
  final List<Carinderia> carinderias;
}
