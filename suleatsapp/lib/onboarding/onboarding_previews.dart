import 'package:flutter/material.dart';

import 'onboarding_theme.dart';

class BudgetOnboardingPreview extends StatelessWidget {
  const BudgetOnboardingPreview({super.key});

  @override
  Widget build(BuildContext context) => _PreviewPanel(
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Container(
          padding: const EdgeInsets.all(10),
          decoration: BoxDecoration(
            color: OnboardingTheme.action,
            borderRadius: BorderRadius.circular(17),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const Text(
                'What’s your budget today?',
                style: TextStyle(
                  color: Colors.white,
                  fontWeight: FontWeight.w700,
                  fontSize: 13,
                  height: 1.2,
                ),
              ),
              const SizedBox(height: 6),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 4,
                ),
                decoration: BoxDecoration(
                  border: Border.all(color: OnboardingTheme.peach),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: const Text(
                  '₱100',
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 26,
                    height: 1.15,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ),
              const SizedBox(height: 6),
              LayoutBuilder(
                builder: (context, constraints) {
                  const gap = 6.0;
                  final minWidth = MediaQuery.textScalerOf(context).scale(54);
                  final columns = constraints.maxWidth >= 4 * minWidth + 3 * gap
                      ? 4
                      : 2;
                  final width =
                      (constraints.maxWidth - (columns - 1) * gap) / columns;
                  return Wrap(
                    spacing: gap,
                    runSpacing: gap,
                    children: [
                      for (final price in [75, 100, 125, 150])
                        Container(
                          width: width,
                          padding: const EdgeInsets.symmetric(vertical: 5),
                          decoration: BoxDecoration(
                            color: price == 100
                                ? Colors.white
                                : const Color(0x0DFFFFFF),
                            border: Border.all(color: OnboardingTheme.peach),
                            borderRadius: BorderRadius.circular(9),
                          ),
                          child: Text(
                            '₱$price',
                            textAlign: TextAlign.center,
                            style: TextStyle(
                              fontSize: 12,
                              height: 1.2,
                              fontWeight: FontWeight.w800,
                              color: price == 100
                                  ? OnboardingTheme.action
                                  : Colors.white,
                            ),
                          ),
                        ),
                    ],
                  );
                },
              ),
              const SizedBox(height: 6),
              const _StaticAction(
                label: 'Find meals',
                icon: Icons.arrow_forward,
                verticalPadding: 6,
              ),
            ],
          ),
        ),
        const SizedBox(height: 8),
        const _MealResultPreview(),
      ],
    ),
  );
}

class _MealResultPreview extends StatelessWidget {
  const _MealResultPreview();

  @override
  Widget build(BuildContext context) => Container(
    clipBehavior: Clip.antiAlias,
    decoration: BoxDecoration(
      color: Colors.white,
      border: Border.all(color: OnboardingTheme.border),
      borderRadius: BorderRadius.circular(14),
    ),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Stack(
          children: [
            Image.asset(
              'assets/onboarding/inasal.jpg',
              height: MediaQuery.sizeOf(context).height < 700 ? 76 : 112,
              width: double.infinity,
              fit: BoxFit.cover,
              excludeFromSemantics: true,
            ),
            const PositionedDirectional(
              top: 8,
              end: 8,
              child: _Pill('₱95', surface: Colors.white),
            ),
          ],
        ),
        const Padding(
          padding: EdgeInsets.symmetric(horizontal: 10, vertical: 6),
          child: Wrap(
            alignment: WrapAlignment.spaceBetween,
            crossAxisAlignment: WrapCrossAlignment.center,
            spacing: 8,
            runSpacing: 4,
            children: [
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Chicken Inasal + Rice',
                    style: TextStyle(fontWeight: FontWeight.w800),
                  ),
                  Text(
                    'Green Place',
                    style: TextStyle(
                      fontSize: 11,
                      color: OnboardingTheme.muted,
                    ),
                  ),
                ],
              ),
              _Pill('₱5 left', green: true),
            ],
          ),
        ),
      ],
    ),
  );
}

class NearbyOnboardingPreview extends StatelessWidget {
  const NearbyOnboardingPreview({super.key});

  @override
  Widget build(BuildContext context) => _PreviewPanel(
    child: ClipRRect(
      borderRadius: BorderRadius.circular(17),
      child: ColoredBox(
        color: const Color(0xFFF1E7D9),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            AspectRatio(
              aspectRatio: MediaQuery.sizeOf(context).height < 700
                  ? 2.05
                  : 1.28,
              child: CustomPaint(
                painter: const _IllustrativeMap(),
                child: Stack(
                  children: [
                    const Align(
                      alignment: Alignment(-.92, -.91),
                      child: DecoratedBox(
                        decoration: BoxDecoration(
                          color: OnboardingTheme.paper,
                          borderRadius: BorderRadius.all(Radius.circular(14)),
                          boxShadow: [
                            BoxShadow(color: Color(0x19000000), blurRadius: 5),
                          ],
                        ),
                        child: Padding(
                          padding: EdgeInsets.symmetric(
                            horizontal: 10,
                            vertical: 8,
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              _Location('UST Area'),
                              SizedBox(width: 20),
                              Icon(Icons.keyboard_arrow_down, size: 18),
                            ],
                          ),
                        ),
                      ),
                    ),
                    for (final point in const [
                      Alignment(-.63, -.16),
                      Alignment(.55, -.30),
                      Alignment(-.82, .53),
                      Alignment(.72, .60),
                    ])
                      Align(alignment: point, child: const _MapPin()),
                    const Align(
                      alignment: Alignment(-.05, .25),
                      child: _MapPin(highlight: true),
                    ),
                  ],
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.all(8),
              child: Container(
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(14),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Row(
                      children: [
                        ClipRRect(
                          borderRadius: BorderRadius.circular(10),
                          child: Image.asset(
                            'assets/onboarding/siomai.jpg',
                            width: 62,
                            height: 62,
                            fit: BoxFit.cover,
                            excludeFromSemantics: true,
                          ),
                        ),
                        const SizedBox(width: 10),
                        const Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'Green Place',
                                style: TextStyle(
                                  fontSize: 16,
                                  fontWeight: FontWeight.w800,
                                ),
                              ),
                              Text(
                                'Kainan · 0.3 km',
                                style: TextStyle(
                                  fontSize: 12,
                                  color: OnboardingTheme.muted,
                                ),
                              ),
                              SizedBox(height: 3),
                              Wrap(
                                crossAxisAlignment: WrapCrossAlignment.center,
                                spacing: 4,
                                children: [
                                  _Stars(size: 12),
                                  Text(
                                    '5.0 (1)',
                                    style: TextStyle(fontSize: 11),
                                  ),
                                ],
                              ),
                            ],
                          ),
                        ),
                        const Icon(
                          Icons.chevron_right,
                          size: 18,
                          color: OnboardingTheme.action,
                        ),
                      ],
                    ),
                    const SizedBox(height: 9),
                    const _StaticAction(
                      label: 'Get directions · 4 min (300 m)',
                      icon: Icons.location_on_outlined,
                      background: OnboardingTheme.cream,
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    ),
  );
}

class CommunityOnboardingPreview extends StatelessWidget {
  const CommunityOnboardingPreview({super.key});

  @override
  Widget build(BuildContext context) => _PreviewPanel(
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Container(
          decoration: BoxDecoration(
            color: OnboardingTheme.orange,
            borderRadius: BorderRadius.circular(13),
          ),
          padding: const EdgeInsets.all(9),
          child: const _StaticAction(label: 'Create a post', icon: Icons.add),
        ),
        const SizedBox(height: 8),
        const Wrap(
          spacing: 5,
          runSpacing: 5,
          alignment: WrapAlignment.spaceBetween,
          children: [
            _Pill('All', filter: true),
            _Pill('Sulit Finds', filter: true, selected: true),
            _Pill('Reviews', filter: true),
            _Pill('Prices', filter: true),
          ],
        ),
        const SizedBox(height: 8),
        const Text(
          'Sulit finds',
          style: TextStyle(fontSize: 17, fontWeight: FontWeight.w800),
        ),
        const SizedBox(height: 7),
        Container(
          padding: const EdgeInsets.all(10),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: OnboardingTheme.border),
          ),
          child: const Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  CircleAvatar(
                    radius: 16,
                    backgroundColor: OnboardingTheme.peach,
                    foregroundColor: OnboardingTheme.ink,
                    child: Text(
                      'N',
                      style: TextStyle(fontWeight: FontWeight.w700),
                    ),
                  ),
                  SizedBox(width: 8),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Nicole',
                          style: TextStyle(fontWeight: FontWeight.w800),
                        ),
                        Text(
                          '1h ago',
                          style: TextStyle(
                            fontSize: 10,
                            color: OnboardingTheme.muted,
                          ),
                        ),
                      ],
                    ),
                  ),
                  _Pill('Sulit find', green: true, icon: Icons.auto_awesome),
                  SizedBox(width: 4),
                  Icon(
                    Icons.more_vert,
                    size: 17,
                    color: OnboardingTheme.action,
                  ),
                ],
              ),
              SizedBox(height: 7),
              _Location('Green Place', emphasize: true),
              SizedBox(height: 4),
              _Stars(size: 15),
              Text(
                'Eatery rating · ★ 5.0 (1)',
                style: TextStyle(fontSize: 11, color: OnboardingTheme.muted),
              ),
              SizedBox(height: 6),
              Wrap(
                spacing: 4,
                runSpacing: 4,
                children: [
                  _Pill('Worth the price'),
                  _Pill('Good portions'),
                  _Pill('Masarap'),
                  _Pill('Clean place'),
                ],
              ),
              SizedBox(height: 7),
              Text(
                'Favorite karinderya, super sulit!',
                style: TextStyle(fontSize: 12),
              ),
              Divider(height: 15, color: OnboardingTheme.border),
              Row(
                children: [
                  Expanded(
                    child: _PreviewReaction(Icons.thumb_up_outlined, 'Helpful'),
                  ),
                  SizedBox(
                    height: 16,
                    child: VerticalDivider(
                      width: 1,
                      color: OnboardingTheme.border,
                    ),
                  ),
                  Expanded(
                    child: _PreviewReaction(
                      Icons.mode_comment_outlined,
                      'Comment',
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ],
    ),
  );
}

class _PreviewPanel extends StatelessWidget {
  const _PreviewPanel({required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.all(11),
    decoration: BoxDecoration(
      color: OnboardingTheme.paper,
      borderRadius: BorderRadius.circular(24),
      boxShadow: const [
        BoxShadow(
          color: Color(0x1A8A4619),
          blurRadius: 15,
          offset: Offset(0, 7),
        ),
      ],
    ),
    child: child,
  );
}

class _StaticAction extends StatelessWidget {
  const _StaticAction({
    required this.label,
    required this.icon,
    this.background = Colors.white,
    this.verticalPadding = 8,
  });

  final String label;
  final IconData icon;
  final Color background;
  final double verticalPadding;

  @override
  Widget build(BuildContext context) => Container(
    padding: EdgeInsets.symmetric(horizontal: 8, vertical: verticalPadding),
    decoration: BoxDecoration(
      color: background,
      borderRadius: BorderRadius.circular(10),
    ),
    child: Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        if (icon != Icons.arrow_forward) ...[
          Icon(icon, size: 16, color: OnboardingTheme.action),
          const SizedBox(width: 6),
        ],
        Flexible(
          child: Text(
            label,
            textAlign: TextAlign.center,
            style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w700),
          ),
        ),
        if (icon == Icons.arrow_forward) ...[
          const SizedBox(width: 6),
          Icon(icon, size: 16, color: OnboardingTheme.action),
        ],
      ],
    ),
  );
}

class _Location extends StatelessWidget {
  const _Location(this.label, {this.emphasize = false});

  final String label;
  final bool emphasize;

  @override
  Widget build(BuildContext context) => Row(
    mainAxisSize: MainAxisSize.min,
    children: [
      const Icon(
        Icons.location_on_outlined,
        size: 15,
        color: OnboardingTheme.action,
      ),
      const SizedBox(width: 3),
      Flexible(
        child: Text(
          label,
          style: TextStyle(
            fontSize: 13,
            color: emphasize ? OnboardingTheme.action : OnboardingTheme.ink,
            fontWeight: emphasize ? FontWeight.w800 : FontWeight.w600,
          ),
        ),
      ),
      if (emphasize)
        const Icon(
          Icons.chevron_right,
          size: 14,
          color: OnboardingTheme.action,
        ),
    ],
  );
}

class _Stars extends StatelessWidget {
  const _Stars({required this.size});

  final double size;

  @override
  Widget build(BuildContext context) => Semantics(
    label: '5 out of 5 stars',
    child: Row(
      mainAxisSize: MainAxisSize.min,
      children: List.filled(
        5,
        Icon(Icons.star, size: size, color: OnboardingTheme.action),
      ),
    ),
  );
}

class _Pill extends StatelessWidget {
  const _Pill(
    this.label, {
    this.filter = false,
    this.selected = false,
    this.green = false,
    this.surface,
    this.icon,
  });

  final String label;
  final bool filter;
  final bool selected;
  final bool green;
  final Color? surface;
  final IconData? icon;

  @override
  Widget build(BuildContext context) {
    final textColor = green
        ? const Color(0xFF38644D)
        : selected
        ? Colors.white
        : OnboardingTheme.ink;
    final text = Text(
      label,
      style: TextStyle(
        fontSize: filter || surface != null ? 11 : 10,
        fontWeight: green || surface != null
            ? FontWeight.w700
            : FontWeight.w600,
        color: textColor,
      ),
    );
    return Container(
      padding: EdgeInsets.symmetric(horizontal: filter ? 8 : 6, vertical: 4),
      decoration: BoxDecoration(
        color:
            surface ??
            (green
                ? const Color(0xFFE5F0E5)
                : selected
                ? OnboardingTheme.action
                : filter
                ? Colors.white
                : OnboardingTheme.peach),
        border: filter && !selected
            ? Border.all(color: OnboardingTheme.border)
            : null,
        borderRadius: BorderRadius.circular(20),
      ),
      child: icon == null
          ? text
          : Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(icon, size: 11, color: textColor),
                const SizedBox(width: 3),
                text,
              ],
            ),
    );
  }
}

class _PreviewReaction extends StatelessWidget {
  const _PreviewReaction(this.icon, this.label);

  final IconData icon;
  final String label;

  @override
  Widget build(BuildContext context) => Row(
    mainAxisAlignment: MainAxisAlignment.center,
    children: [
      Icon(icon, size: 13, color: OnboardingTheme.muted),
      const SizedBox(width: 4),
      Flexible(
        child: Text(
          label,
          style: const TextStyle(fontSize: 11, color: OnboardingTheme.muted),
        ),
      ),
    ],
  );
}

class _MapPin extends StatelessWidget {
  const _MapPin({this.highlight = false});

  final bool highlight;

  @override
  Widget build(BuildContext context) => Stack(
    alignment: Alignment.center,
    children: [
      if (highlight)
        Container(
          width: 80,
          height: 80,
          decoration: const BoxDecoration(
            color: Color(0x29ED690B),
            shape: BoxShape.circle,
          ),
        ),
      Stack(
        alignment: Alignment.topCenter,
        children: [
          Icon(
            Icons.location_on,
            size: highlight ? 59 : 39,
            color: Colors.white,
          ),
          Padding(
            padding: const EdgeInsets.only(top: 2),
            child: Icon(
              Icons.location_on,
              size: highlight ? 54 : 35,
              color: OnboardingTheme.orange,
            ),
          ),
          Padding(
            padding: EdgeInsets.only(top: highlight ? 10 : 7),
            child: Icon(
              Icons.restaurant,
              size: highlight ? 20 : 13,
              color: Colors.white,
            ),
          ),
        ],
      ),
    ],
  );
}

class _IllustrativeMap extends CustomPainter {
  const _IllustrativeMap();

  static const _roads = [
    [0.07, -.1, .62, 1.05],
    [.25, -.1, .83, 1.05],
    [.47, -.1, 1.02, .92],
    [-.17, .04, .37, 1.03],
    [-.11, .32, .19, 1.05],
    [.08, -.04, -.22, .44],
    [.36, -.08, -.07, .65],
    [.58, -.07, -.10, .92],
    [.80, -.05, .18, 1.07],
    [1.10, .09, .50, 1.02],
    [1.10, .45, .72, 1.05],
    [.04, .68, .25, .49],
    [.40, .31, .58, .17],
    [.45, .69, .66, .52],
  ];

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;
    final park = Path()
      ..moveTo(w * .87, 0)
      ..lineTo(w, 0)
      ..lineTo(w, h * .47)
      ..quadraticBezierTo(w * .71, h * .48, w * .87, 0);
    canvas.drawPath(park, Paint()..color = const Color(0xFFD7E1BE));
    final road = Paint()
      ..color = const Color(0xCFFFFFFF)
      ..strokeWidth = 5;
    for (final line in _roads) {
      canvas.drawLine(
        Offset(w * line[0], h * line[1]),
        Offset(w * line[2], h * line[3]),
        road,
      );
    }
    final river = Path()
      ..moveTo(w * 1.03, h * .24)
      ..cubicTo(w * .90, h * .24, w * .96, h * .50, w * .76, h * .62)
      ..cubicTo(w * .60, h * .74, w * .69, h * .93, w * .59, h * 1.02);
    canvas.drawPath(
      river,
      Paint()
        ..color = const Color(0xFFF5F7ED)
        ..strokeWidth = 24
        ..style = PaintingStyle.stroke,
    );
    canvas.drawPath(
      river,
      Paint()
        ..color = const Color(0xFFBEDAE3)
        ..strokeWidth = 14
        ..style = PaintingStyle.stroke,
    );
  }

  @override
  bool shouldRepaint(_IllustrativeMap oldDelegate) => false;
}
