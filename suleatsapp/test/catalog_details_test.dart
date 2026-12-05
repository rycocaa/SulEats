import 'dart:async';
import 'dart:ui' as ui;

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:suleatsapp/dev/community_preview.dart';
import 'package:suleatsapp/models/carinderia.dart';
import 'package:suleatsapp/models/community_post.dart';
import 'package:suleatsapp/models/food.dart';
import 'package:suleatsapp/screens/carinderia_details_screen.dart';
import 'package:suleatsapp/screens/community_screen.dart';
import 'package:suleatsapp/widgets/food_photo.dart';

Future<void> _tap(WidgetTester tester, Finder finder) async {
  await tester.ensureVisible(finder);
  await tester.pumpAndSettle();
  await tester.tap(finder);
  await tester.pumpAndSettle();
}

CommunityPost _post(
  String id,
  String eatery, {
  bool verified = true,
  DateTime? deletedAt,
}) => CommunityPost(
  id: id,
  author: 'SulEats',
  area: 'Fixture eatery',
  tag: 'Price Update',
  body: '',
  type: verified ? 'verified_price_update' : 'price_update',
  verificationStatus: verified ? 'verified' : null,
  carinderiaId: eatery,
  foodName: id,
  previousPrice: 75,
  updatedPrice: 85,
  createdAt: DateTime.now().subtract(const Duration(hours: 2)),
  deletedAt: deletedAt,
);

class _DeferredPhoto extends ImageProvider<_DeferredPhoto> {
  final frame = Completer<ImageInfo>();

  @override
  Future<_DeferredPhoto> obtainKey(ImageConfiguration configuration) =>
      SynchronousFuture(this);

  @override
  ImageStreamCompleter loadImage(
    _DeferredPhoto key,
    ImageDecoderCallback decode,
  ) => OneFrameImageStreamCompleter(frame.future);
}

void main() {
  testWidgets(
    'narrow eatery details classifies menu items and shows only verified read-only history',
    (tester) async {
      tester.view.devicePixelRatio = 1;
      tester.view.physicalSize = const Size(320, 640);
      addTearDown(tester.view.resetDevicePixelRatio);
      addTearDown(tester.view.resetPhysicalSize);
      final eatery = sampleCarinderias.singleWhere(
        (item) => item.id == 'mang_tootz',
      );
      final Stream<List<CommunityPost>> posts = Stream.value([
        _post('Verified meal', eatery.id),
        _post('Other eatery update', 'lovelite'),
        _post('Unverified proposal', eatery.id, verified: false),
        _post('Removed price update', eatery.id, deletedAt: DateTime.now()),
      ]).asBroadcastStream();
      await tester.pumpWidget(
        MaterialApp(
          home: CarinderiaDetailsScreen(
            carinderia: eatery,
            catalogFoods: sampleSulitFinds,
            posts: posts,
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.byType(AppBar), findsNothing);
      expect(find.text('UST Area'), findsOneWidget);
      expect(find.text('Complete meals'), findsOneWidget);
      expect(find.text('Snacks & sides'), findsOneWidget);
      expect(find.text('Other menu items'), findsNothing);
      expect(find.text('No menu photos available yet'), findsOneWidget);
      expect(
        find.text('Directions unavailable for this eatery.'),
        findsOneWidget,
      );
      final tiles = find.byType(EateryMenuCard);
      expect(tiles, findsNWidgets(3));
      final snack = find.ancestor(
        of: find.text('Banana Rhum-a (3 pcs)'),
        matching: tiles,
      );
      expect(
        find.descendant(of: snack, matching: find.textContaining('Rice')),
        findsNothing,
      );
      expect(
        find.descendant(of: tiles, matching: find.byType(InkWell)),
        findsNothing,
      );
      expect(
        find.descendant(of: tiles, matching: find.byIcon(Icons.chevron_right)),
        findsNothing,
      );
      for (final label in [
        'Build meal combo with this budget',
        'View meal',
        'Update price',
        'Confirm price',
      ]) {
        expect(find.text(label), findsNothing);
      }

      await _tap(tester, find.text('Updates'));
      expect(find.text('Recent price updates'), findsOneWidget);
      expect(find.text('Verified meal'), findsOneWidget);
      expect(find.text('₱75'), findsOneWidget);
      expect(
        tester.widget<Text>(find.text('₱75')).style!.decoration,
        TextDecoration.lineThrough,
      );
      expect(find.text('₱85'), findsOneWidget);
      expect(find.text('2h ago'), findsOneWidget);
      for (final label in [
        'Other eatery update',
        'Unverified proposal',
        'Removed price update',
        'Propose a price',
        'Comments',
        'Helpful',
      ]) {
        expect(find.text(label), findsNothing);
      }
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'preview opens the real eatery layout and returns to its filtered feed',
    (tester) async {
      await tester.pumpWidget(const CommunityPreviewApp());
      await tester.pumpAndSettle();
      await _tap(tester, find.text('Reviews'));
      final eateryLink = find.widgetWithText(TextButton, 'Lovelite').first;
      await tester.scrollUntilVisible(
        eateryLink,
        180,
        scrollable: find.byType(Scrollable).first,
      );
      await tester.pumpAndSettle();
      final feedScroll = find.byType(Scrollable).first;
      final originOffset = tester
          .state<ScrollableState>(feedScroll)
          .position
          .pixels;
      await _tap(tester, eateryLink);
      expect(find.byType(CarinderiaDetailsScreen), findsOneWidget);
      expect(find.textContaining('Demo catalog'), findsNothing);
      await _tap(tester, find.text('Reviews'));
      expect(find.text('Community reviews'), findsOneWidget);
      expect(find.text('Write a review'), findsOneWidget);
      expect(find.byTooltip('Open comments'), findsWidgets);
      await _tap(tester, find.text('Back'));
      expect(find.byType(CommunityScreen), findsOneWidget);
      expect(
        tester.state<ScrollableState>(feedScroll).position.pixels,
        closeTo(originOffset, 1),
      );
      final reviewsFilter = find.widgetWithText(ChoiceChip, 'Reviews');
      await tester.scrollUntilVisible(
        reviewsFilter,
        -200,
        scrollable: feedScroll,
      );
      expect(tester.widget<ChoiceChip>(reviewsFilter).selected, isTrue);
    },
  );

  testWidgets(
    'food image keeps its dimensions through loading, success, and failure',
    (tester) async {
      final food = FoodItem.fromMap('test', {
        'name': 'Fixture meal',
        'imageUrl': 'https://example.test/meal.jpg',
      });
      final success = _DeferredPhoto();
      final failure = _DeferredPhoto();
      final photo = find.byType(FoodPhoto);
      Future<void> mount(FoodItem item, [_DeferredPhoto? provider]) =>
          tester.pumpWidget(
            MaterialApp(
              home: Center(
                child: SizedBox(
                  width: 150,
                  height: 90,
                  child: FoodPhoto(food: item, imageProvider: provider),
                ),
              ),
            ),
          );
      final semantics = tester.ensureSemantics();
      await mount(food, success);
      expect(find.bySemanticsLabel('Loading food photo'), findsOneWidget);
      expect(tester.getSize(photo), const Size(150, 90));
      final recorder = ui.PictureRecorder();
      Canvas(recorder).drawColor(Colors.orange, BlendMode.src);
      final picture = recorder.endRecording();
      success.frame.complete(ImageInfo(image: picture.toImageSync(2, 2)));
      picture.dispose();
      await tester.pumpAndSettle();
      expect(find.bySemanticsLabel('Fixture meal photo'), findsOneWidget);
      expect(tester.getSize(photo), const Size(150, 90));

      await mount(food, failure);
      failure.frame.completeError(StateError('Image request failed'));
      await tester.pumpAndSettle();
      expect(find.bySemanticsLabel('Food photo unavailable'), findsOneWidget);
      expect(tester.getSize(photo), const Size(150, 90));
      expect(tester.takeException(), isNull);
      final tortangTalong = sampleSulitFinds.singleWhere(
        (item) => item.name.startsWith('Tortang Talong'),
      );
      await mount(tortangTalong);
      expect(
        (tester.widget<Image>(find.byType(Image)).image as NetworkImage).url,
        tortangTalong.imageUrl,
      );
      semantics.dispose();
    },
  );

  test('directions require an explicit trusted destination', () {
    expect(verifiedDirectionsUri(null), isNull);
    expect(
      verifiedDirectionsUri('https://www.google.com/maps/dir/?api=1'),
      isNull,
    );
    expect(
      verifiedDirectionsUri(
        'https://example.test/maps/dir/?api=1&destination=UST',
      ),
      isNull,
    );
    expect(
      verifiedDirectionsUri(
        'https://www.google.com/maps/dir/?api=1&destination=UST',
      ),
      isNotNull,
    );
    expect(
      verifiedDirectionsUri('https://maps.apple.com/?daddr=UST'),
      isNotNull,
    );
  });
}
