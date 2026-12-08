import 'package:flutter/material.dart';

/// Icon Kantong Kresek Putih Khas Warung Madura
/// Dibuat simpel, tebal, dan memiliki lipatan lecek natural agar tampak nyata
/// seperti kantong kresek belanjaan kasir warung madura sungguhan.
class KantongKresekIcon extends StatelessWidget {
  final double size;
  final Color color;

  const KantongKresekIcon({
    super.key,
    this.size = 22,
    this.color = Colors.white,
  });

  @override
  Widget build(BuildContext context) {
    return CustomPaint(
      size: Size(size, size),
      painter: _KantongKresekPainter(color: color),
    );
  }
}

class _KantongKresekPainter extends CustomPainter {
  final Color color;

  _KantongKresekPainter({required this.color});

  @override
  void paint(Canvas canvas, Size size) {
    final double w = size.width;
    final double h = size.height;

    final Paint fillPaint = Paint()
      ..color = color
      ..style = PaintingStyle.fill;

    // 1. Siluet Kantong Kresek (T-Shirt Plastic Bag)
    final Path bagPath = Path();
    // Gagang kiri atas
    bagPath.moveTo(w * 0.18, h * 0.06);
    bagPath.lineTo(w * 0.36, h * 0.06);
    // Lengkungan dalam antara dua gagang
    bagPath.quadraticBezierTo(w * 0.38, h * 0.38, w * 0.50, h * 0.40);
    bagPath.quadraticBezierTo(w * 0.62, h * 0.38, w * 0.64, h * 0.06);
    // Gagang kanan atas
    bagPath.lineTo(w * 0.82, h * 0.06);
    // Sisi kanan kresek menggelembung & berlipat natural
    bagPath.quadraticBezierTo(w * 0.87, h * 0.28, w * 0.89, h * 0.50);
    bagPath.lineTo(w * 0.86, h * 0.66);
    bagPath.quadraticBezierTo(w * 0.89, h * 0.82, w * 0.84, h * 0.94);
    // Bagian bawah kresek sedikit bergelombang lecek
    bagPath.quadraticBezierTo(w * 0.68, h * 0.91, w * 0.50, h * 0.95);
    bagPath.quadraticBezierTo(w * 0.32, h * 0.91, w * 0.16, h * 0.94);
    // Sisi kiri kresek berlipat natural
    bagPath.quadraticBezierTo(w * 0.11, h * 0.82, w * 0.14, h * 0.66);
    bagPath.lineTo(w * 0.11, h * 0.50);
    bagPath.quadraticBezierTo(w * 0.13, h * 0.28, w * 0.18, h * 0.06);
    bagPath.close();

    // Lubang pegangan kiri
    final Path leftHole = Path();
    leftHole.addRRect(RRect.fromRectAndRadius(
      Rect.fromLTWH(w * 0.22, h * 0.14, w * 0.09, h * 0.18),
      Radius.circular(w * 0.045),
    ));

    // Lubang pegangan kanan
    final Path rightHole = Path();
    rightHole.addRRect(RRect.fromRectAndRadius(
      Rect.fromLTWH(w * 0.69, h * 0.14, w * 0.09, h * 0.18),
      Radius.circular(w * 0.045),
    ));

    // Gabungkan dengan memotong kedua lubang pegangan dari siluet kantong
    final Path withLeftHole = Path.combine(PathOperation.difference, bagPath, leftHole);
    final Path finalBag = Path.combine(PathOperation.difference, withLeftHole, rightHole);

    canvas.drawPath(finalBag, fillPaint);

    // 2. Garis Lipatan Lecek Natural Khas Plastik Kresek
    final Paint creasePaint = Paint()
      ..color = const Color(0xFF800024).withValues(alpha: 0.38)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.2
      ..strokeCap = StrokeCap.round;

    // Lipatan diagonal tengah (efek plastik tertarik saat dijinjing)
    final Path crease1 = Path();
    crease1.moveTo(w * 0.46, h * 0.43);
    crease1.quadraticBezierTo(w * 0.40, h * 0.62, w * 0.36, h * 0.80);
    canvas.drawPath(crease1, creasePaint);

    // Lipatan sisi kanan
    final Path crease2 = Path();
    crease2.moveTo(w * 0.54, h * 0.46);
    crease2.quadraticBezierTo(w * 0.61, h * 0.64, w * 0.66, h * 0.82);
    canvas.drawPath(crease2, creasePaint);

    // Lipatan melintang di dekat bawah
    final Path crease3 = Path();
    crease3.moveTo(w * 0.26, h * 0.84);
    crease3.quadraticBezierTo(w * 0.50, h * 0.88, w * 0.74, h * 0.83);
    canvas.drawPath(crease3, creasePaint);
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
