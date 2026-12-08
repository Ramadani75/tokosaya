import 'package:flutter/material.dart';

/// Widget logo resmi Google dengan ikon 4 warna (Merah, Kuning, Hijau, Biru).
/// Menggunakan aset lokal assets/images/google_logo.png dengan fallback vector CustomPaint.
class GoogleLogo extends StatelessWidget {
  final double size;

  const GoogleLogo({super.key, this.size = 22});

  @override
  Widget build(BuildContext context) {
    return Image.asset(
      'assets/images/google_logo.png',
      width: size,
      height: size,
      fit: BoxFit.contain,
      errorBuilder: (context, error, stackTrace) {
        return CustomPaint(
          size: Size(size, size),
          painter: _GoogleVectorPainter(),
        );
      },
    );
  }
}

class _GoogleVectorPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final double w = size.width;
    final double h = size.height;
    final double cx = w / 2;
    final double cy = h / 2;
    final double r = w / 2;

    final Rect bounds = Rect.fromCircle(center: Offset(cx, cy), radius: r);
    final double strokeWidth = w * 0.22;
    final Rect arcBounds = bounds.deflate(strokeWidth / 2);

    final Paint redPaint = Paint()
      ..color = const Color(0xFFEA4335)
      ..style = PaintingStyle.stroke
      ..strokeWidth = strokeWidth
      ..strokeCap = StrokeCap.butt;

    final Paint yellowPaint = Paint()
      ..color = const Color(0xFFFBBC05)
      ..style = PaintingStyle.stroke
      ..strokeWidth = strokeWidth
      ..strokeCap = StrokeCap.butt;

    final Paint greenPaint = Paint()
      ..color = const Color(0xFF34A853)
      ..style = PaintingStyle.stroke
      ..strokeWidth = strokeWidth
      ..strokeCap = StrokeCap.butt;

    final Paint blueArcPaint = Paint()
      ..color = const Color(0xFF4285F4)
      ..style = PaintingStyle.stroke
      ..strokeWidth = strokeWidth
      ..strokeCap = StrokeCap.butt;

    final Paint blueFillPaint = Paint()
      ..color = const Color(0xFF4285F4)
      ..style = PaintingStyle.fill;

    // 1. Red (top curve)
    canvas.drawArc(arcBounds, 3.14159 * 1.05, 3.14159 * 0.55, false, redPaint);
    // 2. Yellow (left curve)
    canvas.drawArc(arcBounds, 3.14159 * 0.65, 3.14159 * 0.45, false, yellowPaint);
    // 3. Green (bottom curve)
    canvas.drawArc(arcBounds, 3.14159 * 0.15, 3.14159 * 0.55, false, greenPaint);
    // 4. Blue (right arc)
    canvas.drawArc(arcBounds, -3.14159 * 0.25, 3.14159 * 0.45, false, blueArcPaint);

    // 5. Blue horizontal center bar
    final Rect barRect = Rect.fromLTWH(cx - w * 0.05, cy - strokeWidth / 2, w * 0.55, strokeWidth);
    canvas.drawRect(barRect, blueFillPaint);
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
