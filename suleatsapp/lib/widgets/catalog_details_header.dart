import 'package:flutter/material.dart';

import '../theme/community_theme.dart';

class CatalogDetailsHeader extends StatelessWidget {
  const CatalogDetailsHeader({
    super.key,
    required this.area,
    this.onAreaChanged,
  });

  final String area;
  final ValueChanged<String>? onAreaChanged;

  Widget _areaLabel(String label) => Row(
    mainAxisSize: MainAxisSize.min,
    children: [
      const Icon(
        Icons.location_on_outlined,
        size: 16,
        color: CommunityTheme.action,
      ),
      const SizedBox(width: 4),
      Flexible(child: Text(label, overflow: TextOverflow.ellipsis)),
    ],
  );

  @override
  Widget build(BuildContext context) => Row(
    mainAxisAlignment: MainAxisAlignment.spaceBetween,
    children: [
      Image.asset(
        'assets/logo/logo_name.png',
        height: 36,
        semanticLabel: 'SulEats',
      ),
      const SizedBox(width: 12),
      Flexible(
        child: onAreaChanged == null
            ? _areaLabel(area)
            : DropdownButtonHideUnderline(
                child: DropdownButton<String>(
                  value: area,
                  icon: const Icon(Icons.keyboard_arrow_down, size: 18),
                  items: [
                    for (final item in {
                      area,
                      'UST Area',
                      'Dapitan',
                      'España Blvd',
                      'P. Noval',
                      'Lacson Ave',
                    })
                      DropdownMenuItem(value: item, child: _areaLabel(item)),
                  ],
                  onChanged: (value) {
                    if (value != null) onAreaChanged!(value);
                  },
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
