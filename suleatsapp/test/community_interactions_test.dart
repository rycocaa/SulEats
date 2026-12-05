import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:suleatsapp/dev/community_preview.dart';
import 'package:suleatsapp/dev/community_preview_interactions.dart';
import 'package:suleatsapp/dev/community_preview_posts.dart';
import 'package:suleatsapp/models/community_comment.dart';
import 'package:suleatsapp/models/community_post.dart';
import 'package:suleatsapp/services/community_interactions.dart';
import 'package:suleatsapp/widgets/community_detail_posts.dart';
import 'package:suleatsapp/widgets/community_post_interactions.dart';

class _ListenerAuditStore extends CommunityPreviewInteractions {
  final comments = StreamController<CommentsSnapshot>.broadcast();
  int voteReads = 0;

  @override
  Stream<bool> watchHelpful(String postId) {
    if (voteReads++ == 0) {
      return Stream.error(
        FirebaseException(plugin: 'cloud_firestore', code: 'permission-denied'),
      );
    }
    return Stream.value(false);
  }

  @override
  Stream<CommentsSnapshot> watchComments(String postId) => comments.stream;
}

class _VoteStore extends CommunityPreviewInteractions {
  final votes = StreamController<bool>.broadcast();
  final counts = StreamController<int>.broadcast();
  final actions = <bool>[];
  final writes = <Completer<int>>[];

  @override
  Stream<bool> watchHelpful(String postId) => votes.stream;

  @override
  Stream<int> watchHelpfulCount(String postId) => counts.stream;

  @override
  Future<int> setHelpful(String postId, bool helpful) {
    actions.add(helpful);
    final pending = Completer<int>();
    writes.add(pending);
    return pending.future;
  }
}

Future<void> _mountVoteCard(
  WidgetTester tester,
  _VoteStore store,
  ValueNotifier<CommunityPost> post,
) async {
  addTearDown(() async {
    post.dispose();
    await store.votes.close();
    await store.counts.close();
    store.dispose();
  });
  await tester.pumpWidget(
    MaterialApp(
      home: Scaffold(
        body: SingleChildScrollView(
          child: ValueListenableBuilder(
            valueListenable: post,
            builder: (context, value, _) =>
                InteractiveCommunityPost(post: value, interactions: store),
          ),
        ),
      ),
    ),
  );
}

void main() {
  testWidgets(
    'Demo Helpful votes and comment changes persist across reopening',
    (tester) async {
      await tester.pumpWidget(const CommunityPreviewApp());
      await tester.pumpAndSettle();
      const first = ValueKey('demo-establishment-lovelite');
      final card = find.byKey(first);
      final otherCard = find.byKey(const ValueKey('demo-meal-lovelite'));
      final comments = find.descendant(
        of: card,
        matching: find.byTooltip('Open comments'),
      );
      Finder otherAction(String text) =>
          find.descendant(of: otherCard, matching: find.text(text));

      expect(find.text('Demo preview'), findsOneWidget);
      await _tapVisible(tester, comments);
      expect(
        find.text('Thanks for the tip about when the line is shorter.'),
        findsOneWidget,
      );
      await tester.enterText(find.byType(TextField), 'A new local comment');
      await _tapVisible(tester, find.byTooltip('Send comment'));
      expect(find.text('A new local comment'), findsOneWidget);
      await _tapVisible(tester, find.byTooltip('Close comments'));

      await _tapVisible(tester, comments);
      final newComment = find.byKey(const ValueKey('comment-demo-new-0'));
      final menu = find.descendant(
        of: newComment,
        matching: find.byTooltip('Comment actions'),
      );
      await _tapVisible(tester, menu);
      await _tapVisible(tester, find.text('Edit'));
      await tester.enterText(
        find.byType(TextField).last,
        'Edited local comment',
      );
      await _tapVisible(tester, find.text('Save changes'));
      expect(find.text('Edited local comment'), findsOneWidget);
      final edited = find.byKey(const ValueKey('comment-demo-new-0'));
      await _tapVisible(
        tester,
        find.descendant(
          of: edited,
          matching: find.byTooltip('Comment actions'),
        ),
      );
      await _tapVisible(tester, find.text('Delete'));
      expect(find.text('Delete comment?'), findsOneWidget);
      await _tapVisible(tester, find.text('Delete'));
      expect(find.text('Edited local comment'), findsNothing);

      await _tapVisible(tester, find.byTooltip('Close comments'));
      await tester.scrollUntilVisible(
        otherAction('Helpful'),
        160,
        scrollable: find.byType(Scrollable).first,
      );
      await _tapVisible(tester, otherAction('Helpful'));
      expect(otherAction('Helpful · 1'), findsOneWidget);
      await _tapVisible(tester, otherAction('Helpful · 1'));
      expect(otherAction('Helpful'), findsOneWidget);
    },
  );

  testWidgets('Helpful listener exposes a denial and retries without voting', (
    tester,
  ) async {
    final store = _ListenerAuditStore();
    addTearDown(store.dispose);
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: InteractiveCommunityPost(
            post: communityPreviewPosts[1],
            interactions: store,
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('Helpful unavailable'), findsOneWidget);
    expect(
      find.byTooltip('Your account does not have permission for this action.'),
      findsOneWidget,
    );
    await _tapVisible(tester, find.text('Helpful unavailable'));
    expect(find.text('Helpful'), findsOneWidget);
    expect(store.voteReads, 2);
  });

  testWidgets(
    'comment count requires a confirmed snapshot and is cleared on denial',
    (tester) async {
      final store = _ListenerAuditStore();
      addTearDown(store.dispose);
      addTearDown(store.comments.close);
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: InteractiveCommunityPost(
              post: communityPreviewPosts[1],
              interactions: store,
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.byTooltip('Open comments'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 400));
      expect(find.text('Comments (0)'), findsNothing);
      store.comments.add(const CommentsSnapshot([], isCountConfirmed: false));
      await tester.pumpAndSettle();
      expect(find.text('Comments (0)'), findsNothing);
      expect(find.text('Waiting for comments to sync.'), findsOneWidget);
      store.comments.add(const CommentsSnapshot([], isCountConfirmed: true));
      await tester.pumpAndSettle();
      expect(find.text('Comments (0)'), findsOneWidget);
      store.comments.addError(
        FirebaseException(plugin: 'cloud_firestore', code: 'permission-denied'),
      );
      await tester.pumpAndSettle();
      expect(find.text('Comments (0)'), findsNothing);
      expect(
        find.text('Your account does not have permission for this action.'),
        findsOneWidget,
      );
    },
  );

  testWidgets(
    'Helpful reacts immediately, serializes taps, and reconciles atomic votes and removals',
    (tester) async {
      final store = _VoteStore();
      final post = ValueNotifier(
        communityPreviewPosts[1].copyWith(helpfulCount: 11),
      );
      await _mountVoteCard(tester, store, post);
      store.votes.add(false);
      await tester.pumpAndSettle();
      const inactive = Color(0xFF75675A);
      const active = Color(0xFFB74A00);
      final button = find.widgetWithText(TextButton, 'Helpful · 11');
      expect(
        tester.widget<TextButton>(button).style!.foregroundColor!.resolve({}),
        inactive,
      );
      await tester.tap(button);
      await tester.tap(button);
      await tester.pump();
      final optimistic = find.widgetWithText(TextButton, 'Helpful · 12');
      expect(store.actions, [true]);
      expect(tester.widget<TextButton>(optimistic).onPressed, isNull);
      expect(
        tester
            .widget<TextButton>(optimistic)
            .style!
            .foregroundColor!
            .resolve({}),
        active,
      );
      expect(find.byIcon(Icons.thumb_up), findsOneWidget);

      // Feed and private vote can both signal the write before its Future ends.
      store.votes.add(true);
      post.value = post.value.copyWith(helpfulCount: 12);
      await tester.pump();
      expect(optimistic, findsOneWidget);
      expect(find.text('Helpful · 13'), findsNothing);
      store.writes.first.complete(12);
      await tester.pump();

      // An earlier feed count cannot overwrite the receipt while the direct
      // listener catches up. A later count from another voter is displayed.
      post.value = post.value.copyWith(helpfulCount: 11);
      await tester.pump();
      expect(optimistic, findsOneWidget);
      store.votes.add(true);
      store.counts.add(12);
      await tester.pump();
      store.counts.add(15);
      await tester.pump();
      await tester.tap(find.text('Helpful · 15'));
      await tester.pump();
      expect(store.actions, [true, false]);
      expect(find.text('Helpful · 14'), findsOneWidget);
      expect(find.byIcon(Icons.thumb_up_outlined), findsOneWidget);
      store.writes.last.complete(14);
      await tester.pump();
      store.votes.add(false);
      store.counts.add(14);
      await tester.pumpAndSettle();
      expect(find.text('Helpful · 14'), findsOneWidget);
    },
  );

  testWidgets('failed vote restores count and selection and can be retried', (
    tester,
  ) async {
    final store = _VoteStore();
    final post = ValueNotifier(communityPreviewPosts[1]);
    await _mountVoteCard(tester, store, post);
    store.votes.add(false);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Helpful'));
    await tester.pump();
    expect(find.text('Helpful · 1'), findsOneWidget);
    store.writes.first.completeError(StateError('Transaction failed'));
    await tester.pump();
    expect(find.text('Helpful'), findsOneWidget);
    expect(find.byIcon(Icons.thumb_up_outlined), findsOneWidget);
    expect(find.text('Could not save vote. Try again.'), findsOneWidget);
    await tester.tap(find.text('Helpful'));
    await tester.pump();
    expect(store.actions, [true, true]);
    store.writes.last.complete(1);
    await tester.pumpAndSettle();
    expect(find.text('Helpful · 1'), findsOneWidget);
  });

  testWidgets('authors still see counts and cannot vote on their own posts', (
    tester,
  ) async {
    final store = _VoteStore();
    final post = ValueNotifier(
      communityPreviewPosts.first.copyWith(helpfulCount: 12),
    );
    await _mountVoteCard(tester, store, post);
    await tester.pumpAndSettle();
    final button = find.widgetWithText(TextButton, 'Helpful · 12');
    expect(tester.widget<TextButton>(button).onPressed, isNull);
    expect(store.votes.hasListener, isFalse);
    await tester.tap(button);
    expect(store.actions, isEmpty);
    final comments = find.byTooltip('Open comments');
    expect(tester.getSize(button).width, tester.getSize(comments).width);
    expect(tester.getSize(button).height, greaterThanOrEqualTo(48));
    expect(find.byType(VerticalDivider), findsOneWidget);
  });

  testWidgets(
    'footer count distinguishes loading, empty, active replies, and deleted parents',
    (tester) async {
      final store = _ListenerAuditStore();
      addTearDown(store.dispose);
      addTearDown(store.comments.close);
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: CommunityDetailPosts(
              filter: CommunityDetailFilter.reviews,
              posts: Stream.value([communityPreviewPosts[1]]),
              interactions: store,
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      final button = find.byTooltip('Open comments');
      void label(String expected) => expect(
        find.descendant(of: button, matching: find.text(expected)),
        findsOneWidget,
      );
      const parent = CommunityComment(
        id: 'root',
        userId: 'other',
        author: 'Other',
        body: 'Top-level',
      );
      const reply = CommunityComment(
        id: 'reply',
        userId: 'other',
        author: 'Other',
        body: 'Reply',
        parentCommentId: 'root',
      );
      label('Comments');
      store.comments.add(const CommentsSnapshot([], isCountConfirmed: false));
      await tester.pump();
      label('Comments');
      store.comments.add(const CommentsSnapshot([], isCountConfirmed: true));
      await tester.pump();
      label('Comment');
      store.comments.add(
        const CommentsSnapshot([parent], isCountConfirmed: true),
      );
      await tester.pumpAndSettle();
      label('Comment · 1');
      store.comments.add(
        const CommentsSnapshot([parent, reply], isCountConfirmed: true),
      );
      await tester.pumpAndSettle();
      label('Comment · 2');
      store.comments.add(
        CommentsSnapshot([
          parent.copyWith(body: '', deletedAt: DateTime.now()),
          reply,
        ], isCountConfirmed: true),
      );
      await tester.pumpAndSettle();
      label('Comment · 1');
      store.comments.addError(StateError('Unavailable'));
      await tester.pumpAndSettle();
      label('Comments');
    },
  );

  testWidgets(
    'A shared detail card has owner actions and can report another post',
    (tester) async {
      final store = CommunityPreviewInteractions();
      addTearDown(store.dispose);
      final first = communityPreviewPosts.first;
      final another = communityPreviewPosts[1];
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: SingleChildScrollView(
              child: CommunityDetailPosts(
                filter: CommunityDetailFilter.reviews,
                posts: store.watchPosts().map(
                  (posts) => posts
                      .where((post) => post.carinderiaId == 'lovelite')
                      .toList(),
                ),
                interactions: store,
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      Finder postMenu(String id) => find.descendant(
        of: find.byKey(ValueKey(id)),
        matching: find.byTooltip('Post actions'),
      );
      await _tapVisible(tester, postMenu(another.id));
      expect(find.text('Edit'), findsNothing);
      expect(find.text('Delete'), findsNothing);
      await _tapVisible(tester, find.text('Report'));
      await _tapVisible(tester, find.text('Reason'));
      await _tapVisible(tester, find.text('Incorrect information').last);
      await _tapVisible(tester, find.text('Submit report'));
      expect(find.text('Demo report saved locally.'), findsOneWidget);
      await _tapVisible(tester, find.text('Close'));

      await _tapVisible(tester, postMenu(first.id));
      await _tapVisible(tester, find.text('Edit'));
      await tester.enterText(find.byType(TextField), 'Edited preview review');
      await _tapVisible(tester, find.text('Save changes'));
      expect(find.text('Edited preview review'), findsOneWidget);
      await _tapVisible(tester, postMenu(first.id));
      await _tapVisible(tester, find.text('Delete'));
      await _tapVisible(tester, find.text('Delete'));
      expect(find.text('Edited preview review'), findsNothing);
      expect(find.byType(InteractiveCommunityPost), findsOneWidget);
    },
  );
}

Future<void> _tapVisible(WidgetTester tester, Finder finder) async {
  await tester.ensureVisible(finder);
  await tester.pumpAndSettle();
  await tester.tap(finder.hitTestable());
  await tester.pumpAndSettle();
}
