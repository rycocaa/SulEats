import 'package:flutter/material.dart';
import '../models/carinderia.dart';
import '../models/catalog_filters.dart';
import '../services/food_service.dart';
import '../theme/app_theme.dart';
import '../widgets/bottom_navbar.dart';
import '../widgets/carinderia_card.dart';
import '../widgets/catalog_filter_sheet.dart';
import '../widgets/review_rating_scope.dart';
import '../widgets/suleats_header.dart';

class NearbyScreen extends StatefulWidget {
  final bool perksFocused;
  final bool startInDirectory;

  const NearbyScreen({
    super.key,
    this.perksFocused = false,
    this.startInDirectory = false,
  });

  @override
  State<NearbyScreen> createState() => _NearbyScreenState();
}

class _NearbyScreenState extends State<NearbyScreen> {
  late bool _isMapView = !widget.perksFocused && !widget.startInDirectory;
  String? _selectedCarinderiaId;

  CatalogFilters _filters = const CatalogFilters();

  int get _activeFilterCount => _filters.count;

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
    final ratings = _filters.sort == MealSort.highestRated
        ? ReviewRatingScope.ratingsOf(context)
        : null;
    final matches = <({Carinderia eatery, int? startingPrice})>[];
    for (final eatery in FoodService.instance.carinderias) {
      if (!_filters.matchesPerks(
        eatery.perks,
        requireAny: widget.perksFocused,
      )) {
        continue;
      }
      final matchesName = eatery.name.toLowerCase().contains(query);
      final meals = eatery.meals.where(
        (meal) =>
            (matchesName || meal.name.toLowerCase().contains(query)) &&
            _filters.matchesMeal(meal, matchMealPerks: false),
      );
      if (meals.isEmpty) continue;
      int? startingPrice;
      if (_filters.sort == MealSort.lowestPrice ||
          _filters.sort == MealSort.highestPrice) {
        for (final meal in meals) {
          if (meal.isCompleteMeal &&
              meal.price > 0 &&
              (startingPrice == null || meal.price < startingPrice)) {
            startingPrice = meal.price;
          }
        }
      }
      matches.add((eatery: eatery, startingPrice: startingPrice));
    }
    return _filters
        .order(
          matches,
          price: (match) => match.startingPrice,
          rating: (match) => ratings?.eatery(match.eatery.id).average,
        )
        .map((match) => match.eatery)
        .toList();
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
    final chosen = await showCatalogFilterSheet(context, initial: _filters);
    if (!mounted || chosen == null) return;
    setState(() {
      _filters = chosen;
      _selectedCarinderiaId = null;
    });
    ScaffoldMessenger.of(
      context,
    ).showSnackBar(const SnackBar(content: Text('Filters applied.')));
  }

  Widget _buildMap(List<Carinderia> carinderias, {double height = 300}) {
    return ClipRRect(
      borderRadius: BorderRadius.circular(16),
      child: SizedBox(
        height: height,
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
                for (final carinderia in carinderias)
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

  @override
  void dispose() {
    FoodService.instance.removeListener(_onDataChanged);
    _searchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final carinderias = _filteredCarinderias;
    return Scaffold(
      backgroundColor: AppTheme.background,

      // Shared header: same logo and location alignment as Home and Community.
      appBar: const SulEatsHeader(),

      // MAIN CONTENT
      body: LayoutBuilder(
        builder: (context, viewport) {
          final isWide = viewport.maxWidth >= 1000;
          return Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 1120),
              child: SingleChildScrollView(
                padding: EdgeInsets.fromLTRB(
                  isWide ? 32 : AppTheme.screenPadding,
                  24,
                  isWide ? 32 : AppTheme.screenPadding,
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
                              contentPadding: const EdgeInsets.symmetric(
                                vertical: 14,
                              ),
                              border: OutlineInputBorder(
                                borderRadius: BorderRadius.circular(12),
                                borderSide: const BorderSide(
                                  color: AppTheme.border,
                                ),
                              ),
                              enabledBorder: OutlineInputBorder(
                                borderRadius: BorderRadius.circular(12),
                                borderSide: const BorderSide(
                                  color: AppTheme.border,
                                ),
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

                            ..._filters.dietary.map(
                              (filter) =>
                                  _buildActiveFilterChip(filter.label, () {
                                    setState(() {
                                      _filters = _filters.copyWith(
                                        dietary: {..._filters.dietary}
                                          ..remove(filter),
                                      );
                                      _selectedCarinderiaId = null;
                                    });
                                  }),
                            ),

                            if (!widget.perksFocused)
                              ..._filters.perks.map(
                                (filter) =>
                                    _buildActiveFilterChip(filter.label, () {
                                      setState(() {
                                        _filters = _filters.copyWith(
                                          perks: {..._filters.perks}
                                            ..remove(filter),
                                        );
                                        _selectedCarinderiaId = null;
                                      });
                                    }),
                              ),
                            if (_filters.maxMealPrice != null)
                              _buildActiveFilterChip(
                                'Max ₱${_filters.maxMealPrice!.toStringAsFixed(_filters.maxMealPrice! % 1 == 0 ? 0 : 2)}',
                                () {
                                  setState(() {
                                    _filters = _filters.copyWith(
                                      removeMaxPrice: true,
                                    );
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
                          for (final perk in CatalogPerk.values)
                            FilterChip(
                              label: Text(perk.label),
                              selected: _filters.perks.contains(perk),
                              selectedColor: const Color(0xFFFFE5CC),
                              onSelected: (selected) {
                                setState(() {
                                  final perks = {..._filters.perks};
                                  if (selected) {
                                    perks.add(perk);
                                  } else {
                                    perks.remove(perk);
                                  }
                                  _filters = _filters.copyWith(perks: perks);
                                  _selectedCarinderiaId = null;
                                });
                              },
                            ),
                        ],
                      ),
                    ],

                    const SizedBox(height: 16),

                    // MAP AND DIRECTORY: side-by-side on desktop, stacked on phones.
                    LayoutBuilder(
                      builder: (context, content) {
                        final sideBySide =
                            content.maxWidth >= 900 && _isMapView;

                        Widget directory = Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            if (carinderias.isEmpty)
                              Padding(
                                padding: const EdgeInsets.symmetric(
                                  vertical: 30,
                                ),
                                child: Center(
                                  child: Text(
                                    FoodService.instance.catalogLoading
                                        ? 'Loading eateries…'
                                        : FoodService.instance.error != null
                                        ? 'Could not load the eatery catalog.'
                                        : _filters.dietary.contains(
                                            MealDiet.noSeafood,
                                          )
                                        ? 'No eateries have confirmed seafood-free meals.'
                                        : 'No matching eateries found.',
                                    textAlign: TextAlign.center,
                                    style: const TextStyle(
                                      color: AppTheme.textSecondary,
                                      fontSize: 14,
                                    ),
                                  ),
                                ),
                              ),
                            ...carinderias.map(
                              (carinderia) => Padding(
                                padding: const EdgeInsets.only(bottom: 10),
                                child: CarinderiaCard(
                                  carinderia: carinderia,
                                  isSelected:
                                      _selectedCarinderiaId == carinderia.id,
                                  onTap: () => _viewEatery(carinderia),
                                ),
                              ),
                            ),
                          ],
                        );

                        if (sideBySide) {
                          // Keep the map and directory in one bounded desktop
                          // panel. The old unbounded directory made the Row
                          // taller than the map; when the page scrolled, this
                          // left a large empty column beside the remaining cards.
                          return SizedBox(
                            height: 540,
                            child: Row(
                              crossAxisAlignment: CrossAxisAlignment.stretch,
                              children: [
                                Expanded(
                                  flex: 11,
                                  child: _buildMap(
                                    carinderias,
                                    height: 540,
                                  ),
                                ),
                                const SizedBox(width: 20),
                                Expanded(
                                  flex: 9,
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.stretch,
                                    children: [
                                      Padding(
                                        padding: const EdgeInsets.only(
                                          bottom: 10,
                                        ),
                                        child: Row(
                                          children: [
                                            const Expanded(
                                              child: Text(
                                                'Nearby food spots',
                                                style: TextStyle(
                                                  fontSize: 16,
                                                  fontWeight: FontWeight.w800,
                                                  color: AppTheme.textPrimary,
                                                ),
                                              ),
                                            ),
                                            Text(
                                              '${carinderias.length} found',
                                              style: const TextStyle(
                                                fontSize: 11,
                                                color: AppTheme.textSecondary,
                                              ),
                                            ),
                                          ],
                                        ),
                                      ),
                                      Expanded(
                                        child: carinderias.isEmpty
                                            ? Center(
                                                child: Text(
                                                  FoodService.instance.catalogLoading
                                                      ? 'Loading eateries…'
                                                      : FoodService.instance.error != null
                                                          ? 'Could not load the eatery catalog.'
                                                          : 'No matching eateries found.',
                                                  textAlign: TextAlign.center,
                                                  style: const TextStyle(
                                                    color: AppTheme.textSecondary,
                                                    fontSize: 13,
                                                  ),
                                                ),
                                              )
                                            : Scrollbar(
                                                thumbVisibility: true,
                                                child: ListView.separated(
                                                  primary: false,
                                                  padding: const EdgeInsets.only(
                                                    right: 8,
                                                    bottom: 4,
                                                  ),
                                                  itemCount: carinderias.length,
                                                  separatorBuilder: (_, _) =>
                                                      const SizedBox(height: 10),
                                                  itemBuilder: (context, index) {
                                                    final carinderia =
                                                        carinderias[index];
                                                    return CarinderiaCard(
                                                      carinderia: carinderia,
                                                      isSelected:
                                                          _selectedCarinderiaId ==
                                                          carinderia.id,
                                                      onTap: () =>
                                                          _viewEatery(carinderia),
                                                    );
                                                  },
                                                ),
                                              ),
                                      ),
                                    ],
                                  ),
                                ),
                              ],
                            ),
                          );
                        }

                        return Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            if (_isMapView) ...[
                              _buildMap(carinderias),
                              const SizedBox(height: 18),
                            ],
                            directory,
                          ],
                        );
                      },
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
            ),
          );
        },
      ),

      // EXISTING BOTTOM NAVIGATION BAR
      bottomNavigationBar: SulEatsBottomNavBar(
        currentIndex: 1,
        onTap: _onNavTap,
      ),
    );
  }
}
