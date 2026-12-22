import 'dart:math' as math;

import 'package:flutter/material.dart';

import 'widgets.dart';

class Reticle extends StatelessWidget {
  const Reticle({
    super.key,
    required this.color,
    this.hitMarker = 0,
    this.locked = false,
  });

  final Color color;
  final double hitMarker; // 0..1
  final bool locked;

  @override
  Widget build(BuildContext context) {
    return CustomPaint(
      size: const Size(68, 68),
      painter: _ReticlePainter(
        color: locked ? LLColors.pink : color,
        hitMarker: hitMarker,
      ),
    );
  }
}

class _ReticlePainter extends CustomPainter {
  _ReticlePainter({required this.color, required this.hitMarker});

  final Color color;
  final double hitMarker;

  @override
  void paint(Canvas canvas, Size size) {
    final c = size.center(Offset.zero);
    final paint = Paint()
      ..color = color
      ..strokeWidth = 2.2
      ..style = PaintingStyle.stroke;

    canvas.drawCircle(c, 18, paint..color = color.withValues(alpha: 0.55));
    canvas.drawCircle(c, 2.8, Paint()..color = color);

    const gap = 8.0;
    const len = 10.0;
    final tickPaint = Paint()
      ..color = color
      ..strokeWidth = 2.4
      ..strokeCap = StrokeCap.round;

    canvas.drawLine(Offset(c.dx - gap - len, c.dy), Offset(c.dx - gap, c.dy), tickPaint);
    canvas.drawLine(Offset(c.dx + gap, c.dy), Offset(c.dx + gap + len, c.dy), tickPaint);
    canvas.drawLine(Offset(c.dx, c.dy - gap - len), Offset(c.dx, c.dy - gap), tickPaint);
    canvas.drawLine(Offset(c.dx, c.dy + gap), Offset(c.dx, c.dy + gap + len), tickPaint);

    if (hitMarker > 0.02) {
      final hp = Paint()
        ..color = LLColors.gold.withValues(alpha: hitMarker)
        ..strokeWidth = 2.8
        ..strokeCap = StrokeCap.round;
      for (final angle in [math.pi / 4, 3 * math.pi / 4, 5 * math.pi / 4, 7 * math.pi / 4]) {
        final dx = math.cos(angle);
        final dy = math.sin(angle);
        canvas.drawLine(
          Offset(c.dx + dx * 7, c.dy + dy * 7),
          Offset(c.dx + dx * 18, c.dy + dy * 18),
          hp,
        );
      }
    }
  }

  @override
  bool shouldRepaint(covariant _ReticlePainter oldDelegate) =>
      oldDelegate.color != color || oldDelegate.hitMarker != hitMarker;
}

class LaserBeamOverlay extends StatelessWidget {
  const LaserBeamOverlay({super.key, required this.alpha, required this.color});

  final double alpha;
  final Color color;

  @override
  Widget build(BuildContext context) {
    if (alpha <= 0.01) return const SizedBox.shrink();
    return IgnorePointer(
      child: CustomPaint(
        painter: _LaserPainter(alpha: alpha, color: color),
        child: const SizedBox.expand(),
      ),
    );
  }
}

class _LaserPainter extends CustomPainter {
  _LaserPainter({required this.alpha, required this.color});

  final double alpha;
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final start = Offset(size.width * 0.72, size.height * 0.80);
    final end = Offset(size.width * 0.50, size.height * 0.48);

    canvas.drawLine(
      start,
      end,
      Paint()
        ..color = color.withValues(alpha: alpha * 0.45)
        ..strokeWidth = 10
        ..strokeCap = StrokeCap.round,
    );
    canvas.drawLine(
      start,
      end,
      Paint()
        ..color = Colors.white.withValues(alpha: alpha)
        ..strokeWidth = 2.6
        ..strokeCap = StrokeCap.round,
    );
    canvas.drawCircle(
      start,
      20 * alpha + 6,
      Paint()..color = color.withValues(alpha: alpha * 0.55),
    );
    canvas.drawCircle(
      start,
      8 * alpha + 3,
      Paint()..color = Colors.white.withValues(alpha: alpha * 0.9),
    );
  }

  @override
  bool shouldRepaint(covariant _LaserPainter oldDelegate) =>
      oldDelegate.alpha != alpha || oldDelegate.color != color;
}

class DamageVignette extends StatelessWidget {
  const DamageVignette({super.key, required this.hurtAlpha, required this.flashAlpha});

  final double hurtAlpha;
  final double flashAlpha;

  @override
  Widget build(BuildContext context) {
    return IgnorePointer(
      child: Stack(
        fit: StackFit.expand,
        children: [
          if (hurtAlpha > 0.01)
            DecoratedBox(
              decoration: BoxDecoration(
                gradient: RadialGradient(
                  colors: [
                    Colors.transparent,
                    LLColors.danger.withValues(alpha: hurtAlpha * 0.65),
                  ],
                  radius: 0.95,
                ),
              ),
            ),
          if (flashAlpha > 0.01)
            ColoredBox(color: Colors.white.withValues(alpha: flashAlpha * 0.88)),
        ],
      ),
    );
  }
}
