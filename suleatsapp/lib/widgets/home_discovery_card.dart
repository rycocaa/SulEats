import 'package:flutter/material.dart';

import '../theme/app_theme.dart';
import '../theme/community_theme.dart';
import 'catalog_illustrations.dart';

class HomeDiscoveryCard extends StatelessWidget {
  const HomeDiscoveryCard({
    super.key,
    required this.title,
    required this.subtitle,
    required this.action,
    required this.onTap,
    this.perks = false,
  });

  final String title;
  final String subtitle;
  final String action;
  final VoidCallback onTap;
  final bool perks;

  @override
  Widget build(BuildContext context) {
    final compact = MediaQuery.sizeOf(context).width <= 380;
    return Material(
      color: perks ? const Color(0xFFFFCDA8) : const Color(0xFFF6C65B),
      borderRadius: BorderRadius.circular(AppTheme.cardRadius),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: 108),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 10),
            child: Row(
              children: [
                Expanded(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        title,
                        style: const TextStyle(
                          color: CommunityTheme.ink,
                          fontSize: 14,
                          height: 1.1,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        subtitle,
                        style: const TextStyle(
                          color: CommunityTheme.ink,
                          fontSize: 11,
                          height: 1.2,
                        ),
                      ),
                      const SizedBox(height: 6),
                      Text(
                        '$action →',
                        style: const TextStyle(
                          color: CommunityTheme.ink,
                          fontSize: 11,
                          height: 1.2,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 4),
                ExcludeSemantics(
                  child: SizedBox.square(
                    dimension: compact ? 42 : 52,
                    child: perks
                        ? const SoupAndWaterIllustration()
                        : const FoodStallIllustration(),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
