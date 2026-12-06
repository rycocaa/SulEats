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

  void _goHome(BuildContext context) {
    final route = ModalRoute.of(context);
    final currentRoute = route?.settings.name;
    if (currentRoute == '/home' ||
        (currentRoute == '/' && (route?.isFirst ?? false))) {
      return;
    }

    final navigator = Navigator.of(context);
    if (navigator.canPop()) {
      navigator.popUntil(
        (r) => r.isFirst || r.settings.name == '/home',
      );
    } else {
      navigator.pushReplacementNamed('/home');
    }
  }

  @override
  Widget build(BuildContext context) {
    final horizontalPadding =
        MediaQuery.sizeOf(context).width < 600 ? 16.0 : 24.0;

    return Material(
      color: AppTheme.surface,
      child: Container(
        height: headerHeight + MediaQuery.paddingOf(context).top,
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
                    Tooltip(
                      message: 'Back to Home',
                      child: InkWell(
                        onTap: () => _goHome(context),
                        borderRadius: BorderRadius.circular(8),
                        child: Padding(
                          padding: const EdgeInsets.symmetric(
                            vertical: 2,
                            horizontal: 2,
                          ),
                          child: Image.asset(
                            'assets/logo/logo_name.png',
                            height: 36,
                            fit: BoxFit.contain,
                            semanticLabel: 'SulEats, go to home screen',
                          ),
                        ),
                      ),
                    ),
                    if (trailing != null) ...[
                      const Spacer(),
                      trailing!,
                    ],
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