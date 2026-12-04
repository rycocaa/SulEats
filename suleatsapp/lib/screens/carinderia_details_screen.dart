import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import '../models/carinderia.dart';
import '../models/food.dart';
import '../services/food_service.dart';
import '../theme/app_theme.dart';

class CarinderiaDetailsScreen extends StatefulWidget {
  final Carinderia? carinderia;
  final FoodItem? initialMeal;

  const CarinderiaDetailsScreen({
    super.key,
    this.carinderia,
    this.initialMeal,
  });

  @override
  State<CarinderiaDetailsScreen> createState() =>
      _CarinderiaDetailsScreenState();
}

class _CarinderiaDetailsScreenState extends State<CarinderiaDetailsScreen> {
  int _selectedTab = 0; // 0: Menu, 1: Reviews, 2: Updates

  @override
  void initState() {
    super.initState();
    FoodService.instance.addListener(_onDataChanged);
  }

  @override
  void dispose() {
    FoodService.instance.removeListener(_onDataChanged);
    super.dispose();
  }

  void _onDataChanged() {
    if (mounted) setState(() {});
  }

  String get _currentUserName {
    final user = FirebaseAuth.instance.currentUser;
    final name = user?.displayName?.trim() ?? '';
    if (name.isNotEmpty) return name;
    return user?.email?.split('@').first ?? 'Student';
  }

  Carinderia? _resolveCarinderia(dynamic routeArgs) {
    if (widget.carinderia != null) return widget.carinderia;
    if (routeArgs is Carinderia) return routeArgs;

    final meal =
        widget.initialMeal ?? (routeArgs is FoodItem ? routeArgs : null);
    if (meal != null) {
      final target = meal.carinderiaName.trim().toLowerCase();
      for (final c in FoodService.instance.carinderias) {
        if (c.name.trim().toLowerCase() == target) return c;
      }
    }
    return null;
  }

  List<FoodItem> _mealsForEatery(String eateryName, Carinderia? carinderia) {
    final target = eateryName.trim().toLowerCase();
    final liveMatches = FoodService.instance.foods
        .where((f) => f.carinderiaName.trim().toLowerCase() == target)
        .toList();

    if (liveMatches.isNotEmpty) return liveMatches;
    if (carinderia != null && carinderia.meals.isNotEmpty) {
      return carinderia.meals;
    }
    if (widget.initialMeal != null) return [widget.initialMeal!];
    return const [];
  }

  Future<void> _confirmMealPrice(FoodItem meal) async {
    try {
      await FirebaseFirestore.instance.collection('foods').doc(meal.id).update({
        'isReportedPrice': false,
        'statusNote': 'Confirmed ₱${meal.price} by $_currentUserName',
      });
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Confirmed ₱${meal.price} for ${meal.name}!')),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Could not confirm price: $e')),
        );
      }
    }
  }

  void _showPriceReportDialog(FoodItem meal) {
    final priceCtrl = TextEditingController(text: '${meal.price}');
    bool saving = false;

    showDialog<void>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDialogState) => AlertDialog(
          backgroundColor: AppTheme.surface,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(18),
          ),
          title: const Text(
            'Update Price',
            style: TextStyle(fontWeight: FontWeight.w800),
          ),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                '${meal.name} at ${meal.carinderiaName}',
                style: const TextStyle(
                  fontSize: 13.5,
                  color: AppTheme.textSecondary,
                ),
              ),
              const SizedBox(height: 14),
              TextField(
                controller: priceCtrl,
                keyboardType: TextInputType.number,
                autofocus: true,
                decoration: InputDecoration(
                  labelText: 'New price (₱)',
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: saving ? null : () => Navigator.pop(ctx),
              child: const Text('Cancel'),
            ),
            ElevatedButton(
              style: ElevatedButton.styleFrom(
                backgroundColor: AppTheme.primaryOrange,
                foregroundColor: Colors.white,
              ),
              onPressed: saving
                  ? null
                  : () async {
                      final newPrice = int.tryParse(priceCtrl.text.trim());
                      if (newPrice == null || newPrice <= 0) return;

                      setDialogState(() => saving = true);
                      try {
                        await FoodService.instance.reportPriceUpdate(
                          foodId: meal.id,
                          newPrice: newPrice,
                          reporterName: _currentUserName,
                        );
                        await FirebaseFirestore.instance
                            .collection('community_posts')
                            .add({
                          'author': _currentUserName,
                          'area': meal.carinderiaName,
                          'tag': 'Price Update',
                          'body':
                              'Updated ${meal.name} at ${meal.carinderiaName} from ₱${meal.price} to ₱$newPrice.',
                          'createdAt': FieldValue.serverTimestamp(),
                        });
                        if (ctx.mounted) Navigator.pop(ctx);
                        if (mounted) {
                          ScaffoldMessenger.of(context).showSnackBar(
                            const SnackBar(
                              content: Text('Price updated live!'),
                            ),
                          );
                        }
                      } catch (e) {
                        setDialogState(() => saving = false);
                      }
                    },
              child: const Text('Save'),
            ),
          ],
        ),
      ),
    );
  }

  void _showReviewDialog(String eateryName) {
    final noteCtrl = TextEditingController();
    bool saving = false;

    showDialog<void>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDialogState) => AlertDialog(
          backgroundColor: AppTheme.surface,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(18),
          ),
          title: Text(
            'Write a review for $eateryName',
            style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 17),
          ),
          content: TextField(
            controller: noteCtrl,
            maxLines: 3,
            autofocus: true,
            decoration: InputDecoration(
              hintText: 'Share serving size, best time to go, or perks...',
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
              ),
            ),
          ),
          actions: [
            TextButton(
              onPressed: saving ? null : () => Navigator.pop(ctx),
              child: const Text('Cancel'),
            ),
            ElevatedButton(
              style: ElevatedButton.styleFrom(
                backgroundColor: AppTheme.primaryOrange,
                foregroundColor: Colors.white,
              ),
              onPressed: saving
                  ? null
                  : () async {
                      final text = noteCtrl.text.trim();
                      if (text.isEmpty) return;

                      setDialogState(() => saving = true);
                      try {
                        await FirebaseFirestore.instance
                            .collection('community_posts')
                            .add({
                          'author': _currentUserName,
                          'area': eateryName,
                          'tag': 'Sulit Find',
                          'body': text,
                          'createdAt': FieldValue.serverTimestamp(),
                        });
                        if (ctx.mounted) Navigator.pop(ctx);
                        if (mounted) {
                          ScaffoldMessenger.of(context).showSnackBar(
                            const SnackBar(
                              content: Text('Review posted!'),
                            ),
                          );
                        }
                      } catch (e) {
                        setDialogState(() => saving = false);
                      }
                    },
              child: const Text('Post Review'),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildTabButton(String label, int index) {
    final isSelected = _selectedTab == index;
    return Expanded(
      child: GestureDetector(
        onTap: () => setState(() => _selectedTab = index),
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: 10),
          decoration: BoxDecoration(
            border: Border(
              bottom: BorderSide(
                color: isSelected ? AppTheme.primaryOrange : AppTheme.border,
                width: isSelected ? 2.5 : 1,
              ),
            ),
          ),
          alignment: Alignment.center,
          child: Text(
            label,
            style: TextStyle(
              fontSize: 13.5,
              fontWeight: isSelected ? FontWeight.w800 : FontWeight.w500,
              color: isSelected
                  ? AppTheme.primaryOrange
                  : AppTheme.textSecondary,
            ),
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final routeArgs = ModalRoute.of(context)?.settings.arguments;
    final passedMeal =
        widget.initialMeal ?? (routeArgs is FoodItem ? routeArgs : null);
    final carinderia = _resolveCarinderia(routeArgs);

    final eateryName =
        carinderia?.name ?? passedMeal?.carinderiaName ?? 'Eatery Details';
    final menuMeals = _mealsForEatery(eateryName, carinderia);

    final walkText = carinderia != null
        ? '${carinderia.walkingMinutes} min walk'
        : (passedMeal?.walkTime ?? '4 min walk');
    final rating = carinderia?.rating ?? passedMeal?.rating ?? 4.6;
    final reviewCount =
        carinderia?.reviewCount ?? passedMeal?.reviewCount ?? 15;
    final startingPrice = carinderia?.startingPrice.toStringAsFixed(0) ??
        (menuMeals.isNotEmpty ? '${menuMeals.first.price}' : '65');

    final perks = carinderia != null && carinderia.perks.isNotEmpty
        ? carinderia.perks
        : <String>[
            if (passedMeal != null && passedMeal.perk.isNotEmpty)
              passedMeal.perk
            else
              'Free service water',
          ];

    return Scaffold(
      backgroundColor: AppTheme.background,
      appBar: AppBar(
        title: const Text('Eatery details'),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(
          AppTheme.screenPadding,
          12,
          AppTheme.screenPadding,
          32,
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Eatery details · $walkText',
              style: const TextStyle(
                fontSize: 12.5,
                color: AppTheme.textSecondary,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              eateryName,
              style: const TextStyle(
                fontSize: 26,
                fontWeight: FontWeight.w800,
                color: AppTheme.textPrimary,
                letterSpacing: -0.4,
              ),
            ),
            const SizedBox(height: 6),
            Row(
              children: [
                const Icon(Icons.star, size: 16, color: AppTheme.primaryOrange),
                const SizedBox(width: 4),
                Text(
                  '${rating.toStringAsFixed(1)} ($reviewCount) · From ₱$startingPrice',
                  style: const TextStyle(
                    fontSize: 13.5,
                    fontWeight: FontWeight.w600,
                    color: AppTheme.textPrimary,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 10),
            Wrap(
              spacing: 8,
              runSpacing: 6,
              children: perks
                  .map(
                    (perk) => Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 4,
                      ),
                      decoration: BoxDecoration(
                        color: AppTheme.secondaryGreen,
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Text(
                        perk,
                        style: const TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w700,
                          color: AppTheme.greenText,
                        ),
                      ),
                    ),
                  )
                  .toList(),
            ),
            const SizedBox(height: 16),

            // Get Directions / Meal Builder Button
            SizedBox(
              width: double.infinity,
              height: AppTheme.buttonHeight,
              child: ElevatedButton.icon(
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppTheme.textPrimary,
                  foregroundColor: Colors.white,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
                onPressed: () {
                  final budget =
                      menuMeals.isNotEmpty ? menuMeals.first.price + 15 : 100;
                  Navigator.pushNamed(
                    context,
                    '/meal-builder',
                    arguments: budget,
                  );
                },
                icon: const Icon(Icons.calculate_outlined, size: 19),
                label: const Text(
                  'Build meal combo with this budget',
                  style: TextStyle(fontWeight: FontWeight.w700),
                ),
              ),
            ),
            const SizedBox(height: 18),

            // 3-Tab Switcher: Menu | Reviews | Updates
            Row(
              children: [
                _buildTabButton('Menu', 0),
                _buildTabButton('Reviews', 1),
                _buildTabButton('Updates', 2),
              ],
            ),
            const SizedBox(height: 18),

            if (_selectedTab == 0) ...[
              const Text(
                'Complete meals',
                style: TextStyle(
                  fontSize: 17,
                  fontWeight: FontWeight.w800,
                  color: AppTheme.textPrimary,
                ),
              ),
              const SizedBox(height: 12),
              ...menuMeals.map(
                (meal) => Container(
                  margin: const EdgeInsets.only(bottom: 12),
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                    color: AppTheme.surface,
                    borderRadius: BorderRadius.circular(AppTheme.cardRadius),
                    border: Border.all(color: AppTheme.border),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Expanded(
                            child: Text(
                              meal.name,
                              style: const TextStyle(
                                fontSize: 15.5,
                                fontWeight: FontWeight.w800,
                                color: AppTheme.textPrimary,
                              ),
                            ),
                          ),
                          Text(
                            '₱${meal.price}',
                            style: const TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.w800,
                              color: AppTheme.primaryOrange,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 4),
                      Text(
                        'Includes rice · ${meal.statusNote}',
                        style: const TextStyle(
                          fontSize: 12,
                          color: AppTheme.textSecondary,
                        ),
                      ),
                      const SizedBox(height: 10),
                      Row(
                        children: [
                          InkWell(
                            onTap: () => _confirmMealPrice(meal),
                            child: const Text(
                              'Confirm price',
                              style: TextStyle(
                                fontSize: 12.5,
                                fontWeight: FontWeight.w700,
                                color: AppTheme.greenText,
                              ),
                            ),
                          ),
                          const SizedBox(width: 16),
                          InkWell(
                            onTap: () => _showPriceReportDialog(meal),
                            child: const Text(
                              'Update price',
                              style: TextStyle(
                                fontSize: 12.5,
                                fontWeight: FontWeight.w700,
                                color: AppTheme.primaryOrange,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
            ] else if (_selectedTab == 1) ...[
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    'Community reviews · ${rating.toStringAsFixed(1)} ($reviewCount)',
                    style: const TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w800,
                      color: AppTheme.textPrimary,
                    ),
                  ),
                  TextButton(
                    onPressed: () => _showReviewDialog(eateryName),
                    child: const Text(
                      'Write a review',
                      style: TextStyle(
                        fontWeight: FontWeight.w700,
                        color: AppTheme.primaryOrange,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              StreamBuilder(
                stream: FirebaseFirestore.instance
                    .collection('community_posts')
                    .where('area', isEqualTo: eateryName)
                    .snapshots(),
                builder: (context, snapshot) {
                  final docs = snapshot.data?.docs ?? const [];
                  if (docs.isEmpty) {
                    return Container(
                      padding: const EdgeInsets.all(16),
                      decoration: BoxDecoration(
                        color: AppTheme.surface,
                        borderRadius:
                            BorderRadius.circular(AppTheme.cardRadius),
                        border: Border.all(color: AppTheme.border),
                      ),
                      child: const Text(
                        'Generous serving for the price and free soup refills before noon. Tap "Write a review" to add your feedback!',
                        style: TextStyle(
                          fontSize: 13.5,
                          height: 1.45,
                          color: AppTheme.textPrimary,
                        ),
                      ),
                    );
                  }
                  return Column(
                    children: docs.map((doc) {
                      final d = doc.data();
                      return Container(
                        width: double.infinity,
                        margin: const EdgeInsets.only(bottom: 10),
                        padding: const EdgeInsets.all(14),
                        decoration: BoxDecoration(
                          color: AppTheme.surface,
                          borderRadius:
                              BorderRadius.circular(AppTheme.cardRadius),
                          border: Border.all(color: AppTheme.border),
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              (d['author'] as String?) ?? 'Student',
                              style: const TextStyle(
                                fontWeight: FontWeight.w700,
                                fontSize: 13,
                              ),
                            ),
                            const SizedBox(height: 6),
                            Text(
                              (d['body'] as String?) ?? '',
                              style: const TextStyle(fontSize: 13.5),
                            ),
                          ],
                        ),
                      );
                    }).toList(),
                  );
                },
              ),
            ] else ...[
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  const Text(
                    'Menu & price updates',
                    style: TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w800,
                      color: AppTheme.textPrimary,
                    ),
                  ),
                  if (menuMeals.isNotEmpty)
                    TextButton(
                      onPressed: () => _showPriceReportDialog(menuMeals.first),
                      child: const Text(
                        'Update a price',
                        style: TextStyle(
                          fontWeight: FontWeight.w700,
                          color: AppTheme.primaryOrange,
                        ),
                      ),
                    ),
                ],
              ),
              const SizedBox(height: 8),
              ...menuMeals.map(
                (meal) => Container(
                  width: double.infinity,
                  margin: const EdgeInsets.only(bottom: 10),
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                    color: AppTheme.surface,
                    borderRadius: BorderRadius.circular(AppTheme.cardRadius),
                    border: Border.all(color: AppTheme.border),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        meal.name,
                        style: const TextStyle(
                          fontWeight: FontWeight.w800,
                          fontSize: 14.5,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        'Accepted: ₱${meal.price} · ${meal.statusNote}',
                        style: const TextStyle(
                          fontSize: 12.5,
                          color: AppTheme.textSecondary,
                        ),
                      ),
                      const SizedBox(height: 10),
                      OutlinedButton(
                        onPressed: () => _confirmMealPrice(meal),
                        child: const Text('Confirm information'),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}