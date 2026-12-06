import 'dart:typed_data';

import 'package:cloud_firestore/cloud_firestore.dart';

class CommunityPost {
  final String id;
  final String? userId;
  final String author;
  final String area;
  final String tag;
  final String body;
  final DateTime? createdAt;
  final DateTime? updatedAt;
  final DateTime? deletedAt;
  final int helpfulCount;
  final String? type;
  final String? carinderiaId;
  final String? foodId;
  final String? reviewSlotId;
  final int? rating;
  final List<String> reviewTags;
  final int? proposedPrice;
  final String? imageUrl;

  /// Photo the poster attached (stored in Firestore as bytes, max 100 KB).
  final Uint8List? photo;
  final String? foodName;
  final String? carinderiaName;
  final int? previousPrice;
  final int? updatedPrice;
  final String? verificationStatus;

  const CommunityPost({
    required this.id,
    this.userId,
    required this.author,
    required this.area,
    required this.tag,
    required this.body,
    this.createdAt,
    this.updatedAt,
    this.deletedAt,
    this.helpfulCount = 0,
    this.type,
    this.carinderiaId,
    this.foodId,
    this.reviewSlotId,
    this.rating,
    this.reviewTags = const [],
    this.proposedPrice,
    this.imageUrl,
    this.photo,
    this.foodName,
    this.carinderiaName,
    this.previousPrice,
    this.updatedPrice,
    this.verificationStatus,
  });

  static const reviewTagOptions = [
    'Worth the price',
    'Good portions',
    'Masarap',
    'Clean place',
    'Would recommend',
    'Small serving',
  ];

  bool get isReview => type == 'review';
  bool get isSulitFind =>
      deletedAt == null &&
      isReview &&
      (rating == 4 || rating == 5) &&
      reviewTags.contains('Worth the price');
  bool get isPrice =>
      type == 'verified_price_update' ||
      type == 'price_update' ||
      (type == null && tag == 'Price Update');
  bool get isVerifiedPrice =>
      type == 'verified_price_update' && verificationStatus == 'verified';
  bool get isMenu => type == 'menu_photo';

  CommunityPost copyWith({
    String? body,
    int? rating,
    List<String>? reviewTags,
    int? helpfulCount,
    DateTime? updatedAt,
    Uint8List? photo,
    bool removePhoto = false,
  }) => CommunityPost(
    id: id,
    userId: userId,
    author: author,
    area: area,
    tag: tag,
    body: body ?? this.body,
    createdAt: createdAt,
    updatedAt: updatedAt ?? this.updatedAt,
    deletedAt: deletedAt,
    helpfulCount: helpfulCount ?? this.helpfulCount,
    type: type,
    carinderiaId: carinderiaId,
    foodId: foodId,
    reviewSlotId: reviewSlotId,
    rating: rating ?? this.rating,
    reviewTags: reviewTags ?? this.reviewTags,
    proposedPrice: proposedPrice,
    imageUrl: imageUrl,
    photo: removePhoto ? null : (photo ?? this.photo),
    foodName: foodName,
    carinderiaName: carinderiaName,
    previousPrice: previousPrice,
    updatedPrice: updatedPrice,
    verificationStatus: verificationStatus,
  );

  factory CommunityPost.fromMap(String id, Map<String, dynamic> data) {
    final createdAt = data['createdAt'];
    final rating = data['rating'];
    final tags = data['reviewTags'];
    return CommunityPost(
      id: id,
      userId: _nonEmptyString(data['userId']),
      author: _nonEmptyString(data['author']) ?? 'Community Member',
      area: _nonEmptyString(data['area']) ?? 'Nearby',
      tag: _nonEmptyString(data['tag']) ?? 'Sulit Find',
      body: data['body'] is String ? data['body'] as String : '',
      createdAt: createdAt is Timestamp ? createdAt.toDate() : null,
      updatedAt: _date(data['updatedAt']),
      deletedAt: _date(data['deletedAt']),
      helpfulCount: switch (data['helpfulCount']) {
        int count when count > 0 => count,
        _ => 0,
      },
      type: _nonEmptyString(data['type']),
      carinderiaId: _nonEmptyString(data['carinderiaId']),
      foodId: _nonEmptyString(data['foodId']),
      reviewSlotId: _nonEmptyString(data['reviewSlotId']),
      rating: rating is int && rating >= 1 && rating <= 5 ? rating : null,
      reviewTags: tags is List
          ? List.unmodifiable(tags.whereType<String>())
          : const [],
      proposedPrice: data['proposedPrice'] is int
          ? data['proposedPrice'] as int
          : null,
      imageUrl: _nonEmptyString(data['imageUrl']),
      photo: data['photo'] is Blob && (data['photo'] as Blob).bytes.isNotEmpty
          ? Uint8List.fromList((data['photo'] as Blob).bytes)
          : null,
      foodName: _nonEmptyString(data['foodName']),
      carinderiaName: _nonEmptyString(data['carinderiaName']),
      previousPrice: data['previousPrice'] is int
          ? data['previousPrice'] as int
          : null,
      updatedPrice: data['updatedPrice'] is int
          ? data['updatedPrice'] as int
          : null,
      verificationStatus: _nonEmptyString(data['verificationStatus']),
    );
  }

  static String? _nonEmptyString(Object? value) =>
      value is String && value.trim().isNotEmpty ? value : null;

  static DateTime? _date(Object? value) =>
      value is Timestamp ? value.toDate() : null;
}
