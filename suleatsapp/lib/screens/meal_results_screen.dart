import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/material.dart';

import '../models/carinderia.dart';
import '../models/catalog_filters.dart';
import '../models/food.dart';
import '../services/food_service.dart';
import '../theme/app_theme.dart';
import '../theme/community_theme.dart';
import '../widgets/catalog_filter_sheet.dart';
import '../widgets/food_photo.dart';
import '../widgets/review_rating_scope.dart';
import '../widgets/suleats_header.dart';

export '../models/catalog_filters.dart' show MealDiet;

class MealResultsArguments {
  const MealResultsArguments(
    this.budget, {
    this.dietary,
    this.filters,
    this.onBudgetApplied,
    this.area = 'UST Area',
  });

  final int budget;
  final Set<MealDiet>? dietary;
  final CatalogFilters? filters;
  final ValueChanged<int>? onBudgetApplied;
  final String area;
}

class MealResultsScreen extends StatefulWidget {
  const MealResultsScreen({
    super.key,
    required this.search,
    required this.catalog,
    required this.bottomNavigation,
  });

  final MealResultsArguments search;
  final FoodService catalog;
  final Widget bottomNavigation;

  @override
  State<MealResultsScreen> createState() => _MealResultsScreenState();
}

class _MealResultsScreenState extends State<MealResultsScreen> {
  late int _budget = widget.search.budget;
  late CatalogFilters _filters =
      widget.search.filters ??
      CatalogFilters(dietary: {...?widget.search.dietary});
  bool _loadingDiet = false;

  @override
  void initState() {
    super.initState();
    _loadDietaryPreferences();
  }

  Future<void> _loadDietaryPreferences() async {
    if (widget.search.filters != null ||
        widget.search.dietary != null ||
        Firebase.apps.isEmpty) {
      return;
    }
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) return;
    _loadingDiet = true;
    try {
      final data =
          (await FirebaseFirestore.instance
                  .collection('users')
                  .doc(user.uid)
                  .get())
              .data();
      if (!mounted) return;
      _filters = _filters.copyWith(
        dietary: {
          if (data?['noPorkDefault'] == true) MealDiet.noPork,
          if (data?['vegDefault'] == true) MealDiet.vegetarian,
        },
      );
    } on FirebaseException {
      // Results can still be filtered manually if preferences are unavailable.
    } finally {
      if (mounted) setState(() => _loadingDiet = false);
    }
  }

  Future<void> _openFilters() async {
    final chosen = await showCatalogFilterSheet(context, initial: _filters);
    if (mounted && chosen != null) setState(() => _filters = chosen);
  }

  static const int _minBudget = 50;
  static const int _maxBudget = 150;

  Carinderia? _eateryFor(FoodItem meal) {
    final catalog = widget.catalog;
    final id = meal.carinderiaId;
    return (id == null ? null : catalog.findCarinderiaById(id)) ??
        catalog.findCarinderiaByName(meal.carinderiaName);
  }

  Widget _buildBudgetCard() {
    final value = _budget.clamp(_minBudget, _maxBudget).toDouble();
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.fromLTRB(18, 16, 18, 12),
      decoration: BoxDecoration(
        color: AppTheme.surface,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: AppTheme.border),
      ),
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
                  fontSize: 26,
                  fontWeight: FontWeight.w800,
                  color: AppTheme.primaryOrange,
                ),
              ),
              const SizedBox(width: 2),
              Text(
                '$_budget',
                style: const TextStyle(
                  fontSize: 44,
                  height: 1,
                  fontWeight: FontWeight.w800,
                  letterSpacing: -1.5,
                  color: AppTheme.textPrimary,
                ),
              ),
            ],
          ),
          SliderTheme(
            data: SliderTheme.of(context).copyWith(
              activeTrackColor: AppTheme.primaryOrange,
              inactiveTrackColor: AppTheme.border,
              thumbColor: AppTheme.primaryOrange,
              overlayColor: AppTheme.primaryOrange.withValues(alpha: 0.12),
              trackHeight: 5,
            ),
            child: Slider(
              value: value,
              min: _minBudget.toDouble(),
              max: _maxBudget.toDouble(),
              divisions: (_maxBudget - _minBudget) ~/ 5,
              onChanged: (v) => setState(() => _budget = v.round()),
              onChangeEnd: (_) => widget.search.onBudgetApplied?.call(_budget),
            ),
          ),
          const Padding(
            padding: EdgeInsets.symmetric(horizontal: 6),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text('₱50', style: _tick),
                Text('₱100', style: _tick),
                Text('₱150', style: _tick),
              ],
            ),
          ),
        ],
      ),
    );
  }

  static const _tick = TextStyle(fontSize: 11, color: AppTheme.textSecondary);

  @override
  Widget build(BuildContext context) {
    final catalog = widget.catalog;
    final loading = catalog.foodsLoading || _loadingDiet;
    final error = catalog.foodError;
    final ratings = _filters.sort == MealSort.highestRated
        ? ReviewRatingScope.ratingsOf(context)
        : null;
    final meals = _filters.order(
      catalog
          .foodsWithin(_budget)
          .where((food) => food.isCompleteMeal && _filters.matchesMeal(food)),
      price: (food) => food.price,
      rating: (food) => ratings?.meal(food.id).average,
    );
    final subtitle = loading
        ? 'Loading meals for ₱$_budget…'
        : error != null
        ? 'Meal results unavailable'
        : '${meals.length} ${meals.length == 1 ? 'meal' : 'meals'} within ₱$_budget';
    return Theme(
      data: CommunityTheme.apply(Theme.of(context)),
      child: Scaffold(
        appBar: const SulEatsHeader(),
        bottomNavigationBar: widget.bottomNavigation,
        body: SafeArea(
          top: false,
          bottom: false,
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 760),
              child: CustomScrollView(
            keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
            slivers: [
              SliverPadding(
                padding: const EdgeInsets.fromLTRB(20, 6, 20, 14),
                sliver: SliverToBoxAdapter(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      TextButton.icon(
                        onPressed: () => Navigator.maybePop(context),
                        icon: const Icon(Icons.arrow_back_ios_new, size: 16),
                        label: const Text('Back'),
                        style: TextButton.styleFrom(
                          foregroundColor: CommunityTheme.ink,
                        ),
                      ),
                      const Text(
                        'Meal results',
                        style: TextStyle(
                          fontSize: 30,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        subtitle,
                        style: const TextStyle(color: AppTheme.textSecondary),
                      ),
                      const SizedBox(height: 16),
                      _buildBudgetCard(),
                      const SizedBox(height: 14),
                      Row(
                        children: [
                          OutlinedButton.icon(
                            onPressed: _loadingDiet ? null : _openFilters,
                            icon: const Icon(Icons.tune, size: 18),
                            label: Text(
                              _filters.count == 0
                                  ? 'Filters'
                                  : 'Filters (${_filters.count})',
                            ),
                            style: OutlinedButton.styleFrom(
                              foregroundColor: AppTheme.textPrimary,
                              backgroundColor: AppTheme.surface,
                              side: const BorderSide(color: AppTheme.border),
                              minimumSize: const Size(0, 46),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(24),
                              ),
                            ),
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: Container(
                              height: 46,
                              padding: const EdgeInsets.symmetric(
                                horizontal: 16,
                              ),
                              decoration: BoxDecoration(
                                color: AppTheme.surface,
                                border: Border.all(color: AppTheme.border),
                                borderRadius: BorderRadius.circular(24),
                              ),
                              child: DropdownButtonHideUnderline(
                                child: DropdownButton<MealSort>(
                                  value: _filters.sort,
                                  isExpanded: true,
                                  borderRadius: BorderRadius.circular(14),
                                  dropdownColor: AppTheme.surface,
                                  style: const TextStyle(
                                    fontSize: 14,
                                    fontWeight: FontWeight.w600,
                                    color: AppTheme.textPrimary,
                                  ),
                                  items: [
                                    for (final sort in MealSort.values)
                                      DropdownMenuItem(
                                        value: sort,
                                        child: Text(
                                          sort.label,
                                          overflow: TextOverflow.ellipsis,
                                        ),
                                      ),
                                  ],
                                  onChanged: (sort) {
                                    if (sort != null) {
                                      setState(
                                        () => _filters = _filters.copyWith(
                                          sort: sort,
                                        ),
                                      );
                                    }
                                  },
                                ),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
              if (loading || error != null || meals.isEmpty)
                SliverToBoxAdapter(
                  child: Center(
                    child: Padding(
                      padding: const EdgeInsets.all(20),
                      child: loading
                          ? const CircularProgressIndicator()
                          : Text(
                              error != null
                                  ? 'Could not load meals.'
                                  : _filters.count == 0
                                  ? 'No meals fit this budget.'
                                  : 'No meals fit this budget and filters.',
                            ),
                    ),
                  ),
                )
              else
                SliverPadding(
                  padding: const EdgeInsets.fromLTRB(20, 0, 20, 20),
                  sliver: SliverList.separated(
                    itemCount: meals.length,
                    separatorBuilder: (_, _) => const SizedBox(height: 0),
                    itemBuilder: (context, index) {
                      final meal = meals[index];
                      return _ResultRow(
                        key: ValueKey(meal.id),
                        meal: meal,
                        eatery: _eateryFor(meal),
                        budget: _budget,
                        onTap: () => Navigator.pushNamed(
                          context,
                          '/meal-builder',
                          arguments: {
                            'food': meal,
                            'budget': _budget,
                            'area': widget.search.area,
                          },
                        ),
                      );
                    },
                  ),
                ),
            ],
          ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Result row: same look as the meal rows on Home, with the eatery photo.
class _ResultRow extends StatelessWidget {
  const _ResultRow({
    super.key,
    required this.meal,
    required this.eatery,
    required this.budget,
    required this.onTap,
  });

  final FoodItem meal;
  final Carinderia? eatery;
  final int budget;
  final VoidCallback onTap;

  Widget _photo() {
    final source = eatery?.resolvedImage?.trim() ?? '';
    Widget child;
    if (source.isEmpty) {
      child = FoodPhoto(food: meal, iconSize: 24);
    } else {
      final remote =
          source.startsWith('http://') || source.startsWith('https://');
      child = Image(
        image: remote ? NetworkImage(source) as ImageProvider : AssetImage(source),
        fit: BoxFit.cover,
        errorBuilder: (_, _, _) => FoodPhoto(food: meal, iconSize: 24),
      );
    }
    return SizedBox.square(
      dimension: 84,
      child: ClipRRect(borderRadius: BorderRadius.circular(14), child: child),
    );
  }

  @override
  Widget build(BuildContext context) {
    final price = meal.price;
    final fits = price > 0 && price <= budget;
    final ratio = price > 0 ? (price / budget).clamp(0.0, 1.0) : 0.0;
    final walk = eatery != null && eatery!.walkingMinutes > 0
        ? ' · ${eatery!.walkingMinutes} min walk'
        : '';
    final where = '${eatery?.name ?? meal.carinderiaName}$walk';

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
                            fontSize: 15.5,
                            height: 1.25,
                            fontWeight: FontWeight.w800,
                            color: AppTheme.textPrimary,
                          ),
                        ),
                      ),
                      const SizedBox(width: 10),
                      Text(
                        price > 0 ? '₱$price' : '—',
                        style: const TextStyle(
                          fontSize: 17,
                          fontWeight: FontWeight.w800,
                          color: AppTheme.primaryOrange,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 2),
                  Text(
                    where,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontSize: 12.5,
                      color: AppTheme.textSecondary,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    ReviewRatingScope.meal(context, meal.id),
                    style: const TextStyle(
                      fontSize: 12,
                      color: AppTheme.textSecondary,
                    ),
                  ),
                  const SizedBox(height: 9),
                  ClipRRect(
                    borderRadius: BorderRadius.circular(3),
                    child: LinearProgressIndicator(
                      value: ratio.toDouble(),
                      minHeight: 4,
                      backgroundColor: AppTheme.border,
                      valueColor: const AlwaysStoppedAnimation(
                        AppTheme.primaryOrange,
                      ),
                    ),
                  ),
                  const SizedBox(height: 6),
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          meal.perk.trim(),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            fontSize: 12,
                            color: AppTheme.greenText,
                          ),
                        ),
                      ),
                      if (fits)
                        Text(
                          '₱${budget - price} to spare',
                          style: const TextStyle(
                            fontSize: 11.5,
                            fontWeight: FontWeight.w700,
                            color: AppTheme.greenText,
                          ),
                        ),
                    ],
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}