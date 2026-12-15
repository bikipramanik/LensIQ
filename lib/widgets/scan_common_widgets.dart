import 'dart:typed_data';

import 'package:flutter/services.dart';
import 'package:flutter_markdown/flutter_markdown.dart';
import 'package:material_ui/material_ui.dart';

import '../models/scan_history_item.dart';
import '../theme/lensiq_theme.dart';
import 'glass_container.dart';
import 'platform_file_image.dart';

/// Displays scan image bytes or a locally persisted file with bounded decode
/// resolution (`cacheWidth`/`cacheHeight`) and graceful fallback.
class ScanImageView extends StatelessWidget {
  const ScanImageView({
    super.key,
    this.imageBytes,
    this.imagePath,
    this.width,
    this.height,
    this.fit = BoxFit.cover,
    this.fallbackIcon = Icons.image_outlined,
    this.fallbackIconSize = 24,
  });

  final Uint8List? imageBytes;
  final String? imagePath;
  final double? width;
  final double? height;
  final BoxFit fit;
  final IconData fallbackIcon;
  final double fallbackIconSize;

  @override
  Widget build(BuildContext context) {
    final dpr = MediaQuery.devicePixelRatioOf(context);
    final decodedWidth =
        width != null && width!.isFinite ? (width! * dpr).round() : null;
    final decodedHeight =
        height != null && height!.isFinite ? (height! * dpr).round() : null;

    final fallback = Center(
      child: Icon(
        fallbackIcon,
        color: LensIQColors.neonCyan,
        size: fallbackIconSize,
      ),
    );

    if (imageBytes != null && imageBytes!.isNotEmpty) {
      return Image.memory(
        imageBytes!,
        width: width,
        height: height,
        cacheWidth: decodedWidth,
        cacheHeight: decodedHeight,
        fit: fit,
        errorBuilder: (_, _, _) => fallback,
      );
    }

    if (imagePath != null && imagePath!.isNotEmpty) {
      return buildPlatformFileImage(
        path: imagePath!,
        width: width,
        height: height,
        cacheWidth: decodedWidth,
        cacheHeight: decodedHeight,
        fit: fit,
        fallback: fallback,
      );
    }

    return fallback;
  }
}

/// Shared thumbnail container for Recent Scans and Saved Insights cards.
class ScanThumbnail extends StatelessWidget {
  const ScanThumbnail({
    super.key,
    required this.item,
    this.size = 64,
    this.borderRadius = 14,
    this.iconSize = 26,
  });

  final ScanHistoryItem item;
  final double size;
  final double borderRadius;
  final double iconSize;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(borderRadius),
        border: Border.all(
          color: LensIQColors.neonCyan.withValues(alpha: 0.45),
        ),
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            LensIQColors.neonViolet.withValues(alpha: 0.25),
            LensIQColors.bgIndigo,
          ],
        ),
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(borderRadius - 1),
        child: ScanImageView(
          imageBytes: item.imageBytes,
          imagePath: item.imagePath,
          width: size,
          height: size,
          fallbackIcon: item.mode.icon,
          fallbackIconSize: iconSize,
        ),
      ),
    );
  }
}

/// Shared neon mode badge pill.
class ModeBadge extends StatelessWidget {
  const ModeBadge({
    super.key,
    required this.label,
  });

  final String label;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(999),
        color: LensIQColors.neonViolet.withValues(alpha: 0.20),
        border: Border.all(
          color: LensIQColors.neonViolet.withValues(alpha: 0.45),
        ),
      ),
      child: Text(
        label,
        style: const TextStyle(
          fontSize: 10.5,
          fontWeight: FontWeight.w600,
          color: LensIQColors.textPrimary,
        ),
      ),
    );
  }
}

/// Shared cosmic gradient CTA button with ripple, semantics, and >=48dp height.
class CosmicGradientButton extends StatelessWidget {
  const CosmicGradientButton({
    super.key,
    required this.label,
    required this.onTap,
    this.icon,
    this.height = 48,
    this.borderRadius = 14,
    this.padding = const EdgeInsets.symmetric(horizontal: 20),
  });

  final String label;
  final VoidCallback? onTap;
  final IconData? icon;
  final double height;
  final double borderRadius;
  final EdgeInsetsGeometry padding;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      enabled: onTap != null,
      label: label,
      child: Material(
        color: Colors.transparent,
        borderRadius: BorderRadius.circular(borderRadius),
        child: Ink(
          height: height,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(borderRadius),
            gradient: onTap != null ? LensIQColors.primaryGlowGradient : null,
            color: onTap == null ? LensIQColors.surfaceGlassLight : null,
            boxShadow: onTap != null
                ? [
                    BoxShadow(
                      color: LensIQColors.neonViolet.withValues(alpha: 0.38),
                      blurRadius: 14,
                      offset: const Offset(0, 4),
                    ),
                  ]
                : null,
          ),
          child: InkWell(
            onTap: onTap,
            borderRadius: BorderRadius.circular(borderRadius),
            child: Padding(
              padding: padding,
              child: Row(
                mainAxisSize: MainAxisSize.min,
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  if (icon != null) ...[
                    Icon(icon, size: 18, color: Colors.white),
                    const SizedBox(width: 8),
                  ],
                  Flexible(
                    child: Text(
                      label,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w700,
                        color: Colors.white,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Shared empty-state card used across Recent Scans and Saved Insights tabs.
class EmptyStateCard extends StatelessWidget {
  const EmptyStateCard({
    super.key,
    required this.icon,
    required this.title,
    required this.description,
    required this.actionLabel,
    required this.onAction,
    this.accentColor = LensIQColors.neonCyan,
  });

  final IconData icon;
  final String title;
  final String description;
  final String actionLabel;
  final VoidCallback onAction;
  final Color accentColor;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: SingleChildScrollView(
        child: GlassContainer(
          borderRadius: 24,
          padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 28),
          borderColor: accentColor.withValues(alpha: 0.38),
          glowColor: accentColor,
          enableBlur: false,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 60,
                height: 60,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  gradient: LinearGradient(
                    colors: [
                      LensIQColors.neonViolet.withValues(alpha: 0.28),
                      LensIQColors.neonCyan.withValues(alpha: 0.22),
                    ],
                  ),
                  border: Border.all(
                    color: LensIQColors.neonCyan.withValues(alpha: 0.5),
                  ),
                ),
                child: Icon(
                  icon,
                  size: 30,
                  color: LensIQColors.neonCyan,
                ),
              ),
              const SizedBox(height: 16),
              Text(
                title,
                textAlign: TextAlign.center,
                style: const TextStyle(
                  fontSize: 17,
                  fontWeight: FontWeight.w700,
                  color: LensIQColors.textPrimary,
                ),
              ),
              const SizedBox(height: 8),
              Text(
                description,
                textAlign: TextAlign.center,
                style: const TextStyle(
                  fontSize: 13,
                  height: 1.4,
                  color: LensIQColors.textSecondary,
                ),
              ),
              const SizedBox(height: 18),
              CosmicGradientButton(
                label: actionLabel,
                onTap: onAction,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Opens a full-screen interactive pinch-to-zoom preview for a captured image.
Future<void> showImageZoomDialog(
  BuildContext context, {
  Uint8List? imageBytes,
  String? imagePath,
  String? title,
}) {
  return showDialog<void>(
    context: context,
    barrierColor: Colors.black.withValues(alpha: 0.88),
    builder: (dialogContext) => Dialog.fullscreen(
      backgroundColor: Colors.transparent,
      child: SafeArea(
        child: Stack(
          children: [
            Positioned.fill(
              child: InteractiveViewer(
                minScale: 0.8,
                maxScale: 4.5,
                child: Center(
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: ScanImageView(
                      imageBytes: imageBytes,
                      imagePath: imagePath,
                      fit: BoxFit.contain,
                    ),
                  ),
                ),
              ),
            ),
            Positioned(
              top: 12,
              left: 16,
              right: 16,
              child: Row(
                children: [
                  if (title != null && title.trim().isNotEmpty)
                    Expanded(
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 12,
                          vertical: 8,
                        ),
                        decoration: BoxDecoration(
                          borderRadius: BorderRadius.circular(14),
                          color: LensIQColors.bgIndigo.withValues(alpha: 0.85),
                          border: Border.all(
                            color: LensIQColors.neonViolet.withValues(alpha: 0.45),
                          ),
                        ),
                        child: Text(
                          title,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.w600,
                            color: LensIQColors.textPrimary,
                          ),
                        ),
                      ),
                    )
                  else
                    const Spacer(),
                  const SizedBox(width: 10),
                  Tooltip(
                    message: 'Close preview',
                    child: Material(
                      color: LensIQColors.bgIndigo.withValues(alpha: 0.88),
                      shape: const CircleBorder(),
                      child: IconButton(
                        constraints: const BoxConstraints(
                          minWidth: 48,
                          minHeight: 48,
                        ),
                        onPressed: () => Navigator.of(dialogContext).pop(),
                        icon: const Icon(
                          Icons.close_rounded,
                          color: LensIQColors.textPrimary,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    ),
  );
}

/// Shared scrollable and responsive scan detail bottom sheet.
class ScanDetailSheet extends StatelessWidget {
  const ScanDetailSheet({
    super.key,
    required this.item,
    required this.onOpenInLens,
    this.onRemoveBookmark,
    this.showTimestamp = false,
  });

  final ScanHistoryItem item;
  final VoidCallback onOpenInLens;
  final VoidCallback? onRemoveBookmark;
  final bool showTimestamp;

  Future<void> _copyAnswer(BuildContext context) async {
    final text = [
      item.title,
      if (item.highlight != null && item.highlight!.isNotEmpty) item.highlight!,
      if (item.answer.isNotEmpty) item.answer,
    ].join('\n\n');
    await Clipboard.setData(ClipboardData(text: text));
    if (context.mounted) {
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(
          const SnackBar(
            content: Text('Insight copied to clipboard'),
            behavior: SnackBarBehavior.floating,
            backgroundColor: LensIQColors.bgIndigo,
          ),
        );
    }
  }

  @override
  Widget build(BuildContext context) {
    final maxHeight = MediaQuery.sizeOf(context).height * 0.85;

    return SafeArea(
      child: ConstrainedBox(
        constraints: BoxConstraints(maxHeight: maxHeight),
        child: Container(
          margin: const EdgeInsets.fromLTRB(12, 0, 12, 12),
          child: GlassContainer(
            borderRadius: 26,
            padding: const EdgeInsets.all(20),
            backgroundColor: LensIQColors.bgIndigo.withValues(alpha: 0.96),
            borderColor: LensIQColors.neonCyan.withValues(alpha: 0.45),
            glowColor: LensIQColors.neonViolet,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    ModeBadge(label: item.mode.label),
                    if (showTimestamp) ...[
                      const SizedBox(width: 8),
                      Text(
                        formatRelativeTime(item.createdAt),
                        style: const TextStyle(
                          fontSize: 11.5,
                          color: LensIQColors.textMuted,
                        ),
                      ),
                    ],
                    const Spacer(),
                    IconButton(
                      tooltip: 'Copy insight',
                      constraints: const BoxConstraints(
                        minWidth: 48,
                        minHeight: 48,
                      ),
                      onPressed: () => _copyAnswer(context),
                      icon: const Icon(
                        Icons.copy_rounded,
                        color: LensIQColors.neonCyan,
                        size: 19,
                      ),
                    ),
                    IconButton(
                      tooltip: 'Close details',
                      constraints: const BoxConstraints(
                        minWidth: 48,
                        minHeight: 48,
                      ),
                      onPressed: () => Navigator.of(context).pop(),
                      icon: const Icon(
                        Icons.close_rounded,
                        color: LensIQColors.textSecondary,
                        size: 20,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 6),
                Flexible(
                  child: SingleChildScrollView(
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        if (item.hasImage) ...[
                          Semantics(
                            button: true,
                            label: 'Zoom image preview',
                            child: Stack(
                              children: [
                                ClipRRect(
                                  borderRadius: BorderRadius.circular(16),
                                  child: SizedBox(
                                    height: 170,
                                    width: double.infinity,
                                    child: ScanImageView(
                                      imageBytes: item.imageBytes,
                                      imagePath: item.imagePath,
                                      height: 170,
                                      fallbackIcon: item.mode.icon,
                                    ),
                                  ),
                                ),
                                Positioned.fill(
                                  child: Material(
                                    type: MaterialType.transparency,
                                    child: InkWell(
                                      borderRadius: BorderRadius.circular(16),
                                      onTap: () => showImageZoomDialog(
                                        context,
                                        imageBytes: item.imageBytes,
                                        imagePath: item.imagePath,
                                        title: item.title,
                                      ),
                                    ),
                                  ),
                                ),
                                Positioned(
                                  right: 8,
                                  bottom: 8,
                                  child: IgnorePointer(
                                    child: Container(
                                      padding: const EdgeInsets.all(6),
                                      decoration: BoxDecoration(
                                        shape: BoxShape.circle,
                                        color: LensIQColors.bgDeep
                                            .withValues(alpha: 0.78),
                                        border: Border.all(
                                          color: LensIQColors.neonCyan
                                              .withValues(alpha: 0.5),
                                        ),
                                      ),
                                      child: const Icon(
                                        Icons.zoom_out_map_rounded,
                                        size: 16,
                                        color: LensIQColors.textPrimary,
                                      ),
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(height: 14),
                        ],
                        Text(
                          item.title,
                          style: const TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.w700,
                            color: LensIQColors.textPrimary,
                          ),
                        ),
                        if (item.highlight != null) ...[
                          const SizedBox(height: 10),
                          Container(
                            width: double.infinity,
                            padding: const EdgeInsets.symmetric(
                              horizontal: 12,
                              vertical: 9,
                            ),
                            decoration: BoxDecoration(
                              borderRadius: BorderRadius.circular(12),
                              gradient: LinearGradient(
                                colors: [
                                  LensIQColors.neonViolet
                                      .withValues(alpha: 0.22),
                                  LensIQColors.neonCyan.withValues(alpha: 0.14),
                                ],
                              ),
                              border: Border.all(
                                color: LensIQColors.neonCyan
                                    .withValues(alpha: 0.35),
                              ),
                            ),
                            child: SelectableText(
                              item.highlight!,
                              style: const TextStyle(
                                fontSize: 13.5,
                                fontWeight: FontWeight.w600,
                                color: LensIQColors.textPrimary,
                              ),
                            ),
                          ),
                        ],
                        const SizedBox(height: 12),
                        if (item.isAiGenerated)
                          MarkdownBody(
                            data: item.answer,
                            selectable: true,
                            styleSheet: MarkdownStyleSheet(
                              p: const TextStyle(
                                fontSize: 13.5,
                                height: 1.45,
                                color: LensIQColors.textSecondary,
                              ),
                              strong: const TextStyle(
                                fontWeight: FontWeight.w700,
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
                                backgroundColor:
                                    LensIQColors.bgDeep.withValues(alpha: 0.7),
                              ),
                            ),
                          )
                        else
                          SelectableText(
                            item.answer,
                            style: const TextStyle(
                              fontSize: 13.5,
                              height: 1.45,
                              color: LensIQColors.textSecondary,
                            ),
                          ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 16),
                Row(
                  children: [
                    if (onRemoveBookmark != null) ...[
                      Expanded(
                        child: Semantics(
                          button: true,
                          label: 'Unbookmark insight',
                          child: Material(
                            color: Colors.transparent,
                            borderRadius: BorderRadius.circular(14),
                            child: Ink(
                              height: 48,
                              decoration: BoxDecoration(
                                borderRadius: BorderRadius.circular(14),
                                color: LensIQColors.surfaceGlassLight,
                                border: Border.all(
                                  color: LensIQColors.neonViolet
                                      .withValues(alpha: 0.45),
                                ),
                              ),
                              child: InkWell(
                                onTap: onRemoveBookmark,
                                borderRadius: BorderRadius.circular(14),
                                child: const Center(
                                  child: Text(
                                    'Unbookmark',
                                    style: TextStyle(
                                      fontSize: 13.5,
                                      fontWeight: FontWeight.w600,
                                      color: LensIQColors.textSecondary,
                                    ),
                                  ),
                                ),
                              ),
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(width: 12),
                    ],
                    Expanded(
                      flex: 2,
                      child: CosmicGradientButton(
                        label: 'Open in Lens',
                        onTap: onOpenInLens,
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Shared confirmation dialog before permanently wiping scan history.
Future<bool> showClearHistoryConfirmationDialog(BuildContext context) async {
  final confirmed = await showDialog<bool>(
    context: context,
    builder: (dialogContext) => AlertDialog(
      backgroundColor: LensIQColors.bgIndigo,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(20),
        side: BorderSide(
          color: LensIQColors.neonViolet.withValues(alpha: 0.45),
        ),
      ),
      title: const Text(
        'Clear Scan History?',
        style: TextStyle(
          color: LensIQColors.textPrimary,
          fontWeight: FontWeight.w700,
        ),
      ),
      content: const Text(
        'This will remove all saved scans, local scan images, and bookmarked insights from offline storage.',
        style: TextStyle(color: LensIQColors.textSecondary, fontSize: 13.5),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(dialogContext).pop(false),
          child: const Text(
            'Cancel',
            style: TextStyle(color: LensIQColors.textMuted),
          ),
        ),
        TextButton(
          onPressed: () => Navigator.of(dialogContext).pop(true),
          child: const Text(
            'Clear',
            style: TextStyle(
              color: LensIQColors.neonCyan,
              fontWeight: FontWeight.w700,
            ),
          ),
        ),
      ],
    ),
  );
  return confirmed == true;
}

/// Formats timestamps with negative-skew protection and padded calendar dates.
String formatRelativeTime(DateTime time) {
  final diff = DateTime.now().difference(time);
  if (diff.isNegative || diff.inMinutes < 1) return 'Just now';
  if (diff.inHours < 1) return '${diff.inMinutes}m ago';
  if (diff.inDays < 1) return '${diff.inHours}h ago';
  if (diff.inDays < 7) return '${diff.inDays}d ago';
  final day = time.day.toString().padLeft(2, '0');
  final month = time.month.toString().padLeft(2, '0');
  return '$day/$month/${time.year}';
}
