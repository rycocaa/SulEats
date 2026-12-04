import 'package:flutter/material.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'firebase_options.dart';
import 'models/food.dart';
import 'screens/home_screen.dart';
import 'screens/login_screen.dart';
import 'screens/signup_screen.dart';
import 'screens/profile_screen.dart';
import 'screens/meal_builder_screen.dart';
import 'theme/app_theme.dart';
import 'screens/nearby_screen.dart';
import 'services/food_service.dart';
import 'screens/community_screen.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Firebase.initializeApp(
    options: DefaultFirebaseOptions.currentPlatform,
  );
  FoodService.instance.start();
  runApp(const SulEatsApp());
}

/// Shows HomeScreen when logged in, LoginScreen otherwise.
class AuthGate extends StatelessWidget {
  const AuthGate({super.key});

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<User?>(
      stream: FirebaseAuth.instance.authStateChanges(),
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Scaffold(
            body: Center(
              child: CircularProgressIndicator(color: AppTheme.primaryOrange),
            ),
          );
        }
        return snapshot.hasData ? const HomeScreen() : const LoginScreen();
      },
    );
  }
}

class SulEatsApp extends StatelessWidget {
  const SulEatsApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'SulEats',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.lightTheme,
      home: const AuthGate(),
      routes: {
        '/home': (_) => const HomeScreen(),
        '/signup': (_) => const SignupScreen(),
        '/nearby': (_) => const NearbyScreen(),
        '/community': (_) => const CommunityScreen(),
        '/profile': (_) => const ProfileScreen(),
        '/meal-builder': (_) => const MealBuilderScreen(),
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