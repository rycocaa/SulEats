import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:suleatsapp/models/community_post.dart';
import 'package:suleatsapp/models/food.dart';
import 'package:suleatsapp/screens/carinderia_details_screen.dart';
import 'package:suleatsapp/screens/community_screen.dart';
import 'package:suleatsapp/theme/community_theme.dart';
import 'package:suleatsapp/widgets/bottom_navbar.dart';
import 'package:suleatsapp/widgets/community_post_card.dart';
import 'package:suleatsapp/widgets/food_review_form.dart';

void main() {
  testWidgets('Inline and floating entry points share the same post selector', (
    tester,
  ) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(390, 700);
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    await tester.pumpWidget(
      MaterialApp(
        home: CommunityScreen(
          posts: Stream.value([
            for (var i = 0; i < 20; i++)
              CommunityPost(
                id: '$i',
                author: 'Student',
                area: 'UST Area',
                tag: 'Sulit Find',
                body: 'Test post $i',
              ),
          ]),
        ),
      ),
    );
    await tester.pumpAndSettle();

    final inline = find.widgetWithText(FilledButton, 'Create a post');
    final floating = find.byType(FloatingActionButton);
    expect(inline.hitTestable(), findsOneWidget);
    expect(floating, findsNothing);
    await tester.tap(inline);
    await tester.pumpAndSettle();
    _expectSelector();
    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();

    final viewport = find.byType(CustomScrollView);
    final scroll = tester.widget<CustomScrollView>(viewport).controller!;
    final threshold =
        tester.getRect(inline).bottom - tester.getRect(viewport).top;
    scroll.jumpTo(threshold - 12);
    await tester.pumpAndSettle();
    expect(floating, findsNothing);
    scroll.jumpTo(threshold + 12);
    await tester.pumpAndSettle();
    expect(inline.hitTestable(), findsNothing);
    expect(floating.hitTestable(), findsOneWidget);
    final opacity = find.ancestor(of: floating, matching: find.byType(Opacity));
    expect(tester.widget<Opacity>(opacity.first).opacity, closeTo(0.5, 0.05));
    expect(
      tester.getBottomRight(floating).dy,
      lessThan(tester.getTopLeft(find.byType(SulEatsBottomNavBar)).dy),
    );

    await tester.tap(floating);
    await tester.pumpAndSettle();
    _expectSelector();
    await tester.tap(find.text('Update a price'));
    await tester.pumpAndSettle();
    expect(find.text('Submit Price Update'), findsOneWidget);
    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();

    scroll.jumpTo(threshold - 12);
    await tester.pump();
    expect(floating, findsNothing);
    scroll.jumpTo(0);
    await tester.pumpAndSettle();
    expect(floating, findsNothing);
    expect(inline.hitTestable(), findsOneWidget);
  });

  testWidgets('Filters separate reviews, legacy prices, and Sulit Finds', (
    tester,
  ) async {
    final reviewedAt = DateTime.now().subtract(
      const Duration(hours: 2, minutes: 15),
    );
    final review = CommunityPost.fromMap('review', {
      'type': 'review',
      'userId': 'uid',
      'author': 'Food Reviewer',
      'area': 'Lovelite',
      'carinderiaId': 'lovelite',
      'rating': 4,
      'reviewTags': ['Masarap'],
      'body': 'Review text',
      'createdAt': Timestamp.fromDate(reviewedAt),
    });
    const price = CommunityPost(
      id: 'price',
      author: 'Price Reporter',
      area: 'Dapitan',
      tag: 'Price Update',
      body: 'Legacy price text',
    );
    String? tappedEatery;
    await tester.pumpWidget(
      MaterialApp(
        home: CommunityScreen(posts: Stream.value([review, price])),
        routes: {
          '/carinderia-details': (context) {
            final target =
                ModalRoute.of(context)?.settings.arguments
                    as EateryDetailsTarget;
            tappedEatery = target.id;
            expect(target.navigationIndex, 2);
            return const Scaffold(body: Text('Eatery route'));
          },
        },
      ),
    );
    await tester.pumpAndSettle();
    Future<void> filter(String name) async {
      await tester.tap(find.widgetWithText(ChoiceChip, name));
      await tester.pumpAndSettle();
    }

    await filter('Reviews');
    expect(find.byType(CommunityPostCard), findsOneWidget);
    expect(find.text('Masarap'), findsOneWidget);
    expect(find.text('2h ago'), findsOneWidget);
    expect(find.text('Legacy price text'), findsNothing);
    final eateryLink = find.widgetWithText(TextButton, 'Lovelite');
    await tester.ensureVisible(eateryLink);
    await tester.pumpAndSettle();
    await tester.tap(eateryLink.hitTestable());
    await tester.pumpAndSettle();
    expect(tappedEatery, 'lovelite');
    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();

    await filter('Prices');
    expect(find.text('Legacy price text'), findsOneWidget);
    expect(find.textContaining('Verified'), findsNothing);
    await filter('Sulit Finds');
    expect(find.text('No Sulit Finds yet.'), findsOneWidget);
  });

  testWidgets('Verified history is separate from the current catalog price', (
    tester,
  ) async {
    await tester.pumpWidget(
      const MaterialApp(
        home: Scaffold(
          body: CommunityPostCard(
            post: CommunityPost(
              id: 'verified-price',
              author: 'SulEats',
              area: 'UST Area',
              tag: 'Price Update',
              type: 'verified_price_update',
              verificationStatus: 'verified',
              previousPrice: 65,
              updatedPrice: 75,
              body: '',
            ),
            mealName: 'Test lunch',
            currentPrice: 85,
          ),
        ),
      ),
    );
    expect(find.text('Current price: ₱85'), findsOneWidget);
    expect(find.text('₱65'), findsOneWidget);
    expect(find.text('₱75'), findsOneWidget);
    expect(find.byIcon(Icons.arrow_forward), findsOneWidget);
    expect(find.text('Verified price update'), findsOneWidget);
  });

  testWidgets('Sulit Finds opens eligible meal and eatery reviews', (
    tester,
  ) async {
    final meal = sampleSulitFinds.first;
    CommunityPost review(
      String id, {
      String? foodId,
      String? eateryId,
      int rating = 5,
      List<String> tags = const ['Worth the price'],
      DateTime? deletedAt,
    }) => CommunityPost(
      id: id,
      author: 'Reviewer',
      area: 'UST Area',
      tag: 'Review',
      type: 'review',
      body: id,
      foodId: foodId,
      carinderiaId: eateryId,
      rating: rating,
      reviewTags: tags,
      deletedAt: deletedAt,
    );
    FoodItem? tappedMeal;
    EateryDetailsTarget? tappedEatery;
    await tester.pumpWidget(
      MaterialApp(
        home: CommunityScreen(
          posts: Stream.value([
            review('Eligible meal review', foodId: meal.id, rating: 4),
            review('Lower rating', foodId: meal.id, rating: 3),
            review('No value tag', foodId: meal.id, tags: const ['Masarap']),
            review('Eatery review', eateryId: 'lovelite'),
            review(
              'Deleted review',
              foodId: meal.id,
              deletedAt: DateTime.now(),
            ),
            review('Second eligible review', foodId: meal.id),
          ]),
        ),
        routes: {
          '/carinderia-details': (context) {
            tappedEatery =
                ModalRoute.of(context)!.settings.arguments
                    as EateryDetailsTarget;
            return const Scaffold(body: Text('Eatery details route'));
          },
          '/meal-builder': (context) {
            tappedMeal = ModalRoute.of(context)!.settings.arguments as FoodItem;
            return const Scaffold(body: Text('Meal details route'));
          },
        },
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('Sulit find'), findsNothing);
    expect(find.text('Review'), findsWidgets);
    expect(find.text('View meal'), findsNothing);
    expect(find.text('View eatery'), findsNothing);
    expect(find.text('Latest posts'), findsOneWidget);
    expect(
      tester
          .widgetList<Text>(
            find.descendant(
              of: find.byType(ChoiceChip),
              matching: find.byType(Text),
            ),
          )
          .map((text) => text.data),
      ['All', 'Sulit Finds', 'Reviews', 'Prices'],
    );
    await tester.tap(find.widgetWithText(ChoiceChip, 'Sulit Finds'));
    await tester.pumpAndSettle();
    expect(find.text('Sulit finds'), findsOneWidget);
    expect(find.text('Latest posts'), findsNothing);
    expect(find.text('Eligible meal review'), findsOneWidget);
    expect(find.text('Lower rating'), findsNothing);
    expect(find.text('No value tag'), findsNothing);
    expect(find.text('Deleted review'), findsNothing);
    expect(find.text('Sulit find'), findsWidgets);
    expect(find.text('Review'), findsNothing);
    expect(find.text('View meal'), findsNothing);
    expect(find.text('View eatery'), findsNothing);
    final priceLabel = find.text('Current price').first;
    final priceAmount = find.text('₱${meal.price}').first;
    final mealName = find.text(meal.name).first;
    expect(tester.widget<Text>(mealName).style?.color, CommunityTheme.ink);
    expect(tester.widget<Text>(mealName).style?.fontWeight, FontWeight.w800);
    expect(
      tester.widget<Text>(priceAmount).style?.color,
      CommunityTheme.action,
    );
    expect(
      tester.getTopLeft(priceAmount).dx,
      greaterThan(tester.getTopLeft(mealName).dx),
    );
    expect(
      tester.getTopLeft(priceLabel).dy,
      greaterThan(tester.getTopLeft(priceAmount).dy),
    );
    final link = find.widgetWithText(TextButton, meal.name).first;
    final mealCard = find.ancestor(
      of: link,
      matching: find.byType(CommunityPostCard),
    );
    final badge = find.descendant(
      of: mealCard,
      matching: find.text('Sulit find'),
    );
    expect(badge, findsOneWidget);
    expect(tester.widget<Text>(badge).style?.color, const Color(0xFF38644D));
    expect(
      tester.getCenter(badge).dx,
      greaterThan(tester.getCenter(mealCard).dx),
    );
    expect(
      tester.getBottomLeft(badge).dy,
      lessThan(tester.getTopLeft(mealName).dy),
    );
    expect(
      find.descendant(of: mealCard, matching: find.byIcon(Icons.auto_awesome)),
      findsOneWidget,
    );
    expect(
      find.descendant(of: link, matching: find.byIcon(Icons.chevron_right)),
      findsOneWidget,
    );
    await tester.ensureVisible(link);
    await tester.pumpAndSettle();
    await tester.tap(link);
    await tester.pumpAndSettle();
    expect(tappedMeal, same(meal));
    expect(find.text('Meal details route'), findsOneWidget);
    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();

    final eateryCard = find.ancestor(
      of: find.text('Eatery review'),
      matching: find.byType(CommunityPostCard),
    );
    final eateryLink = find.descendant(
      of: eateryCard,
      matching: find.widgetWithText(TextButton, 'Lovelite'),
    );
    await tester.ensureVisible(eateryLink);
    await tester.pumpAndSettle();
    expect(
      find.descendant(of: eateryCard, matching: find.text('Current price')),
      findsNothing,
    );
    expect(
      find.descendant(of: eateryCard, matching: find.text('View meal')),
      findsNothing,
    );
    final scroll = tester
        .widget<CustomScrollView>(find.byType(CustomScrollView))
        .controller!;
    final feedOffset = scroll.offset;
    await tester.tap(eateryLink);
    await tester.pumpAndSettle();
    expect(tappedEatery?.id, 'lovelite');
    expect(find.text('Eatery details route'), findsOneWidget);
    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    expect(scroll.offset, closeTo(feedOffset, 1));
    expect(find.text('Sulit find'), findsWidgets);
    scroll.jumpTo(0);
    await tester.pumpAndSettle();
    final reviews = find.widgetWithText(ChoiceChip, 'Reviews');
    await tester.tap(reviews);
    await tester.pumpAndSettle();
    expect(find.text('Review'), findsWidgets);
    expect(find.text('Sulit find'), findsNothing);
  });

  testWidgets('Price picker resets the meal and price when eatery changes', (
    tester,
  ) async {
    final meal = sampleSulitFinds.first;
    await tester.pumpWidget(
      MaterialApp(home: CommunityScreen(posts: Stream.value([]))),
    );
    await tester.pumpAndSettle();
    Future<void> tap(Finder finder) async {
      await tester.ensureVisible(finder);
      await tester.tap(finder);
      await tester.pumpAndSettle();
    }

    await tap(find.widgetWithText(FilledButton, 'Create a post'));
    await tap(find.text('Update a price'));
    expect(find.text('Update a price'), findsOneWidget);
    expect(
      tester.widget<BottomSheet>(find.byType(BottomSheet)).backgroundColor,
      CommunityTheme.background,
    );
    expect(
      find.textContaining('until your update is verified'),
      findsOneWidget,
    );
    final submit = find.widgetWithText(FilledButton, 'Submit Price Update');
    expect(tester.widget<FilledButton>(submit).onPressed, isNull);
    await tap(find.widgetWithText(OutlinedButton, 'Choose an eatery'));
    final search = find.widgetWithText(TextField, 'Search eateries');
    await tester.enterText(search, 'allen');
    await tester.pumpAndSettle();
    await tap(find.widgetWithText(ListTile, meal.carinderiaName));
    final mealDropdown = find.byType(DropdownButton<String>);
    await tap(mealDropdown);
    await tap(find.text(meal.name).last);
    final catalogPrice = find.text('Current price: ₱${meal.price}');
    expect(catalogPrice, findsOneWidget);
    expect(
      find.ancestor(
        of: catalogPrice,
        matching: find.byWidgetPredicate(
          (widget) =>
              widget is Container &&
              (widget.decoration as BoxDecoration?)?.color ==
                  CommunityTheme.peach,
        ),
      ),
      findsOneWidget,
    );
    final priceInput = find.widgetWithText(
      TextField,
      'Enter the updated price',
    );
    expect(
      tester.widget<TextField>(priceInput).decoration?.fillColor,
      Colors.white,
    );
    await tester.enterText(priceInput, '123');
    await tap(find.widgetWithText(OutlinedButton, meal.carinderiaName));
    await tester.enterText(search, 'lovelite');
    await tester.pumpAndSettle();
    await tap(find.widgetWithText(ListTile, 'Lovelite'));
    expect(tester.widget<TextField>(priceInput).controller!.text, isEmpty);
    expect(catalogPrice, findsNothing);
    expect(tester.widget<FilledButton>(submit).onPressed, isNull);
    await tap(mealDropdown);
    expect(find.text(meal.name), findsNothing);
  });

  testWidgets('Post timestamps show elapsed time from the stored date', (
    tester,
  ) async {
    final now = DateTime.now();
    final posts = {
      'Just now': now,
      '12m ago': now.subtract(const Duration(minutes: 12, seconds: 30)),
      '2d ago': now.subtract(const Duration(days: 2, hours: 3)),
    };
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: ListView(
            children: [
              for (final entry in posts.entries)
                CommunityPostCard(
                  post: CommunityPost(
                    id: entry.key,
                    author: 'Student',
                    area: 'UST Area',
                    tag: 'Sulit Find',
                    body: '',
                    createdAt: entry.value,
                  ),
                ),
            ],
          ),
        ),
      ),
    );
    for (final label in posts.keys) {
      expect(find.text(label), findsOneWidget);
    }
  });

  testWidgets(
    'Review form validates stars, filters meals, and blocks duplicate taps',
    (tester) async {
      final pending = Completer<void>();
      var submissions = 0;
      String? selectedFood;
      List<String>? submittedTags;
      final targetMeal = sampleSulitFinds.first;
      await tester.pumpWidget(
        MaterialApp(
          home: Builder(
            builder: (context) => Scaffold(
              body: TextButton(
                onPressed: () => showModalBottomSheet<bool>(
                  context: context,
                  isScrollControlled: true,
                  builder: (context) => FoodReviewForm(
                    initialEateryId: 'j_allens',
                    onSubmit:
                        ({
                          required carinderiaId,
                          foodId,
                          required rating,
                          required reviewTags,
                          required body,
                        }) {
                          submissions++;
                          expect(carinderiaId, 'j_allens');
                          expect(rating, 5);
                          selectedFood = foodId;
                          submittedTags = reviewTags;
                          return pending.future;
                        },
                  ),
                ),
                child: const Text('Open review'),
              ),
            ),
          ),
        ),
      );
      await tester.tap(find.text('Open review'));
      await tester.pumpAndSettle();

      final submit = find.widgetWithText(FilledButton, 'Post review');
      await tester.ensureVisible(submit);
      await tester.tap(submit);
      await tester.pumpAndSettle();
      expect(
        find.text('Select an eatery and choose a star rating.'),
        findsOneWidget,
      );
      expect(submissions, 0);

      final mealSelector = find.byType(DropdownButton<String>);
      await tester.ensureVisible(mealSelector);
      await tester.tap(mealSelector);
      await tester.pumpAndSettle();
      expect(find.text(sampleSulitFinds[1].name), findsNothing);
      await tester.tap(find.text(targetMeal.name).last);
      await tester.pumpAndSettle();
      await tester.tap(find.byTooltip('5 stars'));
      final tag = find.widgetWithText(FilterChip, 'Masarap');
      await tester.ensureVisible(tag);
      await tester.tap(tag);
      await tester.ensureVisible(submit);
      await tester.tap(submit);
      await tester.pump();
      expect(submissions, 1);
      expect(selectedFood, targetMeal.id);
      expect(submittedTags, ['Masarap']);
      expect(
        tester
            .widget<FilledButton>(find.widgetWithText(FilledButton, 'Posting…'))
            .onPressed,
        isNull,
      );
      pending.complete();
      await tester.pumpAndSettle();
      expect(find.byType(FoodReviewForm), findsNothing);
    },
  );

  testWidgets(
    'search uses catalog IDs and changing eateries clears the optional meal',
    (tester) async {
      String? submittedEatery;
      String? submittedFood;
      List<String>? submittedTags;
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: FoodReviewForm(
              initialEateryId: 'j_allens',
              onSubmit:
                  ({
                    required carinderiaId,
                    foodId,
                    required rating,
                    required reviewTags,
                    required body,
                  }) async {
                    submittedEatery = carinderiaId;
                    submittedFood = foodId;
                    submittedTags = reviewTags;
                  },
            ),
          ),
        ),
      );
      Future<void> tap(Finder finder) async {
        await tester.ensureVisible(finder);
        await tester.tap(finder);
        await tester.pumpAndSettle();
      }

      Future<void> selectMeal(FoodItem meal) async {
        await tap(find.byType(DropdownButton<String>));
        expect(find.text('Establishment review'), findsNothing);
        await tap(find.text(meal.name).last);
      }

      await selectMeal(sampleSulitFinds.first);
      await tap(find.byTooltip('Clear meal selection'));
      expect(find.text('Choose a meal'), findsOneWidget);
      await selectMeal(sampleSulitFinds.first);
      await tap(find.widgetWithText(OutlinedButton, "J. Allen's Carinderia"));
      final search = find.widgetWithText(TextField, 'Search eateries');
      await tester.enterText(search, 'no such place');
      await tester.pumpAndSettle();
      expect(find.text('No matching eateries'), findsOneWidget);
      await tester.enterText(search, ' LoVeLiTe ');
      await tester.pumpAndSettle();
      expect(
        find.widgetWithText(ListTile, "J. Allen's Carinderia"),
        findsNothing,
      );
      await tap(find.widgetWithText(ListTile, 'Lovelite'));
      expect(find.text('Choose a meal'), findsOneWidget);
      await tap(find.byTooltip('4 stars'));
      final good = find.widgetWithText(FilterChip, 'Good portions');
      final small = find.widgetWithText(FilterChip, 'Small serving');
      await tap(good);
      await tap(small);
      expect(tester.widget<FilterChip>(good).selected, isFalse);
      expect(tester.widget<FilterChip>(small).selected, isTrue);
      await tap(good);
      expect(tester.widget<FilterChip>(small).selected, isFalse);
      await tap(find.widgetWithText(FilledButton, 'Post review'));
      expect(submittedTags, ['Good portions']);
      expect(submittedEatery, 'lovelite');
      expect(submittedFood, isNull);
    },
  );
}

void _expectSelector() {
  expect(find.text('Write a food review'), findsOneWidget);
  expect(find.text('Update a price'), findsOneWidget);
  expect(find.textContaining('Upload a menu'), findsNothing);
}
