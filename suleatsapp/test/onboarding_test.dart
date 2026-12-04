import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:suleatsapp/onboarding/onboarding_preferences.dart';
import 'package:suleatsapp/onboarding/onboarding_startup.dart';
import 'package:suleatsapp/onboarding/onboarding_theme.dart';
import 'package:suleatsapp/onboarding/welcome_screen.dart';

void main() {
  testWidgets('All previews fit a 360 by 640 phone at normal text size', (
    tester,
  ) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(360, 640);
    tester.view.padding = const FakeViewPadding(top: 24, bottom: 16);
    addTearDown(tester.view.resetDevicePixelRatio);
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetPadding);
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
    await tester.pumpWidget(_app(store: _TestStore(), authenticated: false));
    await tester.pumpAndSettle();

    void expectPageFits(String bottomLabel) {
      final verticalScroll = find.byWidgetPredicate(
        (widget) =>
            widget is Scrollable && widget.axisDirection == AxisDirection.down,
      );
      expect(verticalScroll, findsNothing);
      expect(
        tester.getBottomLeft(find.text(bottomLabel)).dy,
        lessThanOrEqualTo(tester.getBottomLeft(find.byType(PageView)).dy),
      );
      expect(tester.takeException(), isNull);
    }

    expectPageFits('₱5 left');
    expect(find.text('Kainan nearby'), findsNothing);
    for (final label in [
      'Chicken Inasal + Rice',
      'Green Place',
      '₱95',
      '₱5 left',
    ]) {
      expect(find.text(label), findsOneWidget);
      expect(find.text(label).hitTestable(), findsNothing);
    }
    expect(
      tester
          .widgetList<Image>(find.byType(Image))
          .any(
            (image) =>
                image.image is AssetImage &&
                (image.image as AssetImage).assetName ==
                    'assets/onboarding/inasal.jpg',
          ),
      isTrue,
    );
    final budgetLabel = find.text('What’s your budget today?');
    expect(tester.widget<Text>(budgetLabel).style?.color, Colors.white);
    final contrast = 1.05 / (OnboardingTheme.action.computeLuminance() + 0.05);
    expect(contrast, greaterThanOrEqualTo(4.5));
    await tester.tap(find.text('Next'));
    await tester.pumpAndSettle();

    expectPageFits('Get directions · 4 min (300 m)');
    expect(find.text('Get directions · 4 min (300 m)'), findsOneWidget);
    await tester.tap(find.text('Next'));
    await tester.pumpAndSettle();

    expectPageFits('Comment');
    expect(find.text('Nicole'), findsOneWidget);
    expect(find.widgetWithText(CircleAvatar, 'N'), findsOneWidget);
    expect(find.text('Faith'), findsNothing);
    expect(find.text('Review'), findsNothing);
    final badge = find.text('Sulit find');
    expect(badge, findsOneWidget);
    expect(tester.widget<Text>(badge).style?.color, const Color(0xFF38644D));
    expect(find.byIcon(Icons.auto_awesome), findsOneWidget);
  });

  testWidgets('Splash, swipe, Next, and Get started on a narrow phone', (
    tester,
  ) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(320, 568);
    addTearDown(tester.view.resetDevicePixelRatio);
    addTearDown(tester.view.resetPhysicalSize);
    final read = Completer<bool>();
    final store = _TestStore()..pendingRead = read.future;
    await tester.pumpWidget(_app(store: store, authenticated: false));
    expect(find.byKey(const Key('onboarding-splash')), findsOneWidget);

    read.complete(false);
    await tester.pumpAndSettle();
    expect(find.text('Set your budget.'), findsOneWidget);
    expect(find.bySemanticsLabel('Page 1 of 3'), findsOneWidget);
    expect(
      tester
          .widgetList<Image>(find.byType(Image))
          .any(
            (image) =>
                (image.image as AssetImage).assetName == OnboardingTheme.logo,
          ),
      isTrue,
    );
    expect(find.byType(BackButton), findsNothing);
    final findMeals = find.text('Find meals');
    await tester.ensureVisible(findMeals);
    await tester.pumpAndSettle();
    expect(findMeals, findsOneWidget);
    expect(findMeals.hitTestable(), findsNothing);
    expect(
      find.widgetWithText(FilledButton, 'Next').hitTestable(),
      findsOneWidget,
    );
    await tester.drag(find.byType(PageView), const Offset(-250, 0));
    await tester.pumpAndSettle();
    expect(find.text('Explore nearby eateries.'), findsOneWidget);
    expect(find.bySemanticsLabel('Page 2 of 3'), findsOneWidget);
    final directions = find.text('Get directions · 4 min (300 m)');
    await tester.ensureVisible(directions);
    await tester.pumpAndSettle();
    expect(directions, findsOneWidget);
    expect(directions.hitTestable(), findsNothing);
    expect(tester.takeException(), isNull);
    await tester.tap(find.widgetWithText(FilledButton, 'Next'));
    await tester.pumpAndSettle();
    expect(find.text('Share your sulit finds.'), findsOneWidget);
    expect(find.bySemanticsLabel('Page 3 of 3'), findsOneWidget);
    final createPost = find.text('Create a post');
    await tester.ensureVisible(createPost);
    await tester.pumpAndSettle();
    expect(createPost, findsOneWidget);
    expect(createPost.hitTestable(), findsNothing);
    expect(tester.takeException(), isNull);
    await tester.ensureVisible(find.text('Helpful'));
    await tester.pumpAndSettle();
    expect(find.text('Helpful').hitTestable(), findsNothing);
    expect(
      find.widgetWithText(FilledButton, 'Get started').hitTestable(),
      findsOneWidget,
    );
    await tester.tap(find.widgetWithText(FilledButton, 'Get started'));
    await tester.pumpAndSettle();
    expect(store.completed, isTrue);
    expect(store.saves, 1);
    expect(find.byType(WelcomeScreen), findsOneWidget);
    expect(find.text('Make every meal sulit.'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('Skip waits for local save and a later launch opens Welcome', (
    tester,
  ) async {
    final save = Completer<void>();
    final store = _TestStore()..pendingSave = save.future;
    await tester.pumpWidget(_app(store: store, authenticated: false));
    await tester.pumpAndSettle();
    final skip = find.widgetWithText(TextButton, 'Skip');
    await tester.tap(skip);
    await tester.pump();
    expect(find.byType(WelcomeScreen), findsNothing);
    expect(tester.widget<TextButton>(skip).onPressed, isNull);
    save.complete();
    await tester.pumpAndSettle();
    expect(store.saves, 1);
    expect(find.byType(WelcomeScreen), findsOneWidget);

    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pumpWidget(_app(store: store, authenticated: false));
    await tester.pumpAndSettle();
    expect(find.byType(WelcomeScreen), findsOneWidget);
    expect(find.text('Skip'), findsNothing);
  });

  testWidgets(
    'Unknown session shows splash and authenticated session opens Home',
    (tester) async {
      final store = _TestStore();
      await tester.pumpWidget(_app(store: store, authenticated: null));
      expect(find.byKey(const Key('onboarding-splash')), findsOneWidget);
      await tester.pumpWidget(_app(store: store, authenticated: true));
      await tester.pumpAndSettle();
      expect(find.text('Existing Home'), findsOneWidget);
      expect(store.reads, 0);
    },
  );

  testWidgets('Welcome delegates account, login, and guest navigation', (
    tester,
  ) async {
    void open(BuildContext context, String label) => Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => Scaffold(body: Center(child: Text(label))),
      ),
    );
    await tester.pumpWidget(
      MaterialApp(
        home: OnboardingStartup(
          store: _TestStore(completed: true),
          isAuthenticated: false,
          homeBuilder: (_) => const SizedBox.shrink(),
          onCreateAccount: (context) => open(context, 'Registration route'),
          onLogin: (context) => open(context, 'Login route'),
          onExplore: (context) => open(context, 'Guest route'),
        ),
      ),
    );
    await tester.pumpAndSettle();
    for (final (label, route) in [
      ('Create an account', 'Registration route'),
      ('Log in', 'Login route'),
      ('Explore SulEats', 'Guest route'),
    ]) {
      await tester.tap(find.text(label));
      await tester.pumpAndSettle();
      expect(find.text(route), findsOneWidget);
      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();
      expect(find.byType(WelcomeScreen), findsOneWidget);
    }
  });

  testWidgets('A completion write failure leaves onboarding retryable', (
    tester,
  ) async {
    final save = Completer<void>();
    final store = _TestStore()..pendingSave = save.future;
    await tester.pumpWidget(_app(store: store, authenticated: false));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Skip'));
    await tester.pump();
    save.completeError(StateError('Test write failure'));
    await tester.pumpAndSettle();
    expect(
      find.text('Could not save your progress. Try again.'),
      findsOneWidget,
    );
    expect(store.completed, isFalse);
    store.pendingSave = null;
    await tester.tap(find.text('Skip'));
    await tester.pumpAndSettle();
    expect(find.byType(WelcomeScreen), findsOneWidget);
  });
}

Widget _app({required _TestStore store, required bool? authenticated}) =>
    MaterialApp(
      home: OnboardingStartup(
        store: store,
        isAuthenticated: authenticated,
        homeBuilder: (_) => const Scaffold(body: Text('Existing Home')),
        onCreateAccount: (_) {},
        onLogin: (_) {},
        onExplore: (_) {},
      ),
    );

class _TestStore implements OnboardingStore {
  _TestStore({this.completed = false});

  bool completed;
  Future<bool>? pendingRead;
  Future<void>? pendingSave;
  int reads = 0;
  int saves = 0;

  @override
  Future<bool> isComplete() async {
    reads++;
    return pendingRead ?? completed;
  }

  @override
  Future<void> markComplete() async {
    saves++;
    await pendingSave;
    completed = true;
  }
}
