import 'package:flutter/material.dart';
import '../models/food.dart';
import '../services/food_service.dart';

class MealBuilderScreen extends StatefulWidget {
  final FoodItem? selectedFood;
  final int userBudget;

  const MealBuilderScreen({
    super.key,
    this.selectedFood,
    this.userBudget = 75,
  });

  @override
  State<MealBuilderScreen> createState() => _MealBuilderScreenState();
}

class _MealBuilderScreenState extends State<MealBuilderScreen> {
  String _selectedArea = 'UST Area';
  int _navIndex = 0;

  @override
  Widget build(BuildContext context) {
    // Supports receiving FoodItem or Map {'food': FoodItem, 'budget': int} from HomeScreen
    final args = ModalRoute.of(context)?.settings.arguments;
    FoodItem? passedFood = widget.selectedFood;
    int budget = widget.userBudget;

    if (args is FoodItem) {
      passedFood = args;
    } else if (args is Map<String, dynamic>) {
      if (args['food'] is FoodItem) passedFood = args['food'] as FoodItem;
      if (args['budget'] is int) budget = args['budget'] as int;
    } else if (args is int) {
      budget = args;
    }

    // Default to Sisig with Rice from sampleSulitFinds if opened directly
    final FoodItem item = passedFood ?? FoodService.instance.foods.first;
    final int remainingBudget = (budget - item.price).clamp(0, 999999);

    return Scaffold(
      backgroundColor: const Color(0xFFFFFDF9),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(18, 12, 18, 28),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // 1. Top Header (SulEats + UST Area)
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Row(
                    children: [
                      Container(
                        padding: const EdgeInsets.all(5),
                        decoration: BoxDecoration(
                          color: const Color(0xFFFFEFE6),
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: const Icon(
                          Icons.ramen_dining,
                          color: Color(0xFFE86A24),
                          size: 20,
                        ),
                      ),
                      const SizedBox(width: 8),
                      RichText(
                        text: const TextSpan(
                          style: TextStyle(fontSize: 18, fontWeight: FontWeight.w800),
                          children: [
                            TextSpan(
                              text: 'Sul',
                              style: TextStyle(color: Color(0xFFE86A24)),
                            ),
                            TextSpan(
                              text: 'Eats',
                              style: TextStyle(color: Color(0xFF1F1F1F)),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                  DropdownButtonHideUnderline(
                    child: DropdownButton<String>(
                      value: _selectedArea,
                      icon: const Icon(Icons.keyboard_arrow_down, size: 18),
                      style: const TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w600,
                        color: Color(0xFF3A3835),
                      ),
                      items: ['UST Area', 'Dapitan', 'España', 'P. Noval', 'Lacson']
                          .map((area) => DropdownMenuItem(
                                value: area,
                                child: Row(
                                  children: [
                                    const Icon(
                                      Icons.location_on_outlined,
                                      size: 15,
                                      color: Color(0xFFE86A24),
                                    ),
                                    const SizedBox(width: 4),
                                    Text(area),
                                  ],
                                ),
                              ))
                          .toList(),
                      onChanged: (val) {
                        if (val != null) setState(() => _selectedArea = val);
                      },
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 14),

              // 2. Back Button
              GestureDetector(
                onTap: () {
                  if (Navigator.canPop(context)) Navigator.pop(context);
                },
                child: const Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(Icons.arrow_back_ios_new, size: 14, color: Color(0xFF3A3835)),
                    SizedBox(width: 6),
                    Text(
                      'Back',
                      style: TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w600,
                        color: Color(0xFF3A3835),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 14),

              // 3. Meal Hero Image (uses item.imageUrl from FoodItem)
              ClipRRect(
                borderRadius: BorderRadius.circular(18),
                child: Container(
                  height: 210,
                  width: double.infinity,
                  color: const Color(0xFFE9E2D6),
                  child: Image.network(
                    item.imageUrl,
                    fit: BoxFit.cover,
                    errorBuilder: (context, error, stackTrace) => Center(
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          const Icon(Icons.restaurant_menu, size: 42, color: Color(0xFF8C867E)),
                          const SizedBox(height: 6),
                          Text(
                            item.name,
                            style: const TextStyle(
                              color: Color(0xFF6E6A63),
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 14),

              // 4. Eatery Subtitle & Title
              Text(
                '${item.carinderiaName} · ${item.walkTime}',
                style: const TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w700,
                  color: Color(0xFFB45309),
                ),
              ),
              const SizedBox(height: 4),
              Text(
                item.name,
                style: const TextStyle(
                  fontSize: 24,
                  fontWeight: FontWeight.w800,
                  color: Color(0xFF1F1F1F),
                ),
              ),
              const SizedBox(height: 6),
              Row(
                children: [
                  const Icon(Icons.star, size: 16, color: Color(0xFFE86A24)),
                  const SizedBox(width: 5),
                  Text(
                    '${item.rating.toStringAsFixed(1)} (${item.reviewCount}) establishment rating',
                    style: const TextStyle(fontSize: 13, color: Color(0xFF4B4843)),
                  ),
                ],
              ),
              const SizedBox(height: 6),
              Text(
                item.perk == 'Free water' ? 'Free service water' : item.perk,
                style: const TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                  color: Color(0xFF225D3F),
                ),
              ),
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
                      '₱${item.price}',
                      subtitle: 'Rice already included',
                    ),
                    const SizedBox(height: 12),
                    _buildBreakdownRow(
                      item.perk == 'Free water' ? 'Service water' : item.perk,
                      'Free',
                      valueColor: const Color(0xFF225D3F),
                    ),
                    const SizedBox(height: 12),

                    // Green Budget Progress Bar
                    ClipRRect(
                      borderRadius: BorderRadius.circular(6),
                      child: LinearProgressIndicator(
                        value: budget > 0 ? (item.price / budget).clamp(0.0, 1.0) : 1.0,
                        minHeight: 6,
                        backgroundColor: const Color(0xFFE4F3EA),
                        valueColor: const AlwaysStoppedAnimation<Color>(Color(0xFF225D3F)),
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
                          '₱${item.price}',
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
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 11),
                      decoration: BoxDecoration(
                        color: const Color(0xFFE6F4EC),
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          const Text(
                            'Remaining budget',
                            style: TextStyle(
                              fontSize: 13.5,
                              fontWeight: FontWeight.w600,
                              color: Color(0xFF1F6E43),
                            ),
                          ),
                          Text(
                            '₱$remainingBudget',
                            style: const TextStyle(
                              fontSize: 14,
                              fontWeight: FontWeight.w800,
                              color: Color(0xFF1F6E43),
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 12),

                    // Reported Price Notice Box (shown when item.isReportedPrice is true)
                    if (item.isReportedPrice) ...[
                      Container(
                        width: double.infinity,
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(
                          color: const Color(0xFFFEF3E2),
                          borderRadius: BorderRadius.circular(10),
                        ),
                        child: Text(
                          'Reported price: ₱80 — Under review. The accepted price remains ₱${item.price}. Actual prices may differ.',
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
                          Navigator.pushNamed(context, '/carinderia-details');
                        },
                        style: ElevatedButton.styleFrom(
                          backgroundColor: const Color(0xFF2B2118),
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
                              style: TextStyle(fontWeight: FontWeight.w700, fontSize: 14),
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
              const SizedBox(height: 10),

              const Text(
                'Illustrative price information. Confirm with the establishment before visiting.',
                style: TextStyle(fontSize: 11.5, color: Color(0xFF8C867E)),
              ),
              const SizedBox(height: 22),

              // 6. What the Neighborhood Says Section
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  const Text(
                    'What the\nneighborhood says',
                    style: TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.w800,
                      height: 1.2,
                      color: Color(0xFF1F1F1F),
                    ),
                  ),
                  GestureDetector(
                    onTap: () => Navigator.pushNamed(context, '/submit-update'),
                    child: const Row(
                      children: [
                        Text(
                          'Write a\nreview',
                          textAlign: TextAlign.right,
                          style: TextStyle(
                            fontSize: 12.5,
                            fontWeight: FontWeight.w700,
                            color: Color(0xFFB45309),
                          ),
                        ),
                        SizedBox(width: 6),
                        Icon(Icons.arrow_forward, size: 15, color: Color(0xFFB45309)),
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 14),

              // Review Card 1 (Mika Santos)
              _buildReviewCard(
                initials: 'MS',
                name: 'Mika Santos',
                tag: 'Review · Sample community',
                eatery: item.carinderiaName,
                stars: 4,
                body:
                    'Worth the price! Generous serving and masarap yung sisig. My go-to for a quick lunch.',
                helpfulCount: 3,
              ),
              const SizedBox(height: 12),

              // Price Update Card 2 (Javi Reyes)
              _buildPriceUpdateCard(
                initials: 'JR',
                name: 'Javi Reyes',
                tag: 'Price update · Sample community',
                eatery: item.carinderiaName,
                dishName: item.name,
                acceptedPrice: '₱${item.price}',
                reportedPrice: '₱80',
                body: 'They increased the price today. Please check before you visit.',
                helpfulCount: 0,
              ),
              const SizedBox(height: 16),

              // Prototype Disclaimer Footer
              const Text(
                'SulEats interactive prototype · Illustrative establishments, photos, prices & reviews.\nNo ordering. No real authentication or GPS.',
                style: TextStyle(
                  fontSize: 11,
                  color: Color(0xFF8C867E),
                  height: 1.4,
                ),
              ),
            ],
          ),
        ),
      ),

      // 7. Bottom Navigation Bar
      bottomNavigationBar: Container(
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
      ),
    );
  }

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
        Column(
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
                style: const TextStyle(fontSize: 11.5, color: Color(0xFF8C867E)),
              ),
          ],
        ),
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

  Widget _buildReviewCard({
    required String initials,
    required String name,
    required String tag,
    required String eatery,
    required int stars,
    required String body,
    required int helpfulCount,
  }) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: const Color(0xFFEBE5DC)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              CircleAvatar(
                radius: 17,
                backgroundColor: const Color(0xFFF3E8D8),
                child: Text(
                  initials,
                  style: const TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w800,
                    color: Color(0xFF7C4A15),
                  ),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      name,
                      style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 13.5),
                    ),
                    Text(
                      tag,
                      style: const TextStyle(fontSize: 11.5, color: Color(0xFF8C867E)),
                    ),
                  ],
                ),
              ),
              const Icon(Icons.more_horiz, color: Color(0xFF8C867E)),
            ],
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              const Icon(Icons.location_on_outlined, size: 14, color: Color(0xFFB45309)),
              const SizedBox(width: 4),
              Text(
                eatery,
                style: const TextStyle(
                  fontSize: 12.5,
                  fontWeight: FontWeight.w700,
                  color: Color(0xFFB45309),
                ),
              ),
              const Icon(Icons.chevron_right, size: 16, color: Color(0xFFB45309)),
            ],
          ),
          const SizedBox(height: 6),
          Row(
            children: List.generate(
              5,
              (i) => Icon(
                i < stars ? Icons.star : Icons.star_border,
                size: 15,
                color: const Color(0xFFB45309),
              ),
            ),
          ),
          const SizedBox(height: 8),
          Text(
            body,
            style: const TextStyle(fontSize: 13, height: 1.35, color: Color(0xFF3A3835)),
          ),
          const Divider(height: 20, color: Color(0xFFEBE5DC)),
          Row(
            children: [
              const Icon(Icons.favorite_border, size: 15, color: Color(0xFF225D3F)),
              const SizedBox(width: 4),
              Text(
                'Helpful $helpfulCount',
                style: const TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                  color: Color(0xFF225D3F),
                ),
              ),
              const SizedBox(width: 16),
              const Icon(Icons.chat_bubble_outline, size: 14, color: Color(0xFF6E6A63)),
              const SizedBox(width: 4),
              const Text(
                'Comment',
                style: TextStyle(fontSize: 12, color: Color(0xFF6E6A63)),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildPriceUpdateCard({
    required String initials,
    required String name,
    required String tag,
    required String eatery,
    required String dishName,
    required String acceptedPrice,
    required String reportedPrice,
    required String body,
    required int helpfulCount,
  }) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: const Color(0xFFEBE5DC)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              CircleAvatar(
                radius: 17,
                backgroundColor: const Color(0xFFF3E8D8),
                child: Text(
                  initials,
                  style: const TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w800,
                    color: Color(0xFF7C4A15),
                  ),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      name,
                      style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 13.5),
                    ),
                    Text(
                      tag,
                      style: const TextStyle(fontSize: 11.5, color: Color(0xFF8C867E)),
                    ),
                  ],
                ),
              ),
              const Icon(Icons.more_horiz, color: Color(0xFF8C867E)),
            ],
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              const Icon(Icons.location_on_outlined, size: 14, color: Color(0xFFB45309)),
              const SizedBox(width: 4),
              Text(
                eatery,
                style: const TextStyle(
                  fontSize: 12.5,
                  fontWeight: FontWeight.w700,
                  color: Color(0xFFB45309),
                ),
              ),
              const Icon(Icons.chevron_right, size: 16, color: Color(0xFFB45309)),
            ],
          ),
          const SizedBox(height: 10),
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: const Color(0xFFFEF3E2),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  dishName,
                  style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 13.5),
                ),
                const SizedBox(height: 4),
                Text(
                  'Accepted: $acceptedPrice · Reported: $reportedPrice',
                  style: const TextStyle(fontSize: 12.5, fontWeight: FontWeight.w600),
                ),
                const SizedBox(height: 6),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(6),
                  ),
                  child: const Text(
                    'Under review',
                    style: TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.w700,
                      color: Color(0xFFB45309),
                    ),
                  ),
                ),
                const SizedBox(height: 6),
                const Text(
                  '0 independent confirmations · evidence required for approval',
                  style: TextStyle(fontSize: 11, color: Color(0xFF7C4A15)),
                ),
              ],
            ),
          ),
          const SizedBox(height: 10),
          Text(
            body,
            style: const TextStyle(fontSize: 13, height: 1.35, color: Color(0xFF3A3835)),
          ),
          const Divider(height: 20, color: Color(0xFFEBE5DC)),
          Row(
            children: [
              const Icon(Icons.favorite_border, size: 15, color: Color(0xFF225D3F)),
              const SizedBox(width: 4),
              Text(
                'Helpful $helpfulCount',
                style: const TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                  color: Color(0xFF225D3F),
                ),
              ),
              const SizedBox(width: 16),
              const Icon(Icons.chat_bubble_outline, size: 14, color: Color(0xFF6E6A63)),
              const SizedBox(width: 4),
              const Text(
                'Comment',
                style: TextStyle(fontSize: 12, color: Color(0xFF6E6A63)),
              ),
            ],
          ),
          const SizedBox(height: 10),
          const Text(
            'Confirm information',
            style: TextStyle(
              fontSize: 12.5,
              fontWeight: FontWeight.w700,
              color: Color(0xFFB45309),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildNavItem(int index, IconData icon, IconData activeIcon, String label) {
    final bool isSelected = _navIndex == index;
    return GestureDetector(
      onTap: () {
        setState(() => _navIndex = index);
        if (index == 0) Navigator.pushReplacementNamed(context, '/home');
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
              color: isSelected ? const Color(0xFFE86A24) : const Color(0xFF6E6A63),
            ),
            const SizedBox(height: 2),
            Text(
              label,
              style: TextStyle(
                fontSize: 11,
                fontWeight: isSelected ? FontWeight.w700 : FontWeight.w500,
                color: isSelected ? const Color(0xFFE86A24) : const Color(0xFF6E6A63),
              ),
            ),
          ],
        ),
      ),
    );
  }
}