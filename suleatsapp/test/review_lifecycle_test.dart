import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:suleatsapp/dev/community_preview.dart';
import 'package:suleatsapp/dev/community_preview_posts.dart';
import 'package:suleatsapp/models/community_post.dart';
import 'package:suleatsapp/screens/community_screen.dart';
import 'package:suleatsapp/services/firebase_service.dart';
import 'package:suleatsapp/theme/community_theme.dart';
import 'package:suleatsapp/widgets/community_detail_posts.dart';
import 'package:suleatsapp/widgets/community_post_interactions.dart';
import 'package:suleatsapp/widgets/food_review_form.dart';

void main() {
  testWidgets(
    'Preview offers edit for an active review and allows a clean replacement',
    (tester) async {
      await tester.pumpWidget(const CommunityPreviewApp());
      await tester.pumpAndSettle();
      final original = find.byKey(
        const ValueKey('demo-establishment-lovelite'),
      );
      final originalVote = find.descendant(
        of: original,
        matching: find.widgetWithText(TextButton, 'Helpful · 1'),
      );
      expect(tester.widget<TextButton>(originalVote).onPressed, isNull);

      await _createLoveliteReview(tester, 'A duplicate draft');
      expect(
        find.text('You already have an active review for this selection.'),
        findsOneWidget,
      );
      await _tap(tester, find.text('Edit existing review'));
      await _tap(tester, find.text('Discard'));
      expect(find.text('Edit review'), findsOneWidget);
      expect(
        tester.widget<TextField>(find.byType(TextField)).controller!.text,
        communityPreviewPosts.first.body,
      );
      await _tap(tester, find.byTooltip('Close review'));

      await _tap(
        tester,
        find.descendant(of: original, matching: find.byTooltip('Post actions')),
      );
      await _tap(tester, find.text('Delete'));
      await _tap(tester, find.text('Delete'));
      expect(original, findsNothing);

      await _createLoveliteReview(tester, 'A fresh local review');
      expect(find.byType(FoodReviewForm), findsNothing);
      final replacement = find.ancestor(
        of: find.text('A fresh local review'),
        matching: find.byType(InteractiveCommunityPost),
      );
      expect(replacement, findsOneWidget);
      expect(
        tester.widget<InteractiveCommunityPost>(replacement).post.id,
        isNot(communityPreviewPosts.first.id),
      );
      expect(
        find.descendant(of: replacement, matching: find.text('Helpful')),
        findsOneWidget,
      );
      await _tap(
        tester,
        find.descendant(
          of: replacement,
          matching: find.byTooltip('Open comments'),
        ),
      );
      expect(find.text('Comments (0)'), findsOneWidget);
      expect(find.text('Start the conversation.'), findsOneWidget);
    },
  );

  testWidgets(
    'Edit review wraps on narrow screens and keeps input through errors',
    (tester) async {
      tester.view.devicePixelRatio = 1;
      tester.view.physicalSize = const Size(320, 640);
      addTearDown(tester.view.resetDevicePixelRatio);
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetViewInsets);
      final review = communityPreviewPosts[1];
      final pending = Completer<void>();
      var saves = 0;
      await tester.pumpWidget(
        MaterialApp(
          home: Builder(
            builder: (context) => Scaffold(
              body: TextButton(
                onPressed: () => showModalBottomSheet<bool>(
                  context: context,
                  isScrollControlled: true,
                  builder: (_) => FoodReviewForm(
                    review: review,
                    onSubmit:
                        ({
                          required carinderiaId,
                          foodId,
                          required rating,
                          required reviewTags,
                          required body,
                        }) async {
                          fail('Cannot create from edit');
                        },
                    onEdit:
                        (
                          post, {
                          required body,
                          required rating,
                          required reviewTags,
                        }) async {
                          expect(post.id, review.id);
                          expect(post.foodId, review.foodId);
                          expect(rating, 2);
                          expect(reviewTags, contains('Clean place'));
                          expect(body, 'Edited experience');
                          saves++;
                          if (saves == 1) {
                            throw const SubmissionException(
                              'Try saving again.',
                            );
                          }
                          await pending.future;
                        },
                  ),
                ),
                child: const Text('Open editor'),
              ),
            ),
          ),
        ),
      );
      await _tap(tester, find.text('Open editor'));
      expect(find.text('Edit review'), findsOneWidget);
      expect(find.text('Lovelite'), findsOneWidget);
      expect(find.text('Lumpiang Shanghai (4 pcs) + Rice'), findsOneWidget);
      expect(find.byType(DropdownButtonFormField<String>), findsNothing);
      expect(find.text('Very good'), findsOneWidget);
      final field = find.byType(TextField);
      expect(tester.widget<TextField>(field).controller!.text, review.body);
      expect(tester.widget<TextField>(field).maxLength, 1000);
      expect(tester.widget<TextField>(field).minLines, 3);
      expect(
        tester.widget<TextField>(field).textAlignVertical,
        TextAlignVertical.top,
      );
      expect(tester.widget<TextField>(field).decoration!.labelText, isNull);
      expect(find.text('Tell us more (optional)'), findsOneWidget);
      expect(
        tester.getTopLeft(field).dy,
        greaterThan(tester.getTopLeft(find.text('Tell us more (optional)')).dy),
      );
      final masarap = find.widgetWithText(FilterChip, 'Masarap');
      final clean = find.widgetWithText(FilterChip, 'Clean place');
      expect(tester.widget<FilterChip>(masarap).selected, isTrue);
      expect(tester.widget<FilterChip>(masarap).showCheckmark, isFalse);
      expect(
        tester.getTopLeft(find.widgetWithText(FilterChip, 'Small serving')).dy,
        greaterThan(
          tester
              .getTopLeft(find.widgetWithText(FilterChip, 'Worth the price'))
              .dy,
        ),
      );
      final save = find.widgetWithText(FilledButton, 'Save changes');
      final style = tester.widget<FilledButton>(save).style!;
      expect(style.backgroundColor!.resolve({}), CommunityTheme.action);
      expect(
        (style.shape!.resolve({}) as RoundedRectangleBorder).borderRadius,
        BorderRadius.circular(12),
      );

      await _tap(tester, find.byTooltip('2 stars'));
      expect(find.text('Fair'), findsOneWidget);
      await _tap(tester, clean);
      await tester.ensureVisible(field);
      tester.view.viewInsets = const FakeViewPadding(bottom: 250);
      await tester.enterText(field, 'Edited experience');
      await tester.pumpAndSettle();
      await _tap(tester, save);
      expect(saves, 1);
      expect(find.text('Try saving again.'), findsOneWidget);
      expect(
        tester.widget<TextField>(field).controller!.text,
        'Edited experience',
      );
      tester.view.resetViewInsets();
      await tester.pumpAndSettle();
      await _tap(tester, find.byTooltip('Close review'));
      expect(find.text('Discard unsaved changes?'), findsOneWidget);
      await _tap(tester, find.text('Keep editing'));
      await _tap(tester, save);
      expect(saves, 2);
      expect(
        tester
            .widget<FilledButton>(find.widgetWithText(FilledButton, 'Saving…'))
            .onPressed,
        isNull,
      );
      expect(find.text('Edit review'), findsOneWidget);
      pending.complete();
      await tester.pumpAndSettle();
      expect(find.byType(FoodReviewForm), findsNothing);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets('Deleted reviews are excluded from Community and detail feeds', (
    tester,
  ) async {
    final deleted = CommunityPost(
      id: 'deleted',
      type: 'review',
      tag: 'Review',
      author: 'Deleted review author',
      area: 'Lovelite',
      body: 'Old review',
      deletedAt: DateTime.now(),
    );
    const active = CommunityPost(
      id: 'active',
      type: 'review',
      tag: 'Review',
      author: 'Replacement reviewer',
      area: 'Lovelite',
      body: 'New review',
    );
    for (final screen in <Widget>[
      CommunityScreen(posts: Stream.value([deleted, active])),
      Scaffold(
        body: CommunityDetailPosts(
          filter: CommunityDetailFilter.reviews,
          posts: Stream.value([deleted, active]),
        ),
      ),
    ]) {
      await tester.pumpWidget(MaterialApp(home: screen));
      await tester.pumpAndSettle();
      expect(find.text('Deleted review author'), findsNothing);
      expect(find.text('Replacement reviewer'), findsOneWidget);
    }
  });
}

Future<void> _createLoveliteReview(WidgetTester tester, String body) async {
  final floating = find.byType(FloatingActionButton).hitTestable();
  await _tap(
    tester,
    floating.evaluate().isNotEmpty
        ? floating
        : find.widgetWithText(FilledButton, 'Create a post'),
  );
  await _tap(tester, find.widgetWithText(ListTile, 'Write a food review'));
  await _tap(tester, find.widgetWithText(OutlinedButton, 'Choose an eatery'));
  await tester.enterText(
    find.widgetWithText(TextField, 'Search eateries'),
    'Lovelite',
  );
  await tester.pumpAndSettle();
  await _tap(tester, find.widgetWithText(ListTile, 'Lovelite'));
  await _tap(tester, find.byTooltip('4 stars'));
  final field = find.byType(TextField);
  await tester.ensureVisible(field);
  await tester.enterText(field, body);
  await _tap(tester, find.widgetWithText(FilledButton, 'Post review'));
}

Future<void> _tap(WidgetTester tester, Finder finder) async {
  await tester.ensureVisible(finder);
  await tester.pumpAndSettle();
  await tester.tap(finder.hitTestable());
  await tester.pumpAndSettle();
}
