import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/material.dart';
import '../models/community_post.dart';
import '../services/community_interactions.dart';
import '../services/community_service.dart';
import '../services/firebase_service.dart';
import '../services/food_service.dart';
import '../theme/app_theme.dart';
import '../theme/community_theme.dart';
import 'community_post_card.dart';
import 'community_post_interactions.dart';

enum CommunityDetailFilter { meal, reviews, updates }

class CommunityDetailPosts extends StatefulWidget {
  const CommunityDetailPosts({
    super.key,
    required this.filter,
    this.foodId,
    this.carinderiaId,
    this.legacyArea,
    this.posts,
    this.interactions,
  });

  final CommunityDetailFilter filter;
  final String? foodId;
  final String? carinderiaId;
  final String? legacyArea;
  final Stream<List<CommunityPost>>? posts;
  final CommunityInteractions? interactions;

  @override
  State<CommunityDetailPosts> createState() => _CommunityDetailPostsState();
}

class _CommunityDetailPostsState extends State<CommunityDetailPosts> {
  late Stream<List<CommunityPost>> _posts = _watchPosts();

  Stream<List<CommunityPost>> _watchPosts() {
    if (widget.posts != null) return widget.posts!;
    if (Firebase.apps.isEmpty) return Stream.value(const []);
    return CommunityService.instance.watchPosts(
      foodId: widget.foodId,
      carinderiaId: widget.carinderiaId,
      area: widget.legacyArea,
    );
  }

  @override
  void didUpdateWidget(covariant CommunityDetailPosts oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.foodId != widget.foodId ||
        oldWidget.carinderiaId != widget.carinderiaId ||
        oldWidget.legacyArea != widget.legacyArea ||
        oldWidget.posts != widget.posts) {
      _posts = _watchPosts();
    }
  }

  @override
  Widget build(BuildContext context) => StreamBuilder<List<CommunityPost>>(
    stream: _posts,
    builder: (context, snapshot) {
      if (snapshot.hasError) {
        return Text(
          SubmissionException.messageFor(
            snapshot.error!,
            fallback: 'Could not load community posts.',
          ),
        );
      }
      if (!snapshot.hasData) {
        return const Center(
          child: CircularProgressIndicator(color: CommunityTheme.action),
        );
      }
      final posts = snapshot.data!
          .where((post) => post.deletedAt == null)
          .where(
            (post) => switch (widget.filter) {
              CommunityDetailFilter.meal =>
                post.isReview || post.isPrice || post.isMenu,
              CommunityDetailFilter.reviews =>
                post.isReview &&
                    (widget.carinderiaId == null ||
                        post.carinderiaId == widget.carinderiaId ||
                        (post.carinderiaId == null &&
                            post.area == widget.legacyArea)),
              CommunityDetailFilter.updates =>
                post.isVerifiedPrice &&
                    post.carinderiaId == widget.carinderiaId &&
                    (post.previousPrice ?? 0) > 0 &&
                    (post.updatedPrice ?? 0) > 0 &&
                    post.previousPrice != post.updatedPrice,
            },
          )
          .toList();
      if (posts.isEmpty) {
        return Text(switch (widget.filter) {
          CommunityDetailFilter.meal => 'No community posts for this meal yet.',
          CommunityDetailFilter.reviews => 'No reviews for this eatery yet.',
          CommunityDetailFilter.updates => 'No price updates yet',
        });
      }

      final catalog = FoodService.instance;
      final interactions =
          widget.interactions ??
          (Firebase.apps.isEmpty ? null : CommunityService.instance);
      final meals = {for (final item in catalog.foods) item.id: item};
      if (widget.filter == CommunityDetailFilter.updates) {
        return Column(
          children: [
            for (final post in posts)
              _VerifiedPriceHistoryCard(
                key: ValueKey(post.id),
                post: post,
                mealName: post.foodName ?? meals[post.foodId]?.name,
              ),
          ],
        );
      }
      return Column(
        children: [
          for (final post in posts)
            Padding(
              key: ValueKey(post.id),
              padding: const EdgeInsets.only(bottom: 12),
              child: InteractiveCommunityPost(
                post: post,
                interactions: interactions,
                mealName: meals[post.foodId]?.name,
                currentPrice: meals[post.foodId]?.price,
                onEateryTap:
                    post.carinderiaId == null ||
                        post.carinderiaId == widget.carinderiaId ||
                        catalog.findCarinderiaById(post.carinderiaId!) == null
                    ? null
                    : () => Navigator.pushNamed(
                        context,
                        '/carinderia-details',
                        arguments: post.carinderiaId,
                      ),
              ),
            ),
        ],
      );
    },
  );
}

class CatalogReportButton extends StatelessWidget {
  const CatalogReportButton({
    super.key,
    required this.target,
    required this.label,
    this.interactions,
  });
  final CommunityReportTarget target;
  final String label;
  final CommunityInteractions? interactions;

  @override
  Widget build(BuildContext context) {
    final backend =
        interactions ??
        (Firebase.apps.isEmpty ? null : CommunityService.instance);
    if (backend == null || backend.userId == null) {
      return const SizedBox.shrink();
    }
    return IconButton(
      tooltip: label,
      onPressed: () => showCommunityReport(context, backend, target),
      icon: const Icon(Icons.flag_outlined, color: CommunityTheme.action),
    );
  }
}

class _VerifiedPriceHistoryCard extends StatelessWidget {
  const _VerifiedPriceHistoryCard({
    super.key,
    required this.post,
    this.mealName,
  });

  final CommunityPost post;
  final String? mealName;

  @override
  Widget build(BuildContext context) => Container(
    width: double.infinity,
    margin: const EdgeInsets.only(bottom: 10),
    padding: const EdgeInsets.all(14),
    decoration: BoxDecoration(
      color: Colors.white,
      border: Border.all(color: AppTheme.border),
      borderRadius: BorderRadius.circular(16),
    ),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          mealName ?? 'Meal name unavailable',
          style: const TextStyle(fontWeight: FontWeight.w800),
        ),
        const SizedBox(height: 6),
        Wrap(
          spacing: 8,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [
            Text(
              '₱${post.previousPrice}',
              style: const TextStyle(
                color: AppTheme.textSecondary,
                decoration: TextDecoration.lineThrough,
              ),
            ),
            const Icon(Icons.arrow_forward, size: 16),
            Text(
              '₱${post.updatedPrice}',
              style: const TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.w800,
                color: CommunityTheme.action,
              ),
            ),
          ],
        ),
        const SizedBox(height: 5),
        Wrap(
          spacing: 8,
          runSpacing: 4,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [
            const Icon(
              Icons.verified_outlined,
              size: 15,
              color: AppTheme.greenText,
            ),
            const Text(
              'Verified price update',
              style: TextStyle(fontSize: 12, color: AppTheme.greenText),
            ),
            if (post.createdAt case final createdAt?)
              Text(
                communityRelativeTimestamp(createdAt),
                style: const TextStyle(
                  fontSize: 12,
                  color: AppTheme.textSecondary,
                ),
              ),
          ],
        ),
      ],
    ),
  );
}
