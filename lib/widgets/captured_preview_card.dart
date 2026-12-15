import 'dart:typed_data';

import 'package:material_ui/material_ui.dart';

import '../theme/lensiq_theme.dart';
import 'glass_container.dart';

/// Middle floating glassmorphic card showing either a picked/captured image or
/// the default notebook math & geometry preview.
class CapturedPreviewCard extends StatelessWidget {
  const CapturedPreviewCard({
    super.key,
    this.imageBytes,
    this.onClear,
  });

  final Uint8List? imageBytes;
  final VoidCallback? onClear;

  @override
  Widget build(BuildContext context) {
    return GlassContainer(
      borderRadius: 22,
      padding: const EdgeInsets.all(10),
      borderColor: LensIQColors.neonViolet.withValues(alpha: 0.60),
      glowColor: LensIQColors.neonViolet,
      child: Stack(
        children: [
          ClipRRect(
            borderRadius: BorderRadius.circular(15),
            child: Container(
              height: 162,
              width: double.infinity,
              decoration: const BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                  colors: [
                    Color(0xFF1A1438),
                    Color(0xFF110D28),
                  ],
                ),
              ),
              child: imageBytes != null
                  ? Image.memory(
                      imageBytes!,
                      width: double.infinity,
                      height: 162,
                      fit: BoxFit.cover,
                    )
                  : CustomPaint(
                      painter: _NotebookMathPainter(),
                      child: Padding(
                        padding: const EdgeInsets.fromLTRB(16, 18, 16, 14),
                        child: Row(
                          children: [
                            Expanded(
                              flex: 3,
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                mainAxisAlignment: MainAxisAlignment.center,
                                children: [
                                  Text(
                                    'Calculus — Definite Integral',
                                    style: TextStyle(
                                      fontSize: 11,
                                      fontWeight: FontWeight.w500,
                                      color: LensIQColors.neonCyan.withValues(
                                        alpha: 0.85,
                                      ),
                                      letterSpacing: 0.4,
                                    ),
                                  ),
                                  const SizedBox(height: 8),
                                  const Text(
                                    '∫₀² (3x² + 2x) dx',
                                    style: TextStyle(
                                      fontSize: 20,
                                      fontWeight: FontWeight.w600,
                                      fontStyle: FontStyle.italic,
                                      color: LensIQColors.textPrimary,
                                      letterSpacing: 0.6,
                                    ),
                                  ),
                                  const SizedBox(height: 8),
                                  Text(
                                    'Find area under curve [0, 2]',
                                    style: TextStyle(
                                      fontSize: 12,
                                      color: LensIQColors.textSecondary
                                          .withValues(alpha: 0.85),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            const SizedBox(width: 12),
                            SizedBox(
                              width: 108,
                              height: 108,
                              child: CustomPaint(
                                painter: _GeometryDiagramPainter(),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
            ),
          ),
          if (imageBytes != null && onClear != null)
            Positioned(
              top: 10,
              left: 10,
              child: GestureDetector(
                onTap: onClear,
                child: Container(
                  padding: const EdgeInsets.all(6),
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: LensIQColors.bgDeep.withValues(alpha: 0.78),
                    border: Border.all(
                      color: LensIQColors.neonViolet.withValues(alpha: 0.55),
                    ),
                  ),
                  child: const Icon(
                    Icons.close_rounded,
                    size: 14,
                    color: LensIQColors.textPrimary,
                  ),
                ),
              ),
            ),
          // 'Captured' tag
          Positioned(
            top: 10,
            right: 10,
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(999),
                color: LensIQColors.bgDeep.withValues(alpha: 0.78),
                border: Border.all(
                  color: LensIQColors.neonCyan.withValues(alpha: 0.55),
                ),
                boxShadow: [
                  BoxShadow(
                    color: LensIQColors.neonCyan.withValues(alpha: 0.25),
                    blurRadius: 10,
                  ),
                ],
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Container(
                    width: 6,
                    height: 6,
                    decoration: const BoxDecoration(
                      shape: BoxShape.circle,
                      color: LensIQColors.neonCyan,
                    ),
                  ),
                  const SizedBox(width: 6),
                  const Text(
                    'Captured',
                    style: TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.w600,
                      color: LensIQColors.textPrimary,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _NotebookMathPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final linePaint = Paint()
      ..color = LensIQColors.neonViolet.withValues(alpha: 0.14)
      ..strokeWidth = 1;

    for (double y = 24; y < size.height; y += 22) {
      canvas.drawLine(Offset(0, y), Offset(size.width, y), linePaint);
    }

    final marginPaint = Paint()
      ..color = LensIQColors.electricMagenta.withValues(alpha: 0.22)
      ..strokeWidth = 1.2;
    canvas.drawLine(const Offset(12, 0), Offset(12, size.height), marginPaint);
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

class _GeometryDiagramPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final axisPaint = Paint()
      ..color = LensIQColors.textMuted.withValues(alpha: 0.45)
      ..strokeWidth = 1.2;

    // X and Y axes
    canvas.drawLine(
      Offset(12, size.height - 16),
      Offset(size.width - 6, size.height - 16),
      axisPaint,
    );
    canvas.drawLine(
      const Offset(16, 10),
      Offset(16, size.height - 10),
      axisPaint,
    );

    // Shaded area under curve
    final curvePath = Path()
      ..moveTo(16, size.height - 16)
      ..quadraticBezierTo(
        size.width * 0.56,
        size.height * 0.72,
        size.width - 14,
        18,
      )
      ..lineTo(size.width - 14, size.height - 16)
      ..close();

    canvas.drawPath(
      curvePath,
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [
            LensIQColors.neonCyan.withValues(alpha: 0.32),
            LensIQColors.neonViolet.withValues(alpha: 0.08),
          ],
        ).createShader(Rect.fromLTWH(0, 0, size.width, size.height)),
    );

    // Glowing parabola stroke
    final strokePath = Path()
      ..moveTo(16, size.height - 16)
      ..quadraticBezierTo(
        size.width * 0.56,
        size.height * 0.72,
        size.width - 14,
        18,
      );

    canvas.drawPath(
      strokePath,
      Paint()
        ..color = LensIQColors.neonCyan
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.0,
    );

    // Right-angle geometry triangle overlay
    final triPaint = Paint()
      ..color = LensIQColors.neonViolet.withValues(alpha: 0.8)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.4;
    final triPath = Path()
      ..moveTo(28, size.height - 16)
      ..lineTo(size.width - 14, 18)
      ..lineTo(size.width - 14, size.height - 16);
    canvas.drawPath(triPath, triPaint);
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
