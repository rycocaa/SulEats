import 'package:cloud_firestore/cloud_firestore.dart';

class PriceUpdate {
  final String id;
  final String foodId;
  final String? carinderiaId;
  final String submittedBy;
  final int basePrice;
  final int proposedPrice;
  final String status;
  final DateTime? createdAt;
  final String? foodName;
  final String? carinderiaName;
  final String? reviewedBy;
  final DateTime? reviewedAt;
  final String? verificationMethod;
  final String? reviewNotes;
  final String? rejectionReason;
  final String? publicPostId;

  const PriceUpdate({
    required this.id,
    required this.foodId,
    this.carinderiaId,
    required this.submittedBy,
    required this.basePrice,
    required this.proposedPrice,
    required this.status,
    this.createdAt,
    this.foodName,
    this.carinderiaName,
    this.reviewedBy,
    this.reviewedAt,
    this.verificationMethod,
    this.reviewNotes,
    this.rejectionReason,
    this.publicPostId,
  });

  factory PriceUpdate.fromMap(String id, Map<String, dynamic> data) {
    return PriceUpdate(
      id: id,
      foodId: data['foodId'] as String,
      carinderiaId: data['carinderiaId'] as String?,
      submittedBy: data['submittedBy'] as String,
      basePrice: data['basePrice'] as int,
      proposedPrice: data['proposedPrice'] as int,
      status: data['status'] as String,
      createdAt: (data['createdAt'] as Timestamp?)?.toDate(),
      foodName: data['foodName'] as String?,
      carinderiaName: data['carinderiaName'] as String?,
      reviewedBy: data['reviewedBy'] as String?,
      reviewedAt: (data['reviewedAt'] as Timestamp?)?.toDate(),
      verificationMethod: data['verificationMethod'] as String?,
      reviewNotes: data['reviewNotes'] as String?,
      rejectionReason: data['rejectionReason'] as String?,
      publicPostId: data['publicPostId'] as String?,
    );
  }

  Map<String, Object?> toFirestore() => {
    'foodId': foodId,
    'foodName': ?foodName,
    'carinderiaName': ?carinderiaName,
    if (carinderiaId != null) 'carinderiaId': carinderiaId,
    'submittedBy': submittedBy,
    'basePrice': basePrice,
    'proposedPrice': proposedPrice,
    'status': status,
    'createdAt': createdAt == null
        ? FieldValue.serverTimestamp()
        : Timestamp.fromDate(createdAt!),
  };

  static int? parseProposedPrice(String input) {
    final text = input.trim();
    if (!RegExp(r'^[0-9]+$').hasMatch(text)) return null;
    final price = int.tryParse(text, radix: 10);
    return price != null && price > 0 ? price : null;
  }
}
