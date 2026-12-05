import 'package:flutter/material.dart';

import '../theme/community_theme.dart';

class CatalogDetailsHeader extends StatelessWidget {
  const CatalogDetailsHeader({
    super.key,
    this.area,
    this.onAreaChanged,
  });

  final String? area;
  final ValueChanged<String>? onAreaChanged;

  void _goHome(BuildContext context) {
    final currentRoute = ModalRoute.of(context)?.settings.name;
    if (currentRoute == '/home') return;

    final navigator = Navigator.of(context);
    if (navigator.canPop()) {
      navigator.popUntil(
        (route) => route.isFirst || route.settings.name == '/home',
      );
    } else {
      navigator.pushReplacementNamed('/home');
    }
  }

  @override
  Widget build(BuildContext context) => Row(
    children: [
      Tooltip(
        message: 'Back to Home',
        child: InkWell(
          onTap: () => _goHome(context),
          borderRadius: BorderRadius.circular(8),
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: 2, horizontal: 2),
            child: Image.asset(
              'assets/logo/logo_name.png',
              height: 36,
              semanticLabel: 'SulEats, go to home screen',
            ),
          ),
        ),
      ),
    ],
  );
}

class CatalogDetailsBack extends StatelessWidget {
  const CatalogDetailsBack({super.key});

  @override
  Widget build(BuildContext context) => TextButton.icon(
    onPressed: () => Navigator.maybePop(context),
    icon: const Icon(Icons.arrow_back_ios_new, size: 14),
    label: const Text('Back'),
    style: TextButton.styleFrom(foregroundColor: CommunityTheme.ink),
  );
}