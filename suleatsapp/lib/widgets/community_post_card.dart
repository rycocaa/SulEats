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
    this.currentPrice,
    this.inCommunityFeed = false,
    this.showSulitFind = false,
    this.onViewMeal,
    this.onEateryTap,
    this.overflowMenu,
    this.interactionArea,
  });

  final CommunityPost post;
  final String? eateryName;
  final String? mealName;
  final int? currentPrice;
  final bool inCommunityFeed;
  final bool showSulitFind;
  final VoidCallback? onViewMeal;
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
    final label = showSulitFind
        ? 'Sulit find'
        : post.isReview
        ? 'Review'
        : post.isPrice
        ? 'Price update'
        : post.isMenu
        ? 'Menu photo'
        : post.tag;
    final rating = post.rating;
    final displayEatery = post.carinderiaName ?? eateryName ?? post.area;
    final displayMeal = mealName ?? post.foodName;
    final price = currentPrice;
    final compactReview = inCommunityFeed && post.isReview;
    const sulitBadgeText = Color(0xFF38644D);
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
        padding: inCommunityFeed
            ? EdgeInsets.fromLTRB(
                16,
                compactReview ? 12 : 16,
                16,
                interactionArea == null ? 12 : 6,
              )
            : const EdgeInsets.all(16),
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
                        color: showSulitFind
                            ? const Color(0xFFE5F0E5)
                            : CommunityTheme.peach,
                        borderRadius: BorderRadius.circular(16),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          if (showSulitFind) ...[
                            const Icon(
                              Icons.auto_awesome,
                              size: 12,
                              color: sulitBadgeText,
                            ),
                            const SizedBox(width: 4),
                          ],
                          Flexible(
                            child: Text(
                              label,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                fontSize: 12,
                                fontWeight: FontWeight.w700,
                                color: showSulitFind
                                    ? sulitBadgeText
                                    : CommunityTheme.ink,
                              ),
                            ),
                          ),
                        ],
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
              SizedBox(height: compactReview ? 4 : 8),
              Text(
                displayEatery,
                style: const TextStyle(
                  fontWeight: FontWeight.w700,
                  color: CommunityTheme.ink,
                ),
              ),
            ],
            if (displayMeal != null && inCommunityFeed)
              Row(
                crossAxisAlignment: onViewMeal == null
                    ? CrossAxisAlignment.start
                    : CrossAxisAlignment.center,
                children: [
                  Expanded(flex: 3, child: _mealTitle(displayMeal)),
                  if (price != null && price > 0) ...[
                    const SizedBox(width: 10),
                    Expanded(
                      flex: 2,
                      child: Semantics(
                        label: 'Current price: ₱$price',
                        excludeSemantics: true,
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.end,
                          children: [
                            Text(
                              '₱$price',
                              textAlign: TextAlign.end,
                              style: const TextStyle(
                                color: CommunityTheme.action,
                                fontSize: 18,
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                            const Text(
                              'Current price',
                              textAlign: TextAlign.end,
                              style: TextStyle(
                                color: Color(0xFF75675A),
                                fontSize: 11,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ],
                ],
              )
            else if (displayMeal != null)
              Wrap(
                spacing: 8,
                runSpacing: 2,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: [
                  Text(
                    displayMeal,
                    style: const TextStyle(color: AppTheme.textSecondary),
                  ),
                  if (price != null && price > 0)
                    Text(
                      'Current price: ₱$price',
                      style: const TextStyle(
                        color: CommunityTheme.ink,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                ],
              ),
            if (post.isReview && rating != null) ...[
              SizedBox(height: compactReview ? 4 : 8),
              Semantics(
                label: '$rating out of 5 stars',
                child: ExcludeSemantics(
                  child: Row(
                    children: [
                      for (var star = 0; star < 5; star++)
                        Icon(
                          star < rating ? Icons.star : Icons.star_outline,
                          size: compactReview ? 20 : 18,
                          color: CommunityTheme.action,
                        ),
                    ],
                  ),
                ),
              ),
              SizedBox(height: compactReview ? 2 : 3),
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
              SizedBox(height: compactReview ? 5 : 8),
              Wrap(
                spacing: compactReview ? 5 : 6,
                runSpacing: compactReview ? 4 : 6,
                children: [
                  for (final tag in post.reviewTags)
                    DecoratedBox(
                      decoration: BoxDecoration(
                        color: CommunityTheme.peach,
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: Padding(
                        padding: EdgeInsets.symmetric(
                          horizontal: compactReview ? 7 : 8,
                          vertical: compactReview ? 2 : 4,
                        ),
                        child: Text(
                          tag,
                          style: TextStyle(
                            fontSize: compactReview ? 11 : 12,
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
              Container(
                width: double.infinity,
                padding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 8,
                ),
                decoration: BoxDecoration(
                  color: CommunityTheme.background,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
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
                          size: 16,
                          color: CommunityTheme.action,
                        ),
                        Text(
                          '₱${post.updatedPrice}',
                          style: const TextStyle(
                            fontSize: 16,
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
                          size: 15,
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
                  ],
                ),
              ),
            ] else if (post.isPrice && post.proposedPrice != null) ...[
              const SizedBox(height: 8),
              Text(
                'Reported price: ₱${post.proposedPrice}',
                style: const TextStyle(fontWeight: FontWeight.w700),
              ),
            ],
            if (post.body.trim().isNotEmpty) ...[
              SizedBox(height: compactReview ? 6 : 8),
              Text(
                post.body,
                style: const TextStyle(height: 1.45, color: CommunityTheme.ink),
              ),
            ],
            if (post.photo != null) ...[
              const SizedBox(height: 8),
              ClipRRect(
                borderRadius: BorderRadius.circular(12),
                child: Image.memory(
                  post.photo!,
                  width: double.infinity,
                  height: 180,
                  fit: BoxFit.cover,
                  gaplessPlayback: true,
                  semanticLabel: 'Photo posted by $author',
                  errorBuilder: (_, _, _) => const Text('Photo unavailable.'),
                ),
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
              Divider(
                height: inCommunityFeed ? 12 : 24,
                color: AppTheme.border,
              ),
              interactionArea!,
            ],
          ],
        ),
      ),
    );
  }

  Widget _mealTitle(String name) {
    final title = Text(
      name,
      style: const TextStyle(
        color: CommunityTheme.ink,
        fontWeight: FontWeight.w800,
      ),
    );
    if (onViewMeal == null) return title;
    return TextButton(
      onPressed: onViewMeal,
      style: TextButton.styleFrom(
        padding: EdgeInsets.zero,
        minimumSize: const Size(0, 48),
        alignment: AlignmentDirectional.centerStart,
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Flexible(child: title),
          const SizedBox(width: 4),
          const Icon(
            Icons.chevron_right,
            size: 16,
            color: AppTheme.textSecondary,
          ),
        ],
      ),
    );
  }
}
