import 'package:flutter/material.dart';
import '../models/carinderia.dart';
import '../services/food_service.dart';
import '../theme/app_theme.dart';
import '../widgets/bottom_navbar.dart';
import '../widgets/carinderia_card.dart';

class NearbyScreen extends StatefulWidget {
  final bool perksFocused;

  const NearbyScreen({super.key, this.perksFocused = false});

  @override
  State<NearbyScreen> createState() => _NearbyScreenState();
}

class _NearbyScreenState extends State<NearbyScreen> {
  late bool _isMapView = !widget.perksFocused;
  String? _selectedCarinderiaId;

  Set<String> _selectedDietary = {};
  Set<String> _selectedPerks = {};
  double? _maxMealPrice;

  static const List<String> _dietaryOptions = [
    'No pork',
    'Vegetarian-friendly',
    'No seafood',
  ];

  static const List<String> _perkOptions = [
    'Free soup',
    'Free service water',
    'Extra rice discount',
  ];

  int get _activeFilterCount =>
      _selectedDietary.length +
      _selectedPerks.length +
      (_maxMealPrice != null ? 1 : 0);

  final TextEditingController _searchController = TextEditingController();

  @override
  void initState() {
    super.initState();
    FoodService.instance.addListener(_onDataChanged);
  }

  void _onDataChanged() {
    if (mounted) setState(() {});
  }

  List<Carinderia> get _filteredCarinderias {
    final query = _searchController.text.trim().toLowerCase();

    return FoodService.instance.carinderias.where((carinderia) {
      // Check establishment name.
      final matchesName = carinderia.name.toLowerCase().contains(query);

      // Check selected Sulit perks.
      final matchesPerks = _selectedPerks.every(
        (perk) => carinderia.perks.contains(perk),
      );

      // Check whether a meal satisfies the selected filters.
      final matchesMeal = carinderia.meals.any((meal) {
        final matchesSearch =
            matchesName || meal.name.toLowerCase().contains(query);

        final matchesNoPork =
            !_selectedDietary.contains('No pork') || !meal.hasPork;

        final matchesVegetarian =
            !_selectedDietary.contains('Vegetarian-friendly') ||
            meal.isVegetarianFriendly;

        // Seafood information is not yet available.
        final matchesNoSeafood = !_selectedDietary.contains('No seafood');

        final matchesPrice =
            _maxMealPrice == null || meal.price <= _maxMealPrice!;

        return matchesSearch &&
            matchesNoPork &&
            matchesVegetarian &&
            matchesNoSeafood &&
            matchesPrice;
      });

      return matchesPerks && matchesMeal;
    }).toList();
  }

  void _onNavTap(int index) {
    if (index == 1) return;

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

  void _viewEatery(Carinderia carinderia) {
    setState(() => _selectedCarinderiaId = carinderia.id);
    Navigator.pushNamed(
      context,
      '/carinderia-details',
      arguments: carinderia.id,
    );
  }

  Widget _buildViewTab(String label, bool isMap) {
    final bool isActive = _isMapView == isMap;

    return GestureDetector(
      onTap: () {
        setState(() {
          _isMapView = isMap;
        });
      },
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 11),
        decoration: BoxDecoration(
          color: isActive ? const Color(0xFFFFE5CC) : Colors.white,
          borderRadius: BorderRadius.circular(30),
          border: Border.all(
            color: isActive ? const Color(0xFFBA622C) : AppTheme.border,
          ),
        ),
        child: Text(
          label,
          style: TextStyle(
            fontSize: 13,
            fontWeight: FontWeight.w500,
            color: isActive ? const Color(0xFFA4430B) : AppTheme.textPrimary,
          ),
        ),
      ),
    );
  }

  Widget _buildActiveFilterChip(String label, VoidCallback onRemove) {
    return InputChip(
      label: Text(label),
      onDeleted: onRemove,
      deleteIcon: const Icon(Icons.close, size: 14),
      deleteIconColor: const Color(0xFFA34000),
      backgroundColor: const Color(0xFFFFE6D0),
      labelStyle: const TextStyle(color: Color(0xFFA34000), fontSize: 12),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(30),
        side: const BorderSide(color: Color(0xFFC65B20)),
      ),
      showCheckmark: false,
    );
  }

  Future<void> _showFilters() async {
    final dietary = Set<String>.from(_selectedDietary);
    final perks = Set<String>.from(_selectedPerks);

    final priceController = TextEditingController(
      text: _maxMealPrice?.toStringAsFixed(0) ?? '',
    );

    final formKey = GlobalKey<FormState>();

    await showDialog<void>(
      context: context,
      builder: (dialogContext) {
        return StatefulBuilder(
          builder: (context, setDialogState) {
            Widget buildChip(String option, Set<String> selected) {
              return FilterChip(
                label: Text(option),
                selected: selected.contains(option),
                showCheckmark: false,
                backgroundColor: Colors.white,
                selectedColor: const Color(0xFFFFE5CC),
                labelStyle: TextStyle(
                  color: selected.contains(option)
                      ? const Color(0xFFA4430B)
                      : AppTheme.textPrimary,
                  fontSize: 12,
                ),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(30),
                  side: BorderSide(
                    color: selected.contains(option)
                        ? const Color(0xFFC45A20)
                        : const Color(0xFFE8DCCF),
                  ),
                ),
                onSelected: (value) {
                  setDialogState(() {
                    if (value) {
                      selected.add(option);
                    } else {
                      selected.remove(option);
                    }
                  });
                },
              );
            }

            return Dialog(
              backgroundColor: const Color(0xFFFCF7EF),
              insetPadding: const EdgeInsets.all(20),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(20),
              ),
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 420),
                child: SingleChildScrollView(
                  padding: const EdgeInsets.all(22),
                  child: Form(
                    key: formKey,
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Align(
                          alignment: Alignment.centerRight,
                          child: CircleAvatar(
                            backgroundColor: const Color(0xFFF0E7DC),
                            child: IconButton(
                              icon: const Icon(Icons.close),
                              color: AppTheme.textPrimary,
                              onPressed: () {
                                Navigator.pop(dialogContext);
                              },
                            ),
                          ),
                        ),

                        const Text(
                          'Filters',
                          style: TextStyle(
                            fontSize: 22,
                            fontWeight: FontWeight.bold,
                            color: AppTheme.textPrimary,
                          ),
                        ),

                        const SizedBox(height: 8),

                        const Text(
                          'Optional filters, based on sample menu information.',
                          style: TextStyle(
                            fontSize: 12,
                            color: AppTheme.textSecondary,
                          ),
                        ),

                        const SizedBox(height: 22),

                        const Text(
                          'Dietary preferences',
                          style: TextStyle(fontWeight: FontWeight.w600),
                        ),

                        const SizedBox(height: 10),

                        Wrap(
                          spacing: 8,
                          runSpacing: 6,
                          children: _dietaryOptions
                              .map((option) => buildChip(option, dietary))
                              .toList(),
                        ),

                        const SizedBox(height: 22),

                        const Text(
                          'Sulit perks',
                          style: TextStyle(fontWeight: FontWeight.w600),
                        ),

                        const SizedBox(height: 10),

                        Wrap(
                          spacing: 8,
                          runSpacing: 6,
                          children: _perkOptions
                              .map((option) => buildChip(option, perks))
                              .toList(),
                        ),

                        const SizedBox(height: 22),

                        const Text(
                          'Maximum complete meal price',
                          style: TextStyle(fontWeight: FontWeight.w600),
                        ),

                        const SizedBox(height: 10),

                        TextFormField(
                          controller: priceController,
                          keyboardType: const TextInputType.numberWithOptions(
                            decimal: true,
                          ),
                          decoration: InputDecoration(
                            hintText: '100',
                            filled: true,
                            fillColor: const Color(0xFFFCF7EF),
                            border: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(10),
                            ),
                            enabledBorder: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(10),
                              borderSide: const BorderSide(
                                color: Color(0xFFE8DCCF),
                              ),
                            ),
                            focusedBorder: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(10),
                              borderSide: const BorderSide(
                                color: Color(0xFF302417),
                              ),
                            ),
                          ),
                          validator: (value) {
                            final input = value?.trim() ?? '';

                            if (input.isEmpty) return null;

                            final price = double.tryParse(input);

                            if (price == null ||
                                !price.isFinite ||
                                price <= 0) {
                              return 'Enter a valid price.';
                            }

                            return null;
                          },
                        ),

                        const SizedBox(height: 14),

                        const Text(
                          'Community menus cannot guarantee allergen safety. Ask the establishment directly.',
                          style: TextStyle(
                            fontSize: 12,
                            color: AppTheme.textSecondary,
                          ),
                        ),

                        const SizedBox(height: 16),

                        SizedBox(
                          width: double.infinity,
                          height: 46,
                          child: ElevatedButton(
                            style: ElevatedButton.styleFrom(
                              backgroundColor: const Color(0xFF302417),
                              foregroundColor: Colors.white,
                              elevation: 0,
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(10),
                              ),
                            ),
                            onPressed: () {
                              if (!formKey.currentState!.validate()) {
                                return;
                              }

                              setState(() {
                                _selectedDietary = Set<String>.from(dietary);
                                _selectedPerks = Set<String>.from(perks);
                                _maxMealPrice = double.tryParse(
                                  priceController.text.trim(),
                                );
                                _selectedCarinderiaId = null;
                              });

                              Navigator.pop(dialogContext);

                              ScaffoldMessenger.of(this.context).showSnackBar(
                                const SnackBar(
                                  content: Text('Filters applied.'),
                                ),
                              );
                            },
                            child: const Text(
                              'Show matching results',
                              style: TextStyle(fontWeight: FontWeight.bold),
                            ),
                          ),
                        ),

                        const SizedBox(height: 8),

                        Center(
                          child: TextButton(
                            onPressed: () {
                              setDialogState(() {
                                dietary.clear();
                                perks.clear();
                                priceController.clear();
                              });
                            },
                            child: const Text(
                              'Clear all',
                              style: TextStyle(
                                color: Color(0xFFA4430B),
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            );
          },
        );
      },
    );

    await Future<void>.delayed(const Duration(milliseconds: 500));
    priceController.dispose();
  }

  Widget _buildMap() {
    return ClipRRect(
      borderRadius: BorderRadius.circular(16),
      child: SizedBox(
        height: 300,
        width: double.infinity,
        child: LayoutBuilder(
          builder: (context, constraints) {
            final w = constraints.maxWidth;
            final h = constraints.maxHeight;

            return Stack(
              children: [
                // MAP BACKGROUND
                Positioned.fill(
                  child: Container(color: const Color(0xFFD9DCCD)),
                ),

                // VERTICAL STREETS
                for (final x in [0.10, 0.29, 0.52, 0.73, 0.91])
                  Positioned(
                    left: w * x,
                    top: 0,
                    bottom: 0,
                    width: 14,
                    child: Container(color: const Color(0xFFFFFDF5)),
                  ),

                // HORIZONTAL STREETS
                for (final y in [0.16, 0.34, 0.53, 0.70, 0.91])
                  Positioned(
                    top: h * y,
                    left: 0,
                    right: 0,
                    height: 12,
                    child: Container(color: const Color(0xFFFFFDF5)),
                  ),

                // MAIN ROAD
                Positioned(
                  top: h * 0.70,
                  left: 0,
                  right: 0,
                  child: Container(height: 2, color: const Color(0xFFE8BD65)),
                ),

                // STREET LABELS
                Positioned(
                  left: w * 0.16,
                  top: h * 0.13,
                  child: const Text(
                    'P. Noval St. Dapitan St.',
                    style: TextStyle(fontSize: 9, color: Color(0xFF7D806F)),
                  ),
                ),

                Positioned(
                  left: w * 0.86,
                  top: h * 0.13,
                  child: const Text(
                    'A. H. Lacson',
                    style: TextStyle(fontSize: 9, color: Color(0xFF7D806F)),
                  ),
                ),

                // UST CAMPUS
                Positioned(
                  left: w * 0.22,
                  top: h * 0.23,
                  width: w * 0.53,
                  height: h * 0.41,
                  child: Container(
                    decoration: BoxDecoration(
                      color: const Color(0xFFCFDDBA),
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(color: const Color(0xFFC1D0AB)),
                    ),
                    alignment: Alignment.center,
                    child: const Text(
                      'University of\nSanto Tomas',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        color: Color(0xFF45634B),
                        fontSize: 14,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                ),

                // SAMPLE USER LOCATION
                Positioned(
                  left: w * 0.54 - 10,
                  top: h * 0.75 - 10,
                  child: Container(
                    width: 20,
                    height: 20,
                    decoration: BoxDecoration(
                      color: const Color(0xFF3478C9),
                      shape: BoxShape.circle,
                      border: Border.all(color: Colors.white, width: 4),
                    ),
                  ),
                ),

                // CARINDERIA PRICE MARKERS
                for (final carinderia in _filteredCarinderias)
                  _buildMapMarker(carinderia, w, h),

                // MAP DISCLAIMER
                Positioned(
                  right: 8,
                  bottom: 8,
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 6,
                      vertical: 4,
                    ),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(4),
                    ),
                    child: const Text(
                      'Illustrative map · not for navigation',
                      style: TextStyle(
                        fontSize: 9,
                        color: AppTheme.textSecondary,
                      ),
                    ),
                  ),
                ),
              ],
            );
          },
        ),
      ),
    );
  }

  Widget _buildMapMarker(Carinderia carinderia, double width, double height) {
    const positions = <String, Offset>{
      'j_allens': Offset(0.14, 0.12),
      'lovelite': Offset(0.38, 0.12),
      'chowpoint': Offset(0.62, 0.12),
      'janets_carinderia': Offset(0.86, 0.12),
      'kuya_vals_pares': Offset(0.14, 0.34),
      'choks_eatery': Offset(0.38, 0.34),
      'carinderia_ni_angelica': Offset(0.62, 0.34),
      'tigers_den': Offset(0.86, 0.34),
      'mang_tootz': Offset(0.14, 0.56),
      'carola_kitchenette': Offset(0.38, 0.56),
      'ilars_tapsilogan': Offset(0.62, 0.56),
      'hadouken': Offset(0.86, 0.56),
      'mms_eatery': Offset(0.14, 0.78),
      'rapraps_eatery': Offset(0.38, 0.78),
      'pcampa_ihaw': Offset(0.86, 0.78),
      'greens_canteen': Offset(0.62, 0.90),
    };

    final position = positions[carinderia.id] ?? const Offset(0.5, 0.5);

    final isSelected = _selectedCarinderiaId == carinderia.id;

    return Positioned(
      left: width * position.dx - 28,
      top: height * position.dy - 20,
      child: Tooltip(
        message: 'View ${carinderia.name}',
        child: GestureDetector(
          onTap: () => _viewEatery(carinderia),
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 180),
            width: 56,
            height: 40,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: isSelected ? const Color(0xFF302417) : Colors.white,
              borderRadius: BorderRadius.circular(30),
              border: Border.all(color: Colors.white, width: 1.5),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withValues(alpha: 0.12),
                  blurRadius: 8,
                  offset: const Offset(0, 3),
                ),
              ],
            ),
            child: Text(
              '₱${carinderia.startingPrice.toStringAsFixed(0)}',
              style: TextStyle(
                color: isSelected ? Colors.white : AppTheme.textPrimary,
                fontSize: 14,
                fontWeight: FontWeight.w800,
              ),
            ),
          ),
        ),
      ),
    );
  }

  void _showComingSoon(String feature) {
    ScaffoldMessenger.of(
      context,
    ).showSnackBar(SnackBar(content: Text('$feature will be available soon.')));
  }

  @override
  void dispose() {
    FoodService.instance.removeListener(_onDataChanged);
    _searchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppTheme.background,

      // HEADER
      appBar: PreferredSize(
        preferredSize: const Size.fromHeight(62),
        child: Container(
          decoration: const BoxDecoration(
            color: AppTheme.surface,
            border: Border(bottom: BorderSide(color: AppTheme.border)),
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
                    errorBuilder: (_, _, _) => const Text(
                      'SulEats',
                      style: TextStyle(
                        fontSize: 20,
                        fontWeight: FontWeight.w800,
                        color: AppTheme.primaryOrange,
                      ),
                    ),
                  ),
                  InkWell(
                    onTap: () => _showComingSoon('Area selection'),
                    borderRadius: BorderRadius.circular(20),
                    child: const Padding(
                      padding: EdgeInsets.symmetric(horizontal: 8, vertical: 6),
                      child: Row(
                        children: [
                          Icon(
                            Icons.location_on_outlined,
                            size: 18,
                            color: AppTheme.primaryOrange,
                          ),
                          SizedBox(width: 4),
                          Text(
                            'UST Area',
                            style: TextStyle(
                              fontSize: 13.5,
                              fontWeight: FontWeight.w600,
                              color: AppTheme.textPrimary,
                            ),
                          ),
                          SizedBox(width: 2),
                          Icon(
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

      // MAIN CONTENT
      body: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(
          AppTheme.screenPadding,
          24,
          AppTheme.screenPadding,
          28,
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Nearby eats',
              style: TextStyle(
                fontSize: 26,
                fontWeight: FontWeight.w800,
                color: AppTheme.textPrimary,
                letterSpacing: -0.4,
              ),
            ),

            const SizedBox(height: 22),

            // SEARCH BAR AND FILTER BUTTON
            Row(
              children: [
                Expanded(
                  child: TextField(
                    controller: _searchController,
                    onChanged: (_) {
                      setState(() {});
                    },
                    decoration: InputDecoration(
                      hintText: 'Search food or places',
                      hintStyle: const TextStyle(
                        fontSize: 13,
                        color: AppTheme.textSecondary,
                      ),
                      prefixIcon: const Icon(
                        Icons.search,
                        size: 20,
                        color: AppTheme.textPrimary,
                      ),
                      filled: true,
                      fillColor: Colors.white,
                      contentPadding: const EdgeInsets.symmetric(vertical: 14),
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(12),
                        borderSide: const BorderSide(color: AppTheme.border),
                      ),
                      enabledBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(12),
                        borderSide: const BorderSide(color: AppTheme.border),
                      ),
                      focusedBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(12),
                        borderSide: const BorderSide(
                          color: AppTheme.primaryOrange,
                        ),
                      ),
                    ),
                  ),
                ),

                const SizedBox(width: 10),

                OutlinedButton.icon(
                  onPressed: _showFilters,
                  icon: const Icon(Icons.tune, size: 19),
                  label: Text(
                    _activeFilterCount > 0
                        ? 'Filters $_activeFilterCount'
                        : 'Filters',
                  ),
                  style: OutlinedButton.styleFrom(
                    backgroundColor: Colors.white,
                    foregroundColor: AppTheme.textPrimary,
                    side: const BorderSide(color: AppTheme.border),
                    padding: const EdgeInsets.symmetric(
                      horizontal: 14,
                      vertical: 16,
                    ),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                ),
              ],
            ),

            const SizedBox(height: 20),

            // MAP AND FOOD DIRECTORY TABS
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    _buildViewTab('Map', true),
                    _buildViewTab('Food directory', false),

                    ..._selectedDietary.map(
                      (filter) => _buildActiveFilterChip(filter, () {
                        setState(() {
                          _selectedDietary.remove(filter);
                        });
                      }),
                    ),

                    if (!widget.perksFocused)
                      ..._selectedPerks.map(
                        (filter) => _buildActiveFilterChip(filter, () {
                          setState(() {
                            _selectedPerks.remove(filter);
                          });
                        }),
                      ),
                    if (_maxMealPrice != null)
                      _buildActiveFilterChip(
                        'Max ₱${_maxMealPrice!.toStringAsFixed(_maxMealPrice! % 1 == 0 ? 0 : 2)}',
                        () {
                          setState(() {
                            _maxMealPrice = null;
                            _selectedCarinderiaId = null;
                          });
                        },
                      ),
                  ],
                ),
              ],
            ),

            if (widget.perksFocused) ...[
              const SizedBox(height: 12),
              const Text(
                'Sulit perks',
                style: TextStyle(fontWeight: FontWeight.w600),
              ),
              Wrap(
                spacing: 8,
                children: [
                  for (final perk in _perkOptions)
                    FilterChip(
                      label: Text(perk),
                      selected: _selectedPerks.contains(perk),
                      selectedColor: const Color(0xFFFFE5CC),
                      onSelected: (selected) {
                        setState(() {
                          if (selected) {
                            _selectedPerks.add(perk);
                          } else {
                            _selectedPerks.remove(perk);
                          }
                          _selectedCarinderiaId = null;
                        });
                      },
                    ),
                ],
              ),
            ],

            const SizedBox(height: 16),

            // MAP VIEW
            if (_isMapView) ...[_buildMap(), const SizedBox(height: 20)],

            if (_filteredCarinderias.isEmpty)
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 30),
                child: Center(
                  child: Text(
                    FoodService.instance.catalogLoading ? 'Loading eateries…'
                        : FoodService.instance.error != null ? 'Could not load the eatery catalog.' : 'No matching eateries found.',
                    style: const TextStyle(
                      color: AppTheme.textSecondary,
                      fontSize: 14,
                    ),
                  ),
                ),
              ),

            // CARINDERIA DIRECTORY
            ..._filteredCarinderias.map(
              (carinderia) => CarinderiaCard(
                carinderia: carinderia,
                isSelected: _selectedCarinderiaId == carinderia.id,
                onTap: () => _viewEatery(carinderia),
              ),
            ),

            const SizedBox(height: 16),

            const Divider(color: AppTheme.border),

            const SizedBox(height: 12),

            // PROTOTYPE DISCLAIMER
            const Text(
              'SulEats interactive prototype · '
              'Illustrative establishments, photos, '
              'prices & reviews.\n'
              'No ordering. No real authentication or GPS.',
              style: TextStyle(
                fontSize: 11,
                height: 1.6,
                color: AppTheme.textSecondary,
              ),
            ),
          ],
        ),
      ),

      // EXISTING BOTTOM NAVIGATION BAR
      bottomNavigationBar: SulEatsBottomNavBar(
        currentIndex: 1,
        onTap: _onNavTap,
      ),
    );
  }
}
