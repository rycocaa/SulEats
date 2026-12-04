import 'package:flutter/material.dart';
import '../models/food.dart';
import '../services/food_service.dart';
import '../theme/app_theme.dart';
import '../widgets/bottom_navbar.dart';
import '../widgets/budget_input.dart';
import 'package:firebase_auth/firebase_auth.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  int _budget = 100;

  String _selectedArea = 'UST Area';

  String _selectedFilter = 'All meals';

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
    return FoodService.instance.foods.where((meal) {
      if (_selectedFilter == 'No pork' && meal.hasPork) return false;

      if (_selectedFilter == 'Vegetarian-friendly' &&
          !meal.isVegetarianFriendly) {
        return false;
      }

      return true;
    }).toList();
  }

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

  void _showMoreFiltersSheet() {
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
          padding: const EdgeInsets.all(AppTheme.screenPadding),

          child: Column(
            mainAxisSize: MainAxisSize.min,

            crossAxisAlignment: CrossAxisAlignment.start,

            children: [
              const Text(
                'More Filters',

                style: TextStyle(
                  fontSize: 18,

                  fontWeight: FontWeight.w700,

                  color: AppTheme.textPrimary,
                ),
              ),

              const SizedBox(height: 12),

              const Text(
                'Additional dietary, perk, and distance filters can be configured here.',

                style: TextStyle(color: AppTheme.textSecondary),
              ),

              const SizedBox(height: 16),

              SizedBox(
                width: double.infinity,

                height: AppTheme.buttonHeight,

                child: ElevatedButton(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppTheme.primaryOrange,

                    foregroundColor: Colors.white,
                  ),

                  onPressed: () => Navigator.pop(context),

                  child: const Text(
                    'Apply',

                    style: TextStyle(fontWeight: FontWeight.w700),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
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

                arguments: _budget,
              ),
            ),

            const SizedBox(height: 18),

            // Two Promo Feature Cards
            Row(
              children: [
                Expanded(
                  child: _FeaturePromoCard(
                    title: 'Kainan nearby',

                    subtitle: 'Affordable places near you',

                    backgroundColor: AppTheme.cardYellow,

                    textColor: AppTheme.textPrimary,

                    imageUrl:
                        'https://images.unsplash.com/photo-1555939594-58d7cb561ad1?auto=format&fit=crop&w=600&q=80',

                    onTap: () => Navigator.pushNamed(context, '/nearby'),
                  ),
                ),

                const SizedBox(width: 12),

                Expanded(
                  child: _FeaturePromoCard(
                    title: 'Sulit perks',

                    subtitle: 'Free soup, water & more',

                    backgroundColor: AppTheme.cardRust,

                    textColor: Colors.white,

                    imageUrl:
                        'https://images.unsplash.com/photo-1547592166-23ac45744acd?auto=format&fit=crop&w=600&q=80',

                    onTap: () => Navigator.pushNamed(
                      context,

                      '/nearby',

                      arguments: 'perks',
                    ),
                  ),
                ),
              ],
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

                  isSelected: _selectedFilter == 'All meals',

                  onTap: () => setState(() => _selectedFilter = 'All meals'),
                ),

                _FilterPill(
                  label: 'No pork',

                  isSelected: _selectedFilter == 'No pork',

                  onTap: () => setState(() => _selectedFilter = 'No pork'),
                ),

                _FilterPill(
                  label: 'Vegetarian-friendly',

                  icon: Icons.eco_outlined,

                  isSelected: _selectedFilter == 'Vegetarian-friendly',

                  onTap: () =>
                      setState(() => _selectedFilter = 'Vegetarian-friendly'),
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
            ...meals.map(
              (meal) => Padding(
                padding: const EdgeInsets.only(bottom: 16),

                child: _MealFindCard(
                  meal: meal,

                  budget: _budget,

                  onTap: () => Navigator.pushNamed(
                    context,

                    '/carinderia-details',

                    arguments: meal,
                  ),
                ),
              ),
            ),

            const SizedBox(height: 10),

            const Divider(color: AppTheme.border),

            const SizedBox(height: 10),

            const Text(
              'SulEats interactive prototype · Illustrative establishments, photos, prices & reviews.\nNo ordering. No real authentication or GPS.',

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

class _FeaturePromoCard extends StatelessWidget {
  final String title;

  final String subtitle;

  final Color backgroundColor;

  final Color textColor;

  final String imageUrl;

  final VoidCallback onTap;

  const _FeaturePromoCard({
    required this.title,

    required this.subtitle,

    required this.backgroundColor,

    required this.textColor,

    required this.imageUrl,

    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,

      child: Container(
        height: 214,

        decoration: BoxDecoration(
          color: backgroundColor,

          borderRadius: BorderRadius.circular(AppTheme.cardRadius),

          boxShadow: [
            BoxShadow(
              color: Colors.black.withOpacity(0.06),

              blurRadius: 10,

              offset: const Offset(0, 4),
            ),
          ],
        ),

        clipBehavior: Clip.antiAlias,

        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,

          children: [
            SizedBox(
              height: 98,

              width: double.infinity,

              child: Image.network(
                imageUrl,

                fit: BoxFit.cover,

                errorBuilder: (_, __, ___) => Container(
                  color: Colors.black12,

                  child: const Icon(Icons.restaurant, color: Colors.white70),
                ),
              ),
            ),

            Expanded(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(14, 12, 14, 12),

                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,

                  children: [
                    Text(
                      title,

                      style: TextStyle(
                        fontSize: 15.5,

                        fontWeight: FontWeight.w800,

                        color: textColor,
                      ),
                    ),

                    const SizedBox(height: 4),

                    Text(
                      subtitle,

                      maxLines: 2,

                      overflow: TextOverflow.ellipsis,

                      style: TextStyle(
                        fontSize: 12.5,

                        height: 1.3,

                        color: textColor.withOpacity(0.88),
                      ),
                    ),

                    const Spacer(),

                    Align(
                      alignment: Alignment.bottomRight,

                      child: Icon(
                        Icons.arrow_forward,

                        size: 18,

                        color: textColor,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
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

class _MealFindCard extends StatelessWidget {
  final FoodItem meal;

  final int budget;

  final VoidCallback onTap;

  const _MealFindCard({
    required this.meal,

    required this.budget,

    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final remaining = budget - meal.price;

    final isWithinBudget = remaining >= 0;

    return GestureDetector(
      onTap: onTap,

      child: Container(
        decoration: BoxDecoration(
          color: AppTheme.surface,

          borderRadius: BorderRadius.circular(AppTheme.cardRadius),

          border: Border.all(color: AppTheme.border.withOpacity(0.75)),

          boxShadow: [
            BoxShadow(
              color: Colors.black.withOpacity(0.05),

              blurRadius: 12,

              offset: const Offset(0, 4),
            ),
          ],
        ),

        clipBehavior: Clip.antiAlias,

        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,

          children: [
            // Meal Photo + Floating Price Pill

            Stack(
              children: [
                SizedBox(
                  height: 175,

                  width: double.infinity,

                  child: Image.network(
                    meal.imageUrl,

                    fit: BoxFit.cover,

                    loadingBuilder: (context, child, progress) {
                      if (progress == null) return child;

                      return Container(
                        color: AppTheme.secondaryGreen,

                        alignment: Alignment.center,

                        child: const CircularProgressIndicator(
                          strokeWidth: 2,

                          color: AppTheme.primaryOrange,
                        ),
                      );
                    },

                    errorBuilder: (_, __, ___) => Container(
                      color: AppTheme.secondaryGreen,

                      alignment: Alignment.center,

                      child: const Icon(
                        Icons.fastfood_outlined,

                        size: 40,

                        color: AppTheme.textSecondary,
                      ),
                    ),
                  ),
                ),

                Positioned(
                  left: 12,

                  bottom: 12,

                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12,

                      vertical: 6,
                    ),

                    decoration: BoxDecoration(
                      color: Colors.white,

                      borderRadius: BorderRadius.circular(10),

                      boxShadow: [
                        BoxShadow(
                          color: Colors.black.withOpacity(0.15),

                          blurRadius: 6,

                          offset: const Offset(0, 2),
                        ),
                      ],
                    ),

                    child: Text(
                      '₱${meal.price}',

                      style: const TextStyle(
                        fontSize: 16,

                        fontWeight: FontWeight.w800,

                        color: AppTheme.textPrimary,
                      ),
                    ),
                  ),
                ),
              ],
            ),

            // Card Details
            Padding(
              padding: const EdgeInsets.all(16),

              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,

                children: [
                  Text(
                    meal.name,

                    style: const TextStyle(
                      fontSize: 16.5,

                      fontWeight: FontWeight.w800,

                      color: AppTheme.textPrimary,
                    ),
                  ),

                  const SizedBox(height: 3),

                  Text(
                    meal.carinderiaName,

                    style: const TextStyle(
                      fontSize: 13.5,

                      color: AppTheme.textSecondary,
                    ),
                  ),

                  const SizedBox(height: 10),

                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,

                    children: [
                      Row(
                        children: [
                          const Icon(
                            Icons.star,

                            size: 16,

                            color: AppTheme.primaryOrange,
                          ),

                          const SizedBox(width: 4),

                          Text(
                            '${meal.rating.toStringAsFixed(1)} (${meal.reviewCount})',

                            style: const TextStyle(
                              fontSize: 13,

                              fontWeight: FontWeight.w600,

                              color: AppTheme.textPrimary,
                            ),
                          ),
                        ],
                      ),

                      Row(
                        children: [
                          const Icon(
                            Icons.access_time,

                            size: 15,

                            color: AppTheme.textSecondary,
                          ),

                          const SizedBox(width: 4),

                          Text(
                            meal.walkTime,

                            style: const TextStyle(
                              fontSize: 13,

                              color: AppTheme.textSecondary,
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),

                  const Padding(
                    padding: EdgeInsets.symmetric(vertical: 10),

                    child: Divider(height: 1, color: AppTheme.border),
                  ),

                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,

                    children: [
                      Row(
                        children: [
                          const Icon(
                            Icons.water_drop_outlined,

                            size: 16,

                            color: AppTheme.greenText,
                          ),

                          const SizedBox(width: 5),

                          Text(
                            meal.perk,

                            style: const TextStyle(
                              fontSize: 13,

                              fontWeight: FontWeight.w500,

                              color: AppTheme.greenText,
                            ),
                          ),
                        ],
                      ),

                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 10,

                          vertical: 5,
                        ),

                        decoration: BoxDecoration(
                          color: isWithinBudget
                              ? AppTheme.secondaryGreen
                              : const Color(0xFFFDEAEA),

                          borderRadius: BorderRadius.circular(8),
                        ),

                        child: Text(
                          isWithinBudget
                              ? '₱$remaining left'
                              : '₱${remaining.abs()} over',

                          style: TextStyle(
                            fontSize: 12.5,

                            fontWeight: FontWeight.w700,

                            color: isWithinBudget
                                ? AppTheme.greenText
                                : const Color(0xFFB3261E),
                          ),
                        ),
                      ),
                    ],
                  ),

                  const SizedBox(height: 10),

                  Row(
                    children: [
                      Icon(
                        meal.isReportedPrice ? Icons.info_outline : Icons.check,

                        size: 14,

                        color: meal.isReportedPrice
                            ? AppTheme.primaryOrange
                            : AppTheme.textSecondary,
                      ),

                      const SizedBox(width: 5),

                      Text(
                        meal.statusNote,

                        style: TextStyle(
                          fontSize: 12,

                          color: meal.isReportedPrice
                              ? AppTheme.primaryOrange
                              : AppTheme.textSecondary,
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
