import 'package:flutter/material.dart';
import 'models/food.dart';
import 'screens/home_screen.dart';
import 'theme/app_theme.dart';

void main() {
  runApp(const SulEatsApp());
}

class SulEatsApp extends StatelessWidget {
  const SulEatsApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'SulEats',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.lightTheme,
      initialRoute: '/home',
      routes: {
        '/home': (_) => const HomeScreen(),
        '/nearby': (_) => const _PlaceholderScreen(title: 'Explore / Kainan Nearby'),
        '/community': (_) => const _PlaceholderScreen(title: 'Community'),
        '/profile': (_) => const _PlaceholderScreen(title: 'Profile'),
        '/meal-builder': (context) {
          final budget = ModalRoute.of(context)?.settings.arguments as int?;
          return _PlaceholderScreen(
            title: 'Meal Builder',
            subtitle: budget != null ? 'Showing meals for ₱$budget budget' : null,
          );
        },
        '/carinderia-details': (context) {
          final meal = ModalRoute.of(context)?.settings.arguments as FoodItem?;
          return _PlaceholderScreen(
            title: meal?.carinderiaName ?? 'Carinderia Details',
            subtitle: meal != null ? '${meal.name} · ₱${meal.price}' : null,
          );
        },
      },
    );
  }
}

class _PlaceholderScreen extends StatelessWidget {
  final String title;
  final String? subtitle;

  const _PlaceholderScreen({required this.title, this.subtitle});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text(title)),
      body: Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              title,
              style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w700),
            ),
            if (subtitle != null) ...[
              const SizedBox(height: 8),
              Text(
                subtitle!,
                style: const TextStyle(color: AppTheme.textSecondary),
              ),
            ],
          ],
        ),
      ),
    );
  }
}