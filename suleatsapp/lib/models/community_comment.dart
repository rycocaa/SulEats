import 'package:cloud_firestore/cloud_firestore.dart';

class CommunityComment {
  const CommunityComment({
    required this.id,
    required this.userId,
    required this.author,
    required this.body,
    this.createdAt,
    this.updatedAt,
    this.deletedAt,
    this.parentCommentId,
    this.replyToCommentId,
  });

  final String id;
  final String? userId;
  final String author;
  final String body;
  final DateTime? createdAt;
  final DateTime? updatedAt;
  final DateTime? deletedAt;
  final String? parentCommentId;
  final String? replyToCommentId;

  bool get isDeleted => deletedAt != null;

  CommunityComment copyWith({
    required String body,
    DateTime? updatedAt,
    DateTime? deletedAt,
  }) => CommunityComment(
    id: id,
    userId: userId,
    author: author,
    body: deletedAt == null ? body : '',
    createdAt: createdAt,
    updatedAt: updatedAt ?? this.updatedAt,
    deletedAt: deletedAt ?? this.deletedAt,
    parentCommentId: parentCommentId,
    replyToCommentId: replyToCommentId,
  );

  factory CommunityComment.fromMap(String id, Map<String, dynamic> data) =>
      CommunityComment(
        id: id,
        userId: data['userId'] as String?,
        author: data['author'] as String? ?? 'Community Member',
        body: data['deletedAt'] == null ? data['body'] as String? ?? '' : '',
        createdAt: (data['createdAt'] as Timestamp?)?.toDate(),
        updatedAt: (data['updatedAt'] as Timestamp?)?.toDate(),
        deletedAt: (data['deletedAt'] as Timestamp?)?.toDate(),
        parentCommentId: data['parentCommentId'] as String?,
        replyToCommentId: data['replyToCommentId'] as String?,
      );
}
