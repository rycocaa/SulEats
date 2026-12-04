import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:suleatsapp/dev/community_preview.dart';
import 'package:suleatsapp/dev/community_preview_interactions.dart';
import 'package:suleatsapp/models/carinderia.dart';
import 'package:suleatsapp/models/community_post.dart';
import 'package:suleatsapp/models/food.dart';
import 'package:suleatsapp/models/price_update.dart';
import 'package:suleatsapp/models/review_ratings.dart';
import 'package:suleatsapp/screens/meal_builder_screen.dart';
import 'package:suleatsapp/screens/price_updates_screen.dart';
import 'package:suleatsapp/services/food_service.dart';
import 'package:suleatsapp/widgets/review_rating_scope.dart';

CommunityPost review(
  String id,
  int rating, {
  bool eatery = false,
  bool deleted = false,
}) => CommunityPost(
  id: id,
  author: 'Reviewer',
  area: 'Nearby',
  tag: 'Review',
  body: '',
  type: 'review',
  carinderiaId: 'lovelite',
  foodId: eatery ? null : 'synced-meal',
  rating: rating,
  deletedAt: deleted ? DateTime.utc(2026, 12, 4) : null,
  helpfulCount: 99,
);

class _NonAdmin extends CommunityPreviewInteractions {
  @override
  Future<bool> isAdmin() async => false;

  @override
  Stream<List<PriceUpdate>> watchPending() => throw StateError(
    'The admin queue must not subscribe for ordinary users.',
  );
}

void main() {
  test(
    'actual review ratings count only eligible documents for each target',
    () {
      final canonical = review('review:old:meal:synced-meal', 4);
      final newReview = review('review-instance:recent', 5);
      final eatery = review('review-instance:eatery', 2, eatery: true);
      final invalid = review('invalid', 8);
      var ratings = ReviewRatings([
        canonical,
        newReview,
        newReview,
        eatery,
        invalid,
      ]);
      expect(ratings.meal('synced-meal').label, '★ 4.5 (2)');
      expect(ratings.eatery('lovelite').label, '★ 2.0 (1)');
      expect(ratings.meal('missing').label, 'No reviews yet');

      ratings = ReviewRatings([
        canonical.copyWith(rating: 3),
        newReview,
        eatery,
      ]);
      expect(ratings.meal('synced-meal').label, '★ 4.0 (2)');
      final deleted = review(canonical.id, 3, deleted: true);
      ratings = ReviewRatings([deleted, newReview, eatery]);
      expect(ratings.meal('synced-meal').label, '★ 5.0 (1)');
      ratings = ReviewRatings([
        deleted,
        newReview,
        review('replacement', 1),
        eatery,
      ]);
      expect(ratings.meal('synced-meal').label, '★ 3.0 (2)');
    },
  );

  testWidgets(
    'open meal and budget results react to accepted prices and reviews',
    (tester) async {
      final foodSnapshots = StreamController<List<FoodItem>>();
      final reviewSnapshots = StreamController<List<CommunityPost>>();
      final catalog = FoodService.fromFoodSnapshots(foodSnapshots.stream);
      addTearDown(() async {
        catalog.dispose();
        await foodSnapshots.close();
        await reviewSnapshots.close();
      });
      FoodItem meal(int price) => FoodItem.fromMap('synced-meal', {
        'name': 'Synced rice meal',
        'carinderiaId': 'lovelite',
        'carinderiaName': 'Lovelite',
        'price': price,
        'rating': 4.9,
        'reviewCount': 80,
        'imageUrl': sampleSulitFinds.first.imageUrl,
      });

      await tester.pumpWidget(
        MaterialApp(
          builder: (_, child) => ReviewRatingScope(
            previewReviews: reviewSnapshots.stream,
            child: child!,
          ),
          home: MealBuilderScreen(userBudget: 100, catalog: catalog),
          routes: {'/meal-builder': (_) => MealBuilderScreen(catalog: catalog)},
        ),
      );
      foodSnapshots.add([meal(75)]);
      reviewSnapshots.add([]);
      await tester.pumpAndSettle();
      final result = find.text('Synced rice meal');
      await tester.scrollUntilVisible(
        result,
        180,
        scrollable: find.byType(Scrollable).first,
      );
      await tester.pumpAndSettle();
      expect(find.textContaining('No reviews yet'), findsOneWidget);
      await tester.tap(result);
      await tester.pumpAndSettle();
      expect(find.text('₱25'), findsOneWidget);

      foodSnapshots.add([meal(110)]);
      reviewSnapshots.add([review('first', 4)]);
      await tester.pumpAndSettle();
      expect(find.text('Over budget'), findsOneWidget);
      expect(find.text('₱10'), findsOneWidget);
      expect(find.text('★ 4.0 (1)'), findsOneWidget);
      final eatery = sampleCarinderias.firstWhere(
        (item) => item.id == 'lovelite',
      );
      expect(eatery.startingPriceFor(catalog.foods), 110);
      await tester.tap(find.byIcon(Icons.arrow_back_ios_new));
      await tester.pumpAndSettle();
      expect(find.text('No meals fit this budget.'), findsOneWidget);
      await tester.pumpWidget(const SizedBox.shrink());
    },
  );

  testWidgets('admin queue does not read proposals for ordinary users', (
    tester,
  ) async {
    final repository = _NonAdmin();
    addTearDown(repository.dispose);
    await tester.pumpWidget(
      MaterialApp(
        home: PriceUpdatesScreen(adminQueue: true, repository: repository),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('Administrator access required.'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('preview approval updates local history and verified feed', (
    tester,
  ) async {
    await tester.pumpWidget(const CommunityPreviewApp());
    await tester.pumpAndSettle();
    Future<void> tap(String label) async {
      final target = find.text(label);
      await tester.ensureVisible(target);
      await tester.tap(target);
      await tester.pumpAndSettle();
    }

    await tap('Create a post');
    await tap('Update a price');
    await tap('Demo administrator queue');
    final mealCard = find.ancestor(
      of: find.text('Beef Steak + Rice'),
      matching: find.byType(Card),
    );
    final approve = find.descendant(
      of: mealCard,
      matching: find.text('Approve'),
    );
    await tester.ensureVisible(approve);
    await tester.tap(approve);
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField).first, 'Checked demo menu');
    await tap('Approve and publish');
    expect(find.text('Beef Steak + Rice'), findsNothing);

    await tester.pageBack();
    await tester.pumpAndSettle();
    await tap('My demo price updates');
    expect(find.text('Approved'), findsWidgets);
    expect(find.textContaining('Checked demo menu'), findsOneWidget);
    await tester.pageBack();
    await tester.pumpAndSettle();
    await tester.pageBack();
    await tester.pumpAndSettle();
    await tap('Prices');
    expect(find.text('Verified price update'), findsWidgets);
  });
}
