import 'package:flutter/material.dart';

import 'onboarding_previews.dart';
import 'onboarding_theme.dart';

class OnboardingScreen extends StatefulWidget {
  const OnboardingScreen({super.key, required this.onComplete});

  final Future<void> Function() onComplete;

  @override
  State<OnboardingScreen> createState() => _OnboardingScreenState();
}

class _OnboardingScreenState extends State<OnboardingScreen> {
  static const _pages = [
    (
      title: 'Set your budget.',
      description: 'Find meals that fit what you can spend today.',
      art: 'budget-bowl.png',
      preview: BudgetOnboardingPreview(),
    ),
    (
      title: 'Explore nearby eateries.',
      description: 'Discover nearby kainan around your area.',
      art: 'eatery-stall.png',
      preview: NearbyOnboardingPreview(),
    ),
    (
      title: 'Share your sulit finds.',
      description: 'Review meals and help others choose their next meal.',
      art: 'community-bubbles.png',
      preview: CommunityOnboardingPreview(),
    ),
  ];

  final _controller = PageController();
  int _page = 0;
  bool _saving = false;
  bool _advancing = false;

  bool get _isLastPage => _page == _pages.length - 1;

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  Future<void> _next() async {
    if (_advancing || _saving) return;
    if (_isLastPage) {
      await _finish();
      return;
    }
    _advancing = true;
    try {
      await _controller.nextPage(
        duration: const Duration(milliseconds: 220),
        curve: Curves.easeOutCubic,
      );
    } finally {
      _advancing = false;
    }
  }

  Future<void> _finish() async {
    if (_saving) return;
    setState(() => _saving = true);
    try {
      await widget.onComplete();
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Could not save your progress. Try again.'),
          ),
        );
      }
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) => Theme(
    data: OnboardingTheme.of(context),
    child: Scaffold(
      backgroundColor: OnboardingTheme.cream,
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 520),
            child: Column(
              children: [
                Padding(
                  padding: const EdgeInsets.fromLTRB(22, 10, 12, 6),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Flexible(
                        child: Image.asset(
                          OnboardingTheme.logo,
                          width: 156,
                          height: 49,
                          alignment: Alignment.centerLeft,
                          fit: BoxFit.contain,
                          semanticLabel: 'SulEats',
                        ),
                      ),
                      TextButton(
                        onPressed: _saving ? null : _finish,
                        style: TextButton.styleFrom(
                          foregroundColor: OnboardingTheme.ink,
                          minimumSize: const Size(48, 48),
                        ),
                        child: const Text('Skip'),
                      ),
                    ],
                  ),
                ),
                Expanded(
                  child: PageView.builder(
                    controller: _controller,
                    itemCount: _pages.length,
                    onPageChanged: (page) => setState(() => _page = page),
                    itemBuilder: (context, index) {
                      final page = _pages[index];
                      return LayoutBuilder(
                        builder: (context, viewport) {
                          final compact = viewport.maxHeight < 520;
                          final intro = _PageIntro(
                            title: page.title,
                            description: page.description,
                            art: page.art,
                            compact: compact,
                          );
                          final preview = Padding(
                            padding: EdgeInsets.fromLTRB(
                              16,
                              0,
                              16,
                              compact ? 4 : 14,
                            ),
                            child: IgnorePointer(child: page.preview),
                          );
                          final standardText =
                              MediaQuery.textScalerOf(context).scale(16) <= 16;
                          if (viewport.maxHeight >= 420 &&
                              viewport.maxWidth >= 320 &&
                              standardText) {
                            return Column(
                              crossAxisAlignment: CrossAxisAlignment.stretch,
                              children: [
                                intro,
                                Expanded(
                                  child: FittedBox(
                                    alignment: Alignment.topCenter,
                                    fit: BoxFit.scaleDown,
                                    child: SizedBox(
                                      width: viewport.maxWidth,
                                      child: preview,
                                    ),
                                  ),
                                ),
                              ],
                            );
                          }
                          return SingleChildScrollView(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.stretch,
                              children: [intro, preview],
                            ),
                          );
                        },
                      );
                    },
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.fromLTRB(18, 8, 18, 12),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Semantics(
                        label: 'Page ${_page + 1} of ${_pages.length}',
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            for (var index = 0; index < _pages.length; index++)
                              Container(
                                width: 9,
                                height: 9,
                                margin: const EdgeInsets.symmetric(
                                  horizontal: 5,
                                ),
                                decoration: BoxDecoration(
                                  shape: BoxShape.circle,
                                  color: _page == index
                                      ? OnboardingTheme.action
                                      : const Color(0xFFE8C9AA),
                                ),
                              ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 14),
                      FilledButton(
                        style: OnboardingTheme.primaryButton,
                        onPressed: _saving ? null : _next,
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Flexible(
                              child: Text(
                                _isLastPage ? 'Get started' : 'Next',
                                textAlign: TextAlign.center,
                              ),
                            ),
                            if (!_isLastPage) ...[
                              const SizedBox(width: 8),
                              const Icon(Icons.arrow_forward, size: 19),
                            ],
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    ),
  );
}

class _PageIntro extends StatelessWidget {
  const _PageIntro({
    required this.title,
    required this.description,
    required this.art,
    required this.compact,
  });

  final String title;
  final String description;
  final String art;
  final bool compact;

  @override
  Widget build(BuildContext context) => CustomPaint(
    painter: const _IntroWave(),
    child: Padding(
      padding: EdgeInsets.fromLTRB(23, compact ? 10 : 20, 12, compact ? 8 : 18),
      child: LayoutBuilder(
        builder: (context, constraints) {
          final artWidth = constraints.maxWidth * 0.30;
          return Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      style: TextStyle(
                        fontSize: compact || constraints.maxWidth < 310
                            ? 25
                            : 30,
                        height: 1.08,
                        fontWeight: FontWeight.w800,
                        color: OnboardingTheme.ink,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      description,
                      style: const TextStyle(
                        fontSize: 15,
                        height: 1.3,
                        color: OnboardingTheme.muted,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 6),
              Image.asset(
                'assets/onboarding/$art',
                width: artWidth,
                height: artWidth * (compact ? 0.9 : 1.15),
                fit: BoxFit.contain,
                excludeFromSemantics: true,
              ),
            ],
          );
        },
      ),
    ),
  );
}

class _IntroWave extends CustomPainter {
  const _IntroWave();

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;
    final wave = Path()
      ..moveTo(0, h * .87)
      ..cubicTo(w * .16, h * .55, w * .34, h * 1.02, w * .52, h * .79)
      ..cubicTo(w * .72, h * .53, w * .77, h * .85, w, h * .63)
      ..lineTo(w, h)
      ..lineTo(0, h)
      ..close();
    canvas.drawPath(wave, Paint()..color = const Color(0xFFFFEDDA));
  }

  @override
  bool shouldRepaint(_IntroWave oldDelegate) => false;
}
