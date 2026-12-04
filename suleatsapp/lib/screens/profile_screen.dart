import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import '../services/auth_service.dart';
import '../services/food_service.dart';
import '../services/price_update_service.dart';
import '../theme/app_theme.dart';
import '../widgets/bottom_navbar.dart';

class ProfileScreen extends StatefulWidget {
  const ProfileScreen({super.key});

  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen> {
  late final _canVerifyPrices = PriceUpdateService.instance.isAdmin();
  String _defaultArea = 'UST Area';
  int _defaultBudget = 85;
  bool _noPorkDefault = false;
  bool _vegDefault = false;
  bool _loadingPrefs = true;

  @override
  void initState() {
    super.initState();
    _loadUserPreferences();
  }

  Future<void> _loadUserPreferences() async {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) {
      setState(() => _loadingPrefs = false);
      return;
    }
    try {
      final doc = await FirebaseFirestore.instance
          .collection('users')
          .doc(user.uid)
          .get();
      final data = doc.data();
      if (data != null && mounted) {
        setState(() {
          _defaultArea = (data['defaultArea'] as String?) ?? _defaultArea;
          _defaultBudget =
              (data['defaultBudget'] as num?)?.toInt() ?? _defaultBudget;
          _noPorkDefault = (data['noPorkDefault'] as bool?) ?? false;
          _vegDefault = (data['vegDefault'] as bool?) ?? false;
        });
      }
    } catch (_) {
      // Keep defaults if offline or doc not yet created
    } finally {
      if (mounted) setState(() => _loadingPrefs = false);
    }
  }

  Future<void> _savePreference(String key, dynamic value) async {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) return;
    try {
      await FirebaseFirestore.instance.collection('users').doc(user.uid).set(
        {key: value},
        SetOptions(merge: true),
      );
    } catch (_) {}
  }

  void _onNavTap(int index) {
    if (index == 3) return;
    if (index == 0) {
      Navigator.popUntil(
        context,
        (route) => route.isFirst || route.settings.name == '/home',
      );
      return;
    }
    const routes = ['/home', '/nearby', '/community', '/profile'];
    Navigator.pushNamed(context, routes[index]);
  }

  String _initials(String name) {
    final parts = name.trim().split(RegExp(r'\s+'));
    if (parts.isEmpty || parts.first.isEmpty) return 'SE';
    if (parts.length == 1) return parts.first[0].toUpperCase();
    return (parts.first[0] + parts.last[0]).toUpperCase();
  }

  Future<void> _editDisplayName(User user) async {
    final controller = TextEditingController(text: user.displayName ?? '');
    final newName = await showDialog<String>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: AppTheme.surface,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
        title: const Text(
          'Edit Name',
          style: TextStyle(fontWeight: FontWeight.w800),
        ),
        content: TextField(
          controller: controller,
          autofocus: true,
          textCapitalization: TextCapitalization.words,
          decoration: InputDecoration(
            labelText: 'Display name',
            border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: AppTheme.primaryOrange,
              foregroundColor: Colors.white,
            ),
            onPressed: () => Navigator.pop(ctx, controller.text.trim()),
            child: const Text('Save'),
          ),
        ],
      ),
    );

    if (newName != null && newName.isNotEmpty) {
      await user.updateDisplayName(newName);
      await user.reload();
      await FirebaseFirestore.instance.collection('users').doc(user.uid).set(
        {'name': newName},
        SetOptions(merge: true),
      );
      if (mounted) {
        setState(() {});
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Name updated to $newName')),
        );
      }
    }
  }

  Future<void> _sendPasswordReset(String email) async {
    try {
      await AuthService.instance.sendPasswordReset(email);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Password reset link sent to $email')),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(AuthService.message(e))),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final user = FirebaseAuth.instance.currentUser;
    final displayName = (user?.displayName?.trim().isNotEmpty ?? false)
        ? user!.displayName!
        : (user?.email?.split('@').first ?? 'SulEats Student');
    final email = user?.email ?? 'No email';

    return Scaffold(
      backgroundColor: AppTheme.background,
      appBar: AppBar(
        title: const Text('Profile'),
        actions: [
          if (user != null)
            IconButton(
              tooltip: 'Edit name',
              icon: const Icon(Icons.edit_outlined),
              onPressed: () => _editDisplayName(user),
            ),
        ],
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(
          AppTheme.screenPadding,
          16,
          AppTheme.screenPadding,
          28,
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // 1. Profile Header Card
            Container(
              padding: const EdgeInsets.all(22),
              decoration: BoxDecoration(
                color: AppTheme.surface,
                borderRadius: BorderRadius.circular(AppTheme.cardRadius),
                border: Border.all(color: AppTheme.border),
              ),
              child: Column(
                children: [
                  CircleAvatar(
                    radius: 38,
                    backgroundColor: AppTheme.peachBg,
                    child: Text(
                      _initials(displayName),
                      style: const TextStyle(
                        fontSize: 24,
                        fontWeight: FontWeight.w800,
                        color: AppTheme.primaryOrange,
                      ),
                    ),
                  ),
                  const SizedBox(height: 12),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Flexible(
                        child: Text(
                          displayName,
                          style: const TextStyle(
                            fontSize: 20,
                            fontWeight: FontWeight.w800,
                            color: AppTheme.textPrimary,
                          ),
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                      if (user != null) ...[
                        const SizedBox(width: 6),
                        GestureDetector(
                          onTap: () => _editDisplayName(user),
                          child: const Icon(
                            Icons.edit,
                            size: 16,
                            color: AppTheme.primaryOrange,
                          ),
                        ),
                      ],
                    ],
                  ),
                  const SizedBox(height: 4),
                  Text(
                    email,
                    style: const TextStyle(
                      fontSize: 13.5,
                      color: AppTheme.textSecondary,
                    ),
                  ),
                  const SizedBox(height: 12),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 5,
                    ),
                    decoration: BoxDecoration(
                      color: AppTheme.secondaryGreen,
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: const Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(
                          Icons.restaurant_menu,
                          size: 14,
                          color: AppTheme.greenText,
                        ),
                        SizedBox(width: 6),
                        Text(
                          'SulEats Foodie',
                          style: TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w700,
                            color: AppTheme.greenText,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 16),

            // 2. Quick Stats Row
            Row(
              children: [
                Expanded(
                  child: _StatCard(
                    value: '${FoodService.instance.foods.length}',
                    label: 'Sulit meals',
                    icon: Icons.ramen_dining_outlined,
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: _StatCard(
                    value: '${FoodService.instance.carinderias.length}',
                    label: 'Eateries',
                    icon: Icons.storefront_outlined,
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: _StatCard(
                    value: '₱$_defaultBudget',
                    label: 'Target budget',
                    icon: Icons.savings_outlined,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 22),

            // 3. Meal & Campus Preferences
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                const Text(
                  'Meal & Campus Preferences',
                  style: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w800,
                    color: AppTheme.textPrimary,
                  ),
                ),
                if (_loadingPrefs)
                  const SizedBox(
                    width: 14,
                    height: 14,
                    child: CircularProgressIndicator(
                      strokeWidth: 2,
                      color: AppTheme.primaryOrange,
                    ),
                  ),
              ],
            ),
            const SizedBox(height: 10),
            Container(
              decoration: BoxDecoration(
                color: AppTheme.surface,
                borderRadius: BorderRadius.circular(AppTheme.cardRadius),
                border: Border.all(color: AppTheme.border),
              ),
              child: Column(
                children: [
                  ListTile(
                    leading: const Icon(
                      Icons.location_on_outlined,
                      color: AppTheme.primaryOrange,
                    ),
                    title: const Text(
                      'Default campus area',
                      style: TextStyle(fontWeight: FontWeight.w600, fontSize: 14),
                    ),
                    trailing: DropdownButtonHideUnderline(
                      child: DropdownButton<String>(
                        value: _defaultArea,
                        style: const TextStyle(
                          fontSize: 13.5,
                          fontWeight: FontWeight.w700,
                          color: AppTheme.textPrimary,
                        ),
                        items: const [
                          'UST Area',
                          'Dapitan',
                          'P. Noval',
                          'España Blvd',
                          'Lacson Ave',
                        ]
                            .map((a) => DropdownMenuItem(value: a, child: Text(a)))
                            .toList(),
                        onChanged: (val) {
                          if (val != null) {
                            setState(() => _defaultArea = val);
                            _savePreference('defaultArea', val);
                          }
                        },
                      ),
                    ),
                  ),
                  const Divider(height: 1, color: AppTheme.border),
                  ListTile(
                    leading: const Icon(
                      Icons.payments_outlined,
                      color: AppTheme.greenText,
                    ),
                    title: const Text(
                      'Typical meal budget',
                      style: TextStyle(fontWeight: FontWeight.w600, fontSize: 14),
                    ),
                    trailing: DropdownButtonHideUnderline(
                      child: DropdownButton<int>(
                        value: _defaultBudget,
                        style: const TextStyle(
                          fontSize: 13.5,
                          fontWeight: FontWeight.w700,
                          color: AppTheme.textPrimary,
                        ),
                        items: const [60, 75, 85, 100, 120, 150]
                            .map((b) => DropdownMenuItem(
                                  value: b,
                                  child: Text('₱$b'),
                                ))
                            .toList(),
                        onChanged: (val) {
                          if (val != null) {
                            setState(() => _defaultBudget = val);
                            _savePreference('defaultBudget', val);
                          }
                        },
                      ),
                    ),
                  ),
                  const Divider(height: 1, color: AppTheme.border),
                  SwitchListTile(
                    secondary: const Icon(
                      Icons.no_meals_outlined,
                      color: AppTheme.textSecondary,
                    ),
                    title: const Text(
                      'Prefer no-pork meals',
                      style: TextStyle(fontWeight: FontWeight.w600, fontSize: 14),
                    ),
                    activeColor: AppTheme.primaryOrange,
                    value: _noPorkDefault,
                    onChanged: (v) {
                      setState(() => _noPorkDefault = v);
                      _savePreference('noPorkDefault', v);
                    },
                  ),
                  const Divider(height: 1, color: AppTheme.border),
                  SwitchListTile(
                    secondary: const Icon(
                      Icons.eco_outlined,
                      color: AppTheme.greenText,
                    ),
                    title: const Text(
                      'Vegetarian-friendly priority',
                      style: TextStyle(fontWeight: FontWeight.w600, fontSize: 14),
                    ),
                    activeColor: AppTheme.primaryOrange,
                    value: _vegDefault,
                    onChanged: (v) {
                      setState(() => _vegDefault = v);
                      _savePreference('vegDefault', v);
                    },
                  ),
                ],
              ),
            ),
            const SizedBox(height: 22),

            // 4. Account & Quick Actions
            const Text(
              'Account & Actions',
              style: TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.w800,
                color: AppTheme.textPrimary,
              ),
            ),
            const SizedBox(height: 10),
            Container(
              decoration: BoxDecoration(
                color: AppTheme.surface,
                borderRadius: BorderRadius.circular(AppTheme.cardRadius),
                border: Border.all(color: AppTheme.border),
              ),
              child: Column(
                children: [
                  ListTile(
                    leading: const Icon(
                      Icons.lock_reset_outlined,
                      color: AppTheme.textPrimary,
                    ),
                    title: const Text(
                      'Reset password',
                      style: TextStyle(fontWeight: FontWeight.w600, fontSize: 14),
                    ),
                    subtitle: const Text(
                      'Send a password reset link to your email',
                      style: TextStyle(fontSize: 12),
                    ),
                    trailing: const Icon(Icons.chevron_right),
                    onTap: user?.email != null
                        ? () => _sendPasswordReset(user!.email!)
                        : null,
                  ),
                  const Divider(height: 1, color: AppTheme.border),
                  ListTile(
                    leading: const Icon(
                      Icons.calculate_outlined,
                      color: AppTheme.primaryOrange,
                    ),
                    title: const Text(
                      'Open Meal Builder',
                      style: TextStyle(fontWeight: FontWeight.w600, fontSize: 14),
                    ),
                    subtitle: Text(
                      'Find meal combos within ₱$_defaultBudget',
                      style: const TextStyle(fontSize: 12),
                    ),
                    trailing: const Icon(Icons.chevron_right),
                    onTap: () => Navigator.pushNamed(
                      context,
                      '/meal-builder',
                      arguments: _defaultBudget,
                    ),
                  ),
                  const Divider(height: 1, color: AppTheme.border),
                  ListTile(
                    leading: const Icon(Icons.price_change_outlined, color: AppTheme.primaryOrange),
                    title: const Text('My price updates'),
                    trailing: const Icon(Icons.chevron_right),
                    onTap: () => Navigator.pushNamed(context, '/my-price-updates'),
                  ),
                  FutureBuilder<bool>(
                    future: _canVerifyPrices,
                    builder: (context, snapshot) => snapshot.data == true ? ListTile(
                      leading: const Icon(Icons.fact_check_outlined, color: AppTheme.primaryOrange),
                      title: const Text('Price verification'),
                      trailing: const Icon(Icons.chevron_right),
                      onTap: () => Navigator.pushNamed(context, '/price-verification'),
                    ) : const SizedBox.shrink(),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 24),

            // 5. Log Out Button
            OutlinedButton.icon(
              onPressed: () async {
                await AuthService.instance.signOut();
                if (context.mounted) {
                  Navigator.of(context).popUntil((r) => r.isFirst);
                }
              },
              icon: const Icon(Icons.logout),
              label: const Text(
                'Log out',
                style: TextStyle(fontWeight: FontWeight.w700),
              ),
              style: OutlinedButton.styleFrom(
                minimumSize: const Size.fromHeight(AppTheme.buttonHeight),
                foregroundColor: AppTheme.cardRust,
                side: const BorderSide(color: AppTheme.cardRust),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(14),
                ),
              ),
            ),
          ],
        ),
      ),
      bottomNavigationBar: SulEatsBottomNavBar(
        currentIndex: 3,
        onTap: _onNavTap,
      ),
    );
  }
}

class _StatCard extends StatelessWidget {
  final String value;
  final String label;
  final IconData icon;

  const _StatCard({
    required this.value,
    required this.label,
    required this.icon,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 10),
      decoration: BoxDecoration(
        color: AppTheme.surface,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppTheme.border),
      ),
      child: Column(
        children: [
          Icon(icon, size: 18, color: AppTheme.primaryOrange),
          const SizedBox(height: 6),
          Text(
            value,
            style: const TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.w800,
              color: AppTheme.textPrimary,
            ),
          ),
          const SizedBox(height: 2),
          Text(
            label,
            style: const TextStyle(
              fontSize: 11.5,
              color: AppTheme.textSecondary,
            ),
          ),
        ],
      ),
    );
  }
}
