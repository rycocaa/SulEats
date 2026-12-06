import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import '../models/community_comment.dart';
import '../models/community_post.dart';
import 'auth_service.dart';
import 'community_interactions.dart';
import 'firebase_service.dart';
import 'post_photo.dart';

enum _ReviewStage {
  begin,
  readSlot,
  readExisting,
  readEatery,
  readMeal,
  commit,
}

void _logReviewFailure(_ReviewStage stage, Object error) {
  if (!kDebugMode) return;
  final rawCode = switch (error) {
    FirebaseException(:final code) || PlatformException(:final code) => code,
    SubmissionException() => 'validation',
    _ => 'unexpected',
  };
  final code = rawCode.split('/').last;
  const codes = {
    'aborted',
    'already-exists',
    'cancelled',
    'data-loss',
    'deadline-exceeded',
    'failed-precondition',
    'internal',
    'invalid-argument',
    'not-found',
    'out-of-range',
    'permission-denied',
    'resource-exhausted',
    'unauthenticated',
    'unavailable',
    'unimplemented',
    'unknown',
    'unexpected',
    'validation',
  };
  debugPrint(
    'Review submission failed [stage=${stage.name}, code=${codes.contains(code) ? code : 'unknown'}]',
  );
}

class CommunityService implements CommunityInteractions {
  CommunityService._();
  static final instance = CommunityService._();

  CollectionReference<Map<String, dynamic>> get _posts =>
      FirebaseFirestore.instance.collection('community_posts');
  CollectionReference<Map<String, dynamic>> get _reviewSlots =>
      FirebaseFirestore.instance.collection('active_reviews');

  Stream<List<CommunityPost>> watchReviews() => _posts
      .where('type', isEqualTo: 'review')
      .snapshots()
      .map(
        (snapshot) => snapshot.docs
            .map((doc) => CommunityPost.fromMap(doc.id, doc.data()))
            .toList(),
      );

  Stream<List<CommunityPost>> watchPosts({
    String? area,
    String? foodId,
    String? carinderiaId,
  }) {
    final query = foodId != null
        ? _posts.where('foodId', isEqualTo: foodId)
        : carinderiaId != null && area != null
        ? _posts.where(
            Filter.or(
              Filter('carinderiaId', isEqualTo: carinderiaId),
              Filter('area', isEqualTo: area),
            ),
          )
        : carinderiaId != null
        ? _posts.where('carinderiaId', isEqualTo: carinderiaId)
        : area != null
        ? _posts.where('area', isEqualTo: area)
        : _posts.orderBy('createdAt', descending: true);
    return query.snapshots().map((snapshot) {
      final posts = snapshot.docs
          .map((doc) => CommunityPost.fromMap(doc.id, doc.data()))
          .where((post) => post.deletedAt == null)
          .where(
            (post) =>
                carinderiaId == null ||
                post.carinderiaId == carinderiaId ||
                (post.carinderiaId == null && post.area == area),
          )
          .toList();
      posts.sort(
        (a, b) => (b.createdAt?.millisecondsSinceEpoch ?? 0).compareTo(
          a.createdAt?.millisecondsSinceEpoch ?? 0,
        ),
      );
      return posts;
    });
  }

  @override
  String? get userId => AuthService.instance.currentUser?.uid;

  @override
  String get commentAuthor {
    final name = AuthService.instance.currentUser?.displayName?.trim() ?? '';
    return name.isEmpty ? 'Community Member' : name;
  }

  @override
  bool get isLocalDemo => false;

  User _requireUser() =>
      AuthService.instance.currentUser ??
      (throw const SubmissionException('Sign in to continue.'));

  void _requireOwner(String? owner) {
    if (_requireUser().uid != owner) {
      throw const SubmissionException(
        'Only the author can change this content.',
      );
    }
  }

  String _validateBody(String body) {
    final text = body.trim();
    if (text.isEmpty) {
      throw const SubmissionException('Enter some text first.');
    }
    if (text.length > 1000) {
      throw const SubmissionException('Keep your text to 1,000 characters.');
    }
    return text;
  }

  CollectionReference<Map<String, dynamic>> _comments(String id) =>
      _posts.doc(id).collection('comments');

  @override
  Stream<bool> watchHelpful(String postId) {
    final uid = userId;
    if (uid == null) return Stream.value(false);
    return _posts
        .doc(postId)
        .collection('helpful_votes')
        .doc(uid)
        .snapshots(includeMetadataChanges: true)
        .where(
          (vote) =>
              !vote.metadata.isFromCache && !vote.metadata.hasPendingWrites,
        )
        .map((vote) => vote.exists);
  }

  @override
  Stream<int> watchHelpfulCount(String postId) => _posts
      .doc(postId)
      .snapshots(includeMetadataChanges: true)
      .where(
        (post) => !post.metadata.isFromCache && !post.metadata.hasPendingWrites,
      )
      .map((post) => post.data()?['helpfulCount'] as int? ?? 0)
      .distinct();

  @override
  Future<int> setHelpful(String postId, bool helpful) async {
    final uid = _requireUser().uid;
    final post = _posts.doc(postId);
    final vote = post.collection('helpful_votes').doc(uid);
    return FirebaseFirestore.instance.runTransaction((transaction) async {
      final data = (await transaction.get(post)).data();
      if (data == null || data['deletedAt'] != null) {
        throw const SubmissionException('This post is no longer available.');
      }
      if (data['userId'] == uid) {
        throw const SubmissionException('You can’t vote on your own post.');
      }
      final existing = await transaction.get(vote);
      final count = (data['helpfulCount'] as int?) ?? 0;
      if (existing.exists == helpful) return count;
      if (helpful) {
        transaction.set(vote, {'createdAt': FieldValue.serverTimestamp()});
      } else {
        transaction.delete(vote);
      }
      final updated = count + (helpful ? 1 : -1);
      transaction.update(post, {'helpfulCount': updated});
      return updated;
    });
  }

  @override
  Stream<CommentsSnapshot> watchComments(String postId) => _comments(postId)
      .orderBy('createdAt')
      .snapshots(includeMetadataChanges: true)
      .map(
        (snapshot) => CommentsSnapshot(
          snapshot.docs
              .map((doc) => CommunityComment.fromMap(doc.id, doc.data()))
              .toList(),
          isCountConfirmed:
              !snapshot.metadata.isFromCache &&
              !snapshot.metadata.hasPendingWrites,
        ),
      );

  @override
  Future<void> addComment(
    String postId,
    String body, {
    String? replyToCommentId,
  }) async {
    final user = _requireUser();
    final comments = _comments(postId);
    final fields = {
      'userId': user.uid,
      'author': commentAuthor,
      'body': _validateBody(body),
      'createdAt': FieldValue.serverTimestamp(),
    };
    if (replyToCommentId == null) {
      await comments.add(fields);
      return;
    }
    final reply = comments.doc();
    await FirebaseFirestore.instance.runTransaction((transaction) async {
      final target = (await transaction.get(
        comments.doc(replyToCommentId),
      )).data();
      if (target == null || target['deletedAt'] != null) {
        throw const SubmissionException(
          'The comment you are replying to is no longer available.',
        );
      }
      final parentId = target['parentCommentId'] as String?;
      if (parentId != null) {
        final parent = (await transaction.get(comments.doc(parentId))).data();
        if (parent == null ||
            parent['deletedAt'] != null ||
            parent['parentCommentId'] != null) {
          throw const SubmissionException(
            'This thread is closed to new replies.',
          );
        }
      }
      transaction.set(reply, {
        ...fields,
        'parentCommentId': parentId ?? replyToCommentId,
        if (parentId != null) 'replyToCommentId': replyToCommentId,
      });
    });
  }

  @override
  Future<void> editComment(
    String postId,
    CommunityComment comment,
    String body,
  ) async {
    _requireOwner(comment.userId);
    await _comments(postId).doc(comment.id).update({
      'body': _validateBody(body),
      'updatedAt': FieldValue.serverTimestamp(),
    });
  }

  @override
  Future<void> deleteComment(String postId, CommunityComment comment) async {
    _requireOwner(comment.userId);
    await _comments(postId).doc(comment.id).update({
      'body': '',
      'deletedAt': FieldValue.serverTimestamp(),
    });
  }

  @override
  Future<void> editPost(
    CommunityPost post, {
    required String body,
    int? rating,
    List<String>? reviewTags,
  }) async {
    _requireOwner(post.userId);
    final text = post.isReview
        ? validateReviewContent(
            rating: rating,
            tags: reviewTags ?? const [],
            body: body,
          )
        : _validateBody(body);
    await _posts.doc(post.id).update({
      'body': text,
      'updatedAt': FieldValue.serverTimestamp(),
      if (post.isReview) 'rating': rating,
      if (post.isReview) 'reviewTags': reviewTags ?? const <String>[],
    });
  }

  @override
  Future<void> setPostPhoto(CommunityPost post, Uint8List bytes) async {
    _requireOwner(post.userId);
    final compressed = compressPostPhoto(bytes);
    await _posts.doc(post.id).update({
      'photo': Blob(compressed),
      'updatedAt': FieldValue.serverTimestamp(),
    });
  }

  @override
  Future<void> removePostPhoto(CommunityPost post) async {
    _requireOwner(post.userId);
    await _posts.doc(post.id).update({
      'photo': FieldValue.delete(),
      'updatedAt': FieldValue.serverTimestamp(),
    });
  }

  @override
  Future<void> deletePost(CommunityPost post) async {
    _requireOwner(post.userId);
    final reference = _posts.doc(post.id);
    final tombstone = {
      'body': '',
      'deletedAt': FieldValue.serverTimestamp(),
      for (final field in [
        'rating',
        'reviewTags',
        'imageUrl',
        'proposedPrice',
        'photo',
      ])
        field: FieldValue.delete(),
    };
    if (!post.isReview) {
      await reference.update(tombstone);
      return;
    }
    final uid = _requireUser().uid;
    await FirebaseFirestore.instance.runTransaction((transaction) async {
      final current = (await transaction.get(reference)).data();
      if (current == null || current['deletedAt'] != null) {
        throw const SubmissionException('This review is no longer available.');
      }
      if (current['userId'] != uid) {
        throw const SubmissionException(
          'Only the author can delete this review.',
        );
      }
      final slotId = current['reviewSlotId'] as String?;
      if (slotId != null) {
        final slot = _reviewSlots.doc(slotId);
        final active = (await transaction.get(slot)).data();
        if (active?['postId'] != reference.id) {
          throw const SubmissionException(
            'The active review changed. Refresh and try again.',
          );
        }
        transaction.delete(slot);
      }
      transaction.update(reference, tombstone);
    });
  }

  @override
  Future<void> report(
    CommunityReportTarget target, {
    required String reason,
    required String details,
  }) async {
    final uid = _requireUser().uid;
    final text = details.trim();
    if (!CommunityReportTarget.reasons.contains(reason) || text.length > 500) {
      throw const SubmissionException(
        'Select a reason and keep details under 500 characters.',
      );
    }
    await FirebaseFirestore.instance.collection('reports').add({
      'userId': uid,
      'targetType': target.type.name,
      'targetPath': target.path,
      'reason': reason,
      if (text.isNotEmpty) 'details': text,
      'status': 'pending',
      'createdAt': FieldValue.serverTimestamp(),
    });
  }

  Future<void> createPost({
    required String area,
    required String tag,
    required String body,
  }) async {
    final user = AuthService.instance.currentUser;
    if (user == null) throw const SubmissionException('Sign in to post.');
    final text = body.trim();
    if (text.isEmpty) throw const SubmissionException('Enter some post text.');
    final name = user.displayName?.trim() ?? '';

    await _posts.add({
      'userId': user.uid,
      'author': name.isEmpty ? 'Community Member' : name,
      'area': area,
      'tag': tag,
      'body': text,
      'createdAt': FieldValue.serverTimestamp(),
    });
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
    final user = AuthService.instance.currentUser;
    if (user == null) {
      throw const SubmissionException('Sign in to post a review.');
    }
    if (carinderiaId.isEmpty ||
        carinderiaId.contains('/') ||
        (foodId != null && (foodId.isEmpty || foodId.contains('/')))) {
      throw const SubmissionException('Select an available eatery and meal.');
    }
    final text = validateReviewContent(
      rating: rating,
      tags: reviewTags,
      body: body,
    );

    final photoBytes = photo == null
        ? null
        : (photo.length <= maxPostPhotoBytes
              ? photo
              : compressPostPhoto(photo));

    final db = FirebaseFirestore.instance;
    final slotId = reviewSlotKey(
      userId: user.uid,
      carinderiaId: carinderiaId,
      foodId: foodId,
    );
    final slot = _reviewSlots.doc(slotId);
    final legacy = _posts.doc(slotId);
    final review = _posts.doc('review-instance:${_posts.doc().id}');
    final author = user.displayName?.trim() ?? '';
    var stage = _ReviewStage.begin;
    final CommunityPost? duplicate;
    try {
      duplicate = await db.runTransaction<CommunityPost?>((transaction) async {
        stage = _ReviewStage.readSlot;
        final slotData = (await transaction.get(slot)).data();
        final activeId = slotData?['postId'] as String?;
        stage = _ReviewStage.readExisting;
        final existing = await transaction.get(
          activeId == null ? legacy : _posts.doc(activeId),
        );
        final existingData = existing.data();
        if (existingData != null &&
            existingData['type'] == 'review' &&
            existingData['userId'] == user.uid &&
            existingData['deletedAt'] == null) {
          return CommunityPost.fromMap(existing.id, existingData);
        }
        if (slotData != null) {
          throw const SubmissionException(
            'The active review could not be loaded. Refresh and try again.',
          );
        }
        stage = _ReviewStage.readEatery;
        final eatery = await transaction.get(
          db.collection('carinderias').doc(carinderiaId),
        );
        final name = eatery.data()?['name'];
        if (name is! String || name.trim().isEmpty) {
          throw const SubmissionException(
            'This eatery is no longer available.',
          );
        }
        if (foodId != null) {
          stage = _ReviewStage.readMeal;
          final meal = await transaction.get(
            db.collection('foods').doc(foodId),
          );
          final data = meal.data();
          final mealEateryId = data?['carinderiaId'];
          final belongsToEatery = mealEateryId != null
              ? mealEateryId == carinderiaId
              : data?['carinderiaName'] == name;
          if (!meal.exists || !belongsToEatery) {
            throw const SubmissionException(
              'Choose a meal from the selected eatery.',
            );
          }
        }
        stage = _ReviewStage.commit;
        transaction.set(review, {
          'userId': user.uid,
          'author': author.isEmpty ? 'Community Member' : author,
          'area': name,
          'tag': 'Review',
          'type': 'review',
          'reviewSlotId': slotId,
          'carinderiaId': carinderiaId,
          'foodId': ?foodId,
          'rating': rating,
          'reviewTags': reviewTags,
          'body': text,
          if (photoBytes != null) 'photo': Blob(photoBytes),
          'createdAt': FieldValue.serverTimestamp(),
        });
        transaction.set(slot, {'userId': user.uid, 'postId': review.id});
        return null;
      });
    } catch (error) {
      _logReviewFailure(stage, error);
      rethrow;
    }
    if (duplicate != null) throw ActiveReviewException(duplicate);
  }
}