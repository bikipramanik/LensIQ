import 'package:material_ui/material_ui.dart';

import '../cubit/lens_state.dart';
import '../services/ai_analysis_service.dart';
import '../theme/lensiq_theme.dart';
import 'glass_container.dart';

/// Translucent glassmorphic AI Insight card displaying structured insights,
/// clear mock/demo state indicators, custom prompt input, and local actions.
class AiInsightCard extends StatefulWidget {
  const AiInsightCard({
    super.key,
    required this.content,
    required this.activeAction,
    required this.onActionTap,
    this.isBookmarked = false,
    this.onBookmarkTap,
    this.isAnalyzing = false,
    this.errorMessage,
    this.onDismissError,
    this.customPrompt = '',
    this.onCustomPromptChanged,
  });

  final AiInsightContent content;
  final String? activeAction;
  final ValueChanged<InsightAction> onActionTap;
  final bool isBookmarked;
  final VoidCallback? onBookmarkTap;
  final bool isAnalyzing;
  final String? errorMessage;
  final VoidCallback? onDismissError;
  final String customPrompt;
  final ValueChanged<String>? onCustomPromptChanged;

  @override
  State<AiInsightCard> createState() => _AiInsightCardState();
}

class _AiInsightCardState extends State<AiInsightCard> {
  late final TextEditingController _promptController;

  @override
  void initState() {
    super.initState();
    _promptController = TextEditingController(text: widget.customPrompt);
  }

  @override
  void didUpdateWidget(covariant AiInsightCard oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.customPrompt != widget.customPrompt &&
        _promptController.text != widget.customPrompt) {
      _promptController.text = widget.customPrompt;
    }
  }

  @override
  void dispose() {
    _promptController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final content = widget.content;
    final showPromptEditor = content.mode == AnalysisMode.askAnything ||
        widget.activeAction == 'Type Prompt';
    final showExpandedDetail = content.expandedDetail != null &&
        widget.activeAction != null &&
        content.actions.any(
          (a) =>
              a.label == widget.activeAction &&
              a.kind == InsightActionKind.explainMore,
        );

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
              const SizedBox(width: 8),
              if (content.isMockPreview)
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 7,
                    vertical: 2,
                  ),
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(999),
                    color: LensIQColors.surfaceGlassLight,
                    border: Border.all(
                      color: LensIQColors.neonCyan.withValues(alpha: 0.35),
                    ),
                  ),
                  child: Text(
                    content.isSampleDemo ? 'Demo' : 'Mock Preview',
                    style: const TextStyle(
                      fontSize: 10,
                      fontWeight: FontWeight.w600,
                      color: LensIQColors.neonCyan,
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
                  content.mode.label,
                  style: const TextStyle(
                    fontSize: 10.5,
                    fontWeight: FontWeight.w600,
                    color: LensIQColors.textSecondary,
                  ),
                ),
              ),
              if (widget.onBookmarkTap != null) ...[
                const SizedBox(width: 2),
                Tooltip(
                  message: widget.isBookmarked
                      ? 'Remove from Saved Insights'
                      : 'Save to Insights',
                  child: Semantics(
                    button: true,
                    selected: widget.isBookmarked,
                    label: widget.isBookmarked
                        ? 'Remove bookmark'
                        : 'Bookmark insight',
                    child: IconButton(
                      onPressed: widget.onBookmarkTap,
                      constraints: const BoxConstraints(
                        minWidth: 48,
                        minHeight: 48,
                      ),
                      padding: EdgeInsets.zero,
                      icon: Container(
                        padding: const EdgeInsets.all(7),
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          color: widget.isBookmarked
                              ? LensIQColors.neonCyan.withValues(alpha: 0.18)
                              : LensIQColors.surfaceGlassLight,
                          border: Border.all(
                            color: widget.isBookmarked
                                ? LensIQColors.neonCyan.withValues(alpha: 0.65)
                                : LensIQColors.neonViolet
                                    .withValues(alpha: 0.35),
                          ),
                        ),
                        child: Icon(
                          widget.isBookmarked
                              ? Icons.bookmark_rounded
                              : Icons.bookmark_border_rounded,
                          size: 16,
                          color: widget.isBookmarked
                              ? LensIQColors.neonCyan
                              : LensIQColors.textSecondary,
                        ),
                      ),
                    ),
                  ),
                ),
              ],
            ],
          ),
          if (widget.errorMessage != null) ...[
            const SizedBox(height: 10),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(12),
                color: LensIQColors.electricMagenta.withValues(alpha: 0.16),
                border: Border.all(
                  color: LensIQColors.electricMagenta.withValues(alpha: 0.5),
                ),
              ),
              child: Row(
                children: [
                  const Icon(
                    Icons.error_outline_rounded,
                    size: 17,
                    color: LensIQColors.textPrimary,
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      widget.errorMessage!,
                      style: const TextStyle(
                        fontSize: 12.5,
                        color: LensIQColors.textPrimary,
                      ),
                    ),
                  ),
                  if (widget.onDismissError != null)
                    IconButton(
                      tooltip: 'Dismiss error',
                      constraints: const BoxConstraints(
                        minWidth: 40,
                        minHeight: 40,
                      ),
                      onPressed: widget.onDismissError,
                      icon: const Icon(
                        Icons.close_rounded,
                        size: 16,
                        color: LensIQColors.textSecondary,
                      ),
                    ),
                ],
              ),
            ),
          ],
          const SizedBox(height: 12),
          if (widget.isAnalyzing)
            const Padding(
              padding: EdgeInsets.symmetric(vertical: 18),
              child: Center(
                child: CircularProgressIndicator(
                  strokeWidth: 2.5,
                  color: LensIQColors.neonCyan,
                ),
              ),
            )
          else ...[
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
            if (showPromptEditor && widget.onCustomPromptChanged != null) ...[
              const SizedBox(height: 12),
              TextField(
                controller: _promptController,
                onChanged: widget.onCustomPromptChanged,
                textInputAction: TextInputAction.done,
                style: const TextStyle(
                  fontSize: 13.5,
                  color: LensIQColors.textPrimary,
                ),
                decoration: InputDecoration(
                  hintText: 'Ask anything about this image (mock preview)...',
                  hintStyle: const TextStyle(
                    fontSize: 13,
                    color: LensIQColors.textMuted,
                  ),
                  filled: true,
                  fillColor: LensIQColors.bgDeep.withValues(alpha: 0.6),
                  contentPadding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 11,
                  ),
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                    borderSide: BorderSide(
                      color: LensIQColors.neonViolet.withValues(alpha: 0.35),
                    ),
                  ),
                  enabledBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                    borderSide: BorderSide(
                      color: LensIQColors.neonViolet.withValues(alpha: 0.35),
                    ),
                  ),
                  focusedBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                    borderSide: const BorderSide(
                      color: LensIQColors.neonCyan,
                      width: 1.2,
                    ),
                  ),
                  suffixIcon: _promptController.text.isNotEmpty
                      ? IconButton(
                          tooltip: 'Clear prompt',
                          onPressed: () {
                            _promptController.clear();
                            widget.onCustomPromptChanged?.call('');
                          },
                          icon: const Icon(
                            Icons.close_rounded,
                            size: 16,
                            color: LensIQColors.textMuted,
                          ),
                        )
                      : null,
                ),
              ),
            ],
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
            if (showExpandedDetail) ...[
              Container(
                width: double.infinity,
                margin: const EdgeInsets.only(bottom: 10),
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(12),
                  color: LensIQColors.surfaceGlassLight,
                  border: Border.all(
                    color: LensIQColors.neonViolet.withValues(alpha: 0.35),
                  ),
                ),
                child: SelectableText(
                  content.expandedDetail!,
                  style: const TextStyle(
                    fontSize: 12.5,
                    height: 1.45,
                    color: LensIQColors.textPrimary,
                  ),
                ),
              ),
            ],
            const SizedBox(height: 4),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: content.actions.map((action) {
                final isSelected = widget.activeAction == action.label;
                return _ActionChip(
                  icon: action.icon,
                  label: action.label,
                  isSelected: isSelected,
                  onTap: () => widget.onActionTap(action),
                );
              }).toList(),
            ),
          ],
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
    return Semantics(
      button: true,
      selected: isSelected,
      label: label,
      child: Material(
        color: Colors.transparent,
        borderRadius: BorderRadius.circular(999),
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(999),
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 180),
            constraints: const BoxConstraints(minHeight: 40),
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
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
        ),
      ),
    );
  }
}
