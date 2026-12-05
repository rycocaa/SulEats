import 'dart:async';

import 'package:flutter/material.dart';
import '../models/carinderia.dart';
import '../models/community_post.dart';
import '../models/food.dart';
import '../services/community_interactions.dart';
import '../services/community_service.dart';
import '../services/firebase_service.dart';
import '../services/food_service.dart';
import '../services/price_update_service.dart';
import '../theme/app_theme.dart';
import '../theme/community_theme.dart';
import '../widgets/bottom_navbar.dart';
import '../widgets/community_form_sheet.dart';
import '../widgets/community_post_interactions.dart';
import '../widgets/eatery_picker.dart';
import '../widgets/food_review_form.dart';
import 'carinderia_details_screen.dart';

class CommunityScreen extends StatefulWidget {
  const CommunityScreen({super.key, this.posts, this.interactions})
    : isPreview = false,
      onPreviewPriceUpdates = null;

  const CommunityScreen.preview({
    super.key,
    required Stream<List<CommunityPost>> this.posts,
    required this.interactions,
    this.onPreviewPriceUpdates,
  }) : isPreview = true;

  final Stream<List<CommunityPost>>? posts;
  final CommunityInteractions? interactions;
  final bool isPreview;
  final ValueChanged<BuildContext>? onPreviewPriceUpdates;

  @override
  State<CommunityScreen> createState() => _CommunityScreenState();
}

enum _PostFilter { all, sulitFinds, reviews, prices }

enum _PostChoice { review, price }

class _CommunityScreenState extends State<CommunityScreen> {
  final _scroll = ScrollController();
  final _viewport = GlobalKey();
  final _inlineCreate = GlobalKey();
  final _floatingOpacity = ValueNotifier(0.0);
  late final _posts = widget.posts ?? CommunityService.instance.watchPosts();
  late final _interactions =
      widget.interactions ??
      (widget.posts == null ? CommunityService.instance : null);
  _PostFilter _filter = _PostFilter.all;
  bool _trackingScheduled = false;
  double? _inlineExitOffset;
  late final Timer _timestampRefresh;

  @override
  void initState() {
    super.initState();
    _scroll.addListener(_updateFloatingOpacity);
    _scheduleVisibilityCheck();
    _timestampRefresh = Timer.periodic(const Duration(minutes: 1), (_) {
      setState(() {});
    });
  }

  void _updateFloatingOpacity() {
    final exitOffset = _inlineExitOffset;
    if (exitOffset == null) {
      _scheduleVisibilityCheck();
      return;
    }
    // Fade with scroll distance after the inline button leaves the viewport.
    _floatingOpacity.value = ((_scroll.offset - exitOffset) / 24).clamp(
      0.0,
      1.0,
    );
  }

  @override
  void dispose() {
    _timestampRefresh.cancel();
    _scroll.dispose();
    _floatingOpacity.dispose();
    super.dispose();
  }

  void _scheduleVisibilityCheck() {
    if (_trackingScheduled) return;
    _trackingScheduled = true;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _trackingScheduled = false;
      if (!mounted || !_scroll.hasClients) return;
      final viewport = _viewport.currentContext?.findRenderObject();
      final button = _inlineCreate.currentContext?.findRenderObject();
      if (viewport is! RenderBox || !viewport.hasSize) return;
      if (button is! RenderBox || !button.hasSize) {
        _floatingOpacity.value = _scroll.offset > 0 ? 1 : 0;
        return;
      }
      final viewportTop = viewport.localToGlobal(Offset.zero).dy;
      final buttonBottom = button
          .localToGlobal(Offset(0, button.size.height))
          .dy;
      _inlineExitOffset = _scroll.offset + buttonBottom - viewportTop;
      _updateFloatingOpacity();
    });
  }

  void _onNavTap(int index) {
    if (index == 2) return;
    if (widget.isPreview) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Only Community is available in this preview.'),
        ),
      );
      return;
    }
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

  void _openEatery(BuildContext context, Carinderia eatery) {
    final target = EateryDetailsTarget(id: eatery.id, navigationIndex: 2);
    if (!widget.isPreview) {
      Navigator.pushNamed(context, '/carinderia-details', arguments: target);
      return;
    }
    Navigator.push(
      context,
      MaterialPageRoute<void>(
        builder: (_) => CarinderiaDetailsScreen(
          target: target,
          carinderia: eatery,
          catalogFoods: sampleSulitFinds,
          posts: _posts,
          interactions: _interactions,
        ),
      ),
    );
  }

  Future<void> _openCreatePost(BuildContext context) async {
    final choice = await showModalBottomSheet<_PostChoice>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      showDragHandle: true,
      builder: (context) => SafeArea(
        top: false,
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Padding(
                padding: EdgeInsets.fromLTRB(12, 0, 12, 8),
                child: Text(
                  'Create a post',
                  style: TextStyle(fontSize: 22, fontWeight: FontWeight.w800),
                ),
              ),
              if (widget.isPreview)
                const Padding(
                  padding: EdgeInsets.fromLTRB(12, 0, 12, 8),
                  child: Text(
                    'Demo reviews and interactions stay in this preview.',
                  ),
                ),
              _PostOption(
                icon: Icons.rate_review_outlined,
                title: 'Write a food review',
                description: 'Was it worth the price?',
                onTap: () => Navigator.pop(context, _PostChoice.review),
              ),
              _PostOption(
                icon: Icons.price_change_outlined,
                title: 'Update a price',
                description: 'Help keep meal prices accurate.',
                onTap: widget.isPreview && widget.onPreviewPriceUpdates == null
                    ? null
                    : () => Navigator.pop(context, _PostChoice.price),
              ),
            ],
          ),
        ),
      ),
    );
    if (!context.mounted) return;
    switch (choice) {
      case _PostChoice.review:
        await showFoodReviewSheet(context, interactions: _interactions);
      case _PostChoice.price:
        if (widget.isPreview) {
          widget.onPreviewPriceUpdates?.call(context);
          return;
        }
        final catalog = FoodService.instance;
        if (catalog.foods.isEmpty && !catalog.catalogLoading) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('No meals are available to update.')),
          );
          return;
        }
        final submitted = await showCommunityFormSheet(
          context,
          dismissible: true,
          builder: (context) => _PriceUpdateForm(catalog: catalog),
        );
        if (submitted == true && context.mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('Price update submitted and pending review.'),
            ),
          );
        }
      case null:
        break;
    }
  }

  @override
  Widget build(BuildContext context) {
    return Theme(
      data: CommunityTheme.apply(Theme.of(context)),
      child: Builder(
        builder: (context) => Scaffold(
          appBar: AppBar(
            automaticallyImplyLeading: false,
            backgroundColor: CommunityTheme.card,
            title: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Flexible(
                  child: Image.asset(
                    'assets/logo/logo_name.png',
                    height: 30,
                    fit: BoxFit.contain,
                    semanticLabel: 'SulEats',
                  ),
                ),
                const SizedBox(width: 12),
                if (widget.isPreview)
                  const Text(
                    'Demo preview',
                    style: TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w700,
                      color: CommunityTheme.action,
                    ),
                  )
                else
                  const Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(
                        Icons.location_on_outlined,
                        size: 18,
                        color: CommunityTheme.action,
                      ),
                      SizedBox(width: 4),
                      Text(
                        'UST Area',
                        style: TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.w600,
                          color: CommunityTheme.ink,
                        ),
                      ),
                    ],
                  ),
              ],
            ),
          ),
          body: SafeArea(
            top: false,
            bottom: false,
            child: NotificationListener<ScrollMetricsNotification>(
              onNotification: (_) {
                _scheduleVisibilityCheck();
                return false;
              },
              child: CustomScrollView(
                key: _viewport,
                controller: _scroll,
                slivers: [
                  SliverPadding(
                    padding: const EdgeInsets.fromLTRB(20, 20, 20, 0),
                    sliver: SliverToBoxAdapter(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text(
                            'Community',
                            style: TextStyle(
                              fontSize: 30,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                          const SizedBox(height: 16),
                          Container(
                            width: double.infinity,
                            padding: const EdgeInsets.all(16),
                            decoration: BoxDecoration(
                              color: AppTheme.primaryOrange,
                              borderRadius: BorderRadius.circular(
                                AppTheme.cardRadius,
                              ),
                            ),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.stretch,
                              children: [
                                const Row(
                                  children: [
                                    Expanded(
                                      child: Column(
                                        crossAxisAlignment:
                                            CrossAxisAlignment.start,
                                        children: [
                                          Text(
                                            'Found something sulit?',
                                            style: TextStyle(
                                              fontSize: 19,
                                              fontWeight: FontWeight.w800,
                                              color: CommunityTheme.ink,
                                            ),
                                          ),
                                          SizedBox(height: 6),
                                          Text(
                                            'Help others find their next meal.',
                                            style: TextStyle(
                                              height: 1.35,
                                              color: CommunityTheme.ink,
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                    SizedBox(width: 8),
                                    Icon(
                                      Icons.forum_outlined,
                                      size: 30,
                                      color: CommunityTheme.ink,
                                    ),
                                  ],
                                ),
                                const SizedBox(height: 10),
                                FilledButton(
                                  key: _inlineCreate,
                                  style: FilledButton.styleFrom(
                                    backgroundColor: CommunityTheme.card,
                                    foregroundColor: CommunityTheme.ink,
                                    minimumSize: const Size(0, 48),
                                    alignment: Alignment.center,
                                    shape: RoundedRectangleBorder(
                                      borderRadius: BorderRadius.circular(12),
                                    ),
                                    textStyle: Theme.of(context)
                                        .textTheme
                                        .labelLarge
                                        ?.copyWith(fontWeight: FontWeight.w600),
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 12,
                                      vertical: 10,
                                    ),
                                  ),
                                  onPressed: () => _openCreatePost(context),
                                  child: const Row(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      Icon(Icons.add),
                                      SizedBox(width: 8),
                                      Flexible(
                                        child: Text(
                                          'Create a post',
                                          textAlign: TextAlign.center,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(height: 16),
                          LayoutBuilder(
                            builder: (context, constraints) {
                              const gap = 8.0;
                              final available = constraints.maxWidth;
                              final minChipWidth = MediaQuery.textScalerOf(
                                context,
                              ).scale(74);
                              final columns =
                                  available >= 4 * minChipWidth + 3 * gap
                                  ? 4
                                  : available >= 2 * minChipWidth + gap
                                  ? 2
                                  : 1;
                              final width =
                                  (available - (columns - 1) * gap) / columns;
                              return Wrap(
                                spacing: gap,
                                runSpacing: 4,
                                children: [
                                  for (final (filter, label) in const [
                                    (_PostFilter.all, 'All'),
                                    (_PostFilter.sulitFinds, 'Sulit Finds'),
                                    (_PostFilter.reviews, 'Reviews'),
                                    (_PostFilter.prices, 'Prices'),
                                  ])
                                    SizedBox(
                                      width: width,
                                      child: ChoiceChip(
                                        label: Center(child: Text(label)),
                                        selected: _filter == filter,
                                        showCheckmark: false,
                                        shape: const StadiumBorder(),
                                        side: BorderSide(
                                          color: _filter == filter
                                              ? CommunityTheme.brand
                                              : AppTheme.border,
                                        ),
                                        labelStyle: TextStyle(
                                          color: _filter == filter
                                              ? CommunityTheme.action
                                              : CommunityTheme.ink,
                                          fontWeight: FontWeight.w600,
                                        ),
                                        padding: const EdgeInsets.symmetric(
                                          horizontal: 2,
                                          vertical: 4,
                                        ),
                                        labelPadding:
                                            const EdgeInsets.symmetric(
                                              horizontal: 2,
                                            ),
                                        selectedColor: CommunityTheme.peach,
                                        backgroundColor: CommunityTheme.card,
                                        onSelected: (_) =>
                                            setState(() => _filter = filter),
                                      ),
                                    ),
                                ],
                              );
                            },
                          ),
                          const SizedBox(height: 14),
                          Text(
                            _filter == _PostFilter.sulitFinds
                                ? 'Sulit finds'
                                : 'Latest posts',
                            style: const TextStyle(
                              fontSize: 20,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                  _buildFeed(),
                ],
              ),
            ),
          ),
          floatingActionButton: ValueListenableBuilder<double>(
            valueListenable: _floatingOpacity,
            builder: (context, opacity, child) => opacity == 0
                ? const SizedBox.shrink()
                : Opacity(opacity: opacity, child: child),
            child: FloatingActionButton(
              tooltip: 'Create a post',
              backgroundColor: CommunityTheme.brand,
              foregroundColor: CommunityTheme.ink,
              onPressed: () => _openCreatePost(context),
              child: const Icon(Icons.add),
            ),
          ),
          bottomNavigationBar: SulEatsBottomNavBar(
            currentIndex: 2,
            onTap: _onNavTap,
          ),
        ),
      ),
    );
  }

  Widget _buildFeed() => StreamBuilder<List<CommunityPost>>(
    stream: _posts,
    builder: (context, snapshot) {
      if (snapshot.hasError) {
        return _feedMessage(
          SubmissionException.messageFor(
            snapshot.error!,
            fallback: 'Could not load Community posts.',
          ),
        );
      }
      if (snapshot.connectionState == ConnectionState.waiting) {
        return const SliverToBoxAdapter(
          child: Padding(
            padding: EdgeInsets.all(24),
            child: Center(
              child: CircularProgressIndicator(semanticsLabel: 'Loading posts'),
            ),
          ),
        );
      }
      final posts = (snapshot.data ?? const <CommunityPost>[])
          .where((post) => post.deletedAt == null)
          .where(
            (post) => switch (_filter) {
              _PostFilter.all => true,
              _PostFilter.reviews => post.isReview,
              _PostFilter.prices => post.isPrice,
              _PostFilter.sulitFinds => post.isSulitFind,
            },
          )
          .toList();
      if (posts.isEmpty) {
        return _feedMessage(switch (_filter) {
          _PostFilter.all => 'No community posts yet.',
          _PostFilter.reviews => 'No food reviews yet.',
          _PostFilter.prices => 'No community price posts yet.',
          _PostFilter.sulitFinds => 'No Sulit Finds yet.',
        });
      }
      final catalog = FoodService.instance;
      return ListenableBuilder(
        listenable: catalog,
        builder: (context, _) {
          final meals = {for (final food in catalog.foods) food.id: food};
          return SliverPadding(
            padding: const EdgeInsets.fromLTRB(20, 12, 20, 88),
            sliver: SliverList.separated(
              itemCount: posts.length,
              separatorBuilder: (_, _) => const SizedBox(height: 12),
              itemBuilder: (context, index) {
                final post = posts[index];
                final id = post.carinderiaId;
                final eatery = id == null
                    ? null
                    : catalog.findCarinderiaById(id);
                final meal = meals[post.foodId];
                final showSulitFind = _filter == _PostFilter.sulitFinds;
                return InteractiveCommunityPost(
                  key: ValueKey(post.id),
                  post: post,
                  interactions: _interactions,
                  eateryName: eatery?.name,
                  mealName: meal?.name,
                  currentPrice: meal?.price,
                  inCommunityFeed: true,
                  showSulitFind: showSulitFind,
                  onViewMeal: !showSulitFind || meal == null
                      ? null
                      : () => Navigator.pushNamed(
                          context,
                          '/meal-builder',
                          arguments: meal,
                        ),
                  onEateryTap: eatery == null
                      ? null
                      : () => _openEatery(context, eatery),
                );
              },
            ),
          );
        },
      );
    },
  );

  Widget _feedMessage(String message) => SliverToBoxAdapter(
    child: Padding(
      padding: const EdgeInsets.fromLTRB(20, 16, 20, 24),
      child: Text(
        message,
        style: const TextStyle(color: AppTheme.textSecondary),
      ),
    ),
  );
}

class _PostOption extends StatelessWidget {
  const _PostOption({
    required this.icon,
    required this.title,
    required this.description,
    this.onTap,
  });

  final IconData icon;
  final String title;
  final String description;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) => ListTile(
    leading: Icon(
      icon,
      color: onTap == null ? AppTheme.textSecondary : CommunityTheme.action,
    ),
    title: Text(
      title,
      style: const TextStyle(
        fontWeight: FontWeight.w700,
        color: CommunityTheme.ink,
      ),
    ),
    subtitle: Text(
      description,
      style: const TextStyle(color: AppTheme.textSecondary),
    ),
    trailing: const Icon(Icons.chevron_right),
    enabled: onTap != null,
    onTap: onTap,
  );
}

class _PriceUpdateForm extends StatefulWidget {
  const _PriceUpdateForm({required this.catalog});

  final FoodService catalog;

  @override
  State<_PriceUpdateForm> createState() => _PriceUpdateFormState();
}

class _PriceUpdateFormState extends State<_PriceUpdateForm> {
  final _price = TextEditingController();
  String? _eateryId;
  String? _foodId;
  bool _saving = false;
  String? _error;

  @override
  void dispose() {
    _price.dispose();
    super.dispose();
  }

  Future<void> _selectEatery() async {
    final selected = await showEateryPicker(
      context,
      catalog: widget.catalog,
      selectedId: _eateryId,
    );
    if (!mounted || selected == null || selected == _eateryId) return;
    setState(() {
      _eateryId = selected;
      _foodId = null;
      _price.clear();
      _error = null;
    });
  }

  Future<void> _submit(FoodItem meal) async {
    if (_saving) return;
    setState(() {
      _saving = true;
      _error = null;
    });
    try {
      await PriceUpdateService.instance.submit(
        foodId: meal.id,
        price: _price.text,
      );
      if (mounted && ModalRoute.of(context)?.isCurrent == true) {
        Navigator.pop(context, true);
      }
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _saving = false;
        _error = SubmissionException.messageFor(
          error,
          fallback: 'Could not submit this price update. Try again.',
        );
      });
    }
  }

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: widget.catalog,
    builder: (context, _) => _buildForm(context),
  );

  Widget _buildForm(BuildContext context) {
    final catalog = widget.catalog;
    final eatery = catalog.findCarinderiaById(_eateryId ?? '');
    final meals =
        eatery?.menuFrom(
          catalog.foods,
          allowLegacyName:
              catalog.findCarinderiaByName(eatery.name)?.id == eatery.id,
        ) ??
        const <FoodItem>[];
    final selectedMeal = meals.any((meal) => meal.id == _foodId)
        ? catalog.findFoodById(_foodId!)
        : null;
    return CommunityFormSheet(
      title: 'Update a price',
      closeTooltip: 'Cancel price update',
      onClose: _saving ? null : () => Navigator.pop(context),
      children: [
        const Text('Help keep meal prices accurate.'),
        const SizedBox(height: 12),
        const Text(
          'Select an eatery',
          style: TextStyle(fontWeight: FontWeight.w700),
        ),
        const SizedBox(height: 6),
        EateryPickerButton(
          eateryName: eatery?.name,
          onPressed: _saving ? null : _selectEatery,
        ),
        const SizedBox(height: 12),
        const Text(
          'Select a meal',
          style: TextStyle(fontWeight: FontWeight.w700),
        ),
        const SizedBox(height: 6),
        DropdownButtonFormField<String>(
          key: ValueKey((_eateryId, selectedMeal?.id)),
          initialValue: selectedMeal?.id,
          isExpanded: true,
          hint: const Text('Choose a meal'),
          decoration: communityFormInput(),
          disabledHint: Text(
            eatery == null ? 'Choose an eatery first' : 'No meals available',
          ),
          items: [
            for (final meal in meals)
              DropdownMenuItem(
                value: meal.id,
                child: Text(meal.name, overflow: TextOverflow.ellipsis),
              ),
          ],
          onChanged: _saving || meals.isEmpty
              ? null
              : (id) {
                  final meal = id == null ? null : catalog.findFoodById(id);
                  if (meal == null) return;
                  setState(() {
                    _foodId = meal.id;
                    _price.text = '${meal.price}';
                    _error = null;
                  });
                },
        ),
        if (selectedMeal != null) ...[
          const SizedBox(height: 12),
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: CommunityTheme.peach,
              borderRadius: BorderRadius.circular(12),
            ),
            child: Text(
              'Current price: ₱${selectedMeal.price}',
              style: const TextStyle(fontWeight: FontWeight.w700),
            ),
          ),
        ],
        const SizedBox(height: 12),
        const Text(
          'Updated price (₱)',
          style: TextStyle(fontWeight: FontWeight.w700),
        ),
        const SizedBox(height: 6),
        TextField(
          controller: _price,
          enabled: !_saving && selectedMeal != null,
          keyboardType: TextInputType.number,
          decoration: communityFormInput(
            hint: 'Enter the updated price',
            error: _error,
          ),
        ),
        const SizedBox(height: 12),
        const Text(
          'The current price stays in place until your update is verified.',
          style: TextStyle(color: AppTheme.textSecondary),
        ),
        const SizedBox(height: 12),
        CommunityFormSubmitButton(
          onPressed: _saving || selectedMeal == null
              ? null
              : () => _submit(selectedMeal),
          label: _saving ? 'Submitting…' : 'Submit Price Update',
        ),
      ],
    );
  }
}
