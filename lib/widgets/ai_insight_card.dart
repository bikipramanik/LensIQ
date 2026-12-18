import 'package:flutter_markdown/flutter_markdown.dart';
import 'package:material_ui/material_ui.dart';

import '../cubit/lens_state.dart';
import '../services/ai_analysis_service.dart';
import '../theme/lensiq_theme.dart';
import 'glass_container.dart';

/// Translucent glassmorphic AI Insight card displaying live streaming Markdown,
/// structured mock/demo previews, custom prompt input, error/retry, and actions.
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
    this.isMissingApiKeyError = false,
    this.onDismissError,
    this.onRetry,
    this.onOpenSettings,
    this.customPrompt = '',
    this.onCustomPromptChanged,
    this.onSubmitCustomPrompt,
  });

  final AiInsightContent content;
  final String? activeAction;
  final ValueChanged<InsightAction> onActionTap;
  final bool isBookmarked;
  final VoidCallback? onBookmarkTap;
  final bool isAnalyzing;
  final String? errorMessage;
  final bool isMissingApiKeyError;
  final VoidCallback? onDismissError;
  final VoidCallback? onRetry;
  final VoidCallback? onOpenSettings;
  final String customPrompt;
  final ValueChanged<String>? onCustomPromptChanged;
  final VoidCallback? onSubmitCustomPrompt;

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
    final hasMarkdown =
        content.markdownBody != null && content.markdownBody!.trim().isNotEmpty;

    final badgeLabel = content.isSampleDemo
        ? 'Demo'
        : (content.isMockPreview ? 'Mock Preview' : 'Gemini AI');

    return GlassContainer(
      borderRadius: 24,
      padding: const EdgeInsets.all(18),
      borderColor: LensIQColors.neonCyan.withValues(alpha: 0.34),
      glowColor: LensIQColors.neonCyan,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              Expanded(
                child: Wrap(
                  spacing: 8,
                  runSpacing: 6,
                  crossAxisAlignment: WrapCrossAlignment.center,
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
                        badgeLabel,
                        style: const TextStyle(
                          fontSize: 10,
                          fontWeight: FontWeight.w600,
                          color: LensIQColors.neonCyan,
                        ),
                      ),
                    ),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 8,
                        vertical: 3,
                      ),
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
                  ],
                ),
              ),
              if (widget.onBookmarkTap != null) ...[
                const SizedBox(width: 4),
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
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(14),
                color: LensIQColors.electricMagenta.withValues(alpha: 0.16),
                border: Border.all(
                  color: LensIQColors.electricMagenta.withValues(alpha: 0.55),
                ),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Padding(
                        padding: EdgeInsets.only(top: 2),
                        child: Icon(
                          Icons.error_outline_rounded,
                          size: 17,
                          color: LensIQColors.textPrimary,
                        ),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          widget.errorMessage!,
                          style: const TextStyle(
                            fontSize: 12.5,
                            height: 1.4,
                            color: LensIQColors.textPrimary,
                          ),
                        ),
                      ),
                      if (widget.onDismissError != null)
                        IconButton(
                          tooltip: 'Dismiss error',
                          constraints: const BoxConstraints(
                            minWidth: 36,
                            minHeight: 36,
                          ),
                          padding: EdgeInsets.zero,
                          onPressed: widget.onDismissError,
                          icon: const Icon(
                            Icons.close_rounded,
                            size: 16,
                            color: LensIQColors.textSecondary,
                          ),
                        ),
                    ],
                  ),
                  if (widget.onRetry != null ||
                      (widget.isMissingApiKeyError &&
                          widget.onOpenSettings != null)) ...[
                    const SizedBox(height: 8),
                    Wrap(
                      spacing: 8,
                      runSpacing: 6,
                      children: [
                        if (widget.isMissingApiKeyError &&
                            widget.onOpenSettings != null)
                          TextButton.icon(
                            onPressed: widget.onOpenSettings,
                            icon: const Icon(
                              Icons.tune_rounded,
                              size: 15,
                              color: LensIQColors.neonCyan,
                            ),
                            label: const Text(
                              'Open Settings',
                              style: TextStyle(
                                color: LensIQColors.neonCyan,
                                fontWeight: FontWeight.w700,
                                fontSize: 12.5,
                              ),
                            ),
                          ),
                        if (widget.onRetry != null)
                          TextButton.icon(
                            onPressed: widget.onRetry,
                            icon: const Icon(
                              Icons.refresh_rounded,
                              size: 15,
                              color: LensIQColors.textPrimary,
                            ),
                            label: const Text(
                              'Retry',
                              style: TextStyle(
                                color: LensIQColors.textPrimary,
                                fontWeight: FontWeight.w700,
                                fontSize: 12.5,
                              ),
                            ),
                          ),
                      ],
                    ),
                  ],
                ],
              ),
            ),
          ],
          const SizedBox(height: 12),
          if (widget.isAnalyzing && !hasMarkdown)
            const Padding(
              padding: EdgeInsets.symmetric(vertical: 20),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  SizedBox(
                    width: 20,
                    height: 20,
                    child: CircularProgressIndicator(
                      strokeWidth: 2.4,
                      color: LensIQColors.neonCyan,
                    ),
                  ),
                  SizedBox(width: 12),
                  Text(
                    'Analyzing with Gemini...',
                    style: TextStyle(
                      fontSize: 13.5,
                      fontWeight: FontWeight.w600,
                      color: LensIQColors.textSecondary,
                    ),
                  ),
                ],
              ),
            )
          else ...[
            if (content.highlight.trim().isNotEmpty)
              Container(
                width: double.infinity,
                padding: const EdgeInsets.symmetric(
                  horizontal: 14,
                  vertical: 11,
                ),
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
                child: Row(
                  children: [
                    Expanded(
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
                    if (widget.isAnalyzing) ...[
                      const SizedBox(width: 10),
                      const SizedBox(
                        width: 14,
                        height: 14,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          color: LensIQColors.neonCyan,
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            if (showPromptEditor && widget.onCustomPromptChanged != null) ...[
              const SizedBox(height: 12),
              TextField(
                controller: _promptController,
                onChanged: widget.onCustomPromptChanged,
                onSubmitted: (_) => widget.onSubmitCustomPrompt?.call(),
                textInputAction: TextInputAction.send,
                style: const TextStyle(
                  fontSize: 13.5,
                  color: LensIQColors.textPrimary,
                ),
                decoration: InputDecoration(
                  hintText: 'Ask anything about this image...',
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
                  suffixIcon: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      if (_promptController.text.isNotEmpty)
                        IconButton(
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
                        ),
                      if (widget.onSubmitCustomPrompt != null)
                        IconButton(
                          tooltip: 'Ask Gemini',
                          onPressed: widget.onSubmitCustomPrompt,
                          icon: const Icon(
                            Icons.send_rounded,
                            size: 18,
                            color: LensIQColors.neonCyan,
                          ),
                        ),
                    ],
                  ),
                ),
              ),
            ],
            if (hasMarkdown) ...[
              const SizedBox(height: 14),
              MarkdownBody(
                data: content.markdownBody!,
                selectable: true,
                softLineBreak: true,
                styleSheet: _cosmicMarkdownStyle(),
              ),
              if (widget.isAnalyzing) ...[
                const SizedBox(height: 10),
                const _StreamingTypingIndicator(),
              ],
            ] else if (content.bullets.isNotEmpty) ...[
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
            ],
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
            const SizedBox(height: 6),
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

  MarkdownStyleSheet _cosmicMarkdownStyle() {
    return MarkdownStyleSheet(
      blockSpacing: 10,
      p: const TextStyle(
        fontSize: 13.5,
        height: 1.5,
        color: LensIQColors.textSecondary,
      ),
      h1: const TextStyle(
        fontSize: 18,
        fontWeight: FontWeight.w800,
        color: LensIQColors.textPrimary,
      ),
      h2: const TextStyle(
        fontSize: 16,
        fontWeight: FontWeight.w700,
        color: LensIQColors.textPrimary,
      ),
      h3: const TextStyle(
        fontSize: 14.5,
        fontWeight: FontWeight.w700,
        color: LensIQColors.neonCyan,
      ),
      strong: const TextStyle(
        fontWeight: FontWeight.w700,
        color: LensIQColors.textPrimary,
      ),
      em: const TextStyle(
        fontStyle: FontStyle.italic,
        color: LensIQColors.textPrimary,
      ),
      listBullet: const TextStyle(
        fontSize: 13.5,
        color: LensIQColors.neonCyan,
      ),
      code: TextStyle(
        fontFamily: 'monospace',
        fontSize: 12.5,
        color: LensIQColors.neonCyan,
        backgroundColor: LensIQColors.bgDeep.withValues(alpha: 0.7),
      ),
      codeblockPadding: const EdgeInsets.all(12),
      codeblockDecoration: BoxDecoration(
        borderRadius: BorderRadius.circular(12),
        color: LensIQColors.bgDeep.withValues(alpha: 0.78),
        border: Border.all(
          color: LensIQColors.neonViolet.withValues(alpha: 0.35),
        ),
      ),
      blockquoteDecoration: BoxDecoration(
        borderRadius: BorderRadius.circular(8),
        color: LensIQColors.surfaceGlassLight,
        border: const Border(
          left: BorderSide(color: LensIQColors.neonCyan, width: 3),
        ),
      ),
      horizontalRuleDecoration: BoxDecoration(
        border: Border(
          top: BorderSide(
            color: LensIQColors.neonViolet.withValues(alpha: 0.3),
            width: 1,
          ),
        ),
      ),
      tableColumnWidth: const FlexColumnWidth(),
      tableCellsPadding: const EdgeInsets.symmetric(
        horizontal: 8,
        vertical: 6,
      ),
      tableBorder: TableBorder.all(
        color: LensIQColors.neonViolet.withValues(alpha: 0.35),
      ),
      tableHead: const TextStyle(
        fontSize: 12.5,
        fontWeight: FontWeight.w700,
        color: LensIQColors.textPrimary,
      ),
      tableBody: const TextStyle(
        fontSize: 12.5,
        color: LensIQColors.textSecondary,
      ),
    );
  }
}

class _StreamingTypingIndicator extends StatelessWidget {
  const _StreamingTypingIndicator();

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        const SizedBox(
          width: 12,
          height: 12,
          child: CircularProgressIndicator(
            strokeWidth: 1.8,
            color: LensIQColors.neonCyan,
          ),
        ),
        const SizedBox(width: 8),
        Text(
          'Streaming response...',
          style: TextStyle(
            fontSize: 11.5,
            fontWeight: FontWeight.w600,
            color: LensIQColors.neonCyan.withValues(alpha: 0.9),
          ),
        ),
      ],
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
