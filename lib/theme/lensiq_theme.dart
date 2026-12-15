import 'package:material_ui/material_ui.dart';

/// Color tokens and gradients matching the LensIQ cosmic neon logo.
abstract final class LensIQColors {
  static const Color bgDeep = Color(0xFF0B081B);
  static const Color bgIndigo = Color(0xFF140D33);
  static const Color surfaceGlass = Color(0x9919113D);
  static const Color surfaceGlassLight = Color(0x332B1F5C);

  static const Color neonViolet = Color(0xFFA855F7);
  static const Color electricMagenta = Color(0xFFC026D3);
  static const Color neonCyan = Color(0xFF22D3EE);
  static const Color softCyan = Color(0xFF38BDF8);

  static const Color textPrimary = Color(0xFFF8FAFC);
  static const Color textSecondary = Color(0xFFCBD5E1);
  static const Color textMuted = Color(0xFF94A3B8);

  static const LinearGradient primaryGlowGradient = LinearGradient(
    colors: [neonViolet, softCyan],
    begin: Alignment.centerLeft,
    end: Alignment.centerRight,
  );

  static const LinearGradient borderGlowGradient = LinearGradient(
    colors: [
      Color(0x99A855F7),
      Color(0x5538BDF8),
      Color(0x88C026D3),
    ],
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
  );
}
