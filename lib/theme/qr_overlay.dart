import 'package:flutter/material.dart';

class QRScannerOverlay extends StatelessWidget {
  const QRScannerOverlay({super.key});

  @override
  Widget build(BuildContext context) {
    return CustomPaint(
      painter: QRCornerPainter(),
      size: Size.infinite,
    );
  }
}

class QRCornerPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = Colors.white.withOpacity(0.9)
      ..strokeWidth = 4
      ..style = PaintingStyle.stroke;

    final path = Path()
      ..moveTo(20, 20)
      ..lineTo(80, 20)
      ..lineTo(80, 80)
      ..moveTo(size.width - 80, 20)
      ..lineTo(size.width - 20, 20)
      ..lineTo(size.width - 20, 80)
      ..moveTo(20, size.height - 80)
      ..lineTo(80, size.height - 80)
      ..lineTo(80, size.height - 20)
      ..moveTo(size.width - 80, size.height - 80)
      ..lineTo(size.width - 20, size.height - 80)
      ..lineTo(size.width - 20, size.height - 20);

    canvas.drawPath(path, paint);
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
