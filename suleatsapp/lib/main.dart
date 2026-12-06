import 'package:flutter/material.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'firebase_options.dart';
import 'screens/carinderia_details_screen.dart';
import 'screens/home_screen.dart';
import 'screens/login_screen.dart';
import 'screens/signup_screen.dart';
import 'screens/verify_email_screen.dart';
import 'services/auth_service.dart';
import 'screens/profile_screen.dart';
import 'screens/price_updates_screen.dart';
import 'screens/meal_builder_screen.dart';
import 'theme/app_theme.dart';
import 'screens/nearby_screen.dart';
import 'screens/sulit_perks_screen.dart';
import 'services/food_service.dart';
import 'screens/community_screen.dart';
import 'widgets/review_rating_scope.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Firebase.initializeApp(
    options: DefaultFirebaseOptions.currentPlatform,
  );
  FoodService.instance.start();
  runApp(const SulEatsApp());
}

/// Logged out -> LoginScreen, signed up but unverified -> VerifyEmailScreen,
/// otherwise HomeScreen.
class AuthGate extends StatelessWidget {
  const AuthGate({super.key});

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<User?>(
      stream: FirebaseAuth.instance.userChanges(),
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Scaffold(
            body: Center(
              child: CircularProgressIndicator(color: AppTheme.primaryOrange),
            ),
          );
        }
        final user = snapshot.data;
        if (user == null) return const LoginScreen();
        if (AuthService.needsVerification(user)) {
          return VerifyEmailScreen(email: user.email ?? '');
        }
        return const HomeScreen();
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
      builder: (_, child) => ReviewRatingScope(child: child!),
      home: const AuthGate(),
      routes: {
        '/home': (_) => const HomeScreen(),
        '/signup': (_) => const SignupScreen(),
        '/nearby': (context) {
          final entry = ModalRoute.of(context)?.settings.arguments;
          return NearbyScreen(
            perksFocused: entry == 'perks',
            startInDirectory: entry == 'directory',
          );
        },
        '/sulit-perks': (context) {
          final area = ModalRoute.of(context)?.settings.arguments;
          return SulitPerksScreen(area: area is String ? area : 'UST Area');
        },
        '/community': (_) => const CommunityScreen(),
        '/profile': (_) => const ProfileScreen(),
        '/my-price-updates': (_) => const PriceUpdatesScreen(),
        '/price-verification': (_) => const PriceUpdatesScreen(adminQueue: true),
        '/meal-builder': (_) => const MealBuilderScreen(),
        '/carinderia-details': (_) => const CarinderiaDetailsScreen(),
      },
    );
  }
}
