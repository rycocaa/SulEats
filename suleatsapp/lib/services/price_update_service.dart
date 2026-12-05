import 'package:cloud_firestore/cloud_firestore.dart';
import '../models/price_update.dart';
import 'auth_service.dart';
import 'firebase_service.dart';
import 'food_service.dart';

abstract interface class PriceReviewRepository {
  Future<bool> isAdmin();
  Stream<List<PriceUpdate>> watchMine();
  Stream<List<PriceUpdate>> watchPending();
  int? acceptedPrice(String foodId);
  Future<void> decide(
    String id, {
    required bool approve,
    required String explanation,
    required String notes,
  });
}

class PriceUpdateService implements PriceReviewRepository {
  PriceUpdateService._();
  static final instance = PriceUpdateService._();

  @override
  Future<bool> isAdmin() async =>
      (await AuthService.instance.currentUser?.getIdTokenResult())
          ?.claims?['admin'] ==
      true;

  @override
  int? acceptedPrice(String foodId) =>
      FoodService.instance.findFoodById(foodId)?.price;

  @override
  Stream<List<PriceUpdate>> watchMine() {
    final uid = AuthService.instance.currentUser?.uid;
    if (uid == null) return Stream.value(const []);
    return _watch('submittedBy', uid);
  }

  @override
  Stream<List<PriceUpdate>> watchPending() => _watch('status', 'pending');

  Stream<List<PriceUpdate>> _watch(String field, String value) =>
      FirebaseFirestore.instance
          .collection('price_updates')
          .where(field, isEqualTo: value)
          .snapshots()
          .map(
            (snapshot) =>
                snapshot.docs
                    .map((doc) => PriceUpdate.fromMap(doc.id, doc.data()))
                    .toList()
                  ..sort(
                    (a, b) => (b.createdAt?.millisecondsSinceEpoch ?? 0)
                        .compareTo(a.createdAt?.millisecondsSinceEpoch ?? 0),
                  ),
          );

  @override
  Future<void> decide(
    String id, {
    required bool approve,
    required String explanation,
    required String notes,
  }) async {
    final user = AuthService.instance.currentUser;
    if (user == null ||
        (await user.getIdTokenResult()).claims?['admin'] != true) {
      throw const SubmissionException(
        'Only administrators can review price submissions.',
      );
    }
    final reason = explanation.trim();
    final reviewNotes = notes.trim();
    if (reason.isEmpty || reason.length > 500 || reviewNotes.length > 500) {
      throw const SubmissionException(
        'Enter an explanation and keep each field within 500 characters.',
      );
    }
    final db = FirebaseFirestore.instance;
    final ref = db.collection('price_updates').doc(id);
    final posts = db.collection('community_posts');
    // An opaque ID avoids publishing the proposal's document ID. A retry uses
    // the same references, and a decided proposal can never publish again.
    final summary = posts.doc('verified-price:${posts.doc().id}');
    final link = db.collection('price_publication_links').doc(summary.id);
    await db.runTransaction((transaction) async {
      final data = (await transaction.get(ref)).data();
      if (data == null || data['status'] != 'pending') {
        throw const SubmissionException(
          'This submission is no longer pending.',
        );
      }
      final proposal = PriceUpdate.fromMap(id, data);
      if (proposal.submittedBy == user.uid) {
        throw const SubmissionException(
          'Another administrator must review your submission.',
        );
      }
      final decision = <String, Object>{
        'status': approve ? 'approved' : 'rejected',
        'reviewedBy': user.uid,
        'reviewedAt': FieldValue.serverTimestamp(),
        if (reviewNotes.isNotEmpty) 'reviewNotes': reviewNotes,
      };
      if (!approve) {
        transaction.update(ref, {...decision, 'rejectionReason': reason});
        return;
      }
      final food = db.collection('foods').doc(proposal.foodId);
      final catalog = (await transaction.get(food)).data();
      if (catalog == null) {
        throw const SubmissionException(
          'The meal is no longer in the catalog.',
        );
      }
      if (catalog['price'] != proposal.basePrice) {
        throw const SubmissionException(
          'The accepted price has changed. Reassess or reject this stale proposal.',
        );
      }
      if (proposal.proposedPrice <= 0 ||
          proposal.proposedPrice == proposal.basePrice) {
        throw const SubmissionException('The proposed price is invalid.');
      }
      final foodName = catalog['name'];
      final legacyName = catalog['carinderiaName'];
      final officialEateryId = catalog['carinderiaId'] as String?;
      final eateryId =
          officialEateryId ??
          (legacyName is String
              ? FoodService.instance.findCarinderiaByName(legacyName)?.id
              : null);
      if (foodName is! String || foodName.trim().isEmpty || eateryId == null) {
        throw const SubmissionException(
          'The meal or its eatery could not be identified.',
        );
      }
      if (proposal.carinderiaId != null && proposal.carinderiaId != eateryId) {
        throw const SubmissionException(
          'The meal’s eatery has changed. Reassess or reject this proposal.',
        );
      }
      final eatery = (await transaction.get(
        db.collection('carinderias').doc(eateryId),
      )).data();
      final eateryName = eatery?['name'];
      if (eateryName is! String ||
          eateryName.trim().isEmpty ||
          (officialEateryId == null && eateryName != legacyName)) {
        throw const SubmissionException(
          'The catalog could not verify the meal’s eatery.',
        );
      }
      transaction.update(food, {
        'price': proposal.proposedPrice,
        'lastPriceUpdateId': summary.id,
      });
      transaction.update(ref, {
        ...decision,
        'verificationMethod': reason,
        'publicPostId': summary.id,
      });
      transaction.set(link, {'proposalId': id});
      transaction.set(summary, {
        'author': 'SulEats',
        'tag': 'Price Update',
        'type': 'verified_price_update',
        'foodId': food.id,
        'foodName': foodName,
        'carinderiaId': eateryId,
        'carinderiaName': eateryName,
        'previousPrice': proposal.basePrice,
        'updatedPrice': proposal.proposedPrice,
        'verificationStatus': 'verified',
        'createdAt': FieldValue.serverTimestamp(),
      });
    });
  }

  Future<void> submit({required String foodId, required String price}) async {
    final proposedPrice = PriceUpdate.parseProposedPrice(price);
    if (proposedPrice == null) {
      throw const SubmissionException('Enter a whole-peso price above zero.');
    }
    if (foodId.trim().isEmpty || foodId.contains('/')) {
      throw const SubmissionException('This meal is no longer in the catalog.');
    }
    final user = AuthService.instance.currentUser;
    if (user == null) throw const SubmissionException('Sign in to submit.');

    final db = FirebaseFirestore.instance;
    final proposalRef = db.collection('price_updates').doc();
    await db.runTransaction((transaction) async {
      final food = await transaction.get(db.collection('foods').doc(foodId));
      if (!food.exists) {
        throw const SubmissionException(
          'This meal is no longer in the catalog.',
        );
      }
      final data = food.data()!;
      final storedPrice = data['price'];
      if (storedPrice is! num ||
          !storedPrice.isFinite ||
          storedPrice <= 0 ||
          storedPrice != storedPrice.toInt()) {
        throw const SubmissionException(
          'This meal has no valid catalog price.',
        );
      }
      final basePrice = storedPrice.toInt();
      if (proposedPrice == basePrice) {
        throw const SubmissionException(
          'Enter a price different from the current price.',
        );
      }

      final name = data['carinderiaName'];
      final officialEateryId = data['carinderiaId'] as String?;
      final eateryId =
          officialEateryId ??
          (name is String
              ? FoodService.instance.findCarinderiaByName(name)?.id
              : null);
      String? carinderiaId;
      if (eateryId != null) {
        final doc = await transaction.get(
          db.collection('carinderias').doc(eateryId),
        );
        final liveName = doc.data()?['name'];
        if (doc.exists && (officialEateryId != null || liveName == name)) {
          carinderiaId = doc.id;
        }
      }

      final proposal = PriceUpdate(
        id: proposalRef.id,
        foodId: food.id,
        carinderiaId: carinderiaId,
        foodName: data['name'] is String ? data['name'] as String : null,
        carinderiaName: name is String ? name : null,
        submittedBy: user.uid,
        basePrice: basePrice,
        proposedPrice: proposedPrice,
        status: 'pending',
      );
      transaction.set(proposalRef, proposal.toFirestore());
    });
  }
}
