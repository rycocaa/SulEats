import 'food.dart';

enum MealDiet {
  noPork('No pork'),
  vegetarian('Vegetarian-friendly'),
  noSeafood('No seafood');

  const MealDiet(this.label);
  final String label;

  bool accepts(FoodItem food) => switch (this) {
    noPork => food.hasKnownPorkStatus && !food.hasPork,
    vegetarian => food.isVegetarianFriendly,
    noSeafood => false, // The catalog has no seafood metadata.
  };
}

enum CatalogPerk {
  soup('Free soup'),
  water('Free service water'),
  riceDiscount('Extra rice discount');

  const CatalogPerk(this.label);
  final String label;

  bool matches(String value) =>
      value.trim().toLowerCase() == label.toLowerCase();
}

enum MealSort {
  recommended('Recommended'),
  lowestPrice('Price: low to high'),
  highestPrice('Price: high to low'),
  highestRated('Highest rated');

  const MealSort(this.label);
  final String label;
}

class CatalogFilters {
  const CatalogFilters({
    this.dietary = const {},
    this.perks = const {},
    this.maxMealPrice,
    this.sort = MealSort.recommended,
  });

  final Set<MealDiet> dietary;
  final Set<CatalogPerk> perks;
  final double? maxMealPrice;
  final MealSort sort;

  int get count =>
      dietary.length + perks.length + (maxMealPrice == null ? 0 : 1);

  CatalogFilters copyWith({
    Set<MealDiet>? dietary,
    Set<CatalogPerk>? perks,
    bool removeMaxPrice = false,
    MealSort? sort,
  }) => CatalogFilters(
    dietary: dietary ?? this.dietary,
    perks: perks ?? this.perks,
    maxMealPrice: removeMaxPrice ? null : maxMealPrice,
    sort: sort ?? this.sort,
  );

  bool matchesMeal(FoodItem meal, {bool matchMealPerks = true}) =>
      dietary.every((diet) => diet.accepts(meal)) &&
      (maxMealPrice == null ||
          (meal.isCompleteMeal &&
              meal.price > 0 &&
              meal.price <= maxMealPrice!)) &&
      (!matchMealPerks || perks.every((perk) => perk.matches(meal.perk)));

  bool matchesPerks(Iterable<String> available, {bool requireAny = false}) =>
    (!requireAny ||
        CatalogPerk.values.any((perk) => available.any(perk.matches))) &&
    (perks.isEmpty || perks.any((perk) => available.any(perk.matches)));
    
  List<T> order<T>(
    Iterable<T> matches, {
    required num? Function(T) price,
    required double? Function(T) rating,
  }) {
    if (sort == MealSort.recommended) return matches.toList();
    final ranked = [
      for (final (index, item) in matches.indexed)
        (
          index: index,
          item: item,
          value: sort == MealSort.highestRated ? rating(item) : price(item),
        ),
    ];
    ranked.sort((a, b) {
      final left = a.value;
      final right = b.value;
      if (left == null && right != null) return 1;
      if (right == null && left != null) return -1;
      if (left != null && right != null) {
        final comparison = sort == MealSort.lowestPrice
            ? left.compareTo(right)
            : right.compareTo(left);
        if (comparison != 0) return comparison;
      }
      return a.index.compareTo(b.index);
    });
    return [for (final entry in ranked) entry.item];
  }
}
