import 'package:flutter/material.dart';

class ScannerCornersPainter extends CustomPainter {
  final Color color;
  final double strokeWidth;
  final double radius;
  final double length;

  ScannerCornersPainter({
    required this.color,
    this.strokeWidth = 3,
    this.radius = 20,
    this.length = 40,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = color
      ..strokeWidth = strokeWidth
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round;

    final path = Path();

    // Top Left
    path.moveTo(0, length);
    path.lineTo(0, radius);
    path.quadraticBezierTo(0, 0, radius, 0);
    path.lineTo(length, 0);

    // Top Right
    path.moveTo(size.width - length, 0);
    path.lineTo(size.width - radius, 0);
    path.quadraticBezierTo(size.width, 0, size.width, radius);
    path.lineTo(size.width, length);

    // Bottom Right
    path.moveTo(size.width, size.height - length);
    path.lineTo(size.width, size.height - radius);
    path.quadraticBezierTo(
      size.width,
      size.height,
      size.width - radius,
      size.height,
    );
    path.lineTo(size.width - length, size.height);

    // Bottom Left
    path.moveTo(length, size.height);
    path.lineTo(radius, size.height);
    path.quadraticBezierTo(0, size.height, 0, size.height - radius);
    path.lineTo(0, size.height - length);

    canvas.drawPath(path, paint);
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
