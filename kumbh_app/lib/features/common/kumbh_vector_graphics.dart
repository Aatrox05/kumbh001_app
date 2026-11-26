import 'dart:math' as math;
import 'package:flutter/material.dart';

/// Renders an intricate, scalable, pure vector Indian Mandala ornamentation.
/// Used for splash screen backgrounds, headers, and decorative watermarks.
class MandalaBackground extends StatelessWidget {
  final double size;
  final Color color;
  final double opacity;
  final double rotation;

  const MandalaBackground({
    super.key,
    this.size = 600,
    this.color = Colors.white,
    this.opacity = 0.08,
    this.rotation = 0.0,
  });

  @override
  Widget build(BuildContext context) {
    return IgnorePointer(
      child: Transform.rotate(
        angle: rotation,
        child: Opacity(
          opacity: opacity,
          child: CustomPaint(
            size: Size(size, size),
            painter: _MandalaPainter(color: color),
          ),
        ),
      ),
    );
  }
}

class _MandalaPainter extends CustomPainter {
  final Color color;

  _MandalaPainter({required this.color});

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final maxRadius = size.width / 2;

    final linePaint = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.2
      ..isAntiAlias = true;

    final fillPaint = Paint()
      ..color = color.withValues(alpha: 0.15)
      ..style = PaintingStyle.fill
      ..isAntiAlias = true;

    // Concentric base circles
    for (final rFactor in [0.15, 0.28, 0.42, 0.58, 0.72, 0.88, 1.0]) {
      canvas.drawCircle(center, maxRadius * rFactor, linePaint);
    }

    // Inner 8-petal lotus
    _drawPetalRing(canvas, center, 8, maxRadius * 0.15, maxRadius * 0.28, linePaint);

    // Middle 16-petal ring
    _drawPetalRing(canvas, center, 16, maxRadius * 0.28, maxRadius * 0.42, linePaint);

    // Scalloped ornamental ring
    _drawScallops(canvas, center, 24, maxRadius * 0.42, maxRadius * 0.58, linePaint);

    // Outer paisley/pointed radiating petals
    _drawPointedPetals(canvas, center, 16, maxRadius * 0.58, maxRadius * 0.72, linePaint);

    // Decorative perimeter rays and dots
    _drawRaysAndDots(canvas, center, 32, maxRadius * 0.72, maxRadius * 0.88, linePaint, fillPaint);

    // Outermost sunburst points
    _drawSunburst(canvas, center, 48, maxRadius * 0.88, maxRadius, linePaint);
  }

  void _drawPetalRing(Canvas canvas, Offset center, int count, double rInner, double rOuter, Paint paint) {
    final angleStep = 2 * math.pi / count;
    for (int i = 0; i < count; i++) {
      final angle = i * angleStep;
      final midAngle = angle + angleStep / 2;

      final p0 = Offset(center.dx + rInner * math.cos(angle), center.dy + rInner * math.sin(angle));
      final tip = Offset(center.dx + rOuter * math.cos(midAngle), center.dy + rOuter * math.sin(midAngle));
      final p1 = Offset(center.dx + rInner * math.cos(angle + angleStep), center.dy + rInner * math.sin(angle + angleStep));

      final path = Path()
        ..moveTo(p0.dx, p0.dy)
        ..quadraticBezierTo(
          center.dx + (rOuter * 1.05) * math.cos(midAngle - angleStep * 0.2),
          center.dy + (rOuter * 1.05) * math.sin(midAngle - angleStep * 0.2),
          tip.dx,
          tip.dy,
        )
        ..quadraticBezierTo(
          center.dx + (rOuter * 1.05) * math.cos(midAngle + angleStep * 0.2),
          center.dy + (rOuter * 1.05) * math.sin(midAngle + angleStep * 0.2),
          p1.dx,
          p1.dy,
        );
      canvas.drawPath(path, paint);
    }
  }

  void _drawScallops(Canvas canvas, Offset center, int count, double rInner, double rOuter, Paint paint) {
    final angleStep = 2 * math.pi / count;
    for (int i = 0; i < count; i++) {
      final angle = i * angleStep;
      final midAngle = angle + angleStep / 2;
      final tip = Offset(center.dx + rOuter * math.cos(midAngle), center.dy + rOuter * math.sin(midAngle));
      final p0 = Offset(center.dx + rInner * math.cos(angle), center.dy + rInner * math.sin(angle));
      final p1 = Offset(center.dx + rInner * math.cos(angle + angleStep), center.dy + rInner * math.sin(angle + angleStep));

      final path = Path()
        ..moveTo(p0.dx, p0.dy)
        ..quadraticBezierTo(tip.dx, tip.dy, p1.dx, p1.dy);
      canvas.drawPath(path, paint);
      canvas.drawCircle(tip, 2.0, paint);
    }
  }

  void _drawPointedPetals(Canvas canvas, Offset center, int count, double rInner, double rOuter, Paint paint) {
    final angleStep = 2 * math.pi / count;
    for (int i = 0; i < count; i++) {
      final angle = i * angleStep;
      final midAngle = angle + angleStep / 2;
      final tip = Offset(center.dx + rOuter * math.cos(midAngle), center.dy + rOuter * math.sin(midAngle));
      final p0 = Offset(center.dx + rInner * math.cos(angle), center.dy + rInner * math.sin(angle));
      final p1 = Offset(center.dx + rInner * math.cos(angle + angleStep), center.dy + rInner * math.sin(angle + angleStep));

      final path = Path()
        ..moveTo(p0.dx, p0.dy)
        ..lineTo(tip.dx, tip.dy)
        ..lineTo(p1.dx, p1.dy);
      canvas.drawPath(path, paint);
    }
  }

  void _drawRaysAndDots(Canvas canvas, Offset center, int count, double rInner, double rOuter, Paint paint, Paint fillPaint) {
    final angleStep = 2 * math.pi / count;
    for (int i = 0; i < count; i++) {
      final angle = i * angleStep;
      final p0 = Offset(center.dx + rInner * math.cos(angle), center.dy + rInner * math.sin(angle));
      final p1 = Offset(center.dx + rOuter * math.cos(angle), center.dy + rOuter * math.sin(angle));
      canvas.drawLine(p0, p1, paint);
      canvas.drawCircle(p1, 2.5, fillPaint);
    }
  }

  void _drawSunburst(Canvas canvas, Offset center, int count, double rInner, double rOuter, Paint paint) {
    final angleStep = 2 * math.pi / count;
    for (int i = 0; i < count; i++) {
      final angle = i * angleStep;
      final tip = Offset(center.dx + rOuter * math.cos(angle), center.dy + rOuter * math.sin(angle));
      final pBase1 = Offset(center.dx + rInner * math.cos(angle - angleStep * 0.4), center.dy + rInner * math.sin(angle - angleStep * 0.4));
      final pBase2 = Offset(center.dx + rInner * math.cos(angle + angleStep * 0.4), center.dy + rInner * math.sin(angle + angleStep * 0.4));

      final path = Path()
        ..moveTo(pBase1.dx, pBase1.dy)
        ..lineTo(tip.dx, tip.dy)
        ..lineTo(pBase2.dx, pBase2.dy);
      canvas.drawPath(path, paint);
    }
  }

  @override
  bool shouldRepaint(covariant _MandalaPainter oldDelegate) => oldDelegate.color != color;
}

/// Scalable Kumbh Emblem rendering Kalash and Trishul in a circular frame.
class KumbhEmblem extends StatelessWidget {
  final double size;
  final Color color;
  final Color? backgroundColor;

  const KumbhEmblem({
    super.key,
    this.size = 120,
    this.color = Colors.white,
    this.backgroundColor,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: backgroundColor ?? Colors.transparent,
      ),
      child: Stack(
        alignment: Alignment.center,
        children: [
          // Fallback / overlay with asset image if available
          Image.asset(
            'assets/images/kumbh_logo.png',
            width: size,
            height: size,
            fit: BoxFit.contain,
            errorBuilder: (_, __, ___) => CustomPaint(
              size: Size(size, size),
              painter: _KumbhEmblemPainter(color: color),
            ),
          ),
        ],
      ),
    );
  }
}

class _KumbhEmblemPainter extends CustomPainter {
  final Color color;

  _KumbhEmblemPainter({required this.color});

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final radius = size.width / 2;

    final circlePaint = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = size.width * 0.03
      ..isAntiAlias = true;

    canvas.drawCircle(center, radius * 0.95, circlePaint);
    canvas.drawCircle(center, radius * 0.88, circlePaint..strokeWidth = size.width * 0.015);

    final fillPaint = Paint()
      ..color = color
      ..style = PaintingStyle.fill
      ..isAntiAlias = true;

    // Sacred Kalash (Pot)
    final kalashWidth = size.width * 0.44;
    final kalashHeight = size.height * 0.28;
    final kalashTop = center.dy + size.height * 0.04;

    final kalashPath = Path()
      ..moveTo(center.dx - kalashWidth * 0.35, kalashTop)
      ..cubicTo(
        center.dx - kalashWidth * 0.6, kalashTop + kalashHeight * 0.35,
        center.dx - kalashWidth * 0.5, kalashTop + kalashHeight * 0.85,
        center.dx, kalashTop + kalashHeight,
      )
      ..cubicTo(
        center.dx + kalashWidth * 0.5, kalashTop + kalashHeight * 0.85,
        center.dx + kalashWidth * 0.6, kalashTop + kalashHeight * 0.35,
        center.dx + kalashWidth * 0.35, kalashTop,
      )
      ..close();

    canvas.drawPath(kalashPath, fillPaint);

    // Kalash rim / neck
    final neckRect = RRect.fromRectAndRadius(
      Rect.fromCenter(
        center: Offset(center.dx, kalashTop),
        width: kalashWidth * 0.65,
        height: size.height * 0.04,
      ),
      Radius.circular(size.width * 0.02),
    );
    canvas.drawRRect(neckRect, fillPaint);

    // Trishul (Trident) rising from the Kalash
    final tridentTop = center.dy - size.height * 0.36;
    final tridentBase = kalashTop;
    final tridentWidth = size.width * 0.3;

    final strokePaint = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = size.width * 0.032
      ..strokeCap = StrokeCap.round
      ..isAntiAlias = true;

    // Central shaft
    canvas.drawLine(
      Offset(center.dx, tridentBase),
      Offset(center.dx, tridentTop),
      strokePaint,
    );

    // Left blade of Trishul
    final leftBlade = Path()
      ..moveTo(center.dx, tridentTop + size.height * 0.16)
      ..cubicTo(
        center.dx - tridentWidth * 0.6, tridentTop + size.height * 0.15,
        center.dx - tridentWidth * 0.5, tridentTop + size.height * 0.04,
        center.dx - tridentWidth * 0.4, tridentTop,
      );
    canvas.drawPath(leftBlade, strokePaint);

    // Right blade of Trishul
    final rightBlade = Path()
      ..moveTo(center.dx, tridentTop + size.height * 0.16)
      ..cubicTo(
        center.dx + tridentWidth * 0.6, tridentTop + size.height * 0.15,
        center.dx + tridentWidth * 0.5, tridentTop + size.height * 0.04,
        center.dx + tridentWidth * 0.4, tridentTop,
      );
    canvas.drawPath(rightBlade, strokePaint);
  }

  @override
  bool shouldRepaint(covariant _KumbhEmblemPainter oldDelegate) => oldDelegate.color != color;
}
