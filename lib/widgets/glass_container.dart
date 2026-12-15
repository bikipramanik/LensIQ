import 'dart:ui';

import 'package:material_ui/material_ui.dart';

import '../theme/lensiq_theme.dart';

/// Frosted-glass container with optional neon border glow.
///
/// Set [enableBlur] to `false` inside scrolling lists to avoid per-item
/// [BackdropFilter] shader overhead while preserving the cosmic glass look.
class GlassContainer extends StatelessWidget {
  const GlassContainer({
    super.key,
    required this.child,
    this.borderRadius = 24,
    this.padding = const EdgeInsets.all(16),
    this.borderColor,
    this.glowColor,
    this.backgroundColor,
    this.blurSigma = 16,
    this.enableBlur = true,
  });

  final Widget child;
  final double borderRadius;
  final EdgeInsetsGeometry padding;
  final Color? borderColor;
  final Color? glowColor;
  final Color? backgroundColor;
  final double blurSigma;
  final bool enableBlur;

  @override
  Widget build(BuildContext context) {
    final effectiveGlow = glowColor ?? LensIQColors.neonViolet;

    final cardContent = Container(
      padding: padding,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(borderRadius),
        color: backgroundColor ??
            (enableBlur
                ? LensIQColors.surfaceGlass
                : LensIQColors.bgIndigo.withValues(alpha: 0.78)),
        border: Border.all(
          color:
              borderColor ?? LensIQColors.neonViolet.withValues(alpha: 0.35),
          width: 1.1,
        ),
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            Colors.white.withValues(alpha: 0.08),
            Colors.white.withValues(alpha: 0.02),
          ],
        ),
      ),
      child: child,
    );

    return Container(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(borderRadius),
        boxShadow: [
          BoxShadow(
            color: effectiveGlow.withValues(alpha: 0.16),
            blurRadius: 24,
            spreadRadius: -4,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(borderRadius),
        child: enableBlur
            ? BackdropFilter(
                filter: ImageFilter.blur(sigmaX: blurSigma, sigmaY: blurSigma),
                child: cardContent,
              )
            : cardContent,
      ),
    );
  }
}
