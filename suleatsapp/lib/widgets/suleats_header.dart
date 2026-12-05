import 'package:flutter/material.dart';

import '../theme/app_theme.dart';

/// Shared SulEats header used by Home, Nearby Eats and Community.
/// Uses the original logo asset without modifying its artwork.
class SulEatsHeader extends StatelessWidget implements PreferredSizeWidget {
  const SulEatsHeader({
    super.key,
    this.onLocationTap,
    this.locationLabel = 'UST Area',
    this.trailing,
  });

  final VoidCallback? onLocationTap;
  final String locationLabel;
  final Widget? trailing;

  static const double headerHeight = 70;
  static const double contentMaxWidth = 1200;

  @override
  Size get preferredSize => const Size.fromHeight(headerHeight);

  @override
  Widget build(BuildContext context) {
    final horizontalPadding = MediaQuery.sizeOf(context).width < 600 ? 16.0 : 24.0;

    return Material(
      color: AppTheme.surface,
      child: Container(
        height: headerHeight,
        decoration: const BoxDecoration(
          border: Border(
            bottom: BorderSide(color: AppTheme.border, width: 1),
          ),
        ),
        child: SafeArea(
          bottom: false,
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: contentMaxWidth),
              child: Padding(
                padding: EdgeInsets.symmetric(horizontal: horizontalPadding),
                child: Row(
                  children: [
                    Image.asset(
                      'assets/logo/logo_name.png',
                      height: 36,
                      fit: BoxFit.contain,
                      semanticLabel: 'SulEats',
                    ),
                    const Spacer(),
                    trailing ?? _LocationPill(
                      label: locationLabel,
                      onTap: onLocationTap,
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _LocationPill extends StatelessWidget {
  const _LocationPill({required this.label, this.onTap});

  final String label;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: AppTheme.background,
      borderRadius: BorderRadius.circular(24),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(24),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 9),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(Icons.location_on_outlined, size: 17, color: AppTheme.primaryOrange),
              const SizedBox(width: 6),
              Text(
                label,
                style: const TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                  color: AppTheme.textPrimary,
                ),
              ),
              const SizedBox(width: 3),
              const Icon(Icons.keyboard_arrow_down, size: 18, color: AppTheme.textSecondary),
            ],
          ),
        ),
      ),
    );
  }
}
