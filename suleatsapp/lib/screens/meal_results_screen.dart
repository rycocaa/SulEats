import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/material.dart';

import '../models/catalog_filters.dart';
import '../services/food_service.dart';
import '../theme/app_theme.dart';
import '../theme/community_theme.dart';
import '../widgets/budget_input.dart';
import '../widgets/catalog_filter_sheet.dart';
import '../widgets/meal_find_card.dart';
import '../widgets/review_rating_scope.dart';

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
  late int _draftBudget = _budget;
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
        bottomNavigationBar: widget.bottomNavigation,
        body: SafeArea(
          bottom: false,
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
                      BudgetInputCard(
                        heading: 'Your meal budget',
                        selectedBudget: _draftBudget,
                        onBudgetChanged: (value) => _draftBudget = value,
                        onFindMeals: () {
                          setState(() => _budget = _draftBudget);
                          widget.search.onBudgetApplied?.call(_budget);
                        },
                      ),
                      const SizedBox(height: 14),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          OutlinedButton.icon(
                            onPressed: _loadingDiet ? null : _openFilters,
                            icon: const Icon(Icons.tune, size: 18),
                            label: Text(
                              _filters.count == 0
                                  ? 'Filters'
                                  : 'Filters (${_filters.count})',
                            ),
                          ),
                          const SizedBox(width: 8),
                          Flexible(
                            child: Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 12,
                              ),
                              decoration: BoxDecoration(
                                color: Colors.white,
                                border: Border.all(color: AppTheme.border),
                                borderRadius: BorderRadius.circular(20),
                              ),
                              child: DropdownButtonHideUnderline(
                                child: DropdownButton<MealSort>(
                                  value: _filters.sort,
                                  isExpanded: true,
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
                    separatorBuilder: (_, _) => const SizedBox(height: 16),
                    itemBuilder: (context, index) {
                      final meal = meals[index];
                      return MealFindCard(
                        key: ValueKey(meal.id),
                        meal: meal,
                        budget: _budget,
                        landscapePhoto: true,
                        showPriceNote: false,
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
    );
  }
}
