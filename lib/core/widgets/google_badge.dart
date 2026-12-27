import 'package:flutter/material.dart';

/// Logo "G" empat warna Google, digambar langsung tanpa aset.
class GoogleBadge extends StatelessWidget {
  const GoogleBadge({super.key, required this.size});

  final double size;

  @override
  Widget build(BuildContext context) =>
      CustomPaint(size: Size.square(size), painter: const _GoogleBadgePainter());
}

class _GoogleBadgePainter extends CustomPainter {
  const _GoogleBadgePainter();

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final radius = size.width * 0.4;
    final stroke = size.width * 0.19;
    final rect = Rect.fromCircle(center: center, radius: radius);

    final paint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = stroke
      ..strokeCap = StrokeCap.butt;

    paint.color = const Color(0xFFEA4335);
    canvas.drawArc(rect, -2.55, 1.85, false, paint);
    paint.color = const Color(0xFFFBBC05);
    canvas.drawArc(rect, 2.38, 1.4, false, paint);
    paint.color = const Color(0xFF34A853);
    canvas.drawArc(rect, 0.72, 1.72, false, paint);
    paint.color = const Color(0xFF4285F4);
    canvas.drawArc(rect, -0.04, 0.82, false, paint);

    canvas.drawLine(
      center,
      Offset(center.dx + radius + stroke * 0.15, center.dy),
      Paint()
        ..color = const Color(0xFF4285F4)
        ..strokeWidth = stroke
        ..strokeCap = StrokeCap.square,
    );
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
