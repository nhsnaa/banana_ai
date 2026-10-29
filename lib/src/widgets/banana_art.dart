// Small decorative banana/plant artwork used where a real photo is not needed.
import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../theme/app_colors.dart';

class BananaArt extends StatelessWidget {
  const BananaArt({
    super.key,
    this.height = 150,
    this.label,
    this.accent = AppColors.goldAccent,
  });

  final double height;
  final String? label;
  final Color accent;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: height,
      child: CustomPaint(
        painter: _BananaArtPainter(accent),
        child: Align(
          alignment: Alignment.bottomLeft,
          child: label == null
              ? null
              : Padding(
                  padding: const EdgeInsets.all(16),
                  child: Text(
                    label!,
                    style: TextStyle(
                      color: AppColors.text,
                      fontSize: 24,
                      fontWeight: FontWeight.w900,
                    ),
                  ),
                ),
        ),
      ),
    );
  }
}

class _BananaArtPainter extends CustomPainter {
  _BananaArtPainter(this.accent);

  final Color accent;

  @override
  void paint(Canvas canvas, Size size) {
    final bgPaint = Paint()
      ..shader = LinearGradient(
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
        colors: [accent.withValues(alpha: 0.34), AppColors.cardAlt],
      ).createShader(Offset.zero & size);

    final rrect = RRect.fromRectAndRadius(
      Offset.zero & size,
      const Radius.circular(8),
    );
    canvas.drawRRect(rrect, bgPaint);

    final leafPaint = Paint()
      ..color = AppColors.freshGreen.withValues(alpha: 0.35)
      ..style = PaintingStyle.fill;
    canvas.save();
    canvas.translate(size.width * 0.72, size.height * 0.18);
    canvas.rotate(-0.4);
    canvas.drawOval(
      Rect.fromCenter(center: Offset.zero, width: 90, height: 28),
      leafPaint,
    );
    canvas.restore();

    for (var i = 0; i < 5; i++) {
      final bananaPaint = Paint()
        ..color = Color.lerp(AppColors.gold, Colors.white, i * 0.04)!
        ..style = PaintingStyle.stroke
        ..strokeWidth = 18
        ..strokeCap = StrokeCap.round;
      final shadowPaint = Paint()
        ..color = Colors.black.withValues(alpha: 0.16)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 22
        ..strokeCap = StrokeCap.round;

      final top = size.height * (0.28 + i * 0.06);
      final left = size.width * (0.16 + i * 0.03);
      final rect = Rect.fromLTWH(left, top, size.width * 0.66, size.height * 0.62);
      canvas.drawArc(rect.shift(Offset(4, 5)), math.pi * 1.08, math.pi * 0.58, false, shadowPaint);
      canvas.drawArc(rect, math.pi * 1.08, math.pi * 0.58, false, bananaPaint);
    }

    final sparklePaint = Paint()
      ..color = AppColors.gold.withValues(alpha: 0.85)
      ..strokeWidth = 3
      ..strokeCap = StrokeCap.round;
    canvas.drawLine(
      Offset(size.width * 0.12, size.height * 0.22),
      Offset(size.width * 0.20, size.height * 0.22),
      sparklePaint,
    );
    canvas.drawLine(
      Offset(size.width * 0.16, size.height * 0.17),
      Offset(size.width * 0.16, size.height * 0.27),
      sparklePaint,
    );
  }

  @override
  bool shouldRepaint(covariant _BananaArtPainter oldDelegate) {
    return oldDelegate.accent != accent;
  }
}
