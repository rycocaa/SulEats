import 'package:flutter/material.dart';

import '../theme/app_theme.dart';
import '../theme/community_theme.dart';

class FoodStallIllustration extends StatelessWidget {
  const FoodStallIllustration({super.key});

  @override
  Widget build(BuildContext context) => Image.asset(
    'assets/onboarding/eatery-stall.png',
    fit: BoxFit.contain,
    alignment: Alignment.center,
    excludeFromSemantics: true,
  );
}

class SoupAndWaterIllustration extends StatelessWidget {
  const SoupAndWaterIllustration({super.key});

  @override
  Widget build(BuildContext context) =>
      const CustomPaint(painter: _SoupAndWater());
}

class _SoupAndWater extends CustomPainter {
  const _SoupAndWater();

  @override
  void paint(Canvas canvas, Size size) {
    canvas.save();
    canvas.scale(size.width / 64, size.height / 64);
    final paint = Paint();
    canvas.drawOval(
      const Rect.fromLTWH(7, 51, 51, 8),
      paint..color = const Color(0x24B74A00),
    );
    final glass = Path()
      ..moveTo(39, 13)
      ..lineTo(61, 13)
      ..lineTo(57, 48)
      ..quadraticBezierTo(50, 52, 43, 48)
      ..close();
    canvas.drawPath(glass, paint..color = const Color(0xFFF2FCFF));
    final water = Path()
      ..moveTo(41, 27)
      ..quadraticBezierTo(50, 24, 59, 27)
      ..lineTo(57, 47)
      ..quadraticBezierTo(50, 50, 43, 47)
      ..close();
    canvas.drawPath(water, paint..color = const Color(0xFF92C9D7));
    canvas.drawOval(
      const Rect.fromLTWH(39, 10, 22, 7),
      paint..color = const Color(0xFFCDECF4),
    );
    final bowl = Path()
      ..moveTo(3, 35)
      ..quadraticBezierTo(6, 56, 24, 56)
      ..quadraticBezierTo(42, 56, 45, 35)
      ..close();
    canvas.drawPath(bowl, paint..color = CommunityTheme.action);
    canvas.drawOval(
      const Rect.fromLTWH(3, 28, 42, 15),
      paint..color = const Color(0xFFFFF3DD),
    );
    canvas.drawOval(
      const Rect.fromLTWH(6, 30, 36, 10),
      paint..color = const Color(0xFFF6AF59),
    );
    canvas.drawOval(
      const Rect.fromLTWH(18, 33, 9, 4),
      paint..color = AppTheme.greenText,
    );
    final steam = Path()
      ..moveTo(17, 24)
      ..cubicTo(23, 18, 12, 16, 18, 10)
      ..moveTo(27, 22)
      ..cubicTo(33, 16, 23, 14, 29, 8);
    canvas.drawPath(
      steam,
      Paint()
        ..color = const Color(0xFFFDF2DD)
        ..strokeWidth = 2.5
        ..strokeCap = StrokeCap.round
        ..style = PaintingStyle.stroke,
    );
    canvas.restore();
  }

  @override
  bool shouldRepaint(_SoupAndWater oldDelegate) => false;
}
