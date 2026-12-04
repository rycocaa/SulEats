import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import '../models/food.dart';
import '../services/food_service.dart';
import '../theme/app_theme.dart';
import '../widgets/bottom_navbar.dart';

class CommunityScreen extends StatefulWidget {
  const CommunityScreen({super.key});

  @override
  State<CommunityScreen> createState() => _CommunityScreenState();
}

class _CommunityScreenState extends State<CommunityScreen> {
  String _selectedFilter = 'All';

  final _filters = const [
    'All',
    'Sulit Find',
    'Price Update',
    'Budget Tip',
  ];

  final _starterPosts = const [
    {
      'author': 'Miguel R.',
      'area': 'Dapitan',
      'tag': 'Budget Tip',
      'time': '2h ago',
      'body':
          'Go before 11:30 AM—most carinderias still have a fresh batch of sinigang soup for free refill before the lunch rush!',
    },
    {
      'author': 'Pat S.',
      'area': 'Lacson Ave',
      'tag': 'Sulit Find',
      'time': '5h ago',
      'body':
          'Half-gulay + 1 rice + free sabaw keeps lunch under ₱65 when stretching your weekly food budget.',
    },
    {
      'author': 'Jolo M.',
      'area': 'P. Noval',
      'tag': 'Price Update',
      'time': '1d ago',
      'body':
          'Aling Nena\'s Chicken Adobo + Rice is now ₱88—still includes free cold water.',
    },
  ];

  void _onNavTap(int index) {
    if (index == 2) return;
    if (index == 0) {
      Navigator.pushNamedAndRemoveUntil(context, '/home', (route) => false);
      return;
    }
    const routes = ['/home', '/nearby', '/community', '/profile'];
    Navigator.pushNamed(context, routes[index]);
  }

  String get _currentUserName {
    final user = FirebaseAuth.instance.currentUser;
    final name = user?.displayName?.trim() ?? '';
    if (name.isNotEmpty) return name;
    return user?.email?.split('@').first ?? 'Foodie';
  }

  void _showSubmitFindSheet() {
    final mealCtrl = TextEditingController();
    final eateryCtrl = TextEditingController();
    final priceCtrl = TextEditingController();
    final perkCtrl = TextEditingController(text: 'Free sabaw & water');
    final noteCtrl = TextEditingController();
    String area = 'Dapitan';
    bool hasPork = false;
    bool isVeg = false;
    bool saving = false;

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: AppTheme.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(
          top: Radius.circular(AppTheme.cardRadius),
        ),
      ),
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setModalState) => Padding(
          padding: EdgeInsets.fromLTRB(
            AppTheme.screenPadding,
            20,
            AppTheme.screenPadding,
            MediaQuery.of(ctx).viewInsets.bottom + 24,
          ),
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                const Text(
                  'Share a Sulit Find',
                  style: TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.w800,
                    color: AppTheme.textPrimary,
                  ),
                ),
                const SizedBox(height: 4),
                const Text(
                  'Your meal will appear live on the Home & Meal Builder screens.',
                  style: TextStyle(fontSize: 12.5, color: AppTheme.textSecondary),
                ),
                const SizedBox(height: 16),
                TextField(
                  controller: mealCtrl,
                  decoration: InputDecoration(
                    labelText: 'Meal name (e.g., Chicken Sisig + Rice)',
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: eateryCtrl,
                  decoration: InputDecoration(
                    labelText: 'Carinderia / Eatery name',
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                ),
                const SizedBox(height: 12),
                Row(
                  children: [
                    Expanded(
                      child: TextField(
                        controller: priceCtrl,
                        keyboardType: TextInputType.number,
                        decoration: InputDecoration(
                          labelText: 'Price (₱)',
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(12),
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: DropdownButtonFormField<String>(
                        initialValue: area,
                        decoration: InputDecoration(
                          labelText: 'Area',
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(12),
                          ),
                        ),
                        items: const [
                          'Dapitan',
                          'P. Noval',
                          'España Blvd',
                          'Lacson Ave',
                          'Nearby Area',
                        ]
                            .map((s) => DropdownMenuItem(value: s, child: Text(s)))
                            .toList(),
                        onChanged: (v) {
                          if (v != null) setModalState(() => area = v);
                        },
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: perkCtrl,
                  decoration: InputDecoration(
                    labelText: 'Sulit perk (e.g., Free sabaw, Unli gravy)',
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: noteCtrl,
                  maxLines: 2,
                  decoration: InputDecoration(
                    labelText: 'Quick review or tip (optional)',
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                ),
                const SizedBox(height: 8),
                Wrap(
                  spacing: 8,
                  children: [
                    FilterChip(
                      label: const Text('Contains pork'),
                      selected: hasPork,
                      selectedColor: AppTheme.peachBg,
                      onSelected: (v) => setModalState(() => hasPork = v),
                    ),
                    FilterChip(
                      label: const Text('Vegetarian-friendly'),
                      selected: isVeg,
                      selectedColor: AppTheme.secondaryGreen,
                      onSelected: (v) => setModalState(() => isVeg = v),
                    ),
                  ],
                ),
                const SizedBox(height: 16),
                ElevatedButton(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppTheme.primaryOrange,
                    foregroundColor: Colors.white,
                    minimumSize: const Size.fromHeight(AppTheme.buttonHeight),
                  ),
                  onPressed: saving
                      ? null
                      : () async {
                          final mealName = mealCtrl.text.trim();
                          final eatery = eateryCtrl.text.trim();
                          final price = int.tryParse(priceCtrl.text.trim());
                          if (mealName.isEmpty ||
                              eatery.isEmpty ||
                              price == null ||
                              price <= 0) {
                            ScaffoldMessenger.of(context).showSnackBar(
                              const SnackBar(
                                content: Text(
                                  'Enter meal name, eatery, and a valid price.',
                                ),
                              ),
                            );
                            return;
                          }

                          setModalState(() => saving = true);
                          try {
                            await FoodService.instance.addFoodFind(
                              name: mealName,
                              carinderiaName: eatery,
                              price: price,
                              area: area,
                              perk: perkCtrl.text.trim(),
                              hasPork: hasPork,
                              isVegetarianFriendly: isVeg,
                            );

                            await FirebaseFirestore.instance
                                .collection('community_posts')
                                .add({
                              'author': _currentUserName,
                              'area': area,
                              'tag': 'Sulit Find',
                              'body': noteCtrl.text.trim().isNotEmpty
                                  ? '${noteCtrl.text.trim()} ($mealName at $eatery — ₱$price)'
                                  : 'Spotted $mealName at $eatery for ₱$price (${perkCtrl.text.trim()})!',
                              'createdAt': FieldValue.serverTimestamp(),
                            });

                            if (ctx.mounted) Navigator.pop(ctx);
                            if (mounted) {
                              ScaffoldMessenger.of(context).showSnackBar(
                                const SnackBar(
                                  content: Text(
                                    'Sulit find posted and added to live meals!',
                                  ),
                                ),
                              );
                            }
                          } catch (e) {
                            setModalState(() => saving = false);
                            if (mounted) {
                              ScaffoldMessenger.of(context).showSnackBar(
                                SnackBar(content: Text('Failed to post: $e')),
                              );
                            }
                          }
                        },
                  child: saving
                      ? const SizedBox(
                          height: 20,
                          width: 20,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            color: Colors.white,
                          ),
                        )
                      : const Text(
                          'Post Sulit Find',
                          style: TextStyle(fontWeight: FontWeight.w700),
                        ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  void _showReportPriceSheet() {
    final foods = FoodService.instance.foods;
    if (foods.isEmpty) return;

    FoodItem selectedMeal = foods.first;
    final priceCtrl = TextEditingController(text: '${selectedMeal.price}');
    bool saving = false;

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: AppTheme.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(
          top: Radius.circular(AppTheme.cardRadius),
        ),
      ),
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setModalState) => Padding(
          padding: EdgeInsets.fromLTRB(
            AppTheme.screenPadding,
            20,
            AppTheme.screenPadding,
            MediaQuery.of(ctx).viewInsets.bottom + 24,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const Text(
                'Report a Price Update',
                style: TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.w800,
                  color: AppTheme.textPrimary,
                ),
              ),
              const SizedBox(height: 4),
              const Text(
                'Help keep SulEats prices accurate when eateries adjust rates.',
                style: TextStyle(fontSize: 12.5, color: AppTheme.textSecondary),
              ),
              const SizedBox(height: 16),
              DropdownButtonFormField<FoodItem>(
                initialValue: selectedMeal,
                isExpanded: true,
                decoration: InputDecoration(
                  labelText: 'Select meal',
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
                items: foods
                    .map(
                      (f) => DropdownMenuItem(
                        value: f,
                        child: Text(
                          '${f.name} (${f.carinderiaName}) · ₱${f.price}',
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                    )
                    .toList(),
                onChanged: (val) {
                  if (val != null) {
                    setModalState(() {
                      selectedMeal = val;
                      priceCtrl.text = '${val.price}';
                    });
                  }
                },
              ),
              const SizedBox(height: 12),
              TextField(
                controller: priceCtrl,
                keyboardType: TextInputType.number,
                decoration: InputDecoration(
                  labelText: 'Updated price (₱)',
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
              ),
              const SizedBox(height: 16),
              ElevatedButton(
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppTheme.primaryOrange,
                  foregroundColor: Colors.white,
                  minimumSize: const Size.fromHeight(AppTheme.buttonHeight),
                ),
                onPressed: saving
                    ? null
                    : () async {
                        final newPrice = int.tryParse(priceCtrl.text.trim());
                        if (newPrice == null || newPrice <= 0) {
                          ScaffoldMessenger.of(context).showSnackBar(
                            const SnackBar(
                              content: Text('Enter a valid price in pesos.'),
                            ),
                          );
                          return;
                        }
                        setModalState(() => saving = true);
                        try {
                          await FoodService.instance.reportPriceUpdate(
                            foodId: selectedMeal.id,
                            newPrice: newPrice,
                            reporterName: _currentUserName,
                          );

                          await FirebaseFirestore.instance
                              .collection('community_posts')
                              .add({
                            'author': _currentUserName,
                            'area': selectedMeal.carinderiaName,
                            'tag': 'Price Update',
                            'body':
                                'Updated ${selectedMeal.name} at ${selectedMeal.carinderiaName} from ₱${selectedMeal.price} to ₱$newPrice.',
                            'createdAt': FieldValue.serverTimestamp(),
                          });

                          if (ctx.mounted) Navigator.pop(ctx);
                          if (mounted) {
                            ScaffoldMessenger.of(context).showSnackBar(
                              const SnackBar(
                                content: Text('Price updated live in SulEats!'),
                              ),
                            );
                          }
                        } catch (e) {
                          setModalState(() => saving = false);
                          if (mounted) {
                            ScaffoldMessenger.of(context).showSnackBar(
                              SnackBar(content: Text('Update failed: $e')),
                            );
                          }
                        }
                      },
                child: saving
                    ? const SizedBox(
                        height: 20,
                        width: 20,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          color: Colors.white,
                        ),
                      )
                    : const Text(
                        'Submit Price Update',
                        style: TextStyle(fontWeight: FontWeight.w700),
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
    return Scaffold(
      backgroundColor: AppTheme.background,
      appBar: AppBar(
        title: const Text('Community'),
        actions: [
          TextButton.icon(
            onPressed: _showReportPriceSheet,
            icon: const Icon(
              Icons.price_change_outlined,
              size: 18,
              color: AppTheme.primaryOrange,
            ),
            label: const Text(
              'Price update',
              style: TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w700,
                color: AppTheme.primaryOrange,
              ),
            ),
          ),
        ],
      ),
      body: Column(
        children: [
          SizedBox(
            height: 52,
            child: ListView.separated(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(
                horizontal: AppTheme.screenPadding,
                vertical: 8,
              ),
              itemCount: _filters.length,
              separatorBuilder: (_, _) => const SizedBox(width: 8),
              itemBuilder: (_, index) {
                final tag = _filters[index];
                final isSelected = tag == _selectedFilter;
                return GestureDetector(
                  onTap: () => setState(() => _selectedFilter = tag),
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 14,
                      vertical: 7,
                    ),
                    decoration: BoxDecoration(
                      color: isSelected ? AppTheme.peachBg : AppTheme.surface,
                      borderRadius: BorderRadius.circular(20),
                      border: Border.all(
                        color: isSelected
                            ? AppTheme.primaryOrange
                            : AppTheme.border,
                      ),
                    ),
                    child: Text(
                      tag,
                      style: TextStyle(
                        fontSize: 13,
                        fontWeight:
                            isSelected ? FontWeight.w700 : FontWeight.w500,
                        color: AppTheme.textPrimary,
                      ),
                    ),
                  ),
                );
              },
            ),
          ),
          Expanded(
            child: StreamBuilder(
              stream: FirebaseFirestore.instance
                  .collection('community_posts')
                  .orderBy('createdAt', descending: true)
                  .snapshots(),
              builder: (context, snapshot) {
                final docs = snapshot.data?.docs ?? const [];
                final livePosts = docs.map((doc) {
                  final d = doc.data();
                  return {
                    'author': (d['author'] as String?) ?? 'Community Member',
                    'area': (d['area'] as String?) ?? 'Nearby',
                    'tag': (d['tag'] as String?) ?? 'Sulit Find',
                    'time': 'Just now',
                    'body': (d['body'] as String?) ?? '',
                  };
                }).toList();

                final allPosts = [...livePosts, ..._starterPosts].where((p) {
                  if (_selectedFilter == 'All') return true;
                  return p['tag'] == _selectedFilter;
                }).toList();

                return ListView.separated(
                  padding: const EdgeInsets.fromLTRB(
                    AppTheme.screenPadding,
                    10,
                    AppTheme.screenPadding,
                    90,
                  ),
                  itemCount: allPosts.length,
                  separatorBuilder: (_, _) => const SizedBox(height: 12),
                  itemBuilder: (_, index) {
                    final post = allPosts[index];
                    return _CommunityPostCard(post: post);
                  },
                );
              },
            ),
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        backgroundColor: AppTheme.primaryOrange,
        foregroundColor: Colors.white,
        onPressed: _showSubmitFindSheet,
        icon: const Icon(Icons.add),
        label: const Text(
          'Share Find',
          style: TextStyle(fontWeight: FontWeight.w700),
        ),
      ),
      bottomNavigationBar: SulEatsBottomNavBar(
        currentIndex: 2,
        onTap: _onNavTap,
      ),
    );
  }
}

class _CommunityPostCard extends StatelessWidget {
  final Map<String, String> post;

  const _CommunityPostCard({required this.post});

  @override
  Widget build(BuildContext context) {
    final tag = post['tag'] ?? 'Sulit Find';
    final isPrice = tag == 'Price Update';

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppTheme.surface,
        borderRadius: BorderRadius.circular(AppTheme.cardRadius),
        border: Border.all(color: AppTheme.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              CircleAvatar(
                radius: 16,
                backgroundColor: AppTheme.peachBg,
                child: Text(
                  (post['author'] ?? 'S')[0].toUpperCase(),
                  style: const TextStyle(
                    fontWeight: FontWeight.w800,
                    fontSize: 13,
                    color: AppTheme.primaryOrange,
                  ),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      post['author'] ?? 'Foodie',
                      style: const TextStyle(
                        fontWeight: FontWeight.w700,
                        fontSize: 13.5,
                        color: AppTheme.textPrimary,
                      ),
                    ),
                    Text(
                      '${post['area']} · ${post['time']}',
                      style: const TextStyle(
                        fontSize: 11.5,
                        color: AppTheme.textSecondary,
                      ),
                    ),
                  ],
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 4,
                ),
                decoration: BoxDecoration(
                  color:
                      isPrice ? AppTheme.peachBg : AppTheme.secondaryGreen,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Text(
                  tag,
                  style: TextStyle(
                    fontSize: 11.5,
                    fontWeight: FontWeight.w700,
                    color: isPrice
                        ? AppTheme.primaryOrange
                        : AppTheme.greenText,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Text(
            post['body'] ?? '',
            style: const TextStyle(
              fontSize: 13.5,
              height: 1.45,
              color: AppTheme.textPrimary,
            ),
          ),
        ],
      ),
    );
  }
}