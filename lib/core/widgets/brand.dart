import 'package:flutter/material.dart';

import '../config/app_config.dart';
import '../theme/app_theme.dart';

/// Logo X dengan dua pita ungu yang menyilang.
class XLogo extends StatelessWidget {
  const XLogo({super.key, this.size = 96});
  final double size;

  @override
  Widget build(BuildContext context) =>
      CustomPaint(size: Size.square(size), painter: _XPainter());
}

class _XPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width, h = size.height;
    Path band(double a, double b) => Path()
      ..moveTo(a * w, 0)
      ..lineTo((a + .3) * w, 0)
      ..lineTo((b + .3) * w, h)
      ..lineTo(b * w, h)
      ..close();
    Paint fill(List<Color> c) =>
        Paint()..shader = LinearGradient(colors: c).createShader(Offset.zero & size);
    canvas.drawPath(
        band(.7, 0), fill(const [Color(0xFF4B16C9), Color(0xFF7B2FF7)]));
    canvas.drawPath(
        band(0, .7), fill(const [Color(0xFFC9A8FF), Color(0xFF7B2FF7)]));
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

class Wordmark extends StatelessWidget {
  const Wordmark({super.key, this.size = 22});
  final double size;

  @override
  Widget build(BuildContext context) => Text(
        AppConfig.appName,
        style: TextStyle(
          fontSize: size,
          fontWeight: FontWeight.w900,
          fontStyle: FontStyle.italic,
          letterSpacing: 1,
          color: AppTheme.textPrimary,
        ),
      );
}

class GradientButton extends StatelessWidget {
  const GradientButton({
    super.key,
    required this.label,
    required this.onPressed,
    this.icon = Icons.play_arrow_rounded,
  });
  final String label;
  final IconData icon;
  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) => Opacity(
        opacity: onPressed == null ? .5 : 1,
        child: DecoratedBox(
          decoration: BoxDecoration(
            gradient: AppTheme.gradient,
            borderRadius: BorderRadius.circular(16),
          ),
          child: TextButton.icon(
            onPressed: onPressed,
            style: TextButton.styleFrom(
              foregroundColor: Colors.white,
              padding:
                  const EdgeInsets.symmetric(horizontal: 22, vertical: 12),
            ),
            icon: Icon(icon),
            label: Text(label,
                style: const TextStyle(fontWeight: FontWeight.w700)),
          ),
        ),
      );
}
