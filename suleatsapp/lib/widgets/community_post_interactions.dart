import 'dart:async';

import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import '../models/community_comment.dart';
import '../models/community_post.dart';
import '../services/community_interactions.dart';
import '../services/firebase_service.dart';
import '../theme/app_theme.dart';
import '../theme/community_theme.dart';
import 'community_post_card.dart';
import 'food_review_form.dart';

enum _Action { edit, photo, delete, report }

class InteractiveCommunityPost extends StatefulWidget {
  const InteractiveCommunityPost({
    super.key,
    required this.post,
    this.interactions,
    this.eateryName,
    this.mealName,
    this.currentPrice,
    this.inCommunityFeed = false,
    this.showSulitFind = false,
    this.onViewMeal,
    this.onEateryTap,
  });

  final CommunityPost post;
  final CommunityInteractions? interactions;
  final String? eateryName;
  final String? mealName;
  final int? currentPrice;
  final bool inCommunityFeed;
  final bool showSulitFind;
  final VoidCallback? onViewMeal;
  final VoidCallback? onEateryTap;

  @override
  State<InteractiveCommunityPost> createState() =>
      _InteractiveCommunityPostState();
}

class _InteractiveCommunityPostState extends State<InteractiveCommunityPost> {
  @override
  Widget build(BuildContext context) {
    final post = widget.post;
    final interactions = widget.interactions;
    final uid = interactions?.userId;
    return CommunityPostCard(
      post: post,
      eateryName: widget.eateryName,
      mealName: widget.mealName,
      currentPrice: widget.currentPrice,
      inCommunityFeed: widget.inCommunityFeed,
      showSulitFind: widget.showSulitFind,
      onViewMeal: widget.onViewMeal,
      onEateryTap: widget.onEateryTap,
      overflowMenu: interactions == null || uid == null
          ? null
          : _ActionMenu(
              label: 'Post actions',
              isOwner: uid == post.userId,
              canChangePhoto: post.type != 'verified_price_update',
              hasPhoto: post.photo != null,
              onSelected: (action) {
                switch (action) {
                  case _Action.edit:
                    if (post.isReview) {
                      showFoodReviewSheet(
                        context,
                        review: post,
                        interactions: interactions,
                      );
                    } else {
                      _showAction(
                        context,
                        title: 'Edit post',
                        body: post.body,
                        submit: (body, _) =>
                            interactions.editPost(post, body: body),
                      );
                    }
                  case _Action.photo:
                    _changePhoto(context, post, interactions);
                  case _Action.delete:
                    _showAction(
                      context,
                      title: 'Delete post?',
                      confirmation:
                          'This removes the post and its discussion from the feed.',
                      submit: (_, _) => interactions.deletePost(post),
                    );
                  case _Action.report:
                    showCommunityReport(
                      context,
                      interactions,
                      CommunityReportTarget.post(post.id),
                    );
                }
              },
            ),
      interactionArea: interactions == null
          ? null
          : _EngagementFooter(post: post, interactions: interactions),
    );
  }
}

class _EngagementFooter extends StatefulWidget {
  const _EngagementFooter({required this.post, required this.interactions});

  final CommunityPost post;
  final CommunityInteractions interactions;

  @override
  State<_EngagementFooter> createState() => _EngagementFooterState();
}

class _EngagementFooterState extends State<_EngagementFooter>
    with AutomaticKeepAliveClientMixin {
  static const _inactive = Color(0xFF75675A);
  late Stream<CommentsSnapshot> _comments;
  StreamSubscription<bool>? _voteSubscription;
  StreamSubscription<int>? _countSubscription;
  String? _uid;
  bool? _selected;
  int? _serverCount;
  Object? _voteError;
  ({bool selected, int count})? _pending;
  int _binding = 0;

  bool get _canVote => _uid != null && widget.post.userId != _uid;

  @override
  bool get wantKeepAlive => _pending != null;

  @override
  void initState() {
    super.initState();
    _bind();
  }

  @override
  void didUpdateWidget(covariant _EngagementFooter oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.interactions != widget.interactions ||
        oldWidget.post.id != widget.post.id ||
        oldWidget.post.userId != widget.post.userId ||
        _uid != widget.interactions.userId) {
      _bind();
      updateKeepAlive();
    }
  }

  void _bind() {
    _binding++;
    _uid = widget.interactions.userId;
    _pending = null;
    _selected = null;
    _serverCount = null;
    _voteError = null;
    _countSubscription?.cancel();
    _listenForVote();
    _comments = widget.interactions.watchComments(widget.post.id);
  }

  void _listenForVote() {
    _voteSubscription?.cancel();
    if (!_canVote) return;
    _voteSubscription = widget.interactions
        .watchHelpful(widget.post.id)
        .listen(
          (selected) => setState(() {
            _selected = selected;
            _voteError = null;
          }),
          onError: (Object error) => setState(() => _voteError = error),
        );
  }

  Future<void> _toggleVote() async {
    final selected = _selected;
    if (!_canVote ||
        selected == null ||
        _pending != null ||
        _voteError != null) {
      return;
    }
    final binding = _binding;
    final count = _serverCount ?? widget.post.helpfulCount;
    final next = !selected;
    setState(
      () => _pending = (
        selected: next,
        count: (count + (next ? 1 : -1)).clamp(0, double.infinity).toInt(),
      ),
    );
    updateKeepAlive();
    final int committedCount;
    try {
      committedCount = await widget.interactions.setHelpful(
        widget.post.id,
        next,
      );
    } catch (_) {
      if (!mounted || binding != _binding) return;
      setState(() => _pending = null);
      updateKeepAlive();
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Could not save vote. Try again.')),
      );
      return;
    }
    if (!mounted || binding != _binding) return;
    setState(() {
      _pending = null;
      _serverCount = committedCount;
      _selected = next;
      _voteError = null;
    });
    updateKeepAlive();
    // Fresh listeners start after the commit, so older feed events cannot
    // overwrite the acknowledged count.
    _listenForVote();
    _countSubscription?.cancel();
    _countSubscription = widget.interactions
        .watchHelpfulCount(widget.post.id)
        .listen(
          (count) => setState(() => _serverCount = count),
          onError: (Object _) {
            // The last acknowledged count remains visible during an error.
          },
        );
  }

  @override
  void dispose() {
    _voteSubscription?.cancel();
    _countSubscription?.cancel();
    super.dispose();
  }

  TextButton _action({
    required String label,
    required IconData icon,
    required VoidCallback? onPressed,
    Color color = _inactive,
  }) => TextButton.icon(
    style: TextButton.styleFrom(
      foregroundColor: color,
      disabledForegroundColor: color,
      minimumSize: const Size(0, 48),
      padding: const EdgeInsets.symmetric(horizontal: 4),
    ),
    icon: Icon(icon, size: 18),
    label: Text(label, overflow: TextOverflow.ellipsis),
    onPressed: onPressed,
  );

  @override
  Widget build(BuildContext context) {
    super.build(context);
    final selected = _pending?.selected ?? _selected ?? false;
    final total = _pending?.count ?? _serverCount ?? widget.post.helpfulCount;
    final error = _voteError;
    return Row(
      children: [
        Expanded(
          child: error != null && _pending == null
              ? Tooltip(
                  message: SubmissionException.messageFor(
                    error,
                    fallback: 'Could not load your vote. Tap to retry.',
                  ),
                  child: _action(
                    icon: Icons.info_outline,
                    label: 'Helpful unavailable',
                    onPressed: () {
                      setState(() => _voteError = null);
                      _listenForVote();
                    },
                  ),
                )
              : Semantics(
                  selected: selected,
                  child: _action(
                    color: selected ? CommunityTheme.action : _inactive,
                    icon: selected ? Icons.thumb_up : Icons.thumb_up_outlined,
                    label: total == 0 ? 'Helpful' : 'Helpful · $total',
                    onPressed: _canVote && _selected != null && _pending == null
                        ? _toggleVote
                        : null,
                  ),
                ),
        ),
        const SizedBox(
          height: 18,
          child: VerticalDivider(
            width: 1,
            thickness: 1,
            color: AppTheme.border,
          ),
        ),
        Expanded(
          child: StreamBuilder<CommentsSnapshot>(
            key: ValueKey(_binding),
            stream: _comments,
            builder: (context, snapshot) {
              final label = switch (snapshot.data?.confirmedCount) {
                null => 'Comments',
                0 => 'Comment',
                final count => 'Comment · $count',
              };
              return Tooltip(
                message: 'Open comments',
                child: _action(
                  icon: Icons.mode_comment_outlined,
                  label: label,
                  onPressed: () => showModalBottomSheet<void>(
                    context: context,
                    isScrollControlled: true,
                    useSafeArea: true,
                    backgroundColor: Colors.white,
                    shape: const RoundedRectangleBorder(
                      borderRadius: BorderRadius.vertical(
                        top: Radius.circular(24),
                      ),
                    ),
                    clipBehavior: Clip.antiAlias,
                    builder: (_) => _CommentsSheet(
                      postId: widget.post.id,
                      interactions: widget.interactions,
                    ),
                  ),
                ),
              );
            },
          ),
        ),
      ],
    );
  }
}

class _ActionMenu extends StatelessWidget {
  const _ActionMenu({
    required this.label,
    required this.isOwner,
    required this.onSelected,
    this.canChangePhoto = false,
    this.hasPhoto = false,
  });
  final String label;
  final bool isOwner;
  final bool canChangePhoto;
  final bool hasPhoto;
  final ValueChanged<_Action> onSelected;

  @override
  Widget build(BuildContext context) => PopupMenuButton<_Action>(
    tooltip: label,
    icon: const Icon(Icons.more_vert, color: CommunityTheme.action),
    onSelected: onSelected,
    itemBuilder: (_) => [
      if (isOwner) ...[
        const PopupMenuItem(value: _Action.edit, child: Text('Edit')),
        if (canChangePhoto)
          PopupMenuItem(
            value: _Action.photo,
            child: Text(hasPhoto ? 'Change photo' : 'Add photo'),
          ),
        const PopupMenuItem(value: _Action.delete, child: Text('Delete')),
      ],
      const PopupMenuItem(value: _Action.report, child: Text('Report')),
    ],
  );
}

Future<void> showCommunityReport(
  BuildContext context,
  CommunityInteractions interactions,
  CommunityReportTarget target,
) async {
  await _showAction(
    context,
    title:
        'Report ${target.type == ReportTargetType.food ? 'meal' : target.type.name}',
    reportSuccess: interactions.isLocalDemo
        ? 'Demo report saved locally.'
        : 'Report submitted for review.',
    submit: (body, reason) =>
        interactions.report(target, reason: reason!, details: body),
  );
}

/// Lets the poster add, replace or remove the photo on their own post.
Future<void> _changePhoto(
  BuildContext context,
  CommunityPost post,
  CommunityInteractions interactions,
) async {
  final messenger = ScaffoldMessenger.of(context);
  final choice = await showModalBottomSheet<String>(
    context: context,
    builder: (sheetContext) => SafeArea(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          ListTile(
            leading: const Icon(Icons.photo_library_outlined),
            title: Text(post.photo == null ? 'Add photo' : 'Choose a new photo'),
            onTap: () => Navigator.pop(sheetContext, 'pick'),
          ),
          if (post.photo != null)
            ListTile(
              leading: const Icon(Icons.delete_outline),
              title: const Text('Remove photo'),
              onTap: () => Navigator.pop(sheetContext, 'remove'),
            ),
        ],
      ),
    ),
  );
  if (choice == null) return;
  try {
    if (choice == 'pick') {
      final image = await ImagePicker().pickImage(
        source: ImageSource.gallery,
        maxWidth: 1600,
        maxHeight: 1600,
        imageQuality: 90,
      );
      if (image == null) return;
      await interactions.setPostPhoto(post, await image.readAsBytes());
      messenger.showSnackBar(const SnackBar(content: Text('Photo updated.')));
    } else {
      await interactions.removePostPhoto(post);
      messenger.showSnackBar(const SnackBar(content: Text('Photo removed.')));
    }
  } catch (error) {
    messenger.showSnackBar(
      SnackBar(
        content: Text(
          SubmissionException.messageFor(
            error,
            fallback: 'Could not update the photo. Try again.',
          ),
        ),
      ),
    );
  }
}

typedef _SubmitAction = Future<void> Function(String, String?);

Future<void> _showAction(
  BuildContext context, {
  required String title,
  String body = '',
  String? confirmation,
  String? reportSuccess,
  required _SubmitAction submit,
}) async {
  await showDialog<void>(
    context: context,
    builder: (context) => Theme(
      data: CommunityTheme.apply(Theme.of(context)),
      child: _ActionDialog(
        title: title,
        initialBody: body,
        confirmation: confirmation,
        reportSuccess: reportSuccess,
        submit: submit,
      ),
    ),
  );
}

class _ActionDialog extends StatefulWidget {
  const _ActionDialog({
    required this.title,
    required this.initialBody,
    this.confirmation,
    this.reportSuccess,
    required this.submit,
  });
  final String title;
  final String initialBody;
  final String? confirmation;
  final String? reportSuccess;
  bool get report => reportSuccess != null;
  final _SubmitAction submit;

  @override
  State<_ActionDialog> createState() => _ActionDialogState();
}

class _ActionDialogState extends State<_ActionDialog> {
  late final _body = TextEditingController(text: widget.initialBody);
  String? _reason;
  String? _error;
  bool _saving = false;
  bool _reported = false;

  @override
  void dispose() {
    _body.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (_saving) return;
    setState(() {
      _saving = true;
      _error = null;
    });
    try {
      await widget.submit(_body.text, _reason);
      if (!mounted) return;
      if (widget.report) {
        setState(() => _reported = true);
      } else if (ModalRoute.of(context)?.isCurrent == true) {
        Navigator.pop(context);
      }
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _saving = false;
        _error = SubmissionException.messageFor(
          error,
          fallback: 'Could not save this change. Try again.',
        );
      });
    }
  }

  @override
  Widget build(BuildContext context) => AlertDialog(
    title: Text(widget.title),
    scrollable: true,
    content: _reported
        ? Text(widget.reportSuccess!)
        : Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              if (widget.confirmation != null)
                Text(widget.confirmation!)
              else ...[
                if (widget.report)
                  DropdownButtonFormField<String>(
                    decoration: const InputDecoration(labelText: 'Reason'),
                    isExpanded: true,
                    items: [
                      for (final reason in CommunityReportTarget.reasons)
                        DropdownMenuItem(value: reason, child: Text(reason)),
                    ],
                    onChanged: _saving
                        ? null
                        : (reason) => setState(() => _reason = reason),
                  ),
                TextField(
                  controller: _body,
                  enabled: !_saving,
                  minLines: 2,
                  maxLines: 5,
                  maxLength: widget.report ? 500 : 1000,
                  decoration: InputDecoration(
                    labelText: widget.report ? 'Details (optional)' : 'Text',
                  ),
                ),
              ],
              if (_error != null)
                Text(
                  _error!,
                  style: TextStyle(color: Theme.of(context).colorScheme.error),
                ),
            ],
          ),
    actions: [
      TextButton(
        onPressed: _saving && !_reported ? null : () => Navigator.pop(context),
        child: Text(_reported ? 'Close' : 'Cancel'),
      ),
      if (!_reported)
        FilledButton(
          onPressed: _saving || (widget.report && _reason == null)
              ? null
              : _submit,
          child: Text(
            _saving
                ? 'Saving…'
                : widget.report
                ? 'Submit report'
                : widget.confirmation != null
                ? 'Delete'
                : 'Save changes',
          ),
        ),
    ],
  );
}

class _CommentsSheet extends StatefulWidget {
  const _CommentsSheet({required this.postId, required this.interactions});
  final String postId;
  final CommunityInteractions interactions;

  @override
  State<_CommentsSheet> createState() => _CommentsSheetState();
}

class _CommentsSheetState extends State<_CommentsSheet> {
  final _body = TextEditingController();
  final _composerFocus = FocusNode();
  final _expandedThreads = <String>{};
  late final _comments = widget.interactions.watchComments(widget.postId);
  CommunityComment? _replyTo;
  bool _expandedSheet = false;
  bool _saving = false;
  String? _error;

  @override
  void dispose() {
    _body.dispose();
    _composerFocus.dispose();
    super.dispose();
  }

  Future<void> _add() async {
    final draft = _body.text.trim();
    if (_saving || draft.isEmpty) return;
    final target = _replyTo;
    setState(() {
      _saving = true;
      _error = null;
    });
    try {
      await widget.interactions.addComment(
        widget.postId,
        draft,
        replyToCommentId: target?.id,
      );
      if (!mounted) return;
      _body.clear();
      _replyTo = null;
      if (target != null) {
        _expandedThreads.add(target.parentCommentId ?? target.id);
      }
    } catch (error) {
      if (mounted) {
        _error = SubmissionException.messageFor(
          error,
          fallback: 'Could not post your comment. Try again.',
        );
      }
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  void _startReply(CommunityComment target) {
    setState(() {
      _replyTo = target;
      _error = null;
    });
    _composerFocus.requestFocus();
  }

  void _commentAction(CommunityComment comment, _Action action) {
    final interactions = widget.interactions;
    switch (action) {
      case _Action.edit:
        _showAction(
          context,
          title: 'Edit comment',
          body: comment.body,
          submit: (body, _) =>
              interactions.editComment(widget.postId, comment, body),
        );
      case _Action.photo:
        break; // comments don't have photos
      case _Action.delete:
        _showAction(
          context,
          title: 'Delete comment?',
          confirmation: 'This removes your comment from the discussion.',
          submit: (_, _) => interactions.deleteComment(widget.postId, comment),
        );
      case _Action.report:
        showCommunityReport(
          context,
          interactions,
          CommunityReportTarget.comment(widget.postId, comment.id),
        );
    }
  }

  @override
  Widget build(BuildContext context) {
    final keyboard = MediaQuery.viewInsetsOf(context).bottom;
    return Theme(
      data: CommunityTheme.apply(Theme.of(context)),
      child: Padding(
        padding: EdgeInsets.only(bottom: keyboard),
        child: LayoutBuilder(
          builder: (context, constraints) => ConstrainedBox(
            constraints: BoxConstraints(
              maxHeight:
                  constraints.maxHeight *
                  (keyboard > 0
                      ? 1
                      : _expandedSheet
                      ? 0.94
                      : 0.64),
            ),
            child: SafeArea(
              top: false,
              child: StreamBuilder<CommentsSnapshot>(
                stream: _comments,
                builder: (context, snapshot) {
                  final comments =
                      snapshot.data?.comments ?? const <CommunityComment>[];
                  final count = comments
                      .where((item) => !item.isDeleted)
                      .length;
                  return Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      GestureDetector(
                        behavior: HitTestBehavior.opaque,
                        onVerticalDragEnd: (details) {
                          final velocity = details.primaryVelocity ?? 0;
                          if (velocity != 0) {
                            setState(() => _expandedSheet = velocity < 0);
                          }
                        },
                        child: SizedBox(
                          width: 80,
                          height: 32,
                          child: IconButton(
                            tooltip: _expandedSheet
                                ? 'Collapse comments'
                                : 'Expand comments',
                            onPressed: () => setState(
                              () => _expandedSheet = !_expandedSheet,
                            ),
                            padding: EdgeInsets.zero,
                            icon: Container(
                              width: 36,
                              height: 4,
                              decoration: BoxDecoration(
                                color: AppTheme.border,
                                borderRadius: BorderRadius.circular(4),
                              ),
                            ),
                          ),
                        ),
                      ),
                      Padding(
                        padding: const EdgeInsets.only(left: 16, right: 8),
                        child: Row(
                          children: [
                            Expanded(
                              child: Text(
                                snapshot.data?.isCountConfirmed == true
                                    ? 'Comments ($count)'
                                    : 'Comments',
                                style: const TextStyle(
                                  fontWeight: FontWeight.w700,
                                  fontSize: 20,
                                ),
                              ),
                            ),
                            IconButton(
                              tooltip: 'Close comments',
                              onPressed: () => Navigator.pop(context),
                              icon: const Icon(Icons.close),
                            ),
                          ],
                        ),
                      ),
                      if (widget.interactions.isLocalDemo)
                        const Text(
                          'Demo comments · Local only',
                          style: TextStyle(
                            fontSize: 11,
                            color: AppTheme.textSecondary,
                          ),
                        ),
                      Flexible(child: _discussion(snapshot, comments)),
                      const Divider(height: 1, color: AppTheme.border),
                      _composer(),
                    ],
                  );
                },
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _discussion(
    AsyncSnapshot<CommentsSnapshot> snapshot,
    List<CommunityComment> comments,
  ) {
    if (snapshot.hasError) {
      return Padding(
        padding: const EdgeInsets.all(16),
        child: Text(
          SubmissionException.messageFor(
            snapshot.error!,
            fallback: 'Could not load comments.',
          ),
        ),
      );
    }
    if (!snapshot.hasData) {
      return const Padding(
        padding: EdgeInsets.all(12),
        child: CircularProgressIndicator(color: CommunityTheme.action),
      );
    }
    final replies = <String, List<CommunityComment>>{};
    for (final comment in comments) {
      final parent = comment.parentCommentId;
      if (parent != null && !comment.isDeleted) {
        (replies[parent] ??= []).add(comment);
      }
    }
    final roots = comments.where(
      (comment) =>
          comment.parentCommentId == null &&
          (!comment.isDeleted || replies.containsKey(comment.id)),
    );
    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(16, 4, 12, 8),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (roots.isEmpty && snapshot.data?.isCountConfirmed == true)
            const Padding(
              padding: EdgeInsets.symmetric(vertical: 8),
              child: Column(
                children: [
                  CircleAvatar(
                    radius: 17,
                    backgroundColor: CommunityTheme.peach,
                    child: Icon(
                      Icons.chat_bubble_outline_rounded,
                      size: 20,
                      color: CommunityTheme.action,
                    ),
                  ),
                  SizedBox(height: 6),
                  Text(
                    'Start the conversation.',
                    style: TextStyle(
                      fontSize: 14,
                      height: 1.2,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  SizedBox(height: 4),
                  Text(
                    'Be the first to leave a comment.',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      fontSize: 13,
                      height: 1.2,
                      color: AppTheme.textSecondary,
                    ),
                  ),
                ],
              ),
            ),
          if (roots.isEmpty && snapshot.data?.isCountConfirmed != true)
            const Padding(
              padding: EdgeInsets.symmetric(vertical: 12),
              child: Text(
                'Waiting for comments to sync.',
                textAlign: TextAlign.center,
              ),
            ),
          for (final root in roots) ...[
            _commentRow(root),
            if (replies[root.id] case final thread?) ...[
              Align(
                alignment: AlignmentDirectional.centerStart,
                child: Padding(
                  padding: const EdgeInsetsDirectional.only(start: 42),
                  child: TextButton(
                    style: TextButton.styleFrom(
                      foregroundColor: CommunityTheme.action,
                    ),
                    onPressed: () => setState(() {
                      if (!_expandedThreads.remove(root.id)) {
                        _expandedThreads.add(root.id);
                      }
                    }),
                    child: Text(
                      _expandedThreads.contains(root.id)
                          ? 'Hide replies'
                          : thread.length == 1
                          ? 'View 1 reply'
                          : 'View ${thread.length} replies',
                    ),
                  ),
                ),
              ),
              if (_expandedThreads.contains(root.id))
                for (final reply in thread)
                  _commentRow(reply, canReply: !root.isDeleted),
            ],
          ],
        ],
      ),
    );
  }

  Widget _commentRow(CommunityComment comment, {bool canReply = true}) {
    if (comment.isDeleted) {
      return const Padding(
        padding: EdgeInsetsDirectional.only(start: 42, top: 8),
        child: Text(
          'Comment deleted',
          style: TextStyle(color: AppTheme.textSecondary),
        ),
      );
    }
    final uid = widget.interactions.userId;
    return Padding(
      key: ValueKey('comment-${comment.id}'),
      padding: EdgeInsetsDirectional.only(
        start: comment.parentCommentId == null ? 0 : 30,
        top: 8,
        bottom: 4,
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _CommentAvatar(
            name: comment.author,
            radius: comment.parentCommentId == null ? 16 : 13,
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Wrap(
                  spacing: 8,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    Text(
                      comment.author,
                      style: const TextStyle(fontWeight: FontWeight.w600),
                    ),
                    Text(
                      comment.createdAt == null
                          ? 'Just now'
                          : communityRelativeTimestamp(comment.createdAt!),
                      style: const TextStyle(
                        fontSize: 11,
                        color: AppTheme.textSecondary,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 3),
                Text(comment.body),
                if (uid != null && canReply)
                  TextButton(
                    onPressed: _saving ? null : () => _startReply(comment),
                    style: TextButton.styleFrom(
                      padding: const EdgeInsets.only(right: 12),
                      alignment: AlignmentDirectional.centerStart,
                      visualDensity: VisualDensity.compact,
                      foregroundColor: CommunityTheme.action,
                    ),
                    child: const Text('Reply'),
                  ),
              ],
            ),
          ),
          if (uid != null)
            _ActionMenu(
              label: 'Comment actions',
              isOwner: uid == comment.userId,
              onSelected: (action) => _commentAction(comment, action),
            ),
        ],
      ),
    );
  }

  Widget _composer() {
    if (widget.interactions.userId == null) {
      return const Padding(
        padding: EdgeInsets.all(12),
        child: Text('Sign in to comment.'),
      );
    }
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 6, 12, 8),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (_replyTo case final target?)
            Row(
              children: [
                Expanded(
                  child: Text(
                    'Replying to ${target.author}',
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
                IconButton(
                  tooltip: 'Cancel reply',
                  onPressed: _saving
                      ? null
                      : () => setState(() {
                          _replyTo = null;
                          _error = null;
                        }),
                  icon: const Icon(Icons.close, size: 18),
                ),
              ],
            ),
          Row(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              _CommentAvatar(
                name: widget.interactions.commentAuthor,
                radius: 16,
              ),
              const SizedBox(width: 8),
              Expanded(
                child: TextField(
                  controller: _body,
                  focusNode: _composerFocus,
                  readOnly: _saving,
                  minLines: 1,
                  maxLines: 4,
                  maxLength: 1000,
                  buildCounter:
                      (
                        _, {
                        required currentLength,
                        required isFocused,
                        maxLength,
                      }) => currentLength >= 900
                      ? Text('$currentLength / $maxLength')
                      : null,
                  decoration: InputDecoration(
                    hintText: _replyTo == null
                        ? 'Add a comment...'
                        : 'Write a reply...',
                    isDense: true,
                    contentPadding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 8,
                    ),
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(20),
                    ),
                    enabledBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(20),
                      borderSide: const BorderSide(color: AppTheme.border),
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 6),
              ValueListenableBuilder(
                valueListenable: _body,
                builder: (context, value, _) => IconButton.filled(
                  tooltip: _replyTo == null ? 'Send comment' : 'Send reply',
                  style: IconButton.styleFrom(
                    backgroundColor: CommunityTheme.action,
                    foregroundColor: Colors.white,
                  ),
                  onPressed: _saving || value.text.trim().isEmpty ? null : _add,
                  icon: _saving
                      ? const SizedBox.square(
                          dimension: 16,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        )
                      : const Icon(Icons.send_rounded, size: 18),
                ),
              ),
            ],
          ),
          if (_error case final error?)
            Padding(
              padding: const EdgeInsets.only(top: 6),
              child: Text(
                error,
                style: TextStyle(color: Theme.of(context).colorScheme.error),
              ),
            ),
        ],
      ),
    );
  }
}

class _CommentAvatar extends StatelessWidget {
  const _CommentAvatar({required this.name, required this.radius});

  final String name;
  final double radius;

  @override
  Widget build(BuildContext context) {
    final parts = name
        .trim()
        .split(RegExp(r'\s+'))
        .where((part) => part.isNotEmpty);
    final initials = parts
        .take(2)
        .map((part) => part.characters.first.toUpperCase())
        .join();
    return CircleAvatar(
      radius: radius,
      backgroundColor: CommunityTheme.peach,
      foregroundColor: CommunityTheme.ink,
      child: Text(
        initials.isEmpty ? '?' : initials,
        style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w600),
      ),
    );
  }
}
