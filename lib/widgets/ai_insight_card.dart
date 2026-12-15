import 'package:material_ui/material_ui.dart';

import '../cubit/lens_state.dart';
import '../theme/lensiq_theme.dart';
import 'glass_container.dart';

/// Translucent glassmorphic AI Insight card with glowing formula and action chips.
class AiInsightCard extends StatelessWidget {
  const AiInsightCard({
    super.key,
    required this.mode,
    required this.activeAction,
    required this.onActionTap,
    this.isBookmarked = false,
    this.onBookmarkTap,
  });

  final AnalysisMode mode;
  final String? activeAction;
  final ValueChanged<String> onActionTap;
  final bool isBookmarked;
  final VoidCallback? onBookmarkTap;

  @override
  Widget build(BuildContext context) {
    final content = _contentForMode(mode);

    return GlassContainer(
      borderRadius: 24,
      padding: const EdgeInsets.all(18),
      borderColor: LensIQColors.neonCyan.withValues(alpha: 0.34),
      glowColor: LensIQColors.neonCyan,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              ShaderMask(
                shaderCallback: (bounds) =>
                    LensIQColors.primaryGlowGradient.createShader(bounds),
                child: const Text(
                  '✦ AI Insight',
                  style: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w700,
                    color: Colors.white,
                    letterSpacing: 0.2,
                  ),
                ),
              ),
              const Spacer(),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(999),
                  color: LensIQColors.neonViolet.withValues(alpha: 0.18),
                  border: Border.all(
                    color: LensIQColors.neonViolet.withValues(alpha: 0.4),
                  ),
                ),
                child: Text(
                  mode.label,
                  style: const TextStyle(
                    fontSize: 10.5,
                    fontWeight: FontWeight.w600,
                    color: LensIQColors.textSecondary,
                  ),
                ),
              ),
              if (onBookmarkTap != null) ...[
                const SizedBox(width: 8),
                GestureDetector(
                  onTap: onBookmarkTap,
                  behavior: HitTestBehavior.opaque,
                  child: Container(
                    padding: const EdgeInsets.all(6),
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: isBookmarked
                          ? LensIQColors.neonCyan.withValues(alpha: 0.18)
                          : LensIQColors.surfaceGlassLight,
                      border: Border.all(
                        color: isBookmarked
                            ? LensIQColors.neonCyan.withValues(alpha: 0.65)
                            : LensIQColors.neonViolet.withValues(alpha: 0.35),
                      ),
                    ),
                    child: Icon(
                      isBookmarked
                          ? Icons.bookmark_rounded
                          : Icons.bookmark_border_rounded,
                      size: 16,
                      color: isBookmarked
                          ? LensIQColors.neonCyan
                          : LensIQColors.textSecondary,
                    ),
                  ),
                ),
              ],
            ],
          ),
          const SizedBox(height: 14),
          // Highlighted formula / key takeaway box
          Container(
            width: double.infinity,
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 11),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(14),
              gradient: LinearGradient(
                colors: [
                  LensIQColors.neonViolet.withValues(alpha: 0.20),
                  LensIQColors.neonCyan.withValues(alpha: 0.14),
                ],
              ),
              border: Border.all(
                color: LensIQColors.neonCyan.withValues(alpha: 0.35),
              ),
            ),
            child: SelectableText(
              content.highlight,
              style: const TextStyle(
                fontSize: 15,
                fontWeight: FontWeight.w600,
                color: LensIQColors.textPrimary,
                letterSpacing: 0.3,
              ),
            ),
          ),
          const SizedBox(height: 14),
          ...content.bullets.map(
            (bullet) => Padding(
              padding: const EdgeInsets.only(bottom: 10),
              child: _InsightBullet(
                title: bullet.title,
                detail: bullet.detail,
              ),
            ),
          ),
          const SizedBox(height: 6),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: content.actions.map((action) {
              final isSelected = activeAction == action.label;
              return _ActionChip(
                icon: action.icon,
                label: action.label,
                isSelected: isSelected,
                onTap: () => onActionTap(action.label),
              );
            }).toList(),
          ),
        ],
      ),
    );
  }
}

class _InsightBullet extends StatelessWidget {
  const _InsightBullet({
    required this.title,
    required this.detail,
  });

  final String title;
  final String detail;

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          margin: const EdgeInsets.only(top: 6),
          width: 6,
          height: 6,
          decoration: const BoxDecoration(
            shape: BoxShape.circle,
            gradient: LensIQColors.primaryGlowGradient,
          ),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: RichText(
            text: TextSpan(
              style: const TextStyle(
                fontSize: 13.5,
                height: 1.45,
                color: LensIQColors.textSecondary,
              ),
              children: [
                TextSpan(
                  text: '$title: ',
                  style: const TextStyle(
                    fontWeight: FontWeight.w600,
                    color: LensIQColors.textPrimary,
                  ),
                ),
                TextSpan(text: detail),
              ],
            ),
          ),
        ),
      ],
    );
  }
}

class _ActionChip extends StatelessWidget {
  const _ActionChip({
    required this.icon,
    required this.label,
    required this.isSelected,
    required this.onTap,
  });

  final IconData icon;
  final String label;
  final bool isSelected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 180),
        padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 7),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(999),
          color: isSelected
              ? LensIQColors.neonViolet.withValues(alpha: 0.30)
              : Colors.white.withValues(alpha: 0.06),
          border: Border.all(
            color: isSelected
                ? LensIQColors.neonCyan.withValues(alpha: 0.7)
                : LensIQColors.neonViolet.withValues(alpha: 0.35),
          ),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              icon,
              size: 14,
              color: isSelected
                  ? LensIQColors.neonCyan
                  : LensIQColors.textSecondary,
            ),
            const SizedBox(width: 6),
            Text(
              label,
              style: TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w500,
                color: isSelected
                    ? LensIQColors.textPrimary
                    : LensIQColors.textSecondary,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _InsightContent {
  const _InsightContent({
    required this.highlight,
    required this.bullets,
    required this.actions,
  });

  final String highlight;
  final List<({String title, String detail})> bullets;
  final List<({IconData icon, String label})> actions;
}

_InsightContent _contentForMode(AnalysisMode mode) {
  switch (mode) {
    case AnalysisMode.solveAndExplain:
      return const _InsightContent(
        highlight: '∫₀² (3x² + 2x) dx  =  [x³ + x²]₀²  =  12',
        bullets: [
          (
            title: 'Step 1 (Antiderivative)',
            detail: 'Integrate term by term: ∫3x² dx = x³ and ∫2x dx = x².',
          ),
          (
            title: 'Step 2 (Evaluate Limits)',
            detail: 'Substitute upper bound x = 2 → (2³ + 2²) = 8 + 4 = 12.',
          ),
          (
            title: 'Step 3 (Final Area)',
            detail: 'Subtract lower bound x = 0 → 12 − 0 = 12 sq. units.',
          ),
        ],
        actions: [
          (icon: Icons.psychology_outlined, label: 'Explain Step 2'),
          (icon: Icons.copy_rounded, label: 'Copy Solution'),
          (icon: Icons.volume_up_outlined, label: 'Listen'),
        ],
      );
    case AnalysisMode.summarize:
      return const _InsightContent(
        highlight: 'Definite Integral & Area Under a Parabolic Curve',
        bullets: [
          (
            title: 'Core Concept',
            detail: 'Computes exact net area under f(x) = 3x² + 2x on [0, 2].',
          ),
          (
            title: 'Method Used',
            detail: 'Fundamental Theorem of Calculus via power-rule antiderivative.',
          ),
          (
            title: 'Key Result',
            detail: 'Total bounded area equals 12 square units.',
          ),
        ],
        actions: [
          (icon: Icons.short_text_rounded, label: 'Key Points'),
          (icon: Icons.copy_rounded, label: 'Copy Summary'),
          (icon: Icons.volume_up_outlined, label: 'Listen'),
        ],
      );
    case AnalysisMode.extractData:
      return const _InsightContent(
        highlight: 'Integrand: 3x² + 2x   |   Interval: [0, 2]   |   Result: 12',
        bullets: [
          (
            title: 'Function',
            detail: 'f(x) = 3x² + 2x (polynomial, degree 2)',
          ),
          (
            title: 'Bounds',
            detail: 'Lower limit a = 0, Upper limit b = 2',
          ),
          (
            title: 'Diagram Type',
            detail: '2D Cartesian plot with shaded region and secant triangle',
          ),
        ],
        actions: [
          (icon: Icons.table_chart_outlined, label: 'Export Table'),
          (icon: Icons.copy_rounded, label: 'Copy JSON'),
          (icon: Icons.volume_up_outlined, label: 'Listen'),
        ],
      );
    case AnalysisMode.askAnything:
      return const _InsightContent(
        highlight: 'Ready for your custom question about this capture',
        bullets: [
          (
            title: 'Suggested Prompt',
            detail: '"Verify this integral using Simpson’s rule."',
          ),
          (
            title: 'Visual Context',
            detail: 'Handwritten calculus equation & shaded curve detected.',
          ),
        ],
        actions: [
          (icon: Icons.edit_outlined, label: 'Type Prompt'),
          (icon: Icons.mic_none_rounded, label: 'Voice Ask'),
          (icon: Icons.copy_rounded, label: 'Copy Text'),
        ],
      );
  }
}
