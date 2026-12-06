import 'dart:typed_data';

import '../models/community_comment.dart';
import '../models/community_post.dart';
import 'firebase_service.dart';

class ActiveReviewException extends SubmissionException {
  const ActiveReviewException(this.review)
    : super('You already have an active review for this selection.');

  final CommunityPost review;
}

String reviewSlotKey({
  required String userId,
  required String carinderiaId,
  String? foodId,
}) => foodId == null
    ? 'review:$userId:eatery:$carinderiaId'
    : 'review:$userId:meal:$foodId';

String validateReviewContent({
  required int? rating,
  required List<String> tags,
  required String body,
}) {
  if (rating == null || rating < 1 || rating > 5) {
    throw const SubmissionException('Choose a rating from 1 to 5 stars.');
  }
  if (tags.any((tag) => !CommunityPost.reviewTagOptions.contains(tag)) ||
      tags.toSet().length != tags.length) {
    throw const SubmissionException('Select valid review tags.');
  }
  if (tags.contains('Good portions') && tags.contains('Small serving')) {
    throw const SubmissionException(
      'Choose either Good portions or Small serving.',
    );
  }
  final text = body.trim();
  if (text.length > 1000) {
    throw const SubmissionException('Keep your text to 1,000 characters.');
  }
  return text;
}

enum ReportTargetType { post, comment, food, eatery }

class CommentsSnapshot {
  const CommentsSnapshot(this.comments, {required this.isCountConfirmed});

  final List<CommunityComment> comments;
  final bool isCountConfirmed;

  int? get confirmedCount => isCountConfirmed
      ? comments.where((comment) => !comment.isDeleted).length
      : null;
}

class CommunityReportTarget {
  const CommunityReportTarget.post(String postId)
    : type = ReportTargetType.post,
      path = 'community_posts/$postId';
  const CommunityReportTarget.comment(String postId, String commentId)
    : type = ReportTargetType.comment,
      path = 'community_posts/$postId/comments/$commentId';
  const CommunityReportTarget.food(String foodId)
    : type = ReportTargetType.food,
      path = 'foods/$foodId';
  const CommunityReportTarget.eatery(String eateryId)
    : type = ReportTargetType.eatery,
      path = 'carinderias/$eateryId';

  final ReportTargetType type;
  final String path;
  static const reasons = [
    'Incorrect information',
    'Spam',
    'Inappropriate content',
    'Other',
  ];
}

abstract interface class CommunityInteractions {
  String? get userId;
  String get commentAuthor;
  bool get isLocalDemo;
  Future<void> createReview({
    required String carinderiaId,
    String? foodId,
    required int rating,
    required List<String> reviewTags,
    required String body,
    Uint8List? photo,
  });
  Stream<bool> watchHelpful(String postId);
  Stream<int> watchHelpfulCount(String postId);
  Future<int> setHelpful(String postId, bool helpful);
  Stream<CommentsSnapshot> watchComments(String postId);
  Future<void> addComment(
    String postId,
    String body, {
    String? replyToCommentId,
  });
  Future<void> editComment(
    String postId,
    CommunityComment comment,
    String body,
  );
  Future<void> deleteComment(String postId, CommunityComment comment);
  Future<void> editPost(
    CommunityPost post, {
    required String body,
    int? rating,
    List<String>? reviewTags,
  });
  Future<void> deletePost(CommunityPost post);

  /// Owner only: attach or replace the post's photo ([bytes] are compressed).
  Future<void> setPostPhoto(CommunityPost post, Uint8List bytes);

  /// Owner only: remove the post's photo.
  Future<void> removePostPhoto(CommunityPost post);
  Future<void> report(
    CommunityReportTarget target, {
    required String reason,
    required String details,
  });
}
