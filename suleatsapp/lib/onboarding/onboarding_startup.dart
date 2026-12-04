import 'package:flutter/material.dart';

import 'onboarding_preferences.dart';
import 'onboarding_screen.dart';
import 'onboarding_theme.dart';
import 'welcome_screen.dart';

/// Receives the resolved session from the app's authentication gate.
/// Pass null while the initial session is loading.
class OnboardingStartup extends StatefulWidget {
  const OnboardingStartup({
    super.key,
    required this.isAuthenticated,
    required this.homeBuilder,
    required this.onCreateAccount,
    required this.onLogin,
    required this.onExplore,
    this.store,
  });

  final bool? isAuthenticated;
  final WidgetBuilder homeBuilder;
  final ValueChanged<BuildContext> onCreateAccount;
  final ValueChanged<BuildContext> onLogin;
  final ValueChanged<BuildContext> onExplore;
  final OnboardingStore? store;

  @override
  State<OnboardingStartup> createState() => _OnboardingStartupState();
}

class _OnboardingStartupState extends State<OnboardingStartup> {
  late OnboardingStore _store;
  Future<bool>? _completion;
  bool _completedThisSession = false;

  @override
  void initState() {
    super.initState();
    _store = widget.store ?? OnboardingPreferences();
  }

  @override
  void didUpdateWidget(covariant OnboardingStartup oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.store != widget.store) {
      _store = widget.store ?? OnboardingPreferences();
      _completion = null;
      _completedThisSession = false;
    }
  }

  Future<void> _complete() async {
    final store = _store;
    await store.markComplete();
    if (!mounted || store != _store) return;
    setState(() => _completedThisSession = true);
  }

  @override
  Widget build(BuildContext context) {
    if (widget.isAuthenticated == null) return const _Splash();
    if (widget.isAuthenticated == true) return widget.homeBuilder(context);
    if (_completedThisSession) return _welcome(context);
    return FutureBuilder<bool>(
      future: _completion ??= _store.isComplete(),
      builder: (context, snapshot) {
        if (snapshot.connectionState != ConnectionState.done) {
          return const _Splash();
        }
        if (snapshot.hasError) {
          return _Splash(
            onRetry: () => setState(() => _completion = _store.isComplete()),
          );
        }
        if (snapshot.data != true) {
          return OnboardingScreen(onComplete: _complete);
        }
        return _welcome(context);
      },
    );
  }

  Widget _welcome(BuildContext context) => WelcomeScreen(
    onCreateAccount: () => widget.onCreateAccount(context),
    onLogin: () => widget.onLogin(context),
    onExplore: () => widget.onExplore(context),
  );
}

class _Splash extends StatelessWidget {
  const _Splash({this.onRetry});

  final VoidCallback? onRetry;

  @override
  Widget build(BuildContext context) => Theme(
    data: OnboardingTheme.of(context),
    child: Scaffold(
      backgroundColor: OnboardingTheme.cream,
      body: SafeArea(
        child: Center(
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Column(
              key: const Key('onboarding-splash'),
              mainAxisSize: MainAxisSize.min,
              children: [
                Image.asset(
                  OnboardingTheme.logo,
                  width: 220,
                  semanticLabel: 'SulEats',
                ),
                if (onRetry != null) ...[
                  const SizedBox(height: 20),
                  const Text('Could not load your onboarding progress.'),
                  TextButton(
                    onPressed: onRetry,
                    child: const Text('Try again'),
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
    ),
  );
}
