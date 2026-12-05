import 'package:flutter/material.dart';

import '../models/catalog_filters.dart';
import '../theme/app_theme.dart';
import '../theme/community_theme.dart';

Future<CatalogFilters?> showCatalogFilterSheet(
  BuildContext context, {
  required CatalogFilters initial,
  int? homeBudget,
  bool prefillBudget = false,
}) => showModalBottomSheet<CatalogFilters>(
  context: context,
  isScrollControlled: true,
  useSafeArea: true,
  showDragHandle: true,
  backgroundColor: CommunityTheme.background,
  shape: const RoundedRectangleBorder(
    borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
  ),
  builder: (_) => _CatalogFilterSheet(
    initial: initial,
    homeBudget: homeBudget,
    prefillBudget: prefillBudget,
  ),
);

class _CatalogFilterSheet extends StatefulWidget {
  const _CatalogFilterSheet({
    required this.initial,
    required this.homeBudget,
    required this.prefillBudget,
  });

  final CatalogFilters initial;
  final int? homeBudget;
  final bool prefillBudget;

  @override
  State<_CatalogFilterSheet> createState() => _CatalogFilterSheetState();
}

class _CatalogFilterSheetState extends State<_CatalogFilterSheet> {
  final _form = GlobalKey<FormState>();
  late final _dietary = {...widget.initial.dietary};
  late final _perks = {...widget.initial.perks};
  late MealSort _sort = widget.initial.sort;
  late final _price = TextEditingController(
    text: switch (widget.initial.maxMealPrice) {
      final price? => price % 1 == 0 ? price.toStringAsFixed(0) : '$price',
      null => widget.prefillBudget ? widget.homeBudget?.toString() : null,
    },
  );

  @override
  void dispose() {
    _price.dispose();
    super.dispose();
  }

  Widget _chip(String label, bool selected, VoidCallback toggle) => FilterChip(
    label: Text(label),
    selected: selected,
    showCheckmark: false,
    selectedColor: CommunityTheme.peach,
    backgroundColor: Colors.white,
    labelStyle: const TextStyle(color: CommunityTheme.ink),
    shape: const StadiumBorder(),
    side: BorderSide(color: selected ? CommunityTheme.brand : AppTheme.border),
    onSelected: (_) => setState(toggle),
  );

  void _apply() {
    if (!_form.currentState!.validate()) return;
    Navigator.pop(
      context,
      CatalogFilters(
        dietary: Set.unmodifiable(_dietary),
        perks: Set.unmodifiable(_perks),
        maxMealPrice: double.tryParse(_price.text.trim()),
        sort: _sort,
      ),
    );
  }

  @override
  Widget build(BuildContext context) => SafeArea(
    top: false,
    child: SingleChildScrollView(
      padding: EdgeInsets.fromLTRB(
        20,
        0,
        20,
        12 + MediaQuery.viewInsetsOf(context).bottom,
      ),
      child: Form(
        key: _form,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              widget.homeBudget == null ? 'Filters' : 'More filters',
              style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w800),
            ),
            const SizedBox(height: 16),
            const _FilterHeading('Dietary preferences'),
            Wrap(
              spacing: 8,
              runSpacing: 4,
              children: [
                for (final diet in MealDiet.values)
                  _chip(diet.label, _dietary.contains(diet), () {
                    if (!_dietary.remove(diet)) _dietary.add(diet);
                  }),
              ],
            ),
            if (_dietary.contains(MealDiet.noSeafood))
              const Text(
                'The catalog does not track seafood. No meals can be confirmed.',
                style: TextStyle(fontSize: 12, color: AppTheme.textSecondary),
              ),
            const SizedBox(height: 14),
            const _FilterHeading('Sulit perks'),
            Wrap(
              spacing: 8,
              runSpacing: 4,
              children: [
                for (final perk in CatalogPerk.values)
                  _chip(perk.label, _perks.contains(perk), () {
                    if (!_perks.remove(perk)) _perks.add(perk);
                  }),
              ],
            ),
            const SizedBox(height: 14),
            const _FilterHeading('Maximum complete meal price'),
            TextFormField(
              controller: _price,
              keyboardType: const TextInputType.numberWithOptions(
                decimal: true,
              ),
              decoration: InputDecoration(
                prefixText: '₱',
                hintText: 'No price limit',
                helperText: widget.homeBudget == null
                    ? null
                    : 'Home budget: ₱${widget.homeBudget}',
                filled: true,
                fillColor: Colors.white,
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(10),
                ),
              ),
              validator: (value) {
                final input = value?.trim() ?? '';
                if (input.isEmpty) return null;
                final price = double.tryParse(input);
                return price != null && price.isFinite && price > 0
                    ? null
                    : 'Enter a valid price.';
              },
            ),
            const SizedBox(height: 14),
            const _FilterHeading('Sort by'),
            Wrap(
              spacing: 8,
              runSpacing: 4,
              children: [
                for (final sort in MealSort.values)
                  _chip(sort.label, _sort == sort, () => _sort = sort),
              ],
            ),
            const SizedBox(height: 14),
            const Text(
              'Community menus cannot guarantee allergen safety. Ask the establishment directly.',
              style: TextStyle(fontSize: 12, color: AppTheme.textSecondary),
            ),
            const SizedBox(height: 16),
            FilledButton(
              style: FilledButton.styleFrom(
                minimumSize: const Size.fromHeight(48),
                backgroundColor: const Color(0xFF302417),
                foregroundColor: Colors.white,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(10),
                ),
              ),
              onPressed: _apply,
              child: const Text('Show matching results'),
            ),
            TextButton(
              style: TextButton.styleFrom(
                foregroundColor: CommunityTheme.action,
              ),
              onPressed: () => setState(() {
                _dietary.clear();
                _perks.clear();
                _price.clear();
                _sort = MealSort.recommended;
              }),
              child: const Text('Clear all'),
            ),
          ],
        ),
      ),
    ),
  );
}

class _FilterHeading extends StatelessWidget {
  const _FilterHeading(this.text);

  final String text;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(bottom: 6),
    child: Text(text, style: const TextStyle(fontWeight: FontWeight.w700)),
  );
}
