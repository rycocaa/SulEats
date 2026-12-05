import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:suleatsapp/dev/community_preview.dart';
import 'package:suleatsapp/dev/community_preview_posts.dart';
import 'package:suleatsapp/models/carinderia.dart';
import 'package:suleatsapp/models/community_post.dart';
import 'package:suleatsapp/models/food.dart';
import 'package:suleatsapp/screens/community_screen.dart';
import 'package:suleatsapp/theme/app_theme.dart';
import 'package:suleatsapp/theme/community_theme.dart';
import 'package:suleatsapp/widgets/community_post_card.dart';

void main() {
  testWidgets('320 px Community preview fits and hands off the post button', (
    tester,
  ) async {
    _narrowPhone(tester);
    await tester.runAsync(() async {
      final font = FontLoader('Plus Jakarta Sans');
      font.addFont(
        rootBundle.load(
          'assets/fonts/plus_jakarta_sans/PlusJakartaSans-Regular.ttf',
        ),
      );
      await font.load();
    });
    await tester.pumpWidget(const CommunityPreviewApp());
    await tester.pumpAndSettle();

    expect(find.text('Demo preview'), findsOneWidget);
    expect(find.text('Latest posts'), findsOneWidget);
    expect(find.text('Found something sulit?'), findsOneWidget);
    expect(find.text('Help others find their next meal.'), findsOneWidget);
    final heading = find.text('Found something sulit?');
    expect(tester.widget<Text>(heading).style?.color, CommunityTheme.ink);
    final subtitle = find.text('Help others find their next meal.');
    expect(tester.widget<Text>(subtitle).style?.color, CommunityTheme.ink);
    expect(
      (AppTheme.primaryOrange.computeLuminance() + 0.05) /
          (CommunityTheme.ink.computeLuminance() + 0.05),
      greaterThanOrEqualTo(4.5),
    );
    expect(
      find.ancestor(
        of: heading,
        matching: find.byWidgetPredicate(
          (widget) =>
              widget is Container &&
              widget.decoration is BoxDecoration &&
              (widget.decoration as BoxDecoration).color ==
                  AppTheme.primaryOrange,
        ),
      ),
      findsOneWidget,
    );
    final conversationIcon = find.byIcon(Icons.forum_outlined);
    expect(conversationIcon, findsOneWidget);
    expect(tester.widget<Icon>(conversationIcon).color, CommunityTheme.ink);
    expect(
      tester.getCenter(conversationIcon).dx,
      greaterThan(tester.getCenter(heading).dx),
    );
    expect(find.textContaining("Discover what's worth eating"), findsNothing);
    final inline = find.widgetWithText(FilledButton, 'Create a post');
    final button = tester.getRect(inline);
    expect(button.width, 320 - 2 * (20 + 16));
    final style = tester.widget<FilledButton>(inline).style!;
    final shape = style.shape!.resolve({}) as RoundedRectangleBorder;
    expect(shape.borderRadius, BorderRadius.circular(12));
    expect(style.textStyle!.resolve({})!.fontWeight, FontWeight.w600);
    final icon = find.descendant(of: inline, matching: find.byIcon(Icons.add));
    final label = find.descendant(
      of: inline,
      matching: find.text('Create a post'),
    );
    expect(
      tester.getRect(icon).expandToInclude(tester.getRect(label)).center.dx,
      closeTo(button.center.dx, 1),
    );

    final chips = tester
        .widgetList<ChoiceChip>(find.byType(ChoiceChip))
        .toList();
    expect(chips.length, 4);
    for (final chip in chips) {
      expect(chip.shape, isA<StadiumBorder>());
      expect(chip.showCheckmark, isFalse);
    }
    expect(chips.first.selectedColor, CommunityTheme.peach);
    expect(chips.first.labelStyle?.color, CommunityTheme.action);
    expect(chips.first.labelStyle?.fontWeight, FontWeight.w600);
    expect(chips.first.side?.color, CommunityTheme.brand);
    for (final chip in chips.skip(1)) {
      expect(chip.backgroundColor, CommunityTheme.card);
      expect(chip.side?.color, AppTheme.border);
    }
    final chipRects = [
      for (var i = 0; i < chips.length; i++)
        tester.getRect(find.byType(ChoiceChip).at(i)),
    ];
    expect(chipRects.map((rect) => rect.width).toSet(), hasLength(1));
    expect(chipRects[0].top, chipRects[1].top);
    expect(chipRects[2].top, greaterThan(chipRects[0].top));
    expect(chipRects[0].left, chipRects[2].left);

    final viewport = find.byType(CustomScrollView);
    final scroll = tester.widget<CustomScrollView>(viewport).controller!;
    final threshold = button.bottom - tester.getRect(viewport).top;
    final floating = find.byType(FloatingActionButton);
    expect(floating, findsNothing);
    scroll.jumpTo(threshold + 32);
    await tester.pumpAndSettle();
    expect(floating.hitTestable(), findsOneWidget);
    expect(inline.hitTestable(), findsNothing);
    await tester.tap(floating);
    await tester.pumpAndSettle();
    expect(
      find.text('Demo reviews and interactions stay in this preview.'),
      findsOneWidget,
    );
    expect(
      tester
          .widget<ListTile>(
            find.widgetWithText(ListTile, 'Write a food review'),
          )
          .enabled,
      isTrue,
    );
    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();

    scroll.jumpTo(threshold - 12);
    await tester.pumpAndSettle();
    expect(floating, findsNothing);
    scroll.jumpTo(0);
    await tester.pumpAndSettle();
    expect(inline.hitTestable(), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('Long author stays left and post badge stays upper-right', (
    tester,
  ) async {
    _narrowPhone(tester);
    const author = 'Isabella Marisol de los Santos Reyes y Villanueva';
    final post = CommunityPost(
      id: 'long-author',
      author: author,
      area: 'Lovelite',
      tag: 'Price Update',
      body: 'Price printed at the counter.',
      carinderiaId: 'lovelite',
      createdAt: DateTime(2026, 12, 4, 10, 30),
    );

    Future<void> mount({Widget? overflowMenu}) async {
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: Padding(
              padding: const EdgeInsets.all(20),
              child: CommunityPostCard(
                post: post,
                onEateryTap: () {},
                overflowMenu: overflowMenu,
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
    }

    await mount();
    final card = tester.getRect(find.byType(Card));
    final authorRect = tester.getRect(find.text(author));
    final badge = find.text('Price update');
    final badgeRect = tester.getRect(badge);
    expect(tester.widget<Text>(find.text(author)).maxLines, 2);
    expect(badgeRect.right, closeTo(card.right - 25, 1));
    expect(badgeRect.left, greaterThan(authorRect.right));
    expect(badgeRect.top, closeTo(authorRect.top, 8));
    expect(
      tester.getRect(find.text('Lovelite')).top,
      greaterThan(badgeRect.bottom),
    );
    expect(find.byIcon(Icons.location_on_outlined), findsOneWidget);
    expect(find.byIcon(Icons.chevron_right), findsOneWidget);
    expect(find.byType(Divider), findsNothing);

    await mount(
      overflowMenu: IconButton(
        tooltip: 'Test post menu',
        onPressed: () {},
        icon: const Icon(Icons.more_vert),
      ),
    );
    final menu = tester.getRect(
      find.byWidgetPredicate(
        (widget) => widget is IconButton && widget.tooltip == 'Test post menu',
      ),
    );
    expect(menu.right, closeTo(card.right - 16, 1));
    expect(menu.left, greaterThan(tester.getRect(badge).right));
    expect(tester.takeException(), isNull);
  });

  testWidgets('Legacy equal-price report is shown unchanged and unverified', (
    tester,
  ) async {
    const legacyBody = 'Updated Beef Steak + Rice from ₱75 to ₱75.';
    final legacy = CommunityPost.fromMap('legacy-price', {
      'author': 'Student',
      'area': 'Dapitan',
      'tag': 'Price Update',
      'body': legacyBody,
    });
    await tester.pumpWidget(
      MaterialApp(home: CommunityScreen(posts: Stream.value([legacy]))),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(ChoiceChip, 'Prices'));
    await tester.pumpAndSettle();
    expect(find.text(legacyBody), findsOneWidget);
    expect(find.textContaining('Verified'), findsNothing);
    expect(find.text('Demo preview'), findsNothing);
    expect(find.text('Sample posts'), findsNothing);
  });

  test(
    'Preview fixtures link to real sample IDs and cover varied post types',
    () {
      expect(communityPreviewPosts.length, greaterThanOrEqualTo(6));
      expect(
        communityPreviewPosts.where((post) => post.isPrice).length,
        greaterThanOrEqualTo(2),
      );
      expect(
        communityPreviewPosts.any(
          (post) => post.isReview && post.foodId == null,
        ),
        isTrue,
      );
      expect(
        communityPreviewPosts.any(
          (post) => post.isReview && post.foodId != null,
        ),
        isTrue,
      );
      expect(
        communityPreviewPosts.map((post) => post.createdAt).toSet().length,
        communityPreviewPosts.length,
      );
      for (final post in communityPreviewPosts) {
        final eatery = sampleCarinderias.singleWhere(
          (item) => item.id == post.carinderiaId,
        );
        if (post.foodId != null) {
          final meal = sampleSulitFinds.singleWhere(
            (item) => item.id == post.foodId,
          );
          expect(meal.carinderiaName, eatery.name);
        }
      }
    },
  );
}

void _narrowPhone(WidgetTester tester) {
  tester.view.devicePixelRatio = 1;
  tester.view.physicalSize = const Size(320, 700);
  addTearDown(tester.view.resetPhysicalSize);
  addTearDown(tester.view.resetDevicePixelRatio);
}
