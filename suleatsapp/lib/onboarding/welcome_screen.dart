import 'package:flutter/material.dart';

import 'onboarding_theme.dart';

class WelcomeScreen extends StatelessWidget {
  const WelcomeScreen({
    super.key,
    required this.onCreateAccount,
    required this.onLogin,
    required this.onExplore,
  });

  final VoidCallback onCreateAccount;
  final VoidCallback onLogin;
  final VoidCallback onExplore;

  @override
  Widget build(BuildContext context) => Theme(
    data: OnboardingTheme.of(context),
    child: Scaffold(
      backgroundColor: OnboardingTheme.cream,
      body: SafeArea(
        child: LayoutBuilder(
          builder: (context, viewport) => SingleChildScrollView(
            child: ConstrainedBox(
              constraints: BoxConstraints(minHeight: viewport.maxHeight),
              child: Center(
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 440),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 24,
                      vertical: 32,
                    ),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Center(
                          child: Image.asset(
                            OnboardingTheme.logo,
                            width: 268,
                            fit: BoxFit.contain,
                            semanticLabel: 'SulEats',
                          ),
                        ),
                        const SizedBox(height: 16),
                        const Text(
                          'Make every meal sulit.',
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            fontSize: 23,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                        const SizedBox(height: 40),
                        FilledButton(
                          style: OnboardingTheme.primaryButton,
                          onPressed: onCreateAccount,
                          child: const Text('Create an account'),
                        ),
                        const SizedBox(height: 12),
                        OutlinedButton(
                          style: OutlinedButton.styleFrom(
                            foregroundColor: OnboardingTheme.action,
                            minimumSize: const Size.fromHeight(52),
                            side: const BorderSide(
                              color: OnboardingTheme.action,
                            ),
                            textStyle: const TextStyle(
                              fontSize: 17,
                              fontWeight: FontWeight.w700,
                            ),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(20),
                            ),
                          ),
                          onPressed: onLogin,
                          child: const Text('Log in'),
                        ),
                        const SizedBox(height: 8),
                        TextButton(
                          onPressed: onExplore,
                          style: TextButton.styleFrom(
                            minimumSize: const Size.fromHeight(48),
                            foregroundColor: OnboardingTheme.action,
                          ),
                          child: const Text('Explore SulEats'),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    ),
  );
}
