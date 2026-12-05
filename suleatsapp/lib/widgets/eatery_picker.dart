import 'package:flutter/material.dart';

import '../services/food_service.dart';
import '../theme/community_theme.dart';
import '../theme/app_theme.dart';

Future<String?> showEateryPicker(
  BuildContext context, {
  required FoodService catalog,
  String? selectedId,
}) {
  var query = '';
  return showModalBottomSheet<String>(
    context: context,
    backgroundColor: CommunityTheme.background,
    isScrollControlled: true,
    useSafeArea: true,
    builder: (context) => StatefulBuilder(
      builder: (context, update) => ListenableBuilder(
        listenable: catalog,
        builder: (context, _) {
          final name = query.trim().toLowerCase();
          final matching =
              catalog.carinderias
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
                        decoration: const InputDecoration(
                          hintText: 'Search eateries',
                          prefixIcon: Icon(Icons.search),
                          filled: true,
                          fillColor: Colors.white,
                          contentPadding: EdgeInsets.all(15),
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.all(Radius.circular(12)),
                          ),
                        ),
                        onChanged: (value) => update(() => query = value),
                      ),
                      const SizedBox(height: 8),
                      Expanded(
                        child: matching.isEmpty
                            ? Center(
                                child: Text(
                                  catalog.catalogLoading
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
                                    trailing: item.id == selectedId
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
}

class EateryPickerButton extends StatelessWidget {
  const EateryPickerButton({
    super.key,
    this.eateryName,
    required this.onPressed,
  });

  final String? eateryName;
  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) => OutlinedButton(
    style: OutlinedButton.styleFrom(
      backgroundColor: Colors.white,
      foregroundColor: CommunityTheme.ink,
      minimumSize: const Size.fromHeight(50),
      padding: const EdgeInsets.symmetric(horizontal: 15),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      side: const BorderSide(color: AppTheme.textSecondary),
    ),
    onPressed: onPressed,
    child: Row(
      children: [
        const Icon(Icons.search, size: 20, color: CommunityTheme.action),
        const SizedBox(width: 10),
        Expanded(
          child: Text(
            eateryName ?? 'Choose an eatery',
            overflow: TextOverflow.ellipsis,
          ),
        ),
        const Icon(Icons.arrow_drop_down),
      ],
    ),
  );
}
