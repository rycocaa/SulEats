import 'package:flutter/material.dart';

import '../models/carinderia.dart';
import '../theme/app_theme.dart';
import 'review_rating_scope.dart';

/// Eatery row used by Nearby. Same look as the meal rows on Home.
class CarinderiaCard extends StatelessWidget {
  final Carinderia carinderia;
  final bool isSelected;
  final VoidCallback onTap;

  const CarinderiaCard({
    super.key,
    required this.carinderia,
    required this.onTap,
    this.isSelected = false,
  });

  static const double _photoSize = 76;

  Widget _placeholder() => const ColoredBox(
    color: AppTheme.peachBg,
    child: Center(
      child: Icon(
        Icons.storefront_outlined,
        size: 26,
        color: AppTheme.textSecondary,
      ),
    ),
  );

  Widget _photo() {
    final source = carinderia.resolvedImage?.trim() ?? '';
    Widget child;
    if (source.isEmpty) {
      child = _placeholder();
    } else {
      final isRemote =
          source.startsWith('http://') || source.startsWith('https://');
      final image = isRemote
          ? NetworkImage(source) as ImageProvider
          : AssetImage(source);
      child = Image(
        image: image,
        fit: BoxFit.cover,
        errorBuilder: (_, _, _) => _placeholder(),
      );
    }
    return SizedBox.square(
      dimension: _photoSize,
      child: ClipRRect(
        borderRadius: BorderRadius.circular(14),
        child: child,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final perks = carinderia.perks
        .where((perk) => perk.trim().isNotEmpty)
        .join(' · ');
    final meta = [
      ReviewRatingScope.eatery(context, carinderia.id),
      if (carinderia.walkingMinutes > 0)
        '${carinderia.walkingMinutes} min walk',
    ].join(' · ');

    return Material(
      color: isSelected ? AppTheme.peachBg : AppTheme.surface,
      borderRadius: BorderRadius.circular(16),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(16),
        child: Container(
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(16),
            border: Border.all(
              color: isSelected ? AppTheme.primaryOrange : AppTheme.border,
            ),
          ),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _photo(),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Expanded(
                          child: Text(
                            carinderia.name,
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              fontSize: 15.5,
                              height: 1.25,
                              fontWeight: FontWeight.w800,
                              color: AppTheme.textPrimary,
                            ),
                          ),
                        ),
                        if (carinderia.startingPrice > 0) ...[
                          const SizedBox(width: 10),
                          Text(
                            '₱${carinderia.startingPrice.toStringAsFixed(0)}',
                            style: const TextStyle(
                              fontSize: 17,
                              fontWeight: FontWeight.w800,
                              color: AppTheme.primaryOrange,
                            ),
                          ),
                        ],
                      ],
                    ),
                    const SizedBox(height: 3),
                    Text(
                      meta,
                      style: const TextStyle(
                        fontSize: 12.5,
                        color: AppTheme.textSecondary,
                      ),
                    ),
                    if (perks.isNotEmpty) ...[
                      const SizedBox(height: 6),
                      Text(
                        perks,
                        style: const TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                          color: AppTheme.greenText,
                        ),
                      ),
                    ],
                    const SizedBox(height: 8),
                    const Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          'View eatery',
                          style: TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.w700,
                            color: AppTheme.primaryOrange,
                          ),
                        ),
                        SizedBox(width: 6),
                        Icon(
                          Icons.arrow_forward,
                          size: 15,
                          color: AppTheme.primaryOrange,
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}