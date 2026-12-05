import 'package:flutter/material.dart';

import '../models/carinderia.dart';
import '../models/catalog_filters.dart';
import '../services/food_service.dart';
import '../theme/app_theme.dart';
import '../theme/community_theme.dart';
import '../widgets/catalog_illustrations.dart';
import 'carinderia_details_screen.dart';

class SulitPerksScreen extends StatefulWidget {
  const SulitPerksScreen({super.key, this.area = 'UST Area', this.catalog});

  final String area;
  final FoodService? catalog;

  @override
  State<SulitPerksScreen> createState() => _SulitPerksScreenState();
}

class _SulitPerksScreenState extends State<SulitPerksScreen> {
  CatalogPerk? _selectedPerk;

  Widget _category(CatalogPerk? perk) {
    final selected = _selectedPerk == perk;
    return ChoiceChip(
      label: Text(perk?.label ?? 'All perks'),
      selected: selected,
      showCheckmark: false,
      shape: const StadiumBorder(),
      backgroundColor: Colors.white,
      selectedColor: CommunityTheme.peach,
      side: BorderSide(
        color: selected ? CommunityTheme.brand : AppTheme.border,
      ),
      labelStyle: const TextStyle(
        color: CommunityTheme.ink,
        fontWeight: FontWeight.w600,
      ),
      onSelected: (_) => setState(() => _selectedPerk = perk),
    );
  }

  @override
  Widget build(BuildContext context) {
    final catalog = widget.catalog ?? FoodService.instance;
    return Scaffold(
      backgroundColor: CommunityTheme.background,
      appBar: AppBar(
        leading: const BackButton(),
        title: const Text('Sulit perks'),
        backgroundColor: CommunityTheme.background,
        foregroundColor: CommunityTheme.ink,
      ),
      body: SafeArea(
        top: false,
        child: ListenableBuilder(
          listenable: catalog,
          builder: (context, _) {
            final filters = CatalogFilters(perks: {?_selectedPerk});
            final eateries = [
              for (final eatery in catalog.carinderias)
                if (eatery.perks.any((perk) => perk.trim().isNotEmpty) &&
                    filters.matchesPerks(eatery.perks))
                  eatery,
            ];
            final foods = catalog.foods;
            return ListView(
              padding: const EdgeInsets.fromLTRB(20, 8, 20, 24),
              children: [
                const _PerksHero(),
                const SizedBox(height: 16),
                Wrap(
                  spacing: 8,
                  runSpacing: 4,
                  children: [
                    _category(null),
                    for (final perk in CatalogPerk.values) _category(perk),
                  ],
                ),
                const SizedBox(height: 16),
                if (catalog.catalogLoading)
                  const Center(
                    child: CircularProgressIndicator(
                      semanticsLabel: 'Loading eateries',
                    ),
                  )
                else if (catalog.error != null)
                  const Text('Could not load eateries with perks.')
                else ...[
                  Text(
                    eateries.length == 1
                        ? '1 matching eatery'
                        : '${eateries.length} matching eateries',
                    style: const TextStyle(
                      color: CommunityTheme.ink,
                      fontSize: 18,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(height: 10),
                  if (eateries.isEmpty)
                    const Text('No eateries currently list this perk.'),
                  for (final eatery in eateries)
                    _PerkEateryCard(
                      key: ValueKey(eatery.id),
                      eatery: eatery,
                      startingPrice: eatery.startingPriceFor(
                        eatery.menuFrom(
                          foods,
                          allowLegacyName:
                              catalog.findCarinderiaByName(eatery.name)?.id ==
                              eatery.id,
                        ),
                      ),
                      onView: () => Navigator.pushNamed(
                        context,
                        '/carinderia-details',
                        arguments: EateryDetailsTarget(
                          id: eatery.id,
                          area: widget.area,
                          navigationIndex: 0,
                        ),
                      ),
                    ),
                ],
              ],
            );
          },
        ),
      ),
    );
  }
}

class _PerksHero extends StatelessWidget {
  const _PerksHero();

  @override
  Widget build(BuildContext context) => Container(
    decoration: BoxDecoration(
      color: const Color(0xFFFFCDA8),
      borderRadius: BorderRadius.circular(AppTheme.cardRadius),
    ),
    padding: const EdgeInsets.all(16),
    child: const Row(
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Little extras. Bigger savings.',
                style: TextStyle(
                  color: CommunityTheme.ink,
                  fontSize: 21,
                  fontWeight: FontWeight.w800,
                ),
              ),
              SizedBox(height: 6),
              Text(
                'Discover freebies and discounts with your next meal.',
                style: TextStyle(color: CommunityTheme.ink),
              ),
            ],
          ),
        ),
        SizedBox(width: 12),
        ExcludeSemantics(
          child: SizedBox.square(
            dimension: 72,
            child: SoupAndWaterIllustration(),
          ),
        ),
      ],
    ),
  );
}

class _PerkEateryCard extends StatelessWidget {
  const _PerkEateryCard({
    super.key,
    required this.eatery,
    required this.startingPrice,
    required this.onView,
  });

  final Carinderia eatery;
  final double startingPrice;
  final VoidCallback onView;

  @override
  Widget build(BuildContext context) {
    final price = startingPrice.isFinite && startingPrice > 0
        ? 'From ₱${startingPrice.toStringAsFixed(startingPrice % 1 == 0 ? 0 : 2)}'
        : 'Starting price unavailable';
    final perks = eatery.perks
        .map((perk) => perk.trim())
        .where((perk) => perk.isNotEmpty)
        .toSet();
    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      color: Colors.white,
      elevation: 0,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(AppTheme.cardRadius),
        side: const BorderSide(color: AppTheme.border),
      ),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 14, 16, 6),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              eatery.name,
              style: const TextStyle(
                color: CommunityTheme.ink,
                fontSize: 17,
                fontWeight: FontWeight.w800,
              ),
            ),
            const SizedBox(height: 4),
            Text(price, style: const TextStyle(color: AppTheme.textSecondary)),
            const SizedBox(height: 8),
            Wrap(
              spacing: 6,
              runSpacing: 6,
              children: [
                for (final perk in perks)
                  DecoratedBox(
                    decoration: BoxDecoration(
                      color: AppTheme.secondaryGreen,
                      borderRadius: BorderRadius.circular(16),
                    ),
                    child: Padding(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 9,
                        vertical: 4,
                      ),
                      child: Text(
                        perk,
                        style: const TextStyle(
                          color: AppTheme.greenText,
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                  ),
              ],
            ),
            TextButton.icon(
              onPressed: onView,
              iconAlignment: IconAlignment.end,
              icon: const Icon(Icons.arrow_forward, size: 16),
              label: const Text('View eatery'),
              style: TextButton.styleFrom(
                foregroundColor: CommunityTheme.action,
                padding: EdgeInsets.zero,
                minimumSize: const Size(0, 48),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
