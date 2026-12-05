import 'package:flutter/material.dart';

import '../models/food.dart';
import '../theme/app_theme.dart';

/// The parent supplies fixed dimensions so loading never moves the layout.
class FoodPhoto extends StatelessWidget {
  const FoodPhoto({
    super.key,
    required this.food,
    this.iconSize = 32,
    this.imageProvider,
  });

  final FoodItem food;
  final double iconSize;
  final ImageProvider<Object>? imageProvider;

  Widget _placeholder(String label) => Semantics(
    label: label,
    child: ColoredBox(
      color: AppTheme.peachBg,
      child: Center(
        child: Icon(
          Icons.restaurant_menu,
          size: iconSize,
          color: AppTheme.textSecondary,
        ),
      ),
    ),
  );

  @override
  Widget build(BuildContext context) {
    final url = Uri.tryParse(food.imageUrl.trim());
    if (url == null || url.scheme != 'https' || url.host.isEmpty) {
      return _placeholder('Food photo unavailable');
    }
    return Image(
      image:
          imageProvider ??
          NetworkImage(
            url.toString(),
            webHtmlElementStrategy: WebHtmlElementStrategy.fallback,
          ),
      fit: BoxFit.cover,
      semanticLabel: '${food.name} photo',
      frameBuilder: (context, child, frame, synchronous) =>
          synchronous || frame != null
          ? child
          : _placeholder('Loading food photo'),
      errorBuilder: (context, error, stackTrace) =>
          _placeholder('Food photo unavailable'),
    );
  }
}
