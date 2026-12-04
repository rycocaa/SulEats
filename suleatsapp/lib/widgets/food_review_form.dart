import 'package:flutter/foundation.dart' show setEquals;
import 'package:flutter/material.dart';
import '../models/community_post.dart';
import '../models/food.dart';
import '../services/community_interactions.dart';
import '../services/community_service.dart';
import '../services/firebase_service.dart';
import '../services/food_service.dart';
import '../theme/app_theme.dart';
import '../theme/community_theme.dart';

typedef ReviewSubmit =
    Future<void> Function({
      required String carinderiaId,
      String? foodId,
      required int rating,
      required List<String> reviewTags,
      required String body,
    });
typedef ReviewEdit =
    Future<void> Function(
      CommunityPost review, {
      required String body,
      required int rating,
      required List<String> reviewTags,
    });

Future<void> showFoodReviewSheet(
  BuildContext context, {
  String? initialEateryId,
  CommunityInteractions? interactions,
  CommunityPost? review,
}) async {
  final backend = interactions ?? CommunityService.instance;
  final saved = await showModalBottomSheet<bool>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    isDismissible: false,
    enableDrag: false,
    backgroundColor: CommunityTheme.background,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
    ),
    builder: (context) => Theme(
      data: CommunityTheme.apply(Theme.of(context)),
      child: FoodReviewForm(
        initialEateryId: initialEateryId,
        review: review,
        onSubmit: backend.createReview,
        onEdit: backend.editPost,
      ),
    ),
  );
  if (saved == true && context.mounted) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          backend.isLocalDemo ? 'Demo review saved locally.' : 'Review saved.',
        ),
      ),
    );
  }
}

class FoodReviewForm extends StatefulWidget {
  const FoodReviewForm({
    super.key,
    this.initialEateryId,
    this.review,
    required this.onSubmit,
    this.onEdit,
  }) : assert(review == null || onEdit != null);

  final String? initialEateryId;
  final CommunityPost? review;
  final ReviewSubmit onSubmit;
  final ReviewEdit? onEdit;

  @override
  State<FoodReviewForm> createState() => _FoodReviewFormState();
}

class _FoodReviewFormState extends State<FoodReviewForm> {
  static const _ratingLabels = [
    'Select a rating',
    'Poor',
    'Fair',
    'Good',
    'Very good',
    'Loved it!',
  ];
  final _catalog = FoodService.instance;
  late final _initialEateryId = _catalog
      .findCarinderiaById(widget.initialEateryId ?? '')
      ?.id;
  late CommunityPost? _editing = widget.review;
  late final _body = TextEditingController(text: _editing?.body ?? '');
  late final _tags = {...?_editing?.reviewTags};
  late String? _eateryId = _editing?.carinderiaId ?? _initialEateryId;
  late String? _foodId = _editing?.foodId;
  late int _rating = _editing?.rating ?? 0;
  CommunityPost? _duplicate;
  bool _saving = false;
  bool _confirming = false;
  String? _error;

  bool get _dirty =>
      _body.text != (_editing?.body ?? '') ||
      _rating != (_editing?.rating ?? 0) ||
      _eateryId != (_editing?.carinderiaId ?? _initialEateryId) ||
      _foodId != _editing?.foodId ||
      !setEquals(_tags, _editing?.reviewTags.toSet() ?? const <String>{});

  @override
  void dispose() {
    _body.dispose();
    super.dispose();
  }

  Future<bool> _confirmDiscard() async {
    if (!_dirty) return true;
    if (_confirming) return false;
    _confirming = true;
    final discard = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Discard unsaved changes?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Keep editing'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Discard'),
          ),
        ],
      ),
    );
    _confirming = false;
    return discard == true;
  }

  Future<void> _close() async {
    if (_saving || !await _confirmDiscard() || !mounted) return;
    Navigator.pop(context);
  }

  Future<void> _openExisting(CommunityPost review) async {
    if (!await _confirmDiscard() || !mounted) return;
    setState(() {
      _editing = review;
      _eateryId = review.carinderiaId;
      _foodId = review.foodId;
      _rating = review.rating ?? 0;
      _tags
        ..clear()
        ..addAll(review.reviewTags);
      _body.text = review.body;
      _duplicate = null;
      _error = null;
    });
  }

  Future<void> _submit() async {
    if (_saving) return;
    final eateryId = _eateryId;
    if (eateryId == null || _rating == 0) {
      setState(() => _error = 'Select an eatery and choose a star rating.');
      return;
    }
    setState(() {
      _saving = true;
      _error = null;
      _duplicate = null;
    });
    try {
      final tags = _tags.toList();
      final text = validateReviewContent(
        rating: _rating,
        tags: tags,
        body: _body.text,
      );
      final editing = _editing;
      if (editing == null) {
        await widget.onSubmit(
          carinderiaId: eateryId,
          foodId: _foodId,
          rating: _rating,
          reviewTags: tags,
          body: text,
        );
      } else {
        await widget.onEdit!(
          editing,
          rating: _rating,
          reviewTags: tags,
          body: text,
        );
      }
      if (mounted && ModalRoute.of(context)?.isCurrent == true) {
        Navigator.pop(context, true);
      }
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _saving = false;
        if (error is ActiveReviewException && widget.onEdit != null) {
          _duplicate = error.review;
        }
        _error = SubmissionException.messageFor(
          error,
          fallback: 'Could not save your review. Try again.',
        );
      });
    }
  }

  InputDecoration _input({String? hint, Widget? trailing}) => InputDecoration(
    hintText: hint,
    suffixIcon: trailing,
    filled: true,
    fillColor: Colors.white,
    contentPadding: const EdgeInsets.all(15),
    border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
  );

  Future<void> _selectEatery() async {
    var query = '';
    final selected = await showModalBottomSheet<String>(
      context: context,
      backgroundColor: CommunityTheme.background,
      isScrollControlled: true,
      useSafeArea: true,
      builder: (context) => StatefulBuilder(
        builder: (context, update) => ListenableBuilder(
          listenable: _catalog,
          builder: (context, _) {
            final name = query.trim().toLowerCase();
            final matching =
                _catalog.carinderias
                    .where((item) => item.name.toLowerCase().contains(name))
                    .toList()
                  ..sort(
                    (a, b) =>
                        a.name.toLowerCase().compareTo(b.name.toLowerCase()),
                  );
            return Padding(
              padding: EdgeInsets.only(
                bottom: MediaQuery.viewInsetsOf(context).bottom,
              ),
              child: FractionallySizedBox(
                heightFactor: 0.82,
                child: SafeArea(
                  top: false,
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(20, 12, 20, 0),
                    child: Column(
                      children: [
                        Row(
                          children: [
                            const Expanded(
                              child: Text(
                                'Select an eatery',
                                style: TextStyle(
                                  fontSize: 20,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                            ),
                            IconButton(
                              tooltip: 'Close eatery selector',
                              onPressed: () => Navigator.pop(context),
                              icon: const Icon(Icons.close),
                            ),
                          ],
                        ),
                        TextField(
                          decoration: _input(
                            hint: 'Search eateries',
                          ).copyWith(prefixIcon: const Icon(Icons.search)),
                          onChanged: (value) => update(() => query = value),
                        ),
                        const SizedBox(height: 8),
                        Expanded(
                          child: matching.isEmpty
                              ? Center(
                                  child: Text(
                                    _catalog.catalogLoading
                                        ? 'Loading eateries…'
                                        : 'No matching eateries',
                                  ),
                                )
                              : ListView.builder(
                                  keyboardDismissBehavior:
                                      ScrollViewKeyboardDismissBehavior.onDrag,
                                  itemCount: matching.length,
                                  itemBuilder: (context, index) {
                                    final item = matching[index];
                                    return ListTile(
                                      contentPadding: EdgeInsets.zero,
                                      title: Text(item.name),
                                      trailing: item.id == _eateryId
                                          ? const Icon(
                                              Icons.check,
                                              color: CommunityTheme.action,
                                            )
                                          : null,
                                      onTap: () =>
                                          Navigator.pop(context, item.id),
                                    );
                                  },
                                ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            );
          },
        ),
      ),
    );
    if (!mounted || selected == null || selected == _eateryId) return;
    setState(() {
      _eateryId = selected;
      _foodId = null;
      _error = null;
      _duplicate = null;
    });
  }

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: _catalog,
    builder: (context, _) => _buildForm(context),
  );

  Widget _buildForm(BuildContext context) {
    final editing = _editing;
    final eatery = _catalog.findCarinderiaById(_eateryId ?? '');
    final foods = _catalog.foods;
    final meals = eatery == null
        ? const <FoodItem>[]
        : foods.where(
            (food) => food.carinderiaId != null
                ? food.carinderiaId == eatery.id
                : food.carinderiaName == eatery.name &&
                      _catalog.findCarinderiaByName(eatery.name)?.id ==
                          eatery.id,
          );
    final foodValue = meals.any((item) => item.id == _foodId) ? _foodId : null;
    final theme = Theme.of(context);
    return PopScope<bool>(
      canPop: !_saving && !_dirty,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) _close();
      },
      child: AnimatedPadding(
        duration: const Duration(milliseconds: 160),
        padding: EdgeInsets.only(
          bottom: MediaQuery.viewInsetsOf(context).bottom,
        ),
        child: SafeArea(
          top: false,
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(20, 10, 20, 24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                GestureDetector(
                  behavior: HitTestBehavior.opaque,
                  onVerticalDragEnd: (details) {
                    if ((details.primaryVelocity ?? 0) > 0) _close();
                  },
                  child: SizedBox(
                    height: 16,
                    child: Center(
                      child: Container(
                        width: 36,
                        height: 4,
                        decoration: BoxDecoration(
                          color: AppTheme.border,
                          borderRadius: BorderRadius.circular(4),
                        ),
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 6),
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        editing == null ? 'Write a food review' : 'Edit review',
                        style: const TextStyle(
                          fontSize: 22,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ),
                    IconButton(
                      tooltip: 'Close review',
                      onPressed: _saving ? null : _close,
                      icon: const Icon(Icons.close),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                if (editing != null) ...[
                  Row(
                    children: [
                      const Icon(
                        Icons.location_on_outlined,
                        size: 19,
                        color: CommunityTheme.action,
                      ),
                      const SizedBox(width: 6),
                      Expanded(
                        child: Text(
                          eatery?.name ?? editing.area,
                          style: const TextStyle(fontWeight: FontWeight.w700),
                        ),
                      ),
                    ],
                  ),
                  if (_foodId != null)
                    Padding(
                      padding: const EdgeInsets.only(left: 25, top: 4),
                      child: Text(
                        foods
                                .where((food) => food.id == _foodId)
                                .firstOrNull
                                ?.name ??
                            'Meal review',
                      ),
                    ),
                ] else ...[
                  const Text(
                    'Select an eatery',
                    style: TextStyle(fontWeight: FontWeight.w700),
                  ),
                  const SizedBox(height: 6),
                  OutlinedButton(
                    style: OutlinedButton.styleFrom(
                      backgroundColor: Colors.white,
                      foregroundColor: CommunityTheme.ink,
                      minimumSize: const Size.fromHeight(50),
                      padding: const EdgeInsets.symmetric(horizontal: 15),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                      side: const BorderSide(color: AppTheme.textSecondary),
                    ),
                    onPressed: _saving ? null : _selectEatery,
                    child: Row(
                      children: [
                        const Icon(
                          Icons.search,
                          size: 20,
                          color: CommunityTheme.action,
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Text(
                            eatery?.name ?? 'Choose an eatery',
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                        const Icon(Icons.arrow_drop_down),
                      ],
                    ),
                  ),
                  const SizedBox(height: 12),
                  const Text(
                    'Select a meal (optional)',
                    style: TextStyle(fontWeight: FontWeight.w700),
                  ),
                  const SizedBox(height: 6),
                  DropdownButtonFormField<String>(
                    key: ValueKey((_eateryId, foodValue)),
                    initialValue: foodValue,
                    hint: const Text('Choose a meal'),
                    isExpanded: true,
                    decoration: _input(
                      trailing: foodValue == null
                          ? null
                          : IconButton(
                              tooltip: 'Clear meal selection',
                              onPressed: _saving
                                  ? null
                                  : () => setState(() {
                                      _foodId = null;
                                      _error = null;
                                      _duplicate = null;
                                    }),
                              icon: const Icon(Icons.close, size: 18),
                            ),
                    ),
                    items: [
                      for (final meal in meals)
                        DropdownMenuItem(
                          value: meal.id,
                          child: Text(
                            meal.name,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                    ],
                    onChanged: _saving || meals.isEmpty
                        ? null
                        : (value) => setState(() {
                            _foodId = value;
                            _error = null;
                            _duplicate = null;
                          }),
                  ),
                ],
                const SizedBox(height: 16),
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: CommunityTheme.peach,
                    borderRadius: BorderRadius.circular(16),
                  ),
                  child: Column(
                    children: [
                      const Text(
                        'How was your experience?',
                        textAlign: TextAlign.center,
                        style: TextStyle(fontWeight: FontWeight.w700),
                      ),
                      Wrap(
                        alignment: WrapAlignment.center,
                        children: [
                          for (var star = 1; star <= 5; star++)
                            IconButton(
                              tooltip: star == 1 ? '1 star' : '$star stars',
                              padding: EdgeInsets.zero,
                              iconSize: 30,
                              color: CommunityTheme.action,
                              isSelected: star <= _rating,
                              icon: const Icon(Icons.star_outline),
                              selectedIcon: const Icon(Icons.star),
                              onPressed: _saving
                                  ? null
                                  : () => setState(() => _rating = star),
                            ),
                        ],
                      ),
                      Text(
                        _ratingLabels[_rating],
                        textAlign: TextAlign.center,
                        style: const TextStyle(
                          color: CommunityTheme.action,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 16),
                const Text(
                  'Describe your experience',
                  style: TextStyle(fontWeight: FontWeight.w700),
                ),
                const SizedBox(height: 4),
                Wrap(
                  spacing: 8,
                  runSpacing: 4,
                  children: [
                    for (final tag in CommunityPost.reviewTagOptions)
                      FilterChip(
                        label: Text(tag),
                        selected: _tags.contains(tag),
                        shape: const StadiumBorder(),
                        showCheckmark: false,
                        backgroundColor: Colors.white,
                        selectedColor: CommunityTheme.peach,
                        side: BorderSide(
                          color: _tags.contains(tag)
                              ? CommunityTheme.action
                              : AppTheme.border,
                        ),
                        labelStyle: TextStyle(
                          color: _tags.contains(tag)
                              ? CommunityTheme.action
                              : CommunityTheme.ink,
                        ),
                        onSelected: _saving
                            ? null
                            : (selected) => setState(() {
                                if (selected) {
                                  _tags.add(tag);
                                } else {
                                  _tags.remove(tag);
                                }
                              }),
                      ),
                  ],
                ),
                const SizedBox(height: 12),
                const Text(
                  'Tell us more (optional)',
                  style: TextStyle(fontWeight: FontWeight.w700),
                ),
                const SizedBox(height: 6),
                TextField(
                  controller: _body,
                  enabled: !_saving,
                  maxLength: 1000,
                  minLines: 3,
                  maxLines: 5,
                  textAlign: TextAlign.start,
                  textAlignVertical: TextAlignVertical.top,
                  onChanged: (_) => setState(() {}),
                  decoration: _input(
                    hint: 'What did you like about the food or place?',
                  ),
                ),
                if (_error != null)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 8),
                    child: Semantics(
                      liveRegion: true,
                      child: Text(
                        _error!,
                        style: TextStyle(color: theme.colorScheme.error),
                      ),
                    ),
                  ),
                if (_duplicate case final CommunityPost duplicate)
                  TextButton(
                    onPressed: () => _openExisting(duplicate),
                    child: const Text('Edit existing review'),
                  ),
                FilledButton(
                  style: FilledButton.styleFrom(
                    minimumSize: const Size.fromHeight(AppTheme.buttonHeight),
                    backgroundColor: CommunityTheme.action,
                    foregroundColor: Colors.white,
                    textStyle: const TextStyle(fontWeight: FontWeight.w600),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                  onPressed: _saving ? null : _submit,
                  child: Text(
                    _saving
                        ? (editing == null ? 'Posting…' : 'Saving…')
                        : (editing == null ? 'Post review' : 'Save changes'),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
