import 'package:flutter/material.dart';
import '../models/carinderia.dart';
import '../models/food.dart';
import '../services/community_interactions.dart';
import '../services/food_service.dart';
import '../theme/community_theme.dart';
import '../widgets/catalog_details_header.dart';
import '../widgets/community_detail_posts.dart';
import '../widgets/food_photo.dart';
import '../widgets/review_rating_scope.dart';
import 'carinderia_details_screen.dart';
import 'meal_results_screen.dart';

class MealBuilderScreen extends StatefulWidget {
  final FoodItem? selectedFood;
  final int userBudget;
  final FoodService? catalog;

  const MealBuilderScreen({
    super.key,
    this.selectedFood,
    this.userBudget = 75,
    this.catalog,
  });

  @override
  State<MealBuilderScreen> createState() => _MealBuilderScreenState();
}

class _MealBuilderScreenState extends State<MealBuilderScreen> {
  String? _selectedArea;
  int _navIndex = 0;

  String? _eateryImageSourceFor(FoodItem meal, FoodService catalog) {
    final eatery = (meal.carinderiaId == null
            ? null
            : catalog.findCarinderiaById(meal.carinderiaId!)) ??
        catalog.findCarinderiaByName(meal.carinderiaName);

    if (eatery != null) {
      return eatery.resolvedImage;
    }

    for (final candidate in catalog.carinderias) {
      if (candidate.meals.any((m) => m.id == meal.id)) {
        return candidate.resolvedImage;
      }
    }

    return Carinderia.localAssetFor(
      id: meal.carinderiaId,
      name: meal.carinderiaName,
    );
  }

  Widget _buildEateryPhoto(FoodItem item, FoodService catalog) {
    final source = _eateryImageSourceFor(item, catalog)?.trim() ?? '';
    if (source.isEmpty) {
      return FoodPhoto(food: item, iconSize: 40);
    }

    final ImageProvider provider =
        source.startsWith('http://') || source.startsWith('https://')
            ? NetworkImage(source)
            : AssetImage(source);

    return Image(
      image: provider,
      fit: BoxFit.cover,
      gaplessPlayback: true,
      errorBuilder: (_, _, _) => FoodPhoto(food: item, iconSize: 40),
    );
  }

  @override
  Widget build(BuildContext context) {
    final catalog = widget.catalog ?? FoodService.instance;
    return ListenableBuilder(
      listenable: catalog,
      builder: (context, _) => _buildMeal(context, catalog),
    );
  }

  Widget _buildMeal(BuildContext context, FoodService catalog) {
    // Supports receiving FoodItem or Map {'food': FoodItem, 'budget': int} from HomeScreen
    final args = ModalRoute.of(context)?.settings.arguments;
    FoodItem? passedFood = widget.selectedFood;
    int budget = widget.userBudget;
    var area = _selectedArea ?? 'UST Area';

    if (args is FoodItem) {
      passedFood = args;
    } else if (args is Map<String, dynamic>) {
      if (args['food'] is FoodItem) passedFood = args['food'] as FoodItem;
      if (args['budget'] is int) budget = args['budget'] as int;
      if (_selectedArea == null && args['area'] is String) {
        area = args['area'] as String;
      }
    } else if (args is int) {
      budget = args;
    }

    if (passedFood == null) {
      return MealResultsScreen(
        catalog: catalog,
        search: args is MealResultsArguments
            ? args
            : MealResultsArguments(budget),
        bottomNavigation: _bottomNav(context),
      );
    }
    final item =
        catalog.findFoodById(passedFood.id) ??
        (catalog.isLive ? null : passedFood);
    if (item == null) {
      return Scaffold(
        appBar: AppBar(title: const Text('Meal details')),
        body: Center(
          child: catalog.foodsLoading
              ? const CircularProgressIndicator()
              : Text(
                  catalog.foodError == null
                      ? 'This meal is no longer available.'
                      : 'Could not load meal details.',
                ),
        ),
      );
    }
    final int remainingBudget = budget - item.price;
    final hasPrice = item.price > 0;
    final price = hasPrice ? '₱${item.price}' : 'Price unavailable';
    final perk = item.perk.trim();
    final hasFreePerk = perk.toLowerCase().startsWith('free ');
    final budgetColor = remainingBudget < 0
        ? const Color(0xFFB3261E)
        : const Color(0xFF1F6E43);

    return Scaffold(
      backgroundColor: CommunityTheme.background,
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(18, 12, 18, 28),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              CatalogDetailsHeader(
                area: area,
                onAreaChanged: (area) => setState(() => _selectedArea = area),
              ),
              const CatalogDetailsBack(),
              SizedBox(
                width: double.infinity,
                child: AspectRatio(
                  aspectRatio: 16 / 9,
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(18),
                    child: _buildEateryPhoto(item, catalog),
                  ),
                ),
              ),
              const SizedBox(height: 14),

              // 4. Eatery Subtitle & Title
              Text(
                [
                  item.carinderiaName,
                  item.walkTime,
                ].where((part) => part.trim().isNotEmpty).join(' · '),
                style: const TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w700,
                  color: CommunityTheme.action,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                item.name,
                style: const TextStyle(
                  fontSize: 24,
                  fontWeight: FontWeight.w800,
                  color: CommunityTheme.ink,
                ),
              ),
              const SizedBox(height: 6),
              Text(
                ReviewRatingScope.meal(context, item.id),
                style: const TextStyle(fontSize: 13, color: CommunityTheme.ink),
              ),
              if (hasFreePerk) ...[
                const SizedBox(height: 6),
                Text(
                  perk,
                  style: const TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                    color: Color(0xFF225D3F),
                  ),
                ),
              ],
              const SizedBox(height: 16),

              // 5. Meal Breakdown Card
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(18),
                  border: Border.all(color: const Color(0xFFEBE5DC)),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'Meal breakdown',
                      style: TextStyle(
                        fontSize: 17,
                        fontWeight: FontWeight.w800,
                        color: Color(0xFF1F1F1F),
                      ),
                    ),
                    const SizedBox(height: 14),
                    _buildBreakdownRow('Your budget', '₱$budget'),
                    const SizedBox(height: 12),
                    _buildBreakdownRow(
                      item.name,
                      price,
                      subtitle:
                          item.includesRice &&
                              !RegExp(
                                r'\b(?:rice meal|rice bowl)\b',
                                caseSensitive: false,
                              ).hasMatch(item.name)
                          ? 'Rice included'
                          : null,
                    ),
                    const SizedBox(height: 12),
                    if (hasFreePerk) ...[
                      _buildBreakdownRow(
                        perk,
                        'Included',
                        valueColor: const Color(0xFF225D3F),
                      ),
                      const SizedBox(height: 12),
                    ],

                    // Green Budget Progress Bar
                    if (hasPrice)
                      ClipRRect(
                        borderRadius: BorderRadius.circular(6),
                        child: LinearProgressIndicator(
                          value: budget > 0
                              ? (item.price / budget).clamp(0.0, 1.0)
                              : 1.0,
                          minHeight: 6,
                          backgroundColor: const Color(0xFFECE3DA),
                          color: budgetColor,
                        ),
                      ),
                    const Divider(height: 24, color: Color(0xFFEBE5DC)),

                    // Meal Total
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        const Text(
                          'Meal total',
                          style: TextStyle(
                            fontSize: 15,
                            fontWeight: FontWeight.w800,
                            color: Color(0xFF1F1F1F),
                          ),
                        ),
                        Text(
                          price,
                          style: const TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.w800,
                            color: Color(0xFF1F1F1F),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),

                    // Remaining Budget Pill Box
                    if (hasPrice)
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 14,
                          vertical: 11,
                        ),
                        decoration: BoxDecoration(
                          color: remainingBudget < 0
                              ? const Color(0xFFFDEAEA)
                              : const Color(0xFFE6F4EC),
                          borderRadius: BorderRadius.circular(10),
                        ),
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Text(
                              remainingBudget < 0
                                  ? 'Over budget'
                                  : 'Remaining budget',
                              style: TextStyle(
                                fontSize: 13.5,
                                fontWeight: FontWeight.w600,
                                color: budgetColor,
                              ),
                            ),
                            Text(
                              '₱${remainingBudget.abs()}',
                              style: TextStyle(
                                fontSize: 14,
                                fontWeight: FontWeight.w800,
                                color: budgetColor,
                              ),
                            ),
                          ],
                        ),
                      ),
                    const SizedBox(height: 12),

                    // Reported Price Notice Box (shown when item.isReportedPrice is true)
                    if (hasPrice && item.isReportedPrice) ...[
                      Container(
                        width: double.infinity,
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(
                          color: const Color(0xFFFEF3E2),
                          borderRadius: BorderRadius.circular(10),
                        ),
                        child: Text(
                          'Accepted catalog price: ₱${item.price}. Actual prices may differ.',
                          style: const TextStyle(
                            fontSize: 12,
                            height: 1.35,
                            color: Color(0xFF7C4A15),
                          ),
                        ),
                      ),
                      const SizedBox(height: 14),
                    ],

                    // View Eatery Button
                    SizedBox(
                      width: double.infinity,
                      child: ElevatedButton(
                        onPressed: () {
                          final eateryId =
                              item.carinderiaId ??
                              catalog
                                  .findCarinderiaByName(item.carinderiaName)
                                  ?.id;
                          Navigator.pushNamed(
                            context,
                            '/carinderia-details',
                            arguments: EateryDetailsTarget(
                              id: eateryId,
                              legacyMeal: item,
                              area: area,
                              navigationIndex: 0,
                            ),
                          );
                        },
                        style: ElevatedButton.styleFrom(
                          backgroundColor: CommunityTheme.ink,
                          foregroundColor: Colors.white,
                          padding: const EdgeInsets.symmetric(vertical: 14),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12),
                          ),
                          elevation: 0,
                        ),
                        child: const Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Text(
                              'View eatery',
                              style: TextStyle(
                                fontWeight: FontWeight.w700,
                                fontSize: 14,
                              ),
                            ),
                            SizedBox(width: 6),
                            Icon(Icons.arrow_forward, size: 16),
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 22),

              Row(
                children: [
                  const Expanded(
                    child: Text(
                      'What the neighborhood says',
                      style: TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.w800,
                        height: 1.2,
                        color: Color(0xFF1F1F1F),
                      ),
                    ),
                  ),
                  CatalogReportButton(
                    target: CommunityReportTarget.food(item.id),
                    label: 'Report meal information',
                  ),
                ],
              ),
              const SizedBox(height: 10),
              CommunityDetailPosts(
                filter: CommunityDetailFilter.meal,
                foodId: item.id,
              ),
            ],
          ),
        ),
      ),

      bottomNavigationBar: _bottomNav(context),
    );
  }

  Widget _bottomNav(BuildContext context) => Container(
    decoration: const BoxDecoration(
      color: Colors.white,
      border: Border(top: BorderSide(color: Color(0xFFEBE5DC))),
    ),
    padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 12),
    child: Row(
      mainAxisAlignment: MainAxisAlignment.spaceAround,
      children: [
        _buildNavItem(0, Icons.home_outlined, Icons.home, 'Home'),
        _buildNavItem(1, Icons.map_outlined, Icons.map, 'Explore'),
        _buildNavItem(2, Icons.groups_outlined, Icons.groups, 'Community'),
        _buildNavItem(3, Icons.person_outline, Icons.person, 'Profile'),
      ],
    ),
  );

  Widget _buildBreakdownRow(
    String label,
    String value, {
    String? subtitle,
    Color valueColor = const Color(0xFF1F1F1F),
  }) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                label,
                style: const TextStyle(
                  fontSize: 13.5,
                  fontWeight: FontWeight.w500,
                  color: Color(0xFF3A3835),
                ),
              ),
              if (subtitle != null)
                Text(
                  subtitle,
                  style: const TextStyle(
                    fontSize: 11.5,
                    color: Color(0xFF8C867E),
                  ),
                ),
            ],
          ),
        ),
        const SizedBox(width: 10),
        Text(
          value,
          style: TextStyle(
            fontSize: 14,
            fontWeight: FontWeight.w700,
            color: valueColor,
          ),
        ),
      ],
    );
  }

  Widget _buildNavItem(
    int index,
    IconData icon,
    IconData activeIcon,
    String label,
  ) {
    final bool isSelected = _navIndex == index;
    return GestureDetector(
      onTap: () {
        setState(() => _navIndex = index);
        if (index == 0) {
          Navigator.popUntil(
            context,
            (route) => route.isFirst || route.settings.name == '/home',
          );
        }
        if (index == 1) Navigator.pushReplacementNamed(context, '/nearby');
        if (index == 2) Navigator.pushReplacementNamed(context, '/community');
        if (index == 3) Navigator.pushReplacementNamed(context, '/profile');
      },
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
        decoration: BoxDecoration(
          color: isSelected ? const Color(0xFFFFEFE6) : Colors.transparent,
          borderRadius: BorderRadius.circular(12),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              isSelected ? activeIcon : icon,
              size: 20,
              color: isSelected
                  ? const Color(0xFFE86A24)
                  : const Color(0xFF6E6A63),
            ),
            const SizedBox(height: 2),
            Text(
              label,
              style: TextStyle(
                fontSize: 11,
                fontWeight: isSelected ? FontWeight.w700 : FontWeight.w500,
                color: isSelected
                    ? const Color(0xFFE86A24)
                    : const Color(0xFF6E6A63),
              ),
            ),
          ],
        ),
      ),
    );
  }
}