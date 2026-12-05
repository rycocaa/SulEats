import 'community_post.dart';

class ReviewRating {
  const ReviewRating(this.total, this.count);
  final int total;
  final int count;

  double? get average => count == 0 ? null : total / count;

  ReviewRating add(int stars) => ReviewRating(total + stars, count + 1);
  String get label => count == 0
      ? 'No reviews yet'
      : '★ ${(total / count).toStringAsFixed(1)} ($count)';
}

class ReviewRatings {
  ReviewRatings(Iterable<CommunityPost> posts) {
    final seen = <String>{};
    for (final post in posts) {
      final stars = post.rating;
      if (!post.isReview ||
          post.deletedAt != null ||
          stars == null ||
          stars < 1 ||
          stars > 5 ||
          !seen.add(post.id)) {
        continue;
      }
      final id = post.foodId ?? post.carinderiaId;
      if (id == null || id.isEmpty) continue;
      final scope = post.foodId == null ? _eateries : _meals;
      scope[id] = (scope[id] ?? const ReviewRating(0, 0)).add(stars);
    }
  }

  final _meals = <String, ReviewRating>{};
  final _eateries = <String, ReviewRating>{};

  ReviewRating meal(String id) => _meals[id] ?? const ReviewRating(0, 0);
  ReviewRating eatery(String id) => _eateries[id] ?? const ReviewRating(0, 0);
}
