import 'dart:async';
import 'dart:typed_data';

import '../models/carinderia.dart';
import '../models/community_comment.dart';
import '../models/community_post.dart';
import '../models/food.dart';
import '../models/price_update.dart';
import '../services/community_interactions.dart';
import '../services/firebase_service.dart';
import '../services/post_photo.dart';
import '../services/price_update_service.dart';
import 'community_preview_posts.dart';

class CommunityPreviewInteractions
    implements CommunityInteractions, PriceReviewRepository {
  CommunityPreviewInteractions()
    : _posts = {for (final post in communityPreviewPosts) post.id: post} {
    for (final (id, mealId, eateryId, proposed) in const [
      ('demo-pending-first', '1', 'j_allens', 80),
      ('demo-pending-second', '2', 'lovelite', 90),
      ('demo-approved', '3', 'chowpoint', 95),
      ('demo-rejected', '7', 'choks_eatery', 90),
    ]) {
      final meal = sampleSulitFinds.firstWhere((item) => item.id == mealId);
      _priceUpdates[id] = PriceUpdate(
        id: id,
        foodId: meal.id,
        foodName: meal.name,
        carinderiaId: eateryId,
        carinderiaName: meal.carinderiaName,
        submittedBy: previewUserId,
        basePrice: meal.price,
        proposedPrice: proposed,
        status: 'pending',
        createdAt: DateTime(2026, 12, 1, 8),
      );
    }
    _recordDecision(
      _priceUpdates['demo-approved']!,
      true,
      'Demo menu check',
      '',
      DateTime(2026, 12, 1, 9),
    );
    _recordDecision(
      _priceUpdates['demo-rejected']!,
      false,
      'Demo proposal did not match the sample menu.',
      '',
      DateTime(2026, 12, 1, 9),
    );
  }

  final Map<String, CommunityPost> _posts;
  final _priceUpdates = <String, PriceUpdate>{};
  final _acceptedPrices = {
    for (final meal in sampleSulitFinds) meal.id: meal.price,
  };
  final _changes = StreamController<void>.broadcast();
  final _votes = <String>{};
  final _reports =
      <({CommunityReportTarget target, String reason, String details})>[];
  final _threads = <String, List<CommunityComment>>{
    'demo-establishment-lovelite': [
      CommunityComment(
        id: 'demo-comment-one',
        userId: 'demo-reader',
        author: 'Rafi M.',
        body: 'Thanks for the tip about when the line is shorter.',
        createdAt: DateTime(2026, 12, 4, 13),
      ),
      CommunityComment(
        id: 'demo-comment-two',
        userId: previewUserId,
        author: previewUserName,
        body: 'I went a little before noon.',
        createdAt: DateTime(2026, 12, 4, 13, 15),
      ),
      CommunityComment(
        id: 'demo-comment-reply',
        userId: 'demo-reader',
        author: 'Rafi M.',
        body: 'I’ll try going earlier next time.',
        createdAt: DateTime(2026, 12, 4, 13, 25),
        parentCommentId: 'demo-comment-two',
      ),
      CommunityComment(
        id: 'demo-comment-removed',
        userId: 'demo-reader',
        author: 'Rafi M.',
        body: '',
        createdAt: DateTime(2026, 12, 4, 13, 30),
        deletedAt: DateTime(2026, 12, 4, 14),
      ),
      CommunityComment(
        id: 'demo-comment-retained',
        userId: previewUserId,
        author: previewUserName,
        body: 'They also have a few tables inside.',
        createdAt: DateTime(2026, 12, 4, 13, 40),
        parentCommentId: 'demo-comment-removed',
      ),
    ],
  };
  int _nextComment = 0;
  int _nextReview = 0;

  Stream<T> _watch<T>(T Function() value) => Stream.multi((listener) {
    listener.add(value());
    final subscription = _changes.stream.listen(
      (_) => listener.add(value()),
      onDone: listener.close,
    );
    listener.onCancel = subscription.cancel;
  });

  Stream<List<CommunityPost>> watchPosts() => _watch(
    () => _posts.values.toList()
      ..sort(
        (a, b) => (b.createdAt?.millisecondsSinceEpoch ?? 0).compareTo(
          a.createdAt?.millisecondsSinceEpoch ?? 0,
        ),
      ),
  );

  void dispose() => _changes.close();

  CommunityPost _post(String id) =>
      _posts[id] ??
      (throw const SubmissionException('This post is no longer available.'));

  void _requireOwner(String? owner) {
    if (owner != userId) {
      throw const SubmissionException(
        'Only the author can change this content.',
      );
    }
  }

  @override
  String get userId => previewUserId;

  @override
  String get commentAuthor => previewUserName;

  @override
  bool get isLocalDemo => true;

  @override
  Future<bool> isAdmin() async => true;

  @override
  int? acceptedPrice(String foodId) => _acceptedPrices[foodId];

  @override
  Stream<List<PriceUpdate>> watchMine() =>
      _watch(() => _priceUpdates.values.toList());

  @override
  Stream<List<PriceUpdate>> watchPending() => _watch(
    () =>
        _priceUpdates.values.where((item) => item.status == 'pending').toList(),
  );

  @override
  Future<void> decide(
    String id, {
    required bool approve,
    required String explanation,
    required String notes,
  }) async {
    final proposal = _priceUpdates[id];
    if (proposal == null || proposal.status != 'pending') {
      throw const SubmissionException(
        'This demo submission is no longer pending.',
      );
    }
    if (explanation.trim().isEmpty ||
        explanation.trim().length > 500 ||
        notes.trim().length > 500) {
      throw const SubmissionException(
        'Enter an explanation and keep each field within 500 characters.',
      );
    }
    if (approve && acceptedPrice(proposal.foodId) != proposal.basePrice) {
      throw const SubmissionException(
        'The accepted price has changed. Reassess or reject this demo proposal.',
      );
    }
    _recordDecision(
      proposal,
      approve,
      explanation.trim(),
      notes.trim(),
      DateTime.now(),
    );
    _changes.add(null);
  }

  void _recordDecision(
    PriceUpdate proposal,
    bool approve,
    String explanation,
    String notes,
    DateTime timestamp,
  ) {
    final publicId = approve ? 'demo-verified-${proposal.id}' : null;
    _priceUpdates[proposal.id] = PriceUpdate(
      id: proposal.id,
      foodId: proposal.foodId,
      foodName: proposal.foodName,
      carinderiaId: proposal.carinderiaId,
      carinderiaName: proposal.carinderiaName,
      submittedBy: proposal.submittedBy,
      basePrice: proposal.basePrice,
      proposedPrice: proposal.proposedPrice,
      status: approve ? 'approved' : 'rejected',
      createdAt: proposal.createdAt,
      reviewedBy: 'demo-admin',
      reviewedAt: timestamp,
      publicPostId: publicId,
      verificationMethod: approve ? explanation : null,
      rejectionReason: approve ? null : explanation,
      reviewNotes: notes.isEmpty ? null : notes,
    );
    if (publicId == null) return;
    _acceptedPrices[proposal.foodId] = proposal.proposedPrice;
    _posts[publicId] = CommunityPost(
      id: publicId,
      author: 'SulEats',
      area: proposal.carinderiaName!,
      tag: 'Price Update',
      type: 'verified_price_update',
      body: '',
      createdAt: timestamp,
      foodId: proposal.foodId,
      foodName: proposal.foodName,
      carinderiaId: proposal.carinderiaId,
      carinderiaName: proposal.carinderiaName,
      previousPrice: proposal.basePrice,
      updatedPrice: proposal.proposedPrice,
      verificationStatus: 'verified',
    );
  }

  @override
  Future<void> createReview({
    required String carinderiaId,
    String? foodId,
    required int rating,
    required List<String> reviewTags,
    required String body,
    Uint8List? photo,
  }) async {
    final text = validateReviewContent(
      rating: rating,
      tags: reviewTags,
      body: body,
    );
    final eatery = sampleCarinderias
        .where((item) => item.id == carinderiaId)
        .firstOrNull;
    if (eatery == null ||
        (foodId != null && !eatery.meals.any((meal) => meal.id == foodId))) {
      throw const SubmissionException('Choose an available eatery and meal.');
    }
    final slot = reviewSlotKey(
      userId: userId,
      carinderiaId: carinderiaId,
      foodId: foodId,
    );
    for (final post in _posts.values) {
      if (post.isReview &&
          post.userId == userId &&
          post.carinderiaId != null &&
          reviewSlotKey(
                userId: userId,
                carinderiaId: post.carinderiaId!,
                foodId: post.foodId,
              ) ==
              slot) {
        throw ActiveReviewException(post);
      }
    }
    final id = 'demo-new-review-${_nextReview++}';
    _posts[id] = CommunityPost(
      id: id,
      type: 'review',
      tag: 'Review',
      userId: userId,
      author: previewUserName,
      area: eatery.name,
      carinderiaId: carinderiaId,
      foodId: foodId,
      reviewSlotId: slot,
      rating: rating,
      reviewTags: List.unmodifiable(reviewTags),
      body: text,
      photo: photo,
      createdAt: DateTime.now(),
    );
    _changes.add(null);
  }

  @override
  Stream<bool> watchHelpful(String postId) =>
      _watch(() => _votes.contains(postId));

  @override
  Stream<int> watchHelpfulCount(String postId) =>
      _watch(() => _post(postId).helpfulCount);

  @override
  Future<int> setHelpful(String postId, bool helpful) async {
    final post = _post(postId);
    if (post.userId == userId) {
      throw const SubmissionException('You can’t vote on your own post.');
    }
    final changed = helpful ? _votes.add(postId) : _votes.remove(postId);
    if (!changed) return post.helpfulCount;
    final count = post.helpfulCount + (helpful ? 1 : -1);
    _posts[postId] = post.copyWith(helpfulCount: count);
    _changes.add(null);
    return count;
  }

  @override
  Stream<CommentsSnapshot> watchComments(String postId) => _watch(
    () => CommentsSnapshot(
      List.of(_threads[postId] ?? const []),
      isCountConfirmed: true,
    ),
  );

  String _commentBody(String body) {
    final text = body.trim();
    if (text.isEmpty || text.length > 1000) {
      throw const SubmissionException(
        'Enter a comment up to 1,000 characters.',
      );
    }
    return text;
  }

  @override
  Future<void> addComment(
    String postId,
    String body, {
    String? replyToCommentId,
  }) async {
    _post(postId);
    final text = _commentBody(body);
    final thread = _threads[postId] ??= [];
    String? parentId;
    String? targetReplyId;
    if (replyToCommentId != null) {
      final target = _activeComment(thread, replyToCommentId);
      parentId = target.parentCommentId ?? target.id;
      if (target.parentCommentId != null) {
        _activeComment(thread, parentId);
        targetReplyId = target.id;
      }
    }
    thread.add(
      CommunityComment(
        id: 'demo-new-${_nextComment++}',
        userId: userId,
        author: previewUserName,
        body: text,
        createdAt: DateTime.now(),
        parentCommentId: parentId,
        replyToCommentId: targetReplyId,
      ),
    );
    _changes.add(null);
  }

  CommunityComment _activeComment(List<CommunityComment> thread, String id) =>
      thread.firstWhere(
        (comment) => comment.id == id && !comment.isDeleted,
        orElse: () => throw const SubmissionException(
          'This comment is no longer available.',
        ),
      );

  @override
  Future<void> editComment(
    String postId,
    CommunityComment comment,
    String body,
  ) async {
    _post(postId);
    final thread = _threads[postId] ?? [];
    final existing = _activeComment(thread, comment.id);
    _requireOwner(existing.userId);
    thread[thread.indexOf(existing)] = existing.copyWith(
      body: _commentBody(body),
      updatedAt: DateTime.now(),
    );
    _changes.add(null);
  }

  @override
  Future<void> deleteComment(String postId, CommunityComment comment) async {
    _post(postId);
    final thread = _threads[postId] ?? [];
    final existing = _activeComment(thread, comment.id);
    _requireOwner(existing.userId);
    thread[thread.indexOf(existing)] = existing.copyWith(
      body: '',
      deletedAt: DateTime.now(),
    );
    _changes.add(null);
  }

  @override
  Future<void> editPost(
    CommunityPost post, {
    required String body,
    int? rating,
    List<String>? reviewTags,
  }) async {
    final existing = _post(post.id);
    _requireOwner(existing.userId);
    final text = existing.isReview
        ? validateReviewContent(
            rating: rating,
            tags: reviewTags ?? const [],
            body: body,
          )
        : _commentBody(body);
    _posts[post.id] = existing.copyWith(
      body: text,
      rating: rating,
      reviewTags: reviewTags,
      updatedAt: DateTime.now(),
    );
    _changes.add(null);
  }

  @override
  Future<void> setPostPhoto(CommunityPost post, Uint8List bytes) async {
    final existing = _post(post.id);
    _requireOwner(existing.userId);
    _posts[post.id] = existing.copyWith(
      photo: compressPostPhoto(bytes),
      updatedAt: DateTime.now(),
    );
    _changes.add(null);
  }

  @override
  Future<void> removePostPhoto(CommunityPost post) async {
    final existing = _post(post.id);
    _requireOwner(existing.userId);
    _posts[post.id] = existing.copyWith(
      removePhoto: true,
      updatedAt: DateTime.now(),
    );
    _changes.add(null);
  }

  @override
  Future<void> deletePost(CommunityPost post) async {
    _requireOwner(_post(post.id).userId);
    _posts.remove(post.id);
    _threads.remove(post.id);
    _votes.remove(post.id);
    _changes.add(null);
  }

  @override
  Future<void> report(
    CommunityReportTarget target, {
    required String reason,
    required String details,
  }) async {
    if (target.type == ReportTargetType.comment) {
      final parts = target.path.split('/');
      _post(parts[1]);
      _activeComment(_threads[parts[1]] ?? [], parts[3]);
    }
    _reports.add((target: target, reason: reason, details: details));
  }
}
