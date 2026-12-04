import 'package:flutter/material.dart';
import '../models/community_post.dart';
import '../theme/app_theme.dart';
import '../theme/community_theme.dart';
import 'review_rating_scope.dart';

String communityRelativeTimestamp(DateTime date) {
  final elapsed = DateTime.now().difference(date);
  if (elapsed.inDays >= 1) return '${elapsed.inDays}d ago';
  if (elapsed.inHours >= 1) return '${elapsed.inHours}h ago';
  if (elapsed.inMinutes >= 1) return '${elapsed.inMinutes}m ago';
  return 'Just now';
}

class CommunityPostCard extends StatelessWidget {
  const CommunityPostCard({
    super.key,
    required this.post,
    this.eateryName,
    this.mealName,
    this.onEateryTap,
    this.overflowMenu,
    this.interactionArea,
  });

  final CommunityPost post;
  final String? eateryName;
  final String? mealName;
  final VoidCallback? onEateryTap;
  final Widget? overflowMenu;
  final Widget? interactionArea;

  @override
  Widget build(BuildContext context) {
    final author = post.author.trim();
    final initials = author.isEmpty
        ? '?'
        : author
              .split(RegExp(r'\s+'))
              .take(2)
              .map((part) => part.characters.first.toUpperCase())
              .join();
    final date = post.createdAt?.toLocal();
    final localizations = MaterialLocalizations.of(context);
    final exactTimestamp = date == null
        ? null
        : '${localizations.formatShortDate(date)} · ${localizations.formatTimeOfDay(TimeOfDay.fromDateTime(date))}';
    final label = post.isReview
        ? 'Review'
        : post.isPrice
        ? 'Price update'
        : post.isMenu
        ? 'Menu photo'
        : post.tag;
    final rating = post.rating;
    final displayEatery = post.carinderiaName ?? eateryName ?? post.area;
    final displayMeal = post.foodName ?? mealName;
    final image = Uri.tryParse(post.imageUrl ?? '');

    return Card(
      margin: EdgeInsets.zero,
      elevation: 0,
      color: CommunityTheme.card,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(AppTheme.cardRadius),
        side: const BorderSide(color: AppTheme.border),
      ),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            LayoutBuilder(
              builder: (context, constraints) => Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  CircleAvatar(
                    backgroundColor: CommunityTheme.peach,
                    foregroundColor: CommunityTheme.ink,
                    child: Text(
                      initials,
                      style: const TextStyle(fontWeight: FontWeight.w800),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          post.author,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            fontWeight: FontWeight.w800,
                            color: CommunityTheme.ink,
                          ),
                        ),
                        if (date != null && exactTimestamp != null)
                          Tooltip(
                            message: exactTimestamp,
                            child: Text(
                              communityRelativeTimestamp(date),
                              style: const TextStyle(
                                fontSize: 12,
                                color: AppTheme.textSecondary,
                              ),
                            ),
                          ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 8),
                  ConstrainedBox(
                    constraints: BoxConstraints(
                      maxWidth: constraints.maxWidth * 0.4,
                    ),
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 9,
                        vertical: 5,
                      ),
                      decoration: BoxDecoration(
                        color: CommunityTheme.peach,
                        borderRadius: BorderRadius.circular(16),
                      ),
                      child: Text(
                        label,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w700,
                          color: CommunityTheme.ink,
                        ),
                      ),
                    ),
                  ),
                  ?overflowMenu,
                ],
              ),
            ),
            if (onEateryTap != null && post.carinderiaId != null)
              TextButton(
                onPressed: onEateryTap,
                style: TextButton.styleFrom(
                  padding: EdgeInsets.zero,
                  foregroundColor: CommunityTheme.action,
                  alignment: Alignment.centerLeft,
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Icon(Icons.location_on_outlined, size: 16),
                    const SizedBox(width: 4),
                    Flexible(
                      child: Text(
                        displayEatery,
                        style: const TextStyle(fontWeight: FontWeight.w800),
                      ),
                    ),
                    const Icon(Icons.chevron_right, size: 18),
                  ],
                ),
              )
            else ...[
              const SizedBox(height: 8),
              Text(
                displayEatery,
                style: const TextStyle(
                  fontWeight: FontWeight.w700,
                  color: CommunityTheme.ink,
                ),
              ),
            ],
            if (displayMeal != null)
              Text(
                displayMeal,
                style: const TextStyle(color: AppTheme.textSecondary),
              ),
            if (post.isReview && rating != null) ...[
              const SizedBox(height: 8),
              Semantics(
                label: '$rating out of 5 stars',
                child: ExcludeSemantics(
                  child: Row(
                    children: [
                      for (var star = 0; star < 5; star++)
                        Icon(
                          star < rating ? Icons.star : Icons.star_outline,
                          size: 18,
                          color: CommunityTheme.action,
                        ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 3),
              if (post.foodId case final id?)
                Text(
                  'Meal rating · ${ReviewRatingScope.meal(context, id)}',
                  style: const TextStyle(
                    fontSize: 11,
                    color: Color(0xFF75675A),
                  ),
                )
              else if (post.carinderiaId case final id?)
                Text(
                  'Eatery rating · ${ReviewRatingScope.eatery(context, id)}',
                  style: const TextStyle(
                    fontSize: 11,
                    color: Color(0xFF75675A),
                  ),
                ),
            ],
            if (post.isReview && post.reviewTags.isNotEmpty) ...[
              const SizedBox(height: 8),
              Wrap(
                spacing: 6,
                runSpacing: 6,
                children: [
                  for (final tag in post.reviewTags)
                    DecoratedBox(
                      decoration: BoxDecoration(
                        color: CommunityTheme.peach,
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: Padding(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 8,
                          vertical: 4,
                        ),
                        child: Text(
                          tag,
                          style: const TextStyle(
                            fontSize: 12,
                            color: CommunityTheme.ink,
                          ),
                        ),
                      ),
                    ),
                ],
              ),
            ],
            if (post.isVerifiedPrice &&
                post.previousPrice != null &&
                post.updatedPrice != null) ...[
              const SizedBox(height: 10),
              Wrap(
                spacing: 8,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: [
                  Text(
                    '₱${post.previousPrice}',
                    style: const TextStyle(
                      decoration: TextDecoration.lineThrough,
                      color: AppTheme.textSecondary,
                    ),
                  ),
                  const Icon(
                    Icons.arrow_forward,
                    size: 18,
                    color: CommunityTheme.action,
                  ),
                  Text(
                    '₱${post.updatedPrice}',
                    style: const TextStyle(
                      fontSize: 20,
                      fontWeight: FontWeight.w800,
                      color: CommunityTheme.ink,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 4),
              const Wrap(
                spacing: 6,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: [
                  Icon(
                    Icons.verified_user_outlined,
                    size: 17,
                    color: AppTheme.greenText,
                  ),
                  Text(
                    'Verified price update',
                    style: TextStyle(
                      fontWeight: FontWeight.w700,
                      color: AppTheme.greenText,
                    ),
                  ),
                ],
              ),
            ] else if (post.isPrice && post.proposedPrice != null) ...[
              const SizedBox(height: 8),
              Text(
                'Reported price: ₱${post.proposedPrice}',
                style: const TextStyle(fontWeight: FontWeight.w700),
              ),
            ],
            if (post.body.trim().isNotEmpty) ...[
              const SizedBox(height: 8),
              Text(
                post.body,
                style: const TextStyle(height: 1.45, color: CommunityTheme.ink),
              ),
            ],
            if (post.isMenu &&
                image?.scheme == 'https' &&
                image!.host.isNotEmpty) ...[
              const SizedBox(height: 8),
              ClipRRect(
                borderRadius: BorderRadius.circular(12),
                child: Image.network(
                  image.toString(),
                  width: double.infinity,
                  height: 160,
                  fit: BoxFit.cover,
                  semanticLabel: 'Menu photo',
                  errorBuilder: (_, _, _) =>
                      const Text('Menu photo unavailable.'),
                ),
              ),
            ],
            if (interactionArea != null) ...[
              const Divider(height: 24, color: AppTheme.border),
              interactionArea!,
            ],
          ],
        ),
      ),
    );
  }
}
