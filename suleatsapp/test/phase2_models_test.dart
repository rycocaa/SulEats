import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:suleatsapp/models/community_post.dart';
import 'package:suleatsapp/models/price_update.dart';

void main() {
  final date = DateTime.utc(2026, 12, 4, 8, 30);
  final legacyPost = {
    'author': 'Student',
    'area': 'Dapitan',
    'tag': 'Sulit Find',
    'body': 'Lunch with free soup',
    'createdAt': Timestamp.fromDate(date),
  };

  test(
    'Legacy post retains its ID and timestamp without inferring ownership',
    () {
      final post = CommunityPost.fromMap('legacy-post', legacyPost);
      expect(post.id, 'legacy-post');
      expect(post.userId, isNull);
      expect(post.author, 'Student');
      expect(post.area, 'Dapitan');
      expect(post.tag, 'Sulit Find');
      expect(post.body, 'Lunch with free soup');
      expect(post.createdAt!.isAtSameMomentAs(date), isTrue);
    },
  );

  test('New post keeps the stored UID and allows unresolved timestamps', () {
    final post = CommunityPost.fromMap('owned-post', {
      ...legacyPost,
      'userId': 'student-uid',
      'createdAt': null,
    });
    expect(post.userId, 'student-uid');
    expect(post.createdAt, isNull);
  });

  test('Proposal prices must be positive whole pesos', () {
    for (final invalid in [
      '',
      '0',
      '-1',
      '85.50',
      '0x50',
      'abc',
      '99999999999999999999999',
    ]) {
      expect(PriceUpdate.parseProposedPrice(invalid), isNull, reason: invalid);
    }
    expect(PriceUpdate.parseProposedPrice(' 85 '), 85);
  });

  test('Pending proposal serializes only its intended fields', () {
    final proposal = PriceUpdate.fromMap('proposal-id', {
      'foodId': 'meal',
      'submittedBy': 'student-uid',
      'basePrice': 75,
      'proposedPrice': 85,
      'status': 'pending',
      'createdAt': Timestamp.fromDate(date),
    });
    expect(proposal.id, 'proposal-id');
    expect(proposal.carinderiaId, isNull);
    expect(proposal.toFirestore(), {
      'foodId': 'meal',
      'submittedBy': 'student-uid',
      'basePrice': 75,
      'proposedPrice': 85,
      'status': 'pending',
      'createdAt': Timestamp.fromDate(date),
    });
  });
}
