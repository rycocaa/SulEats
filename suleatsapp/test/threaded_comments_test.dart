import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:suleatsapp/dev/community_preview_interactions.dart';
import 'package:suleatsapp/dev/community_preview_posts.dart';
import 'package:suleatsapp/services/firebase_service.dart';
import 'package:suleatsapp/widgets/community_post_interactions.dart';

const _postId = 'demo-establishment-lovelite';
final _composer = find.byType(TextField);

Finder _row(String id) => find.byKey(ValueKey('comment-$id'));
Finder _reply(String id) =>
    find.descendant(of: _row(id), matching: find.text('Reply'));
Finder _menu(String id) =>
    find.descendant(of: _row(id), matching: find.byTooltip('Comment actions'));

class _FailingStore extends CommunityPreviewInteractions {
  bool _failed = false;

  @override
  Future<void> addComment(
    String postId,
    String body, {
    String? replyToCommentId,
  }) async {
    if (!_failed) {
      _failed = true;
      throw const SubmissionException('Connection lost. Try again.');
    }
    await super.addComment(postId, body, replyToCommentId: replyToCommentId);
  }
}

Future<void> _tap(WidgetTester tester, Finder target) async {
  await tester.pumpAndSettle();
  await tester.ensureVisible(target);
  await tester.pumpAndSettle();
  await tester.tap(target);
  await tester.pumpAndSettle();
}

Future<void> _open(
  WidgetTester tester,
  CommunityPreviewInteractions store, {
  String id = _postId,
}) async {
  addTearDown(store.dispose);
  await tester.pumpWidget(
    MaterialApp(
      home: Scaffold(
        body: SingleChildScrollView(
          child: InteractiveCommunityPost(
            post: communityPreviewPosts.firstWhere((item) => item.id == id),
            interactions: store,
          ),
        ),
      ),
    ),
  );
  await tester.pumpAndSettle();
  await _tap(tester, find.byTooltip('Open comments'));
}

void main() {
  test(
    'preview stores reply targets and rejects references outside the post',
    () async {
      final store = CommunityPreviewInteractions();
      addTearDown(store.dispose);
      await store.addComment(
        _postId,
        'A reply',
        replyToCommentId: 'demo-comment-one',
      );
      await store.addComment(
        _postId,
        'A follow-up',
        replyToCommentId: 'demo-new-0',
      );
      final rows = (await store.watchComments(_postId).first).comments;
      final second = rows.singleWhere((comment) => comment.id == 'demo-new-1');
      expect(second.parentCommentId, 'demo-comment-one');
      expect(second.replyToCommentId, 'demo-new-0');
      await expectLater(
        store.addComment(
          'demo-meal-lovelite',
          'Wrong post',
          replyToCommentId: second.id,
        ),
        throwsA(isA<SubmissionException>()),
      );
    },
  );

  testWidgets(
    'short empty sheet stays compact and composer clears the keyboard',
    (tester) async {
      tester.view.devicePixelRatio = 1;
      tester.view.physicalSize = const Size(320, 640);
      addTearDown(tester.view.resetDevicePixelRatio);
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetViewInsets);
      await _open(tester, _FailingStore(), id: 'demo-meal-lovelite');

      expect(find.text('Comments (0)'), findsOneWidget);
      expect(find.text('Start the conversation.'), findsOneWidget);
      expect(tester.getSize(find.byType(BottomSheet)).height, lessThan(350));
      final send = find.widgetWithIcon(IconButton, Icons.send_rounded);
      expect(tester.widget<IconButton>(send).onPressed, isNull);
      expect(find.text('0 / 1000'), findsNothing);

      await tester.tap(_composer);
      tester.view.viewInsets = const FakeViewPadding(bottom: 255);
      await tester.enterText(_composer, List.filled(950, 'a').join());
      await tester.pumpAndSettle();
      expect(find.text('950 / 1000'), findsOneWidget);
      expect(tester.getBottomRight(send).dy, lessThanOrEqualTo(385));
      expect(tester.takeException(), isNull);

      await tester.enterText(_composer, 'Keep this draft');
      await _tap(tester, find.byTooltip('Send comment'));
      expect(find.text('Connection lost. Try again.'), findsOneWidget);
      expect(
        tester.widget<TextField>(_composer).controller!.text,
        'Keep this draft',
      );
      await _tap(tester, find.byTooltip('Send comment'));
      expect(find.text('Comments (1)'), findsOneWidget);
      expect(tester.widget<TextField>(_composer).controller!.text, isEmpty);
    },
  );

  testWidgets(
    'reply to a reply persists at the same indentation and can be edited or deleted',
    (tester) async {
      final store = CommunityPreviewInteractions();
      await _open(tester, store);
      expect(find.text('Comments (4)'), findsOneWidget);
      await _tap(tester, _reply('demo-comment-one'));
      expect(find.text('Replying to Rafi M.'), findsOneWidget);
      expect(tester.widget<TextField>(_composer).focusNode!.hasFocus, isTrue);
      expect(find.text('Write a reply...'), findsOneWidget);
      await _tap(tester, find.byTooltip('Cancel reply'));
      expect(find.text('Add a comment...'), findsOneWidget);

      await _tap(tester, _reply('demo-comment-one'));
      await tester.enterText(_composer, 'My first reply');
      await _tap(tester, find.byTooltip('Send reply'));
      expect(find.text('My first reply'), findsOneWidget);
      expect(find.text('Comments (5)'), findsOneWidget);

      await _tap(tester, _reply('demo-new-0'));
      await tester.enterText(_composer, 'Another reply in the same thread');
      await _tap(tester, find.byTooltip('Send reply'));
      expect(find.text('Comments (6)'), findsOneWidget);
      expect(
        tester.getTopLeft(find.text('My first reply')).dx,
        tester.getTopLeft(find.text('Another reply in the same thread')).dx,
      );
      final sheet = find.byType(BottomSheet);
      final initialHeight = tester.getSize(sheet).height;
      await _tap(tester, find.byTooltip('Expand comments'));
      expect(tester.getSize(sheet).height, greaterThan(initialHeight));

      await _tap(tester, find.byTooltip('Close comments'));
      await _tap(tester, find.byTooltip('Open comments'));
      await _tap(tester, find.text('View 2 replies'));
      await _tap(tester, _menu('demo-new-0'));
      await _tap(tester, find.text('Edit'));
      await tester.enterText(find.byType(TextField).last, 'Edited first reply');
      await _tap(tester, find.text('Save changes'));
      expect(find.text('Edited first reply'), findsOneWidget);
      await _tap(tester, _menu('demo-new-0'));
      await _tap(tester, find.text('Delete'));
      await _tap(tester, find.text('Delete'));
      expect(find.text('Edited first reply'), findsNothing);
      expect(find.text('Another reply in the same thread'), findsOneWidget);
      expect(find.text('Comments (5)'), findsOneWidget);
      await _tap(tester, find.text('Hide replies'));
      expect(find.text('Another reply in the same thread'), findsNothing);
    },
  );

  testWidgets(
    'deleted roots show surviving replies and nonowners can report replies',
    (tester) async {
      final store = CommunityPreviewInteractions();
      await _open(tester, store);
      expect(find.text('Comment deleted'), findsOneWidget);
      await _tap(tester, find.text('View 1 reply').last);
      expect(find.text('They also have a few tables inside.'), findsOneWidget);
      expect(_reply('demo-comment-retained'), findsNothing);
      await _tap(tester, find.text('View 1 reply').first);
      await _tap(tester, _menu('demo-comment-reply'));
      expect(find.text('Edit'), findsNothing);
      expect(find.text('Delete'), findsNothing);
      await _tap(tester, find.text('Report'));
      await _tap(tester, find.text('Reason'));
      await _tap(tester, find.text('Spam').last);
      await _tap(tester, find.text('Submit report'));
      expect(find.text('Demo report saved locally.'), findsOneWidget);
      await _tap(tester, find.text('Close'));

      await _tap(tester, _menu('demo-comment-two'));
      await _tap(tester, find.text('Delete'));
      await _tap(tester, find.text('Delete'));
      expect(find.text('Comments (3)'), findsOneWidget);
      expect(find.text('Comment deleted'), findsNWidgets(2));
      expect(find.text('I went a little before noon.'), findsNothing);
      expect(find.text('I’ll try going earlier next time.'), findsOneWidget);
    },
  );
}
