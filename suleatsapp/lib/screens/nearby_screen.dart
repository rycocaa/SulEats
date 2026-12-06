import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';

import '../models/carinderia.dart';
import '../models/catalog_filters.dart';
import '../services/food_service.dart';
import '../theme/app_theme.dart';
import '../widgets/bottom_navbar.dart';
import '../widgets/carinderia_card.dart';
import '../widgets/catalog_filter_sheet.dart';
import '../widgets/review_rating_scope.dart';
import '../widgets/suleats_header.dart';

/// Change this to the applicationId in android/app/build.gradle(.kts).
const String _mapUserAgentPackage = 'com.example.suleatsapp';

/// Centre of the map when no eatery has coordinates (University of Santo Tomas).
const LatLng _ustCenter = LatLng(14.6097, 120.9894);

/// Fill in each eatery's coordinates here (id: LatLng(latitude, longitude)).
/// To get them: Google Maps -> right-click the place -> click the numbers.
/// These take priority over the directions link. Example:
///   'greens_canteen': LatLng(14.6102, 120.9887),
const Map<String, LatLng> _coordinates = <String, LatLng>{};

/// Reads the eatery's coordinates from the table above, or else from its
/// directions link
/// (https://www.google.com/maps/dir/?api=1&destination=LAT,LNG).
/// Returns null when the link has a place name instead of numbers.
LatLng? _pointOf(Carinderia eatery) {
  final known = _coordinates[eatery.id];
  if (known != null) return known;
  final uri = Uri.tryParse(eatery.directionsUrl?.trim() ?? '');
  if (uri == null) return null;
  final destination =
      uri.queryParameters['destination'] ?? uri.queryParameters['daddr'];
  if (destination == null) return null;
  final parts = destination.split(',');
  if (parts.length != 2) return null;
  final lat = double.tryParse(parts[0].trim());
  final lng = double.tryParse(parts[1].trim());
  if (lat == null || lng == null) return null;
  if (lat < -90 || lat > 90 || lng < -180 || lng > 180) return null;
  return LatLng(lat, lng);
}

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

  Widget _buildMap(List<Carinderia> carinderias, {double height = 300}) =>
      _buildRealMap(carinderias, height: height);

  Widget _buildRealMap(List<Carinderia> carinderias, {double height = 300}) {
    final located = <({Carinderia eatery, LatLng point})>[];
    for (final eatery in carinderias) {
      final point = _pointOf(eatery);
      if (point != null) located.add((eatery: eatery, point: point));
    }
    final points = [for (final item in located) item.point];

    final MapOptions options;
    if (points.isEmpty) {
      options = const MapOptions(initialCenter: _ustCenter, initialZoom: 15);
    } else if (points.length == 1) {
      options = MapOptions(initialCenter: points.first, initialZoom: 16);
    } else {
      options = MapOptions(
        initialCameraFit: CameraFit.bounds(
          bounds: LatLngBounds.fromPoints(points),
          padding: const EdgeInsets.all(56),
          maxZoom: 17,
        ),
      );
    }

    return ClipRRect(
      borderRadius: BorderRadius.circular(16),
      child: SizedBox(
        height: height,
        width: double.infinity,
        child: Stack(children: [
          FlutterMap(
          // A new key re-fits the camera when the filtered eateries change.
          key: ValueKey(located.map((item) => item.eatery.id).join('|')),
          options: options,
          children: [
            TileLayer(
              urlTemplate: 'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
              userAgentPackageName: _mapUserAgentPackage,
            ),
            MarkerLayer(
              markers: [
                for (final item in located)
                  Marker(
                    point: item.point,
                    width: 56,
                    height: 40,
                    child: _buildPriceMarker(item.eatery),
                  ),
              ],
            ),
            // Required by the OpenStreetMap license. Keep it.
            const RichAttributionWidget(
              attributions: [
                TextSourceAttribution('OpenStreetMap contributors'),
              ],
            ),
          ],
        ),
          if (located.length < carinderias.length)
            Positioned(
              top: 8,
              left: 8,
              right: 8,
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: 0.92),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Text(
                  located.isEmpty
                      ? 'Eatery locations are not set yet.'
                      : '${carinderias.length - located.length} eateries '
                            'have no map location yet.',
                  style: const TextStyle(
                    fontSize: 11,
                    color: AppTheme.textSecondary,
                  ),
                ),
              ),
            ),
        ]),
      ),
    );
  }

  Widget _buildPriceMarker(Carinderia carinderia) {
    final isSelected = _selectedCarinderiaId == carinderia.id;
    return Tooltip(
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