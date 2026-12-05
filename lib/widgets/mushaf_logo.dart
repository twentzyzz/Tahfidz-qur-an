import 'package:flutter/material.dart';

/// Scalable concept B mark: a cream M above golden open-mushaf pages.
class MushafLogo extends StatelessWidget {
  const MushafLogo({super.key, this.size = 38});

  final double size;

  @override
  Widget build(BuildContext context) => Semantics(
    label: 'Mushaf',
    image: true,
    child: SizedBox.square(
      dimension: size,
      child: CustomPaint(painter: const _MushafLogoPainter()),
    ),
  );
}

class _MushafLogoPainter extends CustomPainter {
  const _MushafLogoPainter();

  @override
  void paint(Canvas canvas, Size size) {
    canvas.save();
    canvas.scale(size.width / 108, size.height / 108);

    final background = RRect.fromRectAndRadius(
      const Rect.fromLTWH(0, 0, 108, 108),
      const Radius.circular(24),
    );
    canvas.drawRRect(
      background,
      Paint()
        ..shader = const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [Color(0xFF09785C), Color(0xFF064735), Color(0xFF003C2D)],
          stops: [0, 0.55, 1],
        ).createShader(const Rect.fromLTWH(0, 0, 108, 108)),
    );

    final initial = Path()
      ..moveTo(28, 40)
      ..cubicTo(37, 35, 43, 38, 54, 53)
      ..cubicTo(65, 38, 71, 35, 80, 40)
      ..lineTo(76, 44)
      ..lineTo(76, 65)
      ..lineTo(70, 65)
      ..lineTo(70, 48)
      ..cubicTo(65, 52, 60, 59, 54, 67)
      ..cubicTo(48, 59, 43, 52, 38, 48)
      ..lineTo(38, 65)
      ..lineTo(32, 65)
      ..lineTo(32, 44)
      ..close();
    canvas.drawPath(initial, Paint()..color = const Color(0xFFF8F0DE));

    final star = Path()
      ..moveTo(54, 19)
      ..lineTo(56.5, 26.5)
      ..lineTo(64, 29)
      ..lineTo(56.5, 31.5)
      ..lineTo(54, 39)
      ..lineTo(51.5, 31.5)
      ..lineTo(44, 29)
      ..lineTo(51.5, 26.5)
      ..close();
    canvas.drawPath(star, Paint()..color = const Color(0xFFF2C65D));

    final pages = Path()
      ..moveTo(26, 68)
      ..cubicTo(37, 63, 46, 67, 54, 75)
      ..cubicTo(62, 67, 71, 63, 82, 68)
      ..lineTo(85, 74)
      ..cubicTo(72, 70, 64, 74, 54, 82)
      ..cubicTo(44, 74, 36, 70, 23, 74)
      ..close();
    canvas.drawPath(pages, Paint()..color = const Color(0xFFD9A52E));

    final highlight = Path()
      ..moveTo(29, 66)
      ..cubicTo(41, 64, 48, 69, 54, 75)
      ..cubicTo(60, 69, 67, 64, 79, 66)
      ..lineTo(82, 69)
      ..cubicTo(69, 67, 62, 72, 54, 78)
      ..cubicTo(46, 72, 39, 67, 26, 69)
      ..close();
    canvas.drawPath(highlight, Paint()..color = const Color(0xFFF6D778));

    final baseLine = Path()
      ..moveTo(24, 78)
      ..quadraticBezierTo(40, 72, 54, 85)
      ..quadraticBezierTo(68, 72, 84, 78);
    canvas.drawPath(
      baseLine,
      Paint()
        ..color = const Color(0xFFE7B647)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.2
        ..strokeCap = StrokeCap.round,
    );
    canvas.restore();
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
