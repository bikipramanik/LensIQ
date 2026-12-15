import 'dart:typed_data';

import 'package:material_ui/material_ui.dart';

import '../theme/lensiq_theme.dart';
import 'glass_container.dart';
import 'scan_common_widgets.dart';

/// Middle floating glassmorphic card showing either a picked/captured image or
/// the default notebook math & geometry sample demo.
class CapturedPreviewCard extends StatelessWidget {
  const CapturedPreviewCard({
    super.key,
    this.imageBytes,
    this.imagePath,
    this.imageName,
    this.isLoading = false,
    this.onClear,
  });

  final Uint8List? imageBytes;
  final String? imagePath;
  final String? imageName;
  final bool isLoading;
  final VoidCallback? onClear;

  bool get _hasImage =>
      (imageBytes != null && imageBytes!.isNotEmpty) ||
      (imagePath != null && imagePath!.isNotEmpty);

  @override
  Widget build(BuildContext context) {
    final badgeLabel = _hasImage ? 'Captured' : 'Sample Demo';
    final badgeDotColor =
        _hasImage ? LensIQColors.neonCyan : LensIQColors.neonViolet;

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
              constraints: const BoxConstraints(minHeight: 162, maxHeight: 196),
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
              child: _hasImage
                  ? Semantics(
                      button: true,
                      label: 'Tap to zoom captured image preview',
                      child: SizedBox(
                        width: double.infinity,
                        height: 170,
                        child: Stack(
                          fit: StackFit.expand,
                          children: [
                            ScanImageView(
                              imageBytes: imageBytes,
                              imagePath: imagePath,
                              height: 170,
                              fit: BoxFit.cover,
                            ),
                            Material(
                              type: MaterialType.transparency,
                              child: InkWell(
                                onTap: () => showImageZoomDialog(
                                  context,
                                  imageBytes: imageBytes,
                                  imagePath: imagePath,
                                  title: imageName,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    )
                  : CustomPaint(
                      painter: _NotebookMathPainter(),
                      child: Padding(
                        padding: const EdgeInsets.fromLTRB(16, 26, 16, 14),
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
                              width: 104,
                              height: 104,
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
          if (isLoading)
            Positioned.fill(
              child: ClipRRect(
                borderRadius: BorderRadius.circular(15),
                child: Container(
                  color: LensIQColors.bgDeep.withValues(alpha: 0.72),
                  alignment: Alignment.center,
                  child: const Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      SizedBox(
                        width: 26,
                        height: 26,
                        child: CircularProgressIndicator(
                          strokeWidth: 2.6,
                          color: LensIQColors.neonCyan,
                        ),
                      ),
                      SizedBox(height: 8),
                      Text(
                        'Loading image...',
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                          color: LensIQColors.textPrimary,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          if (_hasImage && onClear != null)
            Positioned(
              top: 0,
              left: 0,
              child: Tooltip(
                message: 'Remove image',
                child: Semantics(
                  button: true,
                  label: 'Remove captured image',
                  child: Material(
                    type: MaterialType.transparency,
                    child: InkWell(
                      onTap: onClear,
                      borderRadius: BorderRadius.circular(24),
                      child: SizedBox(
                        width: 48,
                        height: 48,
                        child: Center(
                          child: Container(
                            padding: const EdgeInsets.all(6),
                            decoration: BoxDecoration(
                              shape: BoxShape.circle,
                              color: LensIQColors.bgDeep.withValues(alpha: 0.82),
                              border: Border.all(
                                color: LensIQColors.neonViolet
                                    .withValues(alpha: 0.6),
                              ),
                            ),
                            child: const Icon(
                              Icons.close_rounded,
                              size: 15,
                              color: LensIQColors.textPrimary,
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ),
          // Status badge ('Sample Demo' vs 'Captured')
          Positioned(
            top: 10,
            right: 10,
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(999),
                color: LensIQColors.bgDeep.withValues(alpha: 0.80),
                border: Border.all(
                  color: badgeDotColor.withValues(alpha: 0.55),
                ),
                boxShadow: [
                  BoxShadow(
                    color: badgeDotColor.withValues(alpha: 0.25),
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
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: badgeDotColor,
                    ),
                  ),
                  const SizedBox(width: 6),
                  Text(
                    badgeLabel,
                    style: const TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.w600,
                      color: LensIQColors.textPrimary,
                    ),
                  ),
                ],
              ),
            ),
          ),
          // Image filename + zoom hint overlay when an image is loaded
          if (_hasImage)
            Positioned(
              left: 10,
              right: 10,
              bottom: 10,
              child: IgnorePointer(
                child: Row(
                  children: [
                    if (imageName != null && imageName!.trim().isNotEmpty)
                      Flexible(
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 10,
                            vertical: 5,
                          ),
                          decoration: BoxDecoration(
                            borderRadius: BorderRadius.circular(999),
                            color: LensIQColors.bgDeep.withValues(alpha: 0.78),
                            border: Border.all(
                              color:
                                  LensIQColors.neonViolet.withValues(alpha: 0.4),
                            ),
                          ),
                          child: Text(
                            imageName!.trim(),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              fontSize: 11,
                              fontWeight: FontWeight.w500,
                              color: LensIQColors.textSecondary,
                            ),
                          ),
                        ),
                      )
                    else
                      const Spacer(),
                    const SizedBox(width: 8),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 8,
                        vertical: 5,
                      ),
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(999),
                        color: LensIQColors.bgDeep.withValues(alpha: 0.78),
                        border: Border.all(
                          color: LensIQColors.neonCyan.withValues(alpha: 0.4),
                        ),
                      ),
                      child: const Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(
                            Icons.zoom_out_map_rounded,
                            size: 13,
                            color: LensIQColors.neonCyan,
                          ),
                          SizedBox(width: 4),
                          Text(
                            'Zoom',
                            style: TextStyle(
                              fontSize: 10.5,
                              fontWeight: FontWeight.w600,
                              color: LensIQColors.textPrimary,
                            ),
                          ),
                        ],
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
