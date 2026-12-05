import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/material.dart';
import '../models/community_post.dart';
import '../models/review_ratings.dart';
import '../services/community_service.dart';

/// Share one authenticated review listener across catalog and detail screens.
class ReviewRatingScope extends StatefulWidget {
  const ReviewRatingScope({
    super.key,
    required this.child,
    this.previewReviews,
  });
  final Widget child;
  final Stream<List<CommunityPost>>? previewReviews;

  static ReviewRatings? ratingsOf(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<_RatingData>()?.ratings;

  static String meal(BuildContext context, String id) {
    final data = context.dependOnInheritedWidgetOfExactType<_RatingData>();
    return data?.status ?? data?.ratings?.meal(id).label ?? 'No reviews yet';
  }

  static String eatery(BuildContext context, String id) {
    final data = context.dependOnInheritedWidgetOfExactType<_RatingData>();
    return data?.status ?? data?.ratings?.eatery(id).label ?? 'No reviews yet';
  }

  @override
  State<ReviewRatingScope> createState() => _ReviewRatingScopeState();
}

class _ReviewRatingScopeState extends State<ReviewRatingScope> {
  late final _authentication = FirebaseAuth.instance.authStateChanges();
  late final _reviews = CommunityService.instance.watchReviews();

  Widget _listen(Stream<List<CommunityPost>>? reviews) =>
      StreamBuilder<List<CommunityPost>>(
        stream: reviews,
        builder: (context, snapshot) => _RatingData(
          ratings:
              reviews != null &&
                  snapshot.connectionState != ConnectionState.waiting &&
                  snapshot.hasData
              ? ReviewRatings(snapshot.data!)
              : null,
          status: reviews == null
              ? 'Sign in to see ratings'
              : snapshot.hasError
              ? 'Ratings unavailable'
              : snapshot.connectionState == ConnectionState.waiting
              ? 'Loading ratings…'
              : null,
          child: widget.child,
        ),
      );

  @override
  Widget build(BuildContext context) {
    if (widget.previewReviews case final reviews?) return _listen(reviews);
    if (Firebase.apps.isEmpty) return widget.child;
    return StreamBuilder<User?>(
      stream: _authentication,
      builder: (context, snapshot) {
        final user = snapshot.data;
        return _listen(user == null ? null : _reviews);
      },
    );
  }
}

class _RatingData extends InheritedWidget {
  const _RatingData({required super.child, this.ratings, this.status});
  final ReviewRatings? ratings;
  final String? status;

  @override
  bool updateShouldNotify(_RatingData oldWidget) =>
      ratings != oldWidget.ratings || status != oldWidget.status;
}
