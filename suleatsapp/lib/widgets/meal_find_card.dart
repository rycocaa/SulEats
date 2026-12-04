import 'package:flutter/material.dart';
import '../models/food.dart';
import '../theme/app_theme.dart';
import 'food_photo.dart';
import 'review_rating_scope.dart';

class MealFindCard extends StatelessWidget {
  final FoodItem meal;

  final int budget;

  final VoidCallback onTap;
  final bool showPriceNote;
  final bool landscapePhoto;

  const MealFindCard({
    super.key,
    required this.meal,

    required this.budget,

    required this.onTap,
    this.showPriceNote = true,
    this.landscapePhoto = false,
  });

  @override
  Widget build(BuildContext context) {
    final remaining = budget - meal.price;

    final isWithinBudget = remaining >= 0;

    return GestureDetector(
      onTap: onTap,

      child: Container(
        decoration: BoxDecoration(
          color: AppTheme.surface,

          borderRadius: BorderRadius.circular(AppTheme.cardRadius),

          border: Border.all(color: AppTheme.border.withValues(alpha: 0.75)),

          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.05),

              blurRadius: 12,

              offset: const Offset(0, 4),
            ),
          ],
        ),

        clipBehavior: Clip.antiAlias,

        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,

          children: [
            // Meal Photo + Floating Price Pill
            Stack(
              children: [
                LayoutBuilder(
                  builder: (context, constraints) => SizedBox(
                    height: landscapePhoto
                        ? constraints.maxWidth * 9 / 16
                        : 175,
                    width: double.infinity,
                    child: FoodPhoto(food: meal),
                  ),
                ),

                Positioned(
                  left: 12,

                  bottom: 12,

                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12,

                      vertical: 6,
                    ),

                    decoration: BoxDecoration(
                      color: Colors.white,

                      borderRadius: BorderRadius.circular(10),

                      boxShadow: [
                        BoxShadow(
                          color: Colors.black.withValues(alpha: 0.15),

                          blurRadius: 6,

                          offset: const Offset(0, 2),
                        ),
                      ],
                    ),

                    child: Text(
                      '₱${meal.price}',

                      style: const TextStyle(
                        fontSize: 16,

                        fontWeight: FontWeight.w800,

                        color: AppTheme.textPrimary,
                      ),
                    ),
                  ),
                ),
              ],
            ),

            // Card Details
            Padding(
              padding: const EdgeInsets.all(16),

              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,

                children: [
                  Text(
                    meal.name,

                    style: const TextStyle(
                      fontSize: 16.5,

                      fontWeight: FontWeight.w800,

                      color: AppTheme.textPrimary,
                    ),
                  ),

                  const SizedBox(height: 3),

                  Text(
                    meal.carinderiaName,

                    style: const TextStyle(
                      fontSize: 13.5,

                      color: AppTheme.textSecondary,
                    ),
                  ),

                  const SizedBox(height: 10),

                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,

                    children: [
                      Flexible(
                        child: Text(
                          ReviewRatingScope.meal(context, meal.id),
                          style: const TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.w600,
                            color: AppTheme.textPrimary,
                          ),
                        ),
                      ),

                      if (meal.walkTime.isNotEmpty)
                        Flexible(
                          child: Row(
                            mainAxisAlignment: MainAxisAlignment.end,
                            children: [
                              const Icon(
                                Icons.access_time,

                                size: 15,

                                color: AppTheme.textSecondary,
                              ),

                              const SizedBox(width: 4),

                              Flexible(
                                child: Text(
                                  meal.walkTime,
                                  textAlign: TextAlign.end,

                                  style: const TextStyle(
                                    fontSize: 13,

                                    color: AppTheme.textSecondary,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                    ],
                  ),

                  const Padding(
                    padding: EdgeInsets.symmetric(vertical: 10),

                    child: Divider(height: 1, color: AppTheme.border),
                  ),

                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,

                    children: [
                      Expanded(
                        child: Row(
                          children: [
                            if (meal.perk.isNotEmpty) ...[
                              const Icon(
                                Icons.water_drop_outlined,

                                size: 16,

                                color: AppTheme.greenText,
                              ),

                              const SizedBox(width: 5),

                              Flexible(
                                child: Text(
                                  meal.perk,

                                  style: const TextStyle(
                                    fontSize: 13,

                                    fontWeight: FontWeight.w500,

                                    color: AppTheme.greenText,
                                  ),
                                ),
                              ),
                            ],
                          ],
                        ),
                      ),
                      const SizedBox(width: 8),

                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 10,

                          vertical: 5,
                        ),

                        decoration: BoxDecoration(
                          color: isWithinBudget
                              ? AppTheme.secondaryGreen
                              : const Color(0xFFFDEAEA),

                          borderRadius: BorderRadius.circular(8),
                        ),

                        child: Text(
                          isWithinBudget
                              ? '₱$remaining left'
                              : '₱${remaining.abs()} over',

                          style: TextStyle(
                            fontSize: 12.5,

                            fontWeight: FontWeight.w700,

                            color: isWithinBudget
                                ? AppTheme.greenText
                                : const Color(0xFFB3261E),
                          ),
                        ),
                      ),
                    ],
                  ),

                  if (showPriceNote && meal.statusNote.isNotEmpty) ...[
                    const SizedBox(height: 10),
                    Row(
                      children: [
                        Icon(
                          meal.isReportedPrice
                              ? Icons.info_outline
                              : Icons.check,

                          size: 14,

                          color: meal.isReportedPrice
                              ? AppTheme.primaryOrange
                              : AppTheme.textSecondary,
                        ),

                        const SizedBox(width: 5),

                        Expanded(
                          child: Text(
                            meal.statusNote,

                            style: TextStyle(
                              fontSize: 12,

                              color: meal.isReportedPrice
                                  ? AppTheme.primaryOrange
                                  : AppTheme.textSecondary,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ],
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
