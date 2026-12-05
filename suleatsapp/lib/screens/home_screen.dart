import 'package:flutter/material.dart';
import 'package:firebase_core/firebase_core.dart';
import '../models/catalog_filters.dart';
import '../models/food.dart';
import '../services/food_service.dart';
import '../theme/app_theme.dart';
import '../widgets/bottom_navbar.dart';
import '../widgets/budget_input.dart';
import '../widgets/catalog_filter_sheet.dart';
import '../widgets/home_discovery_card.dart';
import '../widgets/meal_find_card.dart';
import '../widgets/review_rating_scope.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'meal_results_screen.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  int _budget = 100;

  String _selectedArea = 'UST Area';

  CatalogFilters _filters = const CatalogFilters();
  bool _hasChosenFilter = false;
  bool _hasAppliedMoreFilters = false;

  @override
  void initState() {
    super.initState();

    FoodService.instance.addListener(_onFoodsChanged);
  }

  @override
  void dispose() {
    FoodService.instance.removeListener(_onFoodsChanged);

    super.dispose();
  }

  void _onFoodsChanged() {
    if (mounted) setState(() {});
  }

  String get _firstName {
    if (Firebase.apps.isEmpty) return 'Foodie';
    final user = FirebaseAuth.instance.currentUser;
    final displayName = user?.displayName?.trim() ?? '';
    if (displayName.isNotEmpty) {
      return displayName.split(RegExp(r'\s+')).first;
    }
    final email = user?.email ?? '';
    if (email.contains('@')) {
      return email.split('@').first;
    }
    return 'Foodie';
  }

  final List<String> _areas = [
    'UST Area',

    'Dapitan',

    'P. Noval',

    'España Blvd',

    'Lacson Ave',
  ];

  List<FoodItem> get _filteredMeals {
    final ratings = _filters.sort == MealSort.highestRated
        ? ReviewRatingScope.ratingsOf(context)
        : null;
    return _filters.order(
      FoodService.instance.foods.where((meal) => _filters.matchesMeal(meal)),
      price: (meal) => meal.price > 0 ? meal.price : null,
      rating: (meal) => ratings?.meal(meal.id).average,
    );
  }

  void _selectDiet(MealDiet? diet) => setState(() {
    final selections = {..._filters.dietary};
    if (diet == null) {
      selections.clear();
    } else if (!selections.remove(diet)) {
      selections.add(diet);
    }
    _filters = _filters.copyWith(dietary: selections);
    _hasChosenFilter = true;
  });

  void _onNavTap(int index) {
    if (index == 0) return;

    const routes = ['/home', '/nearby', '/community', '/profile'];

    Navigator.pushNamed(context, routes[index]);
  }

  void _showAreaPicker() {
    showModalBottomSheet(
      context: context,

      backgroundColor: AppTheme.surface,

      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(
          top: Radius.circular(AppTheme.cardRadius),
        ),
      ),

      builder: (_) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 16),

          child: Column(
            mainAxisSize: MainAxisSize.min,

            children: [
              const Text(
                'Select Area',

                style: TextStyle(
                  fontSize: 16,

                  fontWeight: FontWeight.w700,

                  color: AppTheme.textPrimary,
                ),
              ),

              const SizedBox(height: 8),

              ..._areas.map(
                (area) => ListTile(
                  leading: Icon(
                    Icons.location_on_outlined,

                    color: area == _selectedArea
                        ? AppTheme.primaryOrange
                        : AppTheme.textSecondary,
                  ),

                  title: Text(
                    area,

                    style: const TextStyle(color: AppTheme.textPrimary),
                  ),

                  trailing: area == _selectedArea
                      ? const Icon(Icons.check, color: AppTheme.primaryOrange)
                      : null,

                  onTap: () {
                    setState(() => _selectedArea = area);

                    Navigator.pop(context);
                  },
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Future<void> _showMoreFiltersSheet() async {
    final chosen = await showCatalogFilterSheet(
      context,
      initial: _filters,
      homeBudget: _budget,
      prefillBudget: !_hasAppliedMoreFilters,
    );
    if (!mounted || chosen == null) return;
    setState(() {
      _filters = chosen;
      _hasChosenFilter = true;
      _hasAppliedMoreFilters = true;
    });
  }

  @override
  Widget build(BuildContext context) {
    final meals = _filteredMeals;

    return Scaffold(
      backgroundColor: AppTheme.background,

      appBar: PreferredSize(
        preferredSize: const Size.fromHeight(62),

        child: Container(
          decoration: const BoxDecoration(
            color: AppTheme.surface,

            border: Border(
              bottom: BorderSide(color: AppTheme.border, width: 1),
            ),
          ),

          child: SafeArea(
            bottom: false,

            child: Padding(
              padding: const EdgeInsets.symmetric(
                horizontal: AppTheme.screenPadding,
              ),

              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,

                children: [
                  Image.asset(
                    'assets/logo/logo_name.png',

                    height: 30,

                    fit: BoxFit.contain,

                    errorBuilder: (_, __, ___) => const Row(
                      children: [
                        Icon(Icons.ramen_dining, color: AppTheme.primaryOrange),

                        SizedBox(width: 6),

                        Text(
                          'SulEats',

                          style: TextStyle(
                            fontSize: 20,

                            fontWeight: FontWeight.w800,

                            color: AppTheme.primaryOrange,
                          ),
                        ),
                      ],
                    ),
                  ),

                  InkWell(
                    onTap: _showAreaPicker,

                    borderRadius: BorderRadius.circular(20),

                    child: Padding(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 8,

                        vertical: 6,
                      ),

                      child: Row(
                        children: [
                          const Icon(
                            Icons.location_on_outlined,

                            size: 18,

                            color: AppTheme.primaryOrange,
                          ),

                          const SizedBox(width: 4),

                          Text(
                            _selectedArea,

                            style: const TextStyle(
                              fontSize: 13.5,

                              fontWeight: FontWeight.w600,

                              color: AppTheme.textPrimary,
                            ),
                          ),

                          const SizedBox(width: 2),

                          const Icon(
                            Icons.keyboard_arrow_down,

                            size: 18,

                            color: AppTheme.textPrimary,
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),

      body: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(
          AppTheme.screenPadding,

          22,

          AppTheme.screenPadding,

          28,
        ),

        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,

          children: [
            Text(
              'Hi, $_firstName!',
              style: const TextStyle(
                fontSize: 26,
                fontWeight: FontWeight.w800,
                color: AppTheme.textPrimary,
                letterSpacing: -0.4,
              ),
            ),

            const SizedBox(height: 16),

            // Budget Selector Card
            BudgetInputCard(
              selectedBudget: _budget,

              onBudgetChanged: (val) => setState(() => _budget = val),

              onFindMeals: () => Navigator.pushNamed(
                context,

                '/meal-builder',

                arguments: MealResultsArguments(
                  _budget,
                  area: _selectedArea,
                  filters: _hasChosenFilter ? _filters : null,
                  onBudgetApplied: (value) {
                    if (mounted) setState(() => _budget = value);
                  },
                ),
              ),
            ),

            const SizedBox(height: 18),

            IntrinsicHeight(
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Expanded(
                    child: HomeDiscoveryCard(
                      title: 'Kainan nearby',
                      subtitle: 'Affordable eats near you',
                      action: 'Explore',
                      onTap: () => Navigator.pushNamed(
                        context,
                        '/nearby',
                        arguments: 'directory',
                      ),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: HomeDiscoveryCard(
                      title: 'Sulit perks',
                      subtitle: 'Free soup, water & more',
                      action: 'View perks',
                      perks: true,
                      onTap: () => Navigator.pushNamed(
                        context,
                        '/sulit-perks',
                        arguments: _selectedArea,
                      ),
                    ),
                  ),
                ],
              ),
            ),

            const SizedBox(height: 28),

            // Sulit finds Header
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,

              children: [
                const Text(
                  'Sulit finds',

                  style: TextStyle(
                    fontSize: 20,

                    fontWeight: FontWeight.w800,

                    color: AppTheme.textPrimary,
                  ),
                ),

                GestureDetector(
                  onTap: () => Navigator.pushNamed(context, '/nearby'),

                  child: const Row(
                    children: [
                      Text(
                        'See all',

                        style: TextStyle(
                          fontSize: 13.5,

                          fontWeight: FontWeight.w700,

                          color: AppTheme.primaryOrange,
                        ),
                      ),

                      SizedBox(width: 4),

                      Icon(
                        Icons.arrow_forward,

                        size: 16,

                        color: AppTheme.primaryOrange,
                      ),
                    ],
                  ),
                ),
              ],
            ),

            const SizedBox(height: 14),

            // Filter Chips
            Wrap(
              spacing: 8,

              runSpacing: 10,

              crossAxisAlignment: WrapCrossAlignment.center,

              children: [
                _FilterPill(
                  label: 'All meals',

                  isSelected: _filters.dietary.isEmpty,

                  onTap: () => _selectDiet(null),
                ),

                _FilterPill(
                  label: 'No pork',

                  isSelected: _filters.dietary.contains(MealDiet.noPork),

                  onTap: () => _selectDiet(MealDiet.noPork),
                ),

                _FilterPill(
                  label: 'Vegetarian-friendly',

                  icon: Icons.eco_outlined,

                  isSelected: _filters.dietary.contains(MealDiet.vegetarian),

                  onTap: () => _selectDiet(MealDiet.vegetarian),
                ),

                InkWell(
                  onTap: _showMoreFiltersSheet,

                  borderRadius: BorderRadius.circular(20),

                  child: const Padding(
                    padding: EdgeInsets.symmetric(horizontal: 10, vertical: 8),

                    child: Row(
                      mainAxisSize: MainAxisSize.min,

                      children: [
                        Icon(Icons.tune, size: 16, color: AppTheme.textPrimary),

                        SizedBox(width: 6),

                        Text(
                          'More filters',

                          style: TextStyle(
                            fontSize: 13.5,

                            fontWeight: FontWeight.w600,

                            color: AppTheme.textPrimary,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),

            const SizedBox(height: 18),

            // Meal Cards List
            if (meals.isEmpty)
              Text(
                FoodService.instance.foodsLoading
                    ? 'Loading meals…'
                    : FoodService.instance.foodError != null
                    ? 'Could not load meals.'
                    : _filters.dietary.contains(MealDiet.noSeafood)
                    ? 'No meals can be confirmed seafood-free.'
                    : 'No matching meals.',
              ),
            ...meals.map(
              (meal) => Padding(
                padding: const EdgeInsets.only(bottom: 16),

                child: MealFindCard(
                  meal: meal,

                  budget: _budget,

                  onTap: () => Navigator.pushNamed(
                    context,

                    '/meal-builder',

                    arguments: {
                      'food': meal,
                      'budget': _budget,
                      'area': _selectedArea,
                    },
                  ),
                ),
              ),
            ),

            const SizedBox(height: 10),

            const Divider(color: AppTheme.border),

            const SizedBox(height: 10),

            const Text(
              'Confirm current prices with the establishment before visiting.',

              style: TextStyle(
                fontSize: 12,

                height: 1.5,

                color: AppTheme.textSecondary,
              ),
            ),
          ],
        ),
      ),

      bottomNavigationBar: SulEatsBottomNavBar(
        currentIndex: 0,

        onTap: _onNavTap,
      ),
    );
  }
}

class _FilterPill extends StatelessWidget {
  final String label;

  final IconData? icon;

  final bool isSelected;

  final VoidCallback onTap;

  const _FilterPill({
    required this.label,

    this.icon,

    required this.isSelected,

    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,

      child: AnimatedContainer(
        duration: const Duration(milliseconds: 150),

        padding: const EdgeInsets.symmetric(horizontal: 15, vertical: 10),

        decoration: BoxDecoration(
          color: isSelected ? AppTheme.peachBg : AppTheme.surface,

          borderRadius: BorderRadius.circular(24),

          border: Border.all(
            color: isSelected ? AppTheme.primaryOrange : AppTheme.border,
          ),
        ),

        child: Row(
          mainAxisSize: MainAxisSize.min,

          children: [
            if (icon != null) ...[
              Icon(
                icon,

                size: 16,

                color: isSelected
                    ? AppTheme.primaryOrange
                    : AppTheme.textSecondary,
              ),

              const SizedBox(width: 6),
            ],

            Text(
              label,

              style: TextStyle(
                fontSize: 13.5,

                fontWeight: isSelected ? FontWeight.w700 : FontWeight.w500,

                color: AppTheme.textPrimary,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
