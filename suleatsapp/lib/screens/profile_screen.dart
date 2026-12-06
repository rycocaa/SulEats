
import 'dart:typed_data';

import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';

import '../services/auth_service.dart';
import '../services/food_service.dart';
import '../services/profile_service.dart';
import '../theme/app_theme.dart';
import '../widgets/bottom_navbar.dart';
import 'edit_profile_screen.dart';

class ProfileScreen extends StatefulWidget {
  const ProfileScreen({super.key});

  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen> {
  final _profileService = ProfileService.instance;

  Uint8List? _profilePhoto;

  String _defaultArea = 'UST Area';
  int _defaultBudget = 85;

  bool _noPorkDefault = false;
  bool _vegDefault = false;

  bool _loadingPrefs = true;
  bool _savingPrefs = false;
  bool _sendingReset = false;
  bool _loggingOut = false;
  bool _loadFailed = false;

  static const _areas = [
    'UST Area',
    'Dapitan',
    'P. Noval',
    'España Blvd',
    'Lacson Ave',
  ];

  static const _budgets = [
    60,
    75,
    85,
    100,
    120,
    150,
  ];

  @override
  void initState() {
    super.initState();
    _loadPreferences();
  }

  // ─────────────────────────────────────
  // MESSAGES
  // ─────────────────────────────────────

  void _message(String message) {
    if (!mounted) return;

    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text(message),
          behavior: SnackBarBehavior.floating,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
          ),
        ),
      );
  }

  // ─────────────────────────────────────
  // LOAD PROFILE AND PREFERENCES
  // ─────────────────────────────────────

  Future<void> _loadPreferences() async {
    if (!mounted) return;

    // Signed out (e.g. mid-logout): nothing to load, and no error to show.
    if (FirebaseAuth.instance.currentUser == null) return;

    setState(() {
      _loadingPrefs = true;
      _loadFailed = false;
    });

    try {
      final data = await _profileService.getPreferences();
      final photo = await _profileService.getPhoto();

      if (!mounted) return;

      setState(() {
        final area = data['defaultArea'];

        _defaultArea = _areas.contains(area)
            ? area as String
            : 'UST Area';

        final rawBudget = data['defaultBudget'];

        final budget = rawBudget is num
            ? rawBudget.toInt()
            : null;

        _defaultBudget = _budgets.contains(budget)
            ? budget!
            : 85;

        _noPorkDefault = data['noPorkDefault'] == true;
        _vegDefault = data['vegDefault'] == true;

        _profilePhoto = photo;
      });
    } catch (e) {
      if (!mounted) return;

      setState(() => _loadFailed = true);

      _message(ProfileService.errorMessage(e));
    } finally {
      if (mounted) {
        setState(() => _loadingPrefs = false);
      }
    }
  }

  // ─────────────────────────────────────
  // SAVE PREFERENCES
  // ─────────────────────────────────────

  Future<void> _savePreference(
    String key,
    dynamic value,
    VoidCallback apply,
  ) async {
    if (_savingPrefs || _loadingPrefs) return;

    setState(() => _savingPrefs = true);

    try {
      await _profileService.savePreference(key, value);

      if (!mounted) return;

      setState(apply);

      _message('Preference saved.');
    } catch (e) {
      _message(ProfileService.errorMessage(e));
    } finally {
      if (mounted) {
        setState(() => _savingPrefs = false);
      }
    }
  }

  // ─────────────────────────────────────
  // EDIT PROFILE
  // ─────────────────────────────────────

  Future<void> _openEditProfile() async {
    final updated = await Navigator.push<bool>(
      context,
      MaterialPageRoute(
        builder: (_) => const EditProfileScreen(),
      ),
    );

    if (!mounted) return;

    await _loadPreferences();

    if (!mounted) return;

    if (updated == true && !_loadFailed) {
      _message('Profile updated successfully.');
    }
  }

  // ─────────────────────────────────────
  // PASSWORD RESET
  // ─────────────────────────────────────

  Future<void> _resetPassword() async {
    if (_sendingReset) return;

    final user = FirebaseAuth.instance.currentUser;
    final email = user?.email;

    if (email == null || email.isEmpty) {
      _message('No email is linked to your account.');
      return;
    }

    final confirmed = await showDialog<bool>(
      context: context,
      barrierDismissible: true,
      builder: (dialogContext) {
        return Dialog(
          backgroundColor: AppTheme.surface,
          insetPadding: const EdgeInsets.symmetric(
            horizontal: 20,
            vertical: 24,
          ),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(24),
          ),
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 420),
            child: Padding(
              padding: const EdgeInsets.all(24),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      const Expanded(
                        child: Text(
                          'Reset password',
                          style: TextStyle(
                            fontSize: 19,
                            fontWeight: FontWeight.w800,
                            color: AppTheme.textPrimary,
                          ),
                        ),
                      ),
                      IconButton(
                        tooltip: 'Close',
                        onPressed: () => Navigator.pop(dialogContext, false),
                        icon: const Icon(
                          Icons.close,
                          color: AppTheme.textSecondary,
                          size: 20,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  Container(
                    width: 48,
                    height: 48,
                    decoration: BoxDecoration(
                      color: AppTheme.peachBg,
                      borderRadius: BorderRadius.circular(14),
                    ),
                    child: const Icon(
                      Icons.lock_reset_rounded,
                      color: AppTheme.primaryOrange,
                      size: 25,
                    ),
                  ),
                  const SizedBox(height: 18),
                  const Text(
                    'Forgot your password?',
                    style: TextStyle(
                      fontSize: 22,
                      fontWeight: FontWeight.w800,
                      color: AppTheme.textPrimary,
                    ),
                  ),
                  const SizedBox(height: 8),
                  const Text(
                    "We'll send a secure password reset link to your registered email address.",
                    style: TextStyle(
                      fontSize: 13,
                      height: 1.5,
                      color: AppTheme.textSecondary,
                    ),
                  ),
                  const SizedBox(height: 20),
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(14),
                    decoration: BoxDecoration(
                      color: AppTheme.background,
                      borderRadius: BorderRadius.circular(13),
                      border: Border.all(color: AppTheme.border),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text(
                          'RESET LINK WILL BE SENT TO',
                          style: TextStyle(
                            fontSize: 10,
                            fontWeight: FontWeight.w700,
                            letterSpacing: 0.5,
                            color: AppTheme.textSecondary,
                          ),
                        ),
                        const SizedBox(height: 10),
                        Row(
                          children: [
                            const Icon(
                              Icons.email_outlined,
                              color: AppTheme.primaryOrange,
                              size: 19,
                            ),
                            const SizedBox(width: 10),
                            Expanded(
                              child: Text(
                                email,
                                style: const TextStyle(
                                  fontSize: 12,
                                  fontWeight: FontWeight.w600,
                                  color: AppTheme.textPrimary,
                                ),
                                softWrap: true,
                              ),
                            ),
                            const Icon(
                              Icons.lock_outline,
                              size: 17,
                              color: AppTheme.textSecondary,
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 22),
                  LayoutBuilder(
                    builder: (context, constraints) {
                      final narrow = constraints.maxWidth < 340;
                      final cancelButton = OutlinedButton(
                        onPressed: () => Navigator.pop(dialogContext, false),
                        style: OutlinedButton.styleFrom(
                          foregroundColor: AppTheme.textPrimary,
                          side: const BorderSide(color: AppTheme.border),
                          minimumSize: const Size(0, 48),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12),
                          ),
                        ),
                        child: const Text('Cancel'),
                      );
                      final sendButton = ElevatedButton(
                        onPressed: () => Navigator.pop(dialogContext, true),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: AppTheme.primaryOrange,
                          foregroundColor: Colors.white,
                          elevation: 0,
                          minimumSize: const Size(0, 48),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12),
                          ),
                        ),
                        child: const Text(
                          'Send reset link',
                          style: TextStyle(fontWeight: FontWeight.w700),
                        ),
                      );
                      if (narrow) {
                        return Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            sendButton,
                            const SizedBox(height: 8),
                            cancelButton,
                          ],
                        );
                      }
                      return Row(
                        children: [
                          Expanded(child: cancelButton),
                          const SizedBox(width: 10),
                          Expanded(flex: 2, child: sendButton),
                        ],
                      );
                    },
                  ),
                  const SizedBox(height: 14),
                  const Center(
                    child: Text(
                      'You can return to SulEats after resetting your password.',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        fontSize: 10,
                        height: 1.4,
                        color: AppTheme.textSecondary,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );

    if (confirmed != true || !mounted) return;

    setState(() => _sendingReset = true);

    try {
      await _profileService.resetPassword();

      if (!mounted) return;

      await showDialog<void>(
        context: context,
        builder: (dialogContext) => AlertDialog(
          backgroundColor: AppTheme.surface,

          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(24),
          ),

          icon: Container(
            padding: const EdgeInsets.all(16),

            decoration: const BoxDecoration(
              color: AppTheme.secondaryGreen,
              shape: BoxShape.circle,
            ),

            child: const Icon(
              Icons.mark_email_read_outlined,
              color: AppTheme.greenText,
              size: 38,
            ),
          ),

          title: const Text(
            'Check your inbox',
            style: TextStyle(
              fontWeight: FontWeight.w800,
            ),
          ),

          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Text(
                'A password reset email has been requested for:',
                textAlign: TextAlign.center,
              ),

              const SizedBox(height: 12),

              Text(
                email,
                textAlign: TextAlign.center,
                style: const TextStyle(
                  color: AppTheme.primaryOrange,
                  fontWeight: FontWeight.w700,
                ),
              ),

              const SizedBox(height: 16),

              const Text(
                'Open the link in your email to create a new password. Check your spam folder if you cannot find it.',
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: 13,
                  color: AppTheme.textSecondary,
                  height: 1.5,
                ),
              ),
            ],
          ),

          actions: [
            ElevatedButton(
              onPressed: () {
                Navigator.pop(dialogContext);
              },

              style: ElevatedButton.styleFrom(
                backgroundColor: AppTheme.primaryOrange,
                foregroundColor: Colors.white,
              ),

              child: const Text('Done'),
            ),
          ],
        ),
      );
    } catch (e) {
      _message(ProfileService.errorMessage(e));
    } finally {
      if (mounted) {
        setState(() => _sendingReset = false);
      }
    }
  }

  // ─────────────────────────────────────
  // LOGOUT
  // ─────────────────────────────────────

  Future<void> _logout() async {
    if (_loggingOut) return;

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        backgroundColor: AppTheme.surface,

        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(24),
        ),

        icon: const Icon(
          Icons.logout_rounded,
          color: AppTheme.cardRust,
          size: 36,
        ),

        title: const Text(
          'Log out?',
          style: TextStyle(
            fontWeight: FontWeight.w800,
          ),
        ),

        content: const Text(
          'Your profile and preferences will remain saved. You can log back in anytime.',
          textAlign: TextAlign.center,
        ),

        actions: [
          TextButton(
            onPressed: () {
              Navigator.pop(dialogContext, false);
            },
            child: const Text('Cancel'),
          ),

          TextButton(
            onPressed: () {
              Navigator.pop(dialogContext, true);
            },

            child: const Text(
              'Log out',
              style: TextStyle(
                color: AppTheme.cardRust,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
        ],
      ),
    );

    if (confirmed != true || !mounted) return;

    setState(() => _loggingOut = true);

    try {
      await AuthService.instance.signOut();

      if (!mounted) return;

      // Rebuild from the root route ('/' = AuthGate) so the user lands on the
      // login screen no matter how the navigation stack was built.
      Navigator.of(context).pushNamedAndRemoveUntil(
        '/',
        (route) => false,
      );
    } catch (e) {
      _message(ProfileService.errorMessage(e));
    } finally {
      if (mounted) {
        setState(() => _loggingOut = false);
      }
    }
  }

  // ─────────────────────────────────────
  // NAVIGATION
  // ─────────────────────────────────────

  void _onNavTap(int index) {
    if (index == 3) return;

    if (index == 0) {
      // Pop back instead of wiping the stack, so the first route stays
      // AuthGate and logging out can return to the login screen.
      final navigator = Navigator.of(context);
      if (navigator.canPop()) {
        navigator.popUntil(
          (route) => route.isFirst || route.settings.name == '/home',
        );
      } else {
        navigator.pushReplacementNamed('/home');
      }

      return;
    }

    const routes = [
      '/home',
      '/nearby',
      '/community',
      '/profile',
    ];

    if (index >= 0 && index < routes.length) {
      Navigator.pushNamed(
        context,
        routes[index],
      );
    }
  }

  // ─────────────────────────────────────
  // AVATAR INITIALS
  // ─────────────────────────────────────

  String _initials(String name) {
    final parts = name.trim().split(RegExp(r'\s+'));

    if (parts.isEmpty || parts.first.isEmpty) {
      return 'SE';
    }

    if (parts.length == 1) {
      return parts.first[0].toUpperCase();
    }

    return (
      parts.first[0] + parts.last[0]
    ).toUpperCase();
  }

  Widget _avatarFallback(String name) {
    return Center(
      child: Text(
        _initials(name),
        style: const TextStyle(
          fontSize: 28,
          fontWeight: FontWeight.w800,
          color: AppTheme.primaryOrange,
        ),
      ),
    );
  }

  Widget _profileAvatar(String name) {
    final photo = _profilePhoto;

    return CircleAvatar(
      radius: 36,
      backgroundColor: AppTheme.peachBg,

      child: ClipOval(
        child: SizedBox(
          width: 72,
          height: 72,

          child: photo != null && photo.isNotEmpty
              ? Image.memory(
                  photo,
                  fit: BoxFit.cover,
                  gaplessPlayback: true,

                  errorBuilder: (context, error, stack) {
                    debugPrint('Profile photo error: $error');
                    return _avatarFallback(name);
                  },
                )
              : _loadingPrefs
                  ? const Center(
                      child: SizedBox(
                        width: 22,
                        height: 22,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          color: AppTheme.primaryOrange,
                        ),
                      ),
                    )
                  : _avatarFallback(name),
        ),
      ),
    );
  }

  // ─────────────────────────────────────
  // REUSABLE UI COMPONENTS
  // ─────────────────────────────────────

  Widget _sectionTitle(String title) {
    return Padding(
      padding: const EdgeInsets.only(
        top: 24,
        bottom: 12,
      ),

      child: Text(
        title,
        style: const TextStyle(
          fontSize: 17,
          fontWeight: FontWeight.w800,
          color: AppTheme.textPrimary,
        ),
      ),
    );
  }

  Widget _card({
    required Widget child,
    EdgeInsetsGeometry? padding,
  }) {
    return Container(
      width: double.infinity,
      padding: padding,

      decoration: BoxDecoration(
        color: AppTheme.surface,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(
          color: AppTheme.border,
        ),
      ),

      child: child,
    );
  }

  Widget _divider() {
    return const Divider(
      height: 1,
      thickness: 1,
      color: AppTheme.border,
    );
  }

  Widget _profileMetric(
    String value,
    String label,
    IconData icon,
  ) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(
          icon,
          size: 20,
          color: AppTheme.primaryOrange,
        ),

        const SizedBox(height: 6),

        Text(
          value,
          style: const TextStyle(
            fontSize: 21,
            fontWeight: FontWeight.w800,
            color: AppTheme.textPrimary,
          ),
        ),

        const SizedBox(height: 3),

        Text(
          label,
          textAlign: TextAlign.center,
          style: const TextStyle(
            fontSize: 11,
            color: AppTheme.textSecondary,
          ),
        ),
      ],
    );
  }

  Widget _dietaryChip({
    required String label,
    required IconData icon,
    required bool selected,
    required bool enabled,
    required ValueChanged<bool> onSelected,
  }) {
    return FilterChip(
      selected: selected,
      showCheckmark: false,

      avatar: Icon(
        selected ? Icons.check_circle : icon,
        size: 18,
        color: selected
            ? AppTheme.greenText
            : AppTheme.textSecondary,
      ),

      label: Text(
        label,
        style: TextStyle(
          fontSize: 12,
          fontWeight: FontWeight.w600,
          color: selected
              ? AppTheme.greenText
              : AppTheme.textPrimary,
        ),
      ),

      selectedColor: AppTheme.secondaryGreen,
      backgroundColor: AppTheme.background,

      side: BorderSide(
        color: selected
            ? AppTheme.greenText
            : AppTheme.border,
      ),

      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(24),
      ),

      padding: const EdgeInsets.symmetric(
        horizontal: 8,
        vertical: 7,
      ),

      onSelected: enabled ? onSelected : null,
    );
  }

  // ─────────────────────────────────────
  // PROFILE HEADER
  // ─────────────────────────────────────

  Widget _buildProfileHeader(
    String name,
    User? user,
  ) {
    return _card(
      padding: const EdgeInsets.all(18),

      child: Column(
        children: [
          Row(
            children: [
              _profileAvatar(name),

              const SizedBox(width: 14),

              Expanded(
                child: Column(
                  crossAxisAlignment:
                      CrossAxisAlignment.start,

                  children: [
                    Text(
                      name,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,

                      style: const TextStyle(
                        fontSize: 22,
                        fontWeight: FontWeight.w800,
                        color: AppTheme.textPrimary,
                      ),
                    ),

                    const SizedBox(height: 5),

                    const Text(
                      'Your SulEats account',
                      style: TextStyle(
                        fontSize: 12,
                        color: AppTheme.textSecondary,
                      ),
                    ),

                    const SizedBox(height: 8),

                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 5,
                      ),

                      decoration: BoxDecoration(
                        color: AppTheme.secondaryGreen,
                        borderRadius:
                            BorderRadius.circular(20),
                      ),

                      child: const Text(
                        'SulEats Foodie',
                        style: TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.w700,
                          color: AppTheme.greenText,
                        ),
                      ),
                    ),
                  ],
                ),
              ),

              const SizedBox(width: 6),

              Material(
                color: AppTheme.peachBg,
                borderRadius: BorderRadius.circular(13),

                child: IconButton(
                  tooltip: 'Edit profile',
                  onPressed: user == null
                      ? null
                      : _openEditProfile,

                  icon: const Icon(
                    Icons.edit_outlined,
                    color: AppTheme.primaryOrange,
                    size: 21,
                  ),
                ),
              ),
            ],
          ),

          const SizedBox(height: 20),

          _divider(),

          const SizedBox(height: 18),

          Row(
            children: [
              Expanded(
                child: _profileMetric(
                  '${FoodService.instance.foods.length}',
                  'Sulit meals',
                  Icons.restaurant_menu,
                ),
              ),

              Container(
                width: 1,
                height: 42,
                color: AppTheme.border,
              ),

              Expanded(
                child: _profileMetric(
                  '${FoodService.instance.carinderias.length}',
                  'Eateries',
                  Icons.storefront_outlined,
                ),
              ),

              Container(
                width: 1,
                height: 42,
                color: AppTheme.border,
              ),

              Expanded(
                child: _profileMetric(
                  '₱$_defaultBudget',
                  'Meal budget',
                  Icons.savings_outlined,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  // ─────────────────────────────────────
  // FOOD PREFERENCES
  // ─────────────────────────────────────

  Widget _buildPreferences(bool disabled) {
    return _card(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,

        children: [
          ListTile(
            contentPadding: const EdgeInsets.symmetric(
              horizontal: 16,
              vertical: 3,
            ),

            leading: Container(
              width: 40,
              height: 40,

              decoration: BoxDecoration(
                color: AppTheme.peachBg,
                borderRadius: BorderRadius.circular(12),
              ),

              child: const Icon(
                Icons.location_on_outlined,
                color: AppTheme.primaryOrange,
                size: 22,
              ),
            ),

            title: const Text(
              'Preferred area',
              style: TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.w600,
                color: AppTheme.textPrimary,
              ),
            ),

            trailing: DropdownButtonHideUnderline(
              child: DropdownButton<String>(
                value: _defaultArea,
                borderRadius: BorderRadius.circular(14),

                items: _areas.map((area) {
                  return DropdownMenuItem<String>(
                    value: area,

                    child: Text(
                      area,
                      style: const TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  );
                }).toList(),

                onChanged: disabled
                    ? null
                    : (value) {
                        if (value == null) return;

                        _savePreference(
                          'defaultArea',
                          value,
                          () => _defaultArea = value,
                        );
                      },
              ),
            ),
          ),

          _divider(),

          ListTile(
            contentPadding: const EdgeInsets.symmetric(
              horizontal: 16,
              vertical: 3,
            ),

            leading: Container(
              width: 40,
              height: 40,

              decoration: BoxDecoration(
                color: AppTheme.secondaryGreen,
                borderRadius: BorderRadius.circular(12),
              ),

              child: const Icon(
                Icons.account_balance_wallet_outlined,
                color: AppTheme.greenText,
                size: 21,
              ),
            ),

            title: const Text(
              'Meal budget',
              style: TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.w600,
                color: AppTheme.textPrimary,
              ),
            ),

            trailing: DropdownButtonHideUnderline(
              child: DropdownButton<int>(
                value: _defaultBudget,
                borderRadius: BorderRadius.circular(14),

                items: _budgets.map((budget) {
                  return DropdownMenuItem<int>(
                    value: budget,

                    child: Text(
                      '₱$budget',
                      style: const TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  );
                }).toList(),

                onChanged: disabled
                    ? null
                    : (value) {
                        if (value == null) return;

                        _savePreference(
                          'defaultBudget',
                          value,
                          () => _defaultBudget = value,
                        );
                      },
              ),
            ),
          ),

          _divider(),

          Padding(
            padding: const EdgeInsets.fromLTRB(
              16, 16, 16, 18,
            ),

            child: Column(
              crossAxisAlignment:
                  CrossAxisAlignment.start,

              children: [
                const Text(
                  'Dietary preferences',
                  style: TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w700,
                    color: AppTheme.textPrimary,
                  ),
                ),

                const SizedBox(height: 5),

                const Text(
                  'Choose the meals you prefer.',
                  style: TextStyle(
                    fontSize: 12,
                    color: AppTheme.textSecondary,
                  ),
                ),

                const SizedBox(height: 12),

                Wrap(
                  spacing: 8,
                  runSpacing: 8,

                  children: [
                    _dietaryChip(
                      label: 'No pork',
                      icon: Icons.no_meals_outlined,
                      selected: _noPorkDefault,
                      enabled: !disabled,

                      onSelected: (value) {
                        _savePreference(
                          'noPorkDefault',
                          value,
                          () => _noPorkDefault = value,
                        );
                      },
                    ),

                    _dietaryChip(
                      label: 'Vegetarian',
                      icon: Icons.eco_outlined,
                      selected: _vegDefault,
                      enabled: !disabled,

                      onSelected: (value) {
                        _savePreference(
                          'vegDefault',
                          value,
                          () => _vegDefault = value,
                        );
                      },
                    ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  // ─────────────────────────────────────
  // MEAL BUILDER SHORTCUT
  // ─────────────────────────────────────

  Widget _buildMealBuilder() {
    return Material(
      color: AppTheme.peachBg,
      borderRadius: BorderRadius.circular(18),
      clipBehavior: Clip.antiAlias,

      child: InkWell(
        onTap: () {
          Navigator.pushNamed(
            context,
            '/meal-builder',
            arguments: _defaultBudget,
          );
        },

        child: Padding(
          padding: const EdgeInsets.all(16),

          child: Row(
            children: [
              Container(
                width: 46,
                height: 46,

                decoration: BoxDecoration(
                  color: AppTheme.primaryOrange,
                  borderRadius: BorderRadius.circular(13),
                ),

                child: const Icon(
                  Icons.restaurant_menu,
                  color: Colors.white,
                  size: 24,
                ),
              ),

              const SizedBox(width: 13),

              const Expanded(
                child: Column(
                  crossAxisAlignment:
                      CrossAxisAlignment.start,

                  children: [
                    Text(
                      'Build your next sulit meal',
                      style: TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w800,
                        color: AppTheme.textPrimary,
                      ),
                    ),

                    SizedBox(height: 5),

                    Text(
                      'Make the most of your budget.',
                      style: TextStyle(
                        fontSize: 11,
                        color: AppTheme.textSecondary,
                      ),
                    ),
                  ],
                ),
              ),

              const SizedBox(width: 8),

              const Icon(
                Icons.arrow_forward_rounded,
                color: AppTheme.primaryOrange,
                size: 21,
              ),
            ],
          ),
        ),
      ),
    );
  }

  // ─────────────────────────────────────
  // ACCOUNT SETTINGS
  // ─────────────────────────────────────

  Widget _buildAccount(User? user) {
    final canResetPassword =
        user?.providerData.any(
          (provider) => provider.providerId == 'password',
        ) ??
        false;

    return _card(
      child: Column(
        children: [
          if (canResetPassword) ...[
            ListTile(
              contentPadding: const EdgeInsets.symmetric(
                horizontal: 16,
                vertical: 4,
              ),

              leading: Container(
                width: 40,
                height: 40,

                decoration: BoxDecoration(
                  color: AppTheme.background,
                  borderRadius: BorderRadius.circular(12),
                ),

                child: const Icon(
                  Icons.lock_reset_outlined,
                  color: AppTheme.textSecondary,
                  size: 22,
                ),
              ),

              title: const Text(
                'Reset password',
                style: TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w600,
                  color: AppTheme.textPrimary,
                ),
              ),

              trailing: _sendingReset
                  ? const SizedBox(
                      width: 20,
                      height: 20,
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                        color: AppTheme.primaryOrange,
                      ),
                    )
                  : const Icon(
                      Icons.chevron_right,
                      color: AppTheme.textSecondary,
                      size: 21,
                    ),

              onTap: _sendingReset
                  ? null
                  : _resetPassword,
            ),

            _divider(),
          ],

          ListTile(
            contentPadding: const EdgeInsets.symmetric(
              horizontal: 16,
              vertical: 4,
            ),

            leading: Container(
              width: 40,
              height: 40,

              decoration: BoxDecoration(
                color: AppTheme.cardRust.withValues(
                  alpha: 0.08,
                ),
                borderRadius: BorderRadius.circular(12),
              ),

              child: const Icon(
                Icons.logout_rounded,
                color: AppTheme.cardRust,
                size: 21,
              ),
            ),

            title: Text(
              _loggingOut ? 'Logging out...' : 'Log out',

              style: const TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.w700,
                color: AppTheme.cardRust,
              ),
            ),

            trailing: _loggingOut
                ? const SizedBox(
                    width: 20,
                    height: 20,
                    child: CircularProgressIndicator(
                      strokeWidth: 2,
                      color: AppTheme.cardRust,
                    ),
                  )
                : const Icon(
                    Icons.chevron_right,
                    color: AppTheme.cardRust,
                    size: 21,
                  ),

            onTap: _loggingOut || user == null
                ? null
                : _logout,
          ),
        ],
      ),
    );
  }

  // ─────────────────────────────────────
  // MAIN PROFILE SCREEN
  // ─────────────────────────────────────

  @override
  Widget build(BuildContext context) {
    final user = FirebaseAuth.instance.currentUser;

    final name =
        (user?.displayName?.trim().isNotEmpty ?? false)
            ? user!.displayName!
            : user?.email?.split('@').first ??
                'SulEats Student';

    final prefsDisabled =
        _loadingPrefs ||
        _savingPrefs ||
        _loadFailed ||
        user == null;

    return Scaffold(
      backgroundColor: AppTheme.background,

      appBar: AppBar(
        automaticallyImplyLeading: false,
        backgroundColor: AppTheme.background,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        centerTitle: false,

        title: const Text(
          'My Profile',
          style: TextStyle(
            fontSize: 23,
            fontWeight: FontWeight.w800,
            color: AppTheme.textPrimary,
          ),
        ),

        actions: [
          Padding(
            padding: const EdgeInsets.only(right: 16),

            child: Icon(
              Icons.person_outline_rounded,
              color: AppTheme.primaryOrange,
              size: 25,
            ),
          ),
        ],
      ),

      body: SafeArea(
        child: RefreshIndicator(
          color: AppTheme.primaryOrange,
          onRefresh: _loadPreferences,

          child: SingleChildScrollView(
            physics: const AlwaysScrollableScrollPhysics(),

            padding: const EdgeInsets.fromLTRB(
              16, 8, 16, 24,
            ),

            child: Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(
                  maxWidth: 760,
                ),

                child: Column(
                  crossAxisAlignment:
                      CrossAxisAlignment.stretch,

                  children: [
                    // PROFILE HEADER

                    _buildProfileHeader(name, user),

                    if (_loadFailed)
                      TextButton.icon(
                        onPressed: _loadPreferences,
                        icon: const Icon(Icons.refresh),
                        label: const Text(
                          'Retry loading profile',
                        ),
                      ),

                    // FOOD PREFERENCES

                    _sectionTitle('Your food preferences'),

                    const Text(
                      'Personalize your SulEats experience.',
                      style: TextStyle(
                        fontSize: 12,
                        color: AppTheme.textSecondary,
                      ),
                    ),

                    const SizedBox(height: 12),

                    if (_loadingPrefs || _savingPrefs)
                      const Padding(
                        padding: EdgeInsets.only(bottom: 8),

                        child: LinearProgressIndicator(
                          color: AppTheme.primaryOrange,
                        ),
                      ),

                    _buildPreferences(prefsDisabled),

                    const SizedBox(height: 16),

                    // MEAL BUILDER

                    _buildMealBuilder(),

                    // ACCOUNT SETTINGS

                    _sectionTitle('Account'),

                    _buildAccount(user),

                    const SizedBox(height: 28),

                    const SizedBox(height: 16),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),

      bottomNavigationBar: SulEatsBottomNavBar(
        currentIndex: 3,
        onTap: _onNavTap,
      ),
    );
  }
}
