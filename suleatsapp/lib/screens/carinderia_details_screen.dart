import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:url_launcher/url_launcher.dart';

import '../models/carinderia.dart';
import '../models/community_post.dart';
import '../models/food.dart';
import '../services/community_interactions.dart';
import '../services/food_service.dart';
import '../theme/app_theme.dart';
import '../theme/community_theme.dart';
import '../widgets/bottom_navbar.dart';
import '../widgets/catalog_details_header.dart';
import '../widgets/community_detail_posts.dart';
import '../widgets/food_photo.dart';
import '../widgets/food_review_form.dart';
import '../widgets/review_rating_scope.dart';

class EateryDetailsTarget {
  const EateryDetailsTarget({
    this.id,
    this.legacyMeal,
    this.area = 'UST Area',
    this.navigationIndex = 1,
  });

  final String? id;
  final FoodItem? legacyMeal;
  final String area;
  final int navigationIndex;
}

class CarinderiaDetailsScreen extends StatefulWidget {
  const CarinderiaDetailsScreen({
    super.key,
    this.carinderia,
    this.initialMeal,
    this.target,
    this.catalogFoods,
    this.posts,
    this.interactions,
  });

  final Carinderia? carinderia;
  final FoodItem? initialMeal;
  final EateryDetailsTarget? target;
  final List<FoodItem>? catalogFoods;
  final Stream<List<CommunityPost>>? posts;
  final CommunityInteractions? interactions;

  @override
  State<CarinderiaDetailsScreen> createState() =>
      _CarinderiaDetailsScreenState();
}

class _CarinderiaDetailsScreenState extends State<CarinderiaDetailsScreen> {
  final _catalog = FoodService.instance;
  int _selectedTab = 0;
  static const _tabs = ['Menu', 'Reviews', 'Updates'];

  Future<void> _openDirections(Uri destination) async {
    try {
      if (await launchUrl(destination, mode: LaunchMode.externalApplication)) {
        return;
      }
    } on PlatformException {
      // Leave the details visible when the device cannot open the link.
    }
    if (!mounted) return;
    ScaffoldMessenger.of(
      context,
    ).showSnackBar(const SnackBar(content: Text('Could not open directions.')));
  }

  void _navigate(int index, int currentIndex) {
    if (index == currentIndex) {
      Navigator.maybePop(context);
      return;
    }
    if (widget.interactions?.isLocalDemo == true) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            'Only Community and eatery details are available in this preview.',
          ),
        ),
      );
      return;
    }
    if (index == 0) {
      Navigator.popUntil(
        context,
        (route) => route.isFirst || route.settings.name == '/home',
      );
      return;
    }
    const routes = ['/home', '/nearby', '/community', '/profile'];
    Navigator.pushNamed(context, routes[index]);
  }

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: _catalog,
    builder: (context, _) {
      final args = ModalRoute.of(context)?.settings.arguments;
      final target =
          widget.target ??
          (args is EateryDetailsTarget ? args : const EateryDetailsTarget());
      final meal =
          widget.initialMeal ??
          target.legacyMeal ??
          (args is FoodItem ? args : null);
      final id =
          target.id ?? (args is String ? args : null) ?? meal?.carinderiaId;
      final eatery =
          widget.carinderia ??
          (args is Carinderia ? args : null) ??
          (id != null
              ? _catalog.findCarinderiaById(id)
              : meal == null
              ? null
              : _catalog.findCarinderiaByName(meal.carinderiaName));
      return Scaffold(
        backgroundColor: CommunityTheme.background,
        bottomNavigationBar: SulEatsBottomNavBar(
          currentIndex: target.navigationIndex,
          onTap: (index) => _navigate(index, target.navigationIndex),
        ),
        body: SafeArea(
          bottom: false,
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(20, 8, 20, 24),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                CatalogDetailsHeader(area: target.area),
                const Divider(color: AppTheme.border, height: 16),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    const CatalogDetailsBack(),
                    if (eatery != null)
                      CatalogReportButton(
                        target: CommunityReportTarget.eatery(eatery.id),
                        label: 'Report eatery information',
                        interactions: widget.interactions,
                      ),
                  ],
                ),
                if (eatery == null)
                  Padding(
                    padding: const EdgeInsets.symmetric(vertical: 28),
                    child: _catalog.catalogLoading
                        ? const Center(child: CircularProgressIndicator())
                        : Text(
                            _catalog.error != null
                                ? 'Could not load the eatery catalog.'
                                : id != null || meal == null
                                ? 'This eatery could not be found.'
                                : 'Could not find a unique eatery for ${meal.name}.',
                            textAlign: TextAlign.center,
                          ),
                  )
                else
                  ..._details(context, eatery),
              ],
            ),
          ),
        ),
      );
    },
  );

  List<Widget> _details(BuildContext context, Carinderia eatery) {
    final uniqueName =
        _catalog.findCarinderiaByName(eatery.name)?.id == eatery.id;
    final menu = eatery.menuFrom(
      widget.catalogFoods ?? _catalog.foods,
      allowLegacyName: uniqueName,
    );
    final startingPrice = eatery.startingPriceFor(menu);
    final destination = verifiedDirectionsUri(eatery.directionsUrl);
    final amenities = eatery.perks
        .where((perk) => perk.trim().isNotEmpty)
        .toList();
    return [
      Text(
        [
          'Eatery details',
          if (eatery.walkingMinutes > 0) '${eatery.walkingMinutes} min walk',
        ].join(' · '),
        style: const TextStyle(
          fontSize: 13,
          fontWeight: FontWeight.w700,
          color: CommunityTheme.action,
        ),
      ),
      const SizedBox(height: 4),
      Text(
        eatery.name,
        style: const TextStyle(
          fontSize: 28,
          fontWeight: FontWeight.w800,
          color: CommunityTheme.ink,
        ),
      ),
      if (eatery.address case final address? when address.isNotEmpty) ...[
        const SizedBox(height: 4),
        Text(address, style: const TextStyle(color: AppTheme.textSecondary)),
      ],
      const SizedBox(height: 8),
      Wrap(
        spacing: 12,
        runSpacing: 4,
        children: [
          Text(
            ReviewRatingScope.eatery(context, eatery.id),
            style: const TextStyle(fontWeight: FontWeight.w600),
          ),
          if (startingPrice > 0)
            Text(
              'From ₱${startingPrice.toStringAsFixed(startingPrice % 1 == 0 ? 0 : 2)}',
            ),
        ],
      ),
      if (amenities.isNotEmpty) ...[
        const SizedBox(height: 10),
        Wrap(
          spacing: 12,
          runSpacing: 4,
          children: [
            for (final perk in amenities)
              Text(
                perk,
                style: const TextStyle(
                  fontWeight: FontWeight.w600,
                  color: AppTheme.greenText,
                ),
              ),
          ],
        ),
      ],
      const SizedBox(height: 16),
      FilledButton.icon(
        onPressed: destination == null
            ? null
            : () => _openDirections(destination),
        style: FilledButton.styleFrom(
          backgroundColor: CommunityTheme.ink,
          foregroundColor: Colors.white,
          minimumSize: const Size.fromHeight(AppTheme.buttonHeight),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
          ),
        ),
        icon: const Icon(Icons.map_outlined, size: 19),
        label: const Text('Get directions'),
      ),
      if (destination == null)
        const Padding(
          padding: EdgeInsets.only(top: 5),
          child: Text(
            'Directions unavailable for this eatery.',
            style: TextStyle(color: AppTheme.textSecondary, fontSize: 12),
          ),
        ),
      const SizedBox(height: 14),
      Row(
        children: [
          for (var index = 0; index < _tabs.length; index++)
            Expanded(
              child: Semantics(
                selected: _selectedTab == index,
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    border: Border(
                      bottom: BorderSide(
                        width: _selectedTab == index ? 2 : 1,
                        color: _selectedTab == index
                            ? CommunityTheme.brand
                            : AppTheme.border,
                      ),
                    ),
                  ),
                  child: TextButton(
                    onPressed: () => setState(() => _selectedTab = index),
                    style: TextButton.styleFrom(
                      foregroundColor: _selectedTab == index
                          ? CommunityTheme.action
                          : AppTheme.textSecondary,
                    ),
                    child: Text(_tabs[index]),
                  ),
                ),
              ),
            ),
        ],
      ),
      const SizedBox(height: 16),
      if (_selectedTab == 0) ...[
        ..._menu(menu),
      ] else if (_selectedTab == 1) ...[
        Row(
          children: [
            const Expanded(
              child: Text('Community reviews', style: _sectionStyle),
            ),
            TextButton(
              onPressed: () => showFoodReviewSheet(
                context,
                initialEateryId: eatery.id,
                interactions: widget.interactions,
              ),
              style: TextButton.styleFrom(
                foregroundColor: CommunityTheme.action,
              ),
              child: const Text('Write a review'),
            ),
          ],
        ),
        CommunityDetailPosts(
          filter: CommunityDetailFilter.reviews,
          carinderiaId: eatery.id,
          legacyArea: uniqueName ? eatery.name : null,
          posts: widget.posts,
          interactions: widget.interactions,
        ),
      ] else ...[
        const Text('Recent price updates', style: _sectionStyle),
        const SizedBox(height: 10),
        CommunityDetailPosts(
          filter: CommunityDetailFilter.updates,
          carinderiaId: eatery.id,
          posts: widget.posts,
        ),
      ],
    ];
  }

  List<Widget> _menu(List<FoodItem> menu) {
    final complete = menu.where((item) => item.isCompleteMeal);
    final snacks = menu.where(
      (item) => !item.isCompleteMeal && item.isSnackOrSide,
    );
    final other = menu.where(
      (item) => !item.isCompleteMeal && !item.isSnackOrSide,
    );
    return [
      ..._menuSection('Complete meals', complete),
      if (snacks.isNotEmpty) ..._menuSection('Snacks & sides', snacks),
      if (other.isNotEmpty) ..._menuSection('Other menu items', other),
      const Text('Menu photos', style: _sectionStyle),
      const SizedBox(height: 6),
      const Text(
        'No menu photos available yet',
        style: TextStyle(color: AppTheme.textSecondary),
      ),
    ];
  }

  List<Widget> _menuSection(String title, Iterable<FoodItem> items) => [
    Text(title, style: _sectionStyle),
    const SizedBox(height: 10),
    if (items.isEmpty)
      const Padding(
        padding: EdgeInsets.only(bottom: 14),
        child: Text('No complete meals listed yet.'),
      ),
    for (final meal in items) EateryMenuCard(food: meal),
  ];
}

const _sectionStyle = TextStyle(
  fontSize: 17,
  fontWeight: FontWeight.w800,
  color: CommunityTheme.ink,
);

class EateryMenuCard extends StatelessWidget {
  const EateryMenuCard({super.key, required this.food});

  final FoodItem food;

  @override
  Widget build(BuildContext context) => Container(
    margin: const EdgeInsets.only(bottom: 12),
    padding: const EdgeInsets.all(12),
    decoration: BoxDecoration(
      color: Colors.white,
      border: Border.all(color: AppTheme.border),
      borderRadius: BorderRadius.circular(16),
    ),
    child: Row(
      children: [
        SizedBox.square(
          dimension: 90,
          child: ClipRRect(
            borderRadius: BorderRadius.circular(12),
            child: FoodPhoto(food: food, iconSize: 26),
          ),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                food.name,
                style: const TextStyle(
                  fontWeight: FontWeight.w800,
                  color: CommunityTheme.ink,
                ),
              ),
              Text(
                food.price > 0 ? '₱${food.price}' : 'Price unavailable',
                style: const TextStyle(
                  fontSize: 17,
                  fontWeight: FontWeight.w800,
                  color: CommunityTheme.action,
                ),
              ),
              Text(
                ReviewRatingScope.meal(context, food.id),
                style: const TextStyle(
                  fontSize: 12,
                  color: AppTheme.textSecondary,
                ),
              ),
              if (food.perk.trim().isNotEmpty)
                Text(
                  food.perk,
                  style: const TextStyle(
                    fontSize: 12,
                    color: AppTheme.greenText,
                  ),
                ),
            ],
          ),
        ),
      ],
    ),
  );
}

Uri? verifiedDirectionsUri(String? link) {
  final uri = Uri.tryParse(link?.trim() ?? '');
  if (uri == null ||
      uri.scheme != 'https' ||
      uri.userInfo.isNotEmpty ||
      uri.hasPort) {
    return null;
  }
  final query = uri.queryParameters;
  final isGoogleDirections =
      (uri.host == 'www.google.com' || uri.host == 'maps.google.com') &&
      (uri.path == '/maps/dir' || uri.path == '/maps/dir/') &&
      query['api'] == '1' &&
      (query['destination']?.trim().isNotEmpty ?? false);
  final isAppleDirections =
      uri.host == 'maps.apple.com' &&
      (query['daddr']?.trim().isNotEmpty ?? false);
  return isGoogleDirections || isAppleDirections ? uri : null;
}
