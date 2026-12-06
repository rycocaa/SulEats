import 'package:flutter/material.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_auth/firebase_auth.dart';
import '../models/carinderia.dart';
import '../models/catalog_filters.dart';
import '../models/food.dart';
import '../services/food_service.dart';
import '../services/profile_service.dart';
import '../theme/app_theme.dart';
import '../widgets/bottom_navbar.dart';
import '../widgets/catalog_filter_sheet.dart';
import '../widgets/review_rating_scope.dart';
import '../widgets/suleats_header.dart';
import 'meal_results_screen.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  static const int _minBudget = 50;
  static const int _maxBudget = 150;
  static const int _maxHomeMeals = 5;

  int _budget = 100;
  String _selectedArea = 'UST Area';
  CatalogFilters _filters = const CatalogFilters();

  bool _hasChosenFilter = false;
  bool _hasAppliedMoreFilters = false;

  static const List<String> _areas = [
    'UST Area',
    'Dapitan',
    'P. Noval',
    'España Blvd',
    'Lacson Ave',
  ];

  @override
  void initState() {
    super.initState();
    FoodService.instance.addListener(_onFoodsChanged);
    _loadSavedPreferences();
  }

  /// Applies the budget, area and dietary defaults saved in Profile.
  Future<void> _loadSavedPreferences() async {
    if (Firebase.apps.isEmpty || FirebaseAuth.instance.currentUser == null) {
      return;
    }
    try {
      final data = await ProfileService.instance.getPreferences();
      if (!mounted) return;
      setState(() {
        final budget = data['defaultBudget'];
        if (budget is num) {
          _budget = budget.toInt().clamp(_minBudget, _maxBudget).toInt();
        }
        final area = data['defaultArea'];
        if (area is String && _areas.contains(area)) _selectedArea = area;
        final diets = {
          if (data['noPorkDefault'] == true) MealDiet.noPork,
          if (data['vegDefault'] == true) MealDiet.vegetarian,
        };
        if (diets.isNotEmpty) {
          _filters = _filters.copyWith(dietary: diets);
        }
      });
    } catch (_) {
      // Home still works with its normal defaults if preferences fail to load.
    }
  }

  @override
  void dispose() {
    FoodService.instance.removeListener(_onFoodsChanged);
    super.dispose();
  }

  void _onFoodsChanged() {
    if (mounted) setState(() {});
  }

  // USER GREETING

  String get _firstName {
    if (Firebase.apps.isEmpty) return 'Foodie';
    final user = FirebaseAuth.instance.currentUser;
    final displayName = user?.displayName?.trim() ?? '';
    if (displayName.isNotEmpty) return displayName.split(RegExp(r'\s+')).first;
    final email = user?.email ?? '';
    if (email.contains('@')) return email.split('@').first;
    return 'Foodie';
  }

  // FILTERED MEALS

  List<FoodItem> get _filteredMeals {
    final catalog = FoodService.instance;
    final ratings = _filters.sort == MealSort.highestRated
        ? ReviewRatingScope.ratingsOf(context)
        : null;

    final matchingMeals = catalog.foods.where((meal) {
      if (!_filters.matchesMeal(meal, matchMealPerks: false)) return false;

      if (_filters.perks.isNotEmpty) {
        final eatery = (meal.carinderiaId == null
                ? null
                : catalog.findCarinderiaById(meal.carinderiaId!)) ??
            catalog.findCarinderiaByName(meal.carinderiaName);

        if (eatery == null || !_filters.matchesPerks(eatery.perks)) {
          return false;
        }
      }

      return true;
    });

    return _filters.order(
      matchingMeals,
      price: (meal) => meal.price > 0 ? meal.price : null,
      rating: (meal) => ratings?.meal(meal.id).average,
    );
  }

  /// meal id -> eatery name, built from the catalog.
  Map<String, String> get _eateryNames {
    final names = <String, String>{};
    for (final eatery in FoodService.instance.carinderias) {
      for (final meal in eatery.meals) {
        names.putIfAbsent(meal.id, () => eatery.name);
      }
    }
    return names;
  }

  List<String> _perksForMeal(FoodItem meal) {
    final catalog = FoodService.instance;
    final eatery = (meal.carinderiaId == null
            ? null
            : catalog.findCarinderiaById(meal.carinderiaId!)) ??
        catalog.findCarinderiaByName(meal.carinderiaName);
    final eateryPerks = eatery?.perks
            .map((perk) => perk.trim())
            .where((perk) => perk.isNotEmpty)
            .toList() ??
        const <String>[];

    if (eateryPerks.isNotEmpty) return eateryPerks;

    final mealPerk = meal.perk.trim();
    return mealPerk.isEmpty ? const [] : [mealPerk];
  }

  String? _eateryImageSourceFor(FoodItem meal) {
    final catalog = FoodService.instance;
    final eatery = (meal.carinderiaId == null
            ? null
            : catalog.findCarinderiaById(meal.carinderiaId!)) ??
        catalog.findCarinderiaByName(meal.carinderiaName);

    if (eatery != null) {
      return eatery.resolvedImage;
    }

    for (final item in catalog.carinderias) {
      if (item.meals.any((m) => m.id == meal.id)) {
        return item.resolvedImage;
      }
    }

    return Carinderia.localAssetFor(
      id: meal.carinderiaId,
      name: meal.carinderiaName,
    );
  }

  /// Returns the carinderia photo (network URL or local asset) for this meal.
  ImageProvider? _photoFor(FoodItem meal) {
    final source = _eateryImageSourceFor(meal)?.trim() ?? '';
    if (source.isEmpty) return null;
    if (source.startsWith('http://') || source.startsWith('https://')) {
      return NetworkImage(source);
    }
    return AssetImage(source);
  }

  // DIET FILTER (unchanged logic)

  void _selectDiet(MealDiet? diet) {
    setState(() {
      final selections = {..._filters.dietary};
      if (diet == null) {
        selections.clear();
      } else if (!selections.remove(diet)) {
        selections.add(diet);
      }
      _filters = _filters.copyWith(dietary: selections);
      _hasChosenFilter = true;
    });
  }

  // BOTTOM NAVIGATION (unchanged)

  void _onNavTap(int index) {
    if (index == 0) return;
    const routes = ['/home', '/nearby', '/community', '/profile'];
    if (index < 0 || index >= routes.length) return;
    Navigator.pushNamed(context, routes[index]);
  }

  // LOCATION PICKER (unchanged)

  void _showAreaPicker() {
    showModalBottomSheet(
      context: context,
      backgroundColor: AppTheme.surface,
      showDragHandle: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(
          top: Radius.circular(AppTheme.cardRadius),
        ),
      ),
      builder: (sheetContext) {
        return SafeArea(
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: 16),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Text(
                  'Select Area',
                  style: TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.w800,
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
                        ? const Icon(
                            Icons.check_circle,
                            color: AppTheme.primaryOrange,
                          )
                        : null,
                    onTap: () {
                      setState(() => _selectedArea = area);
                      Navigator.pop(sheetContext);
                    },
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  // MORE FILTERS (unchanged)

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

  void _openMealResults() {
    Navigator.pushNamed(
      context,
      '/meal-builder',
      arguments: MealResultsArguments(
        _budget,
        area: _selectedArea,
        filters: _hasChosenFilter ? _filters : null,
        onBudgetApplied: (value) {
          if (!mounted) return;
          setState(() => _budget = value);
        },
      ),
    );
  }

  void _openMeal(FoodItem meal) {
    Navigator.pushNamed(
      context,
      '/meal-builder',
      arguments: {'food': meal, 'budget': _budget, 'area': _selectedArea},
    );
  }

  // BUDGET CARD

  Widget _buildBudgetCard(List<FoodItem> meals) {
    final fitCount =
        meals.where((m) => m.price > 0 && m.price <= _budget).length;
    final sliderValue = _budget.clamp(_minBudget, _maxBudget).toDouble();

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.fromLTRB(18, 18, 18, 16),
      decoration: BoxDecoration(
        color: AppTheme.surface,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: AppTheme.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'MY BUDGET',
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w700,
                        letterSpacing: 0.5,
                        color: AppTheme.textSecondary,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.baseline,
                      textBaseline: TextBaseline.alphabetic,
                      children: [
                        const Text(
                          '₱',
                          style: TextStyle(
                            fontSize: 28,
                            fontWeight: FontWeight.w800,
                            color: AppTheme.primaryOrange,
                          ),
                        ),
                        const SizedBox(width: 2),
                        Text(
                          '$_budget',
                          style: const TextStyle(
                            fontSize: 52,
                            height: 1,
                            fontWeight: FontWeight.w800,
                            letterSpacing: -2,
                            color: AppTheme.textPrimary,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Text(
                    '$fitCount',
                    style: const TextStyle(
                      fontSize: 22,
                      fontWeight: FontWeight.w800,
                      color: AppTheme.greenText,
                    ),
                  ),
                  const Text(
                    'meals fit',
                    style: TextStyle(
                      fontSize: 12,
                      color: AppTheme.textSecondary,
                    ),
                  ),
                ],
              ),
            ],
          ),
          const SizedBox(height: 10),
          SliderTheme(
            data: SliderTheme.of(context).copyWith(
              activeTrackColor: AppTheme.primaryOrange,
              inactiveTrackColor: AppTheme.border,
              thumbColor: AppTheme.primaryOrange,
              overlayColor: AppTheme.primaryOrange.withValues(alpha: 0.12),
              trackHeight: 5,
            ),
            child: Slider(
              value: sliderValue,
              min: _minBudget.toDouble(),
              max: _maxBudget.toDouble(),
              divisions: (_maxBudget - _minBudget) ~/ 5,
              onChanged: (v) => setState(() => _budget = v.round()),
            ),
          ),
          const Padding(
            padding: EdgeInsets.symmetric(horizontal: 6),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text('₱50', style: _tickStyle),
                Text('₱100', style: _tickStyle),
                Text('₱150', style: _tickStyle),
              ],
            ),
          ),
          const SizedBox(height: 14),
          SizedBox(
            width: double.infinity,
            height: 50,
            child: ElevatedButton(
              onPressed: _openMealResults,
              style: ElevatedButton.styleFrom(
                backgroundColor: AppTheme.primaryOrange,
                foregroundColor: Colors.white,
                elevation: 0,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(14),
                ),
              ),
              child: Text(
                'Find meals for ₱$_budget',
                style: const TextStyle(
                  fontSize: 15,
                  fontWeight: FontWeight.w800,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  static const _tickStyle = TextStyle(
    fontSize: 11,
    color: AppTheme.textSecondary,
  );

  // QUICK LINKS

  Widget _buildQuickLinks() {
    return Container(
      decoration: BoxDecoration(
        color: AppTheme.surface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppTheme.border),
      ),
      clipBehavior: Clip.antiAlias,
      child: IntrinsicHeight(
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Expanded(
              child: _QuickLink(
                title: 'Kainan nearby',
                subtitle: 'Affordable eats',
                onTap: () => Navigator.pushNamed(
                  context,
                  '/nearby',
                  arguments: 'directory',
                ),
              ),
            ),
            const VerticalDivider(width: 1, color: AppTheme.border),
            Expanded(
              child: _QuickLink(
                title: 'Sulit perks',
                subtitle: 'Free soup, water',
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
    );
  }

  // FILTER PILLS (same behavior, now a horizontal scroller)

  Widget _buildFilters() {
    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      child: Row(
        children: [
          _FilterPill(
            label: 'All meals',
            isSelected: _filters.dietary.isEmpty,
            onTap: () => _selectDiet(null),
          ),
          const SizedBox(width: 8),
          _FilterPill(
            label: 'No pork',
            isSelected: _filters.dietary.contains(MealDiet.noPork),
            onTap: () => _selectDiet(MealDiet.noPork),
          ),
          const SizedBox(width: 8),
          _FilterPill(
            label: 'Vegetarian-friendly',
            icon: Icons.eco_outlined,
            isSelected: _filters.dietary.contains(MealDiet.vegetarian),
            onTap: () => _selectDiet(MealDiet.vegetarian),
          ),
          const SizedBox(width: 8),
          InkWell(
            onTap: _showMoreFiltersSheet,
            borderRadius: BorderRadius.circular(24),
            child: const Padding(
              padding: EdgeInsets.symmetric(horizontal: 10, vertical: 10),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(Icons.tune, size: 16, color: AppTheme.textPrimary),
                  SizedBox(width: 6),
                  Text(
                    'More filters',
                    style: TextStyle(
                      fontSize: 13,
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
    );
  }

  // EMPTY STATE (unchanged messages)

  Widget _buildEmptyMeals() {
    String message;
    if (FoodService.instance.foodsLoading) {
      message = 'Loading meals...';
    } else if (FoodService.instance.foodError != null) {
      message = 'Could not load meals. Please try again.';
    } else if (_filters.dietary.contains(MealDiet.noSeafood)) {
      message = 'No meals can be confirmed seafood-free.';
    } else {
      message = 'No matching meals found.';
    }

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        color: AppTheme.surface,
        borderRadius: BorderRadius.circular(AppTheme.cardRadius),
        border: Border.all(color: AppTheme.border),
      ),
      child: Column(
        children: [
          Icon(
            FoodService.instance.foodsLoading
                ? Icons.hourglass_empty
                : Icons.restaurant_menu,
            size: 32,
            color: AppTheme.primaryOrange,
          ),
          const SizedBox(height: 10),
          Text(
            message,
            textAlign: TextAlign.center,
            style: const TextStyle(
              color: AppTheme.textSecondary,
              fontSize: 13,
            ),
          ),
        ],
      ),
    );
  }

  // MEAL LIST (menu-board rows, capped to 5 cards)

  Widget _buildMealList(List<FoodItem> meals, double availableWidth) {
    if (meals.isEmpty) return _buildEmptyMeals();

    final visibleMeals = meals.take(_maxHomeMeals).toList();
    final eateries = _eateryNames;
    const gap = 24.0;
    final columns = availableWidth >= 760 ? 2 : 1;
    final rowWidth =
        columns == 1 ? availableWidth : (availableWidth - gap) / 2;

    return Wrap(
      spacing: gap,
      children: visibleMeals.map((meal) {
        return SizedBox(
          width: rowWidth,
          child: _MealRow(
            meal: meal,
            eateryName: eateries[meal.id],
            perks: _perksForMeal(meal),
            image: _photoFor(meal),
            budget: _budget,
            onTap: () => _openMeal(meal),
          ),
        );
      }).toList(),
    );
  }

  // MAIN SCREEN

  @override
  Widget build(BuildContext context) {
    final meals = _filteredMeals;

    return Scaffold(
      backgroundColor: AppTheme.background,

      // SHARED HEADER (unchanged)
      appBar: SulEatsHeader(
        locationLabel: _selectedArea,
        onLocationTap: _showAreaPicker,
      ),

      body: SafeArea(
        top: false,
        bottom: false,
        child: LayoutBuilder(
          builder: (context, viewport) {
            final isDesktop = viewport.maxWidth >= 900;
            final horizontalPadding =
                isDesktop ? 28.0 : AppTheme.screenPadding;

            return Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 1120),
                child: SingleChildScrollView(
                  physics: const BouncingScrollPhysics(),
                  padding: EdgeInsets.fromLTRB(
                    horizontalPadding,
                    24,
                    horizontalPadding,
                    32,
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      // GREETING
                      Text(
                        'Hi, $_firstName!',
                        style: const TextStyle(
                          fontSize: 30,
                          fontWeight: FontWeight.w800,
                          color: AppTheme.textPrimary,
                          letterSpacing: -0.8,
                        ),
                      ),
                      const SizedBox(height: 4),
                      const Text(
                        'What are you craving today?',
                        style: TextStyle(
                          fontSize: 15,
                          color: AppTheme.textSecondary,
                        ),
                      ),
                      const SizedBox(height: 18),

                      // BUDGET + QUICK LINKS
                      if (isDesktop)
                        Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Expanded(
                              flex: 6,
                              child: _buildBudgetCard(meals),
                            ),
                            const SizedBox(width: 18),
                            Expanded(flex: 4, child: _buildQuickLinks()),
                          ],
                        )
                      else ...[
                        _buildBudgetCard(meals),
                        const SizedBox(height: 12),
                        _buildQuickLinks(),
                      ],

                      const SizedBox(height: 30),

                      // SULIT FINDS
                      Row(
                        crossAxisAlignment: CrossAxisAlignment.center,
                        children: [
                          const Expanded(
                            child: Text(
                              'Sulit finds',
                              style: TextStyle(
                                fontSize: 21,
                                fontWeight: FontWeight.w800,
                                color: AppTheme.textPrimary,
                                letterSpacing: -0.3,
                              ),
                            ),
                          ),
                          TextButton(
                            onPressed: () =>
                                Navigator.pushNamed(context, '/nearby'),
                            style: TextButton.styleFrom(
                              foregroundColor: AppTheme.primaryOrange,
                            ),
                            child: const Text(
                              'See all',
                              style: TextStyle(fontWeight: FontWeight.w700),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 6),
                      _buildFilters(),
                      const SizedBox(height: 8),

                      LayoutBuilder(
                        builder: (context, constraints) =>
                            _buildMealList(meals, constraints.maxWidth),
                      ),

                      const SizedBox(height: 22),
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
              ),
            );
          },
        ),
      ),

      bottomNavigationBar: SulEatsBottomNavBar(
        currentIndex: 0,
        onTap: _onNavTap,
      ),
    );
  }
}

// QUICK LINK

class _QuickLink extends StatelessWidget {
  final String title;
  final String subtitle;
  final VoidCallback onTap;

  const _QuickLink({
    required this.title,
    required this.subtitle,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 13),
        child: Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: const TextStyle(
                      fontSize: 13.5,
                      fontWeight: FontWeight.w700,
                      color: AppTheme.textPrimary,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    subtitle,
                    style: const TextStyle(
                      fontSize: 11.5,
                      color: AppTheme.textSecondary,
                    ),
                  ),
                ],
              ),
            ),
            const Icon(
              Icons.chevron_right,
              size: 20,
              color: AppTheme.primaryOrange,
            ),
          ],
        ),
      ),
    );
  }
}

// MEAL ROW

class _MealRow extends StatelessWidget {
  final FoodItem meal;
  final String? eateryName;
  final List<String> perks;
  final int budget;
  final ImageProvider? image;
  final VoidCallback onTap;

  const _MealRow({
    required this.meal,
    required this.eateryName,
    required this.perks,
    required this.budget,
    required this.onTap,
    this.image,
  });

  static const double _photoSize = 76;

  Widget _fallback() {
    final label = (eateryName?.trim().isNotEmpty == true
            ? eateryName!
            : meal.name)
        .trim();
    return Container(
      color: AppTheme.peachBg,
      alignment: Alignment.center,
      child: Text(
        label.isEmpty ? '?' : label[0].toUpperCase(),
        style: const TextStyle(
          fontSize: 24,
          fontWeight: FontWeight.w800,
          color: AppTheme.primaryOrange,
        ),
      ),
    );
  }

  Widget _photo() {
    return ClipRRect(
      borderRadius: BorderRadius.circular(14),
      child: SizedBox(
        width: _photoSize,
        height: _photoSize,
        child: image == null
            ? _fallback()
            : Image(
                image: image!,
                fit: BoxFit.cover,
                gaplessPlayback: true,
                errorBuilder: (_, _, _) => _fallback(),
              ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final price = meal.price;
    final hasPrice = price > 0;
    final fits = hasPrice && price <= budget;
    final ratio = hasPrice ? (price / budget).clamp(0.0, 1.0) : 0.0;

    return InkWell(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 14),
        decoration: const BoxDecoration(
          border: Border(bottom: BorderSide(color: AppTheme.border)),
        ),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _photo(),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Expanded(
                        child: Text(
                          meal.name,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            fontSize: 15,
                            height: 1.25,
                            fontWeight: FontWeight.w800,
                            color: AppTheme.textPrimary,
                          ),
                        ),
                      ),
                      const SizedBox(width: 10),
                      Text(
                        hasPrice ? '₱$price' : '—',
                        style: TextStyle(
                          fontSize: 17,
                          fontWeight: FontWeight.w800,
                          color: fits
                              ? AppTheme.primaryOrange
                              : AppTheme.textSecondary,
                        ),
                      ),
                    ],
                  ),
                  if (eateryName != null) ...[
                    const SizedBox(height: 2),
                    Text(
                      eateryName!,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 12.5,
                        color: AppTheme.textSecondary,
                      ),
                    ),
                  ],
                  if (perks.isNotEmpty) ...[
                    const SizedBox(height: 2),
                    Text(
                      perks.join(' · '),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 12,
                        color: AppTheme.greenText,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ],
                  const SizedBox(height: 10),
                  ClipRRect(
                    borderRadius: BorderRadius.circular(3),
                    child: LinearProgressIndicator(
                      value: ratio.toDouble(),
                      minHeight: 4,
                      backgroundColor: AppTheme.border,
                      valueColor: AlwaysStoppedAnimation(
                        fits
                            ? AppTheme.primaryOrange
                            : AppTheme.textSecondary.withValues(alpha: 0.5),
                      ),
                    ),
                  ),
                  if (hasPrice) ...[
                    const SizedBox(height: 5),
                    Text(
                      fits
                          ? '₱${budget - price} to spare'
                          : '₱${price - budget} over budget',
                      style: TextStyle(
                        fontSize: 11.5,
                        fontWeight: fits ? FontWeight.w700 : FontWeight.w500,
                        color: fits
                            ? AppTheme.greenText
                            : AppTheme.textSecondary,
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// FILTER PILL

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