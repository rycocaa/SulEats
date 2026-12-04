import 'package:flutter/material.dart';

import '../onboarding/onboarding_preferences.dart';
import '../onboarding/onboarding_startup.dart';
import '../theme/app_theme.dart';

void main() => runApp(const _OnboardingPreviewApp());

class _OnboardingPreviewApp extends StatefulWidget {
  const _OnboardingPreviewApp();

  @override
  State<_OnboardingPreviewApp> createState() => _OnboardingPreviewAppState();
}

class _OnboardingPreviewAppState extends State<_OnboardingPreviewApp> {
  static const _scenario = String.fromEnvironment(
    'SULEATS_ONBOARDING_PREVIEW',
    defaultValue: 'first',
  );

  final _store = _PreviewStore(_scenario == 'returning');

  @override
  Widget build(BuildContext context) => MaterialApp(
    title: 'SulEats Onboarding Preview',
    debugShowCheckedModeBanner: false,
    theme: AppTheme.lightTheme,
    home: OnboardingStartup(
      isAuthenticated: _scenario == 'authenticated',
      store: _store,
      homeBuilder: (_) => const _PreviewDestination('Home'),
      onCreateAccount: (context) => _open(context, 'Create an account'),
      onLogin: (context) => _open(context, 'Log in'),
      onExplore: (context) => _open(context, 'Guest Explore'),
    ),
  );

  void _open(BuildContext context, String title) => Navigator.of(
    context,
  ).push(MaterialPageRoute<void>(builder: (_) => _PreviewDestination(title)));
}

class _PreviewDestination extends StatelessWidget {
  const _PreviewDestination(this.title);

  final String title;

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: Text(title)),
    body: const Center(child: Text('Onboarding preview destination')),
  );
}

class _PreviewStore implements OnboardingStore {
  _PreviewStore(this.completed);

  bool completed;

  @override
  Future<bool> isComplete() async => completed;

  @override
  Future<void> markComplete() async => completed = true;
}
