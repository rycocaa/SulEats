import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/material.dart';

import '../models/food.dart';
import '../services/food_service.dart';
import '../theme/app_theme.dart';
import '../theme/community_theme.dart';
import '../widgets/budget_input.dart';
import '../widgets/meal_find_card.dart';

enum MealDiet {
  noPork('No pork'),
  vegetarian('Vegetarian-friendly');

  const MealDiet(this.label);
  final String label;

  bool accepts(FoodItem food) => switch (this) {
    noPork => !food.hasPork,
    vegetarian => food.isVegetarianFriendly,
  };
}

class MealResultsArguments {
  const MealResultsArguments(
    this.budget, {
    this.dietary,
    this.onBudgetApplied,
    this.area = 'UST Area',
  });

  final int budget;
  final Set<MealDiet>? dietary;
  final ValueChanged<int>? onBudgetApplied;
  final String area;
}

enum _MealSort {
  recommended('Recommended'),
  lowestPrice('Price: low to high'),
  highestPrice('Price: high to low');

  const _MealSort(this.label);
  final String label;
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
  late Set<MealDiet> _dietary = {...?widget.search.dietary};
  _MealSort _sort = _MealSort.recommended;
  bool _loadingDiet = false;

  @override
  void initState() {
    super.initState();
    _loadDietaryPreferences();
  }

  Future<void> _loadDietaryPreferences() async {
    if (widget.search.dietary != null || Firebase.apps.isEmpty) return;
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
      _dietary = {
        if (data?['noPorkDefault'] == true) MealDiet.noPork,
        if (data?['vegDefault'] == true) MealDiet.vegetarian,
      };
    } on FirebaseException {
      // Results can still be filtered manually if preferences are unavailable.
    } finally {
      if (mounted) setState(() => _loadingDiet = false);
    }
  }

  Future<void> _openFilters() async {
    final draft = {..._dietary};
    final chosen = await showModalBottomSheet<Set<MealDiet>>(
      context: context,
      backgroundColor: CommunityTheme.background,
      builder: (context) => SafeArea(
        child: StatefulBuilder(
          builder: (context, update) => Padding(
            padding: const EdgeInsets.all(20),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                const Text(
                  'Filters',
                  style: TextStyle(fontSize: 20, fontWeight: FontWeight.w800),
                ),
                const SizedBox(height: 12),
                Wrap(
                  spacing: 8,
                  children: [
                    for (final diet in MealDiet.values)
                      FilterChip(
                        label: Text(diet.label),
                        selected: draft.contains(diet),
                        showCheckmark: false,
                        shape: const StadiumBorder(),
                        selectedColor: CommunityTheme.peach,
                        onSelected: (selected) => update(() {
                          if (selected) {
                            draft.add(diet);
                          } else {
                            draft.remove(diet);
                          }
                        }),
                      ),
                  ],
                ),
                const SizedBox(height: 16),
                FilledButton(
                  onPressed: () => Navigator.pop(context, draft),
                  child: const Text('Apply filters'),
                ),
              ],
            ),
          ),
        ),
      ),
    );
    if (mounted && chosen != null) setState(() => _dietary = chosen);
  }

  @override
  Widget build(BuildContext context) {
    final catalog = widget.catalog;
    final loading = catalog.foodsLoading || _loadingDiet;
    final error = catalog.foodError;
    final meals = catalog
        .foodsWithin(_budget)
        .where(
          (food) =>
              food.isCompleteMeal &&
              _dietary.every((diet) => diet.accepts(food)),
        )
        .toList();
    switch (_sort) {
      case _MealSort.recommended:
        break;
      case _MealSort.lowestPrice:
        meals.sort((a, b) => a.price.compareTo(b.price));
      case _MealSort.highestPrice:
        meals.sort((a, b) => b.price.compareTo(a.price));
    }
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
                        mealResults: true,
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
                              _dietary.isEmpty
                                  ? 'Filters'
                                  : 'Filters (${_dietary.length})',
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
                                child: DropdownButton<_MealSort>(
                                  value: _sort,
                                  isExpanded: true,
                                  items: [
                                    for (final sort in _MealSort.values)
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
                                      setState(() => _sort = sort);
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
                                  : _dietary.isEmpty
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
