import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import '../screens/carinderia_details_screen.dart';
import '../screens/community_screen.dart';
import '../screens/meal_builder_screen.dart';
import '../screens/price_updates_screen.dart';
import '../theme/app_theme.dart';
import '../widgets/review_rating_scope.dart';
import 'community_preview_interactions.dart';

void main() {
  if (!kDebugMode) {
    throw UnsupportedError('The Community preview requires a debug build.');
  }
  runApp(const CommunityPreviewApp());
}

class CommunityPreviewApp extends StatefulWidget {
  const CommunityPreviewApp({super.key});

  @override
  State<CommunityPreviewApp> createState() => _CommunityPreviewAppState();
}

class _CommunityPreviewAppState extends State<CommunityPreviewApp> {
  final _interactions = CommunityPreviewInteractions();
  late final _posts = _interactions.watchPosts();

  @override
  void dispose() {
    _interactions.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => MaterialApp(
    title: 'SulEats Community Preview',
    debugShowCheckedModeBanner: false,
    theme: AppTheme.lightTheme,
    builder: (_, child) =>
        ReviewRatingScope(previewReviews: _posts, child: child!),
    routes: {
      '/meal-builder': (_) => const MealBuilderScreen(),
      '/carinderia-details': (_) =>
          CarinderiaDetailsScreen(posts: _posts, interactions: _interactions),
    },
    home: CommunityScreen.preview(
      posts: _posts,
      interactions: _interactions,
      onPreviewPriceUpdates: (context) => Navigator.push(
        context,
        MaterialPageRoute<void>(
          builder: (context) => Scaffold(
            appBar: AppBar(title: const Text('Demo price workflow')),
            body: ListView(
              children: [
                ListTile(
                  title: const Text('My demo price updates'),
                  subtitle: const Text(
                    'Pending, approved, and rejected submissions',
                  ),
                  onTap: () => _openPrices(context, adminQueue: false),
                ),
                ListTile(
                  title: const Text('Demo administrator queue'),
                  subtitle: const Text('Review simulated price proposals'),
                  onTap: () => _openPrices(context, adminQueue: true),
                ),
              ],
            ),
          ),
        ),
      ),
    ),
  );

  void _openPrices(BuildContext context, {required bool adminQueue}) {
    Navigator.push(
      context,
      MaterialPageRoute<void>(
        builder: (_) => PriceUpdatesScreen(
          adminQueue: adminQueue,
          repository: _interactions,
          isDemo: true,
        ),
      ),
    );
  }
}
