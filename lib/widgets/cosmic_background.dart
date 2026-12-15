import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../theme/lensiq_theme.dart';

/// Deep cosmic violet/indigo backdrop with ambient neon glows and antigravity particles.
class CosmicBackground extends StatelessWidget {
  const CosmicBackground({
    super.key,
    required this.child,
  });

  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Stack(
      children: [
        const Positioned.fill(
          child: RepaintBoundary(
            child: _StaticCosmicLayer(),
          ),
        ),
        child,
      ],
    );
  }
}

class _StaticCosmicLayer extends StatelessWidget {
  const _StaticCosmicLayer();

  @override
  Widget build(BuildContext context) {
    return Stack(
      children: [
        const Positioned.fill(
          child: DecoratedBox(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [
                  LensIQColors.bgDeep,
                  LensIQColors.bgIndigo,
                  Color(0xFF0E0924),
                ],
              ),
            ),
          ),
        ),
        // Ambient top-left neon violet glow
        Positioned(
          top: -90,
          left: -70,
          child: _AmbientGlow(
            size: 260,
            color: LensIQColors.neonViolet.withValues(alpha: 0.22),
          ),
        ),
        // Ambient mid-right cyan glow
        Positioned(
          top: 220,
          right: -90,
          child: _AmbientGlow(
            size: 250,
            color: LensIQColors.neonCyan.withValues(alpha: 0.16),
          ),
        ),
        // Ambient bottom-left magenta glow
        Positioned(
          bottom: -80,
          left: -40,
          child: _AmbientGlow(
            size: 240,
            color: LensIQColors.electricMagenta.withValues(alpha: 0.16),
          ),
        ),
        Positioned.fill(
          child: IgnorePointer(
            child: CustomPaint(
              painter: _CosmicParticlesPainter(),
            ),
          ),
        ),
      ],
    );
  }
}

class _AmbientGlow extends StatelessWidget {
  const _AmbientGlow({
    required this.size,
    required this.color,
  });

  final double size;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return IgnorePointer(
      child: Container(
        width: size,
        height: size,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          gradient: RadialGradient(
            colors: [
              color,
              color.withValues(alpha: 0),
            ],
          ),
        ),
      ),
    );
  }
}

class _CosmicParticlesPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final random = math.Random(42);
    final paint = Paint()..style = PaintingStyle.fill;

    for (var i = 0; i < 42; i++) {
      final dx = random.nextDouble() * size.width;
      final dy = random.nextDouble() * size.height;
      final radius = 0.7 + random.nextDouble() * 1.6;
      final isCyan = i % 3 == 0;
      paint.color = (isCyan ? LensIQColors.neonCyan : LensIQColors.neonViolet)
          .withValues(alpha: 0.18 + random.nextDouble() * 0.35);
      canvas.drawCircle(Offset(dx, dy), radius, paint);
    }

    // Subtle 4-point AI sparkles matching the LensIQ logo
    _drawSparkle(
      canvas,
      Offset(size.width * 0.86, size.height * 0.12),
      6.5,
      LensIQColors.neonCyan.withValues(alpha: 0.55),
    );
    _drawSparkle(
      canvas,
      Offset(size.width * 0.12, size.height * 0.36),
      4.5,
      LensIQColors.neonViolet.withValues(alpha: 0.45),
    );
    _drawSparkle(
      canvas,
      Offset(size.width * 0.90, size.height * 0.62),
      5.0,
      LensIQColors.neonCyan.withValues(alpha: 0.40),
    );
  }

  void _drawSparkle(Canvas canvas, Offset center, double r, Color color) {
    final path = Path()
      ..moveTo(center.dx, center.dy - r)
      ..quadraticBezierTo(center.dx, center.dy, center.dx + r, center.dy)
      ..quadraticBezierTo(center.dx, center.dy, center.dx, center.dy + r)
      ..quadraticBezierTo(center.dx, center.dy, center.dx - r, center.dy)
      ..quadraticBezierTo(center.dx, center.dy, center.dx, center.dy - r)
      ..close();

    canvas.drawPath(path, Paint()..color = color);
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
