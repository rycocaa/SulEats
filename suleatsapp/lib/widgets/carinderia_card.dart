import 'package:flutter/material.dart';
import '../models/carinderia.dart';
import 'review_rating_scope.dart';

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

  static const Color darkBrown = Color(0xFF302417);
  static const Color green = Color(0xFF28654C);
  static const Color lightGreen = Color(0xFFDFEDE3);
  static const Color orange = Color(0xFFA4430B);
  static const Color beige = Color(0xFFEADFD2);

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      margin: const EdgeInsets.only(bottom: 14),
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: isSelected ? green : beige,
        ),
        boxShadow: [
          BoxShadow(
            color: darkBrown.withValues(alpha: 0.06),
            blurRadius: 12,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Container(
                width: 36,
                height: 36,
                decoration: BoxDecoration(
                  color: lightGreen,
                  borderRadius: BorderRadius.circular(8),
                ),
                child: const Icon(
                  Icons.soup_kitchen_outlined,
                  color: green,
                  size: 21,
                ),
              ),
              Text(
                'From ₱${carinderia.startingPrice.toStringAsFixed(0)}',
                style: const TextStyle(
                  color: green,
                  fontSize: 14,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
          ),

          const SizedBox(height: 16),

          Text(
            carinderia.name,
            style: const TextStyle(
              color: darkBrown,
              fontSize: 17,
              fontWeight: FontWeight.w600,
            ),
          ),

          const SizedBox(height: 8),

          Text(
            '${ReviewRatingScope.eatery(context, carinderia.id)} · '
            '${carinderia.walkingMinutes} min walk',
            style: const TextStyle(
              color: Color(0xFF68594B),
              fontSize: 13,
            ),
          ),

          const SizedBox(height: 6),

          Text(
            carinderia.perks.join(' · '),
            style: const TextStyle(
              color: green,
              fontSize: 13,
            ),
          ),

          const SizedBox(height: 8),

          TextButton(
            onPressed: onTap,
            style: TextButton.styleFrom(
              foregroundColor: orange,
              padding: EdgeInsets.zero,
              minimumSize: const Size(0, 36),
              tapTargetSize: MaterialTapTargetSize.shrinkWrap,
              alignment: Alignment.centerLeft,
            ),
            child: const Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  'View eatery',
                  style: TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                SizedBox(width: 8),
                Icon(Icons.arrow_forward, size: 16),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
