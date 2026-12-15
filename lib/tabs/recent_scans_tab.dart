import 'package:material_ui/material_ui.dart';

import '../models/scan_history_item.dart';
import '../theme/lensiq_theme.dart';
import '../widgets/glass_container.dart';

/// Scrollable Recent Scans tab for History, styled with cosmic glassmorphism.
class RecentScansTab extends StatelessWidget {
  const RecentScansTab({
    super.key,
    required this.items,
    required this.onOpenItem,
    required this.onToggleBookmark,
    required this.onDeleteItem,
    required this.onClearAll,
    required this.onGoToLens,
  });

  final List<ScanHistoryItem> items;
  final ValueChanged<ScanHistoryItem> onOpenItem;
  final ValueChanged<String> onToggleBookmark;
  final ValueChanged<String> onDeleteItem;
  final VoidCallback onClearAll;
  final VoidCallback onGoToLens;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 8, 20, 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _HistoryHeader(
            count: items.length,
            onClearAll: items.isNotEmpty ? onClearAll : null,
          ),
          const SizedBox(height: 16),
          Expanded(
            child: items.isEmpty
                ? _EmptyHistoryState(onGoToLens: onGoToLens)
                : ListView.separated(
                    padding: const EdgeInsets.only(bottom: 12),
                    itemCount: items.length,
                    separatorBuilder: (_, _) => const SizedBox(height: 12),
                    itemBuilder: (context, index) {
                      final item = items[index];
                      return _ScanHistoryCard(
                        item: item,
                        onTap: () => _showScanDetails(context, item),
                        onToggleBookmark: () => onToggleBookmark(item.id),
                        onDelete: () => onDeleteItem(item.id),
                      );
                    },
                  ),
          ),
        ],
      ),
    );
  }

  void _showScanDetails(BuildContext context, ScanHistoryItem item) {
    showModalBottomSheet<void>(
      context: context,
      backgroundColor: Colors.transparent,
      isScrollControlled: true,
      builder: (sheetContext) => _ScanDetailSheet(
        item: item,
        onOpenInLens: () {
          Navigator.of(sheetContext).pop();
          onOpenItem(item);
        },
      ),
    );
  }
}

class _HistoryHeader extends StatelessWidget {
  const _HistoryHeader({
    required this.count,
    required this.onClearAll,
  });

  final int count;
  final VoidCallback? onClearAll;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        ShaderMask(
          shaderCallback: (bounds) =>
              LensIQColors.primaryGlowGradient.createShader(bounds),
          child: const Text(
            'Recent Scans',
            style: TextStyle(
              fontSize: 20,
              fontWeight: FontWeight.w800,
              color: Colors.white,
              letterSpacing: -0.2,
            ),
          ),
        ),
        const SizedBox(width: 10),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(999),
            color: LensIQColors.surfaceGlassLight,
            border: Border.all(
              color: LensIQColors.neonCyan.withValues(alpha: 0.4),
            ),
          ),
          child: Text(
            '$count saved',
            style: const TextStyle(
              fontSize: 11,
              fontWeight: FontWeight.w600,
              color: LensIQColors.neonCyan,
            ),
          ),
        ),
        const Spacer(),
        if (onClearAll != null)
          GestureDetector(
            onTap: onClearAll,
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(999),
                color: LensIQColors.surfaceGlassLight,
                border: Border.all(
                  color: LensIQColors.neonViolet.withValues(alpha: 0.4),
                ),
              ),
              child: const Text(
                'Clear All',
                style: TextStyle(
                  fontSize: 11.5,
                  fontWeight: FontWeight.w600,
                  color: LensIQColors.textSecondary,
                ),
              ),
            ),
          ),
      ],
    );
  }
}

class _ScanHistoryCard extends StatelessWidget {
  const _ScanHistoryCard({
    required this.item,
    required this.onTap,
    required this.onToggleBookmark,
    required this.onDelete,
  });

  final ScanHistoryItem item;
  final VoidCallback onTap;
  final VoidCallback onToggleBookmark;
  final VoidCallback onDelete;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: GlassContainer(
        borderRadius: 20,
        padding: const EdgeInsets.all(12),
        borderColor: LensIQColors.neonViolet.withValues(alpha: 0.40),
        glowColor: LensIQColors.neonViolet,
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _ScanThumbnail(item: item),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      _ModeBadge(label: item.mode.label),
                      const SizedBox(width: 8),
                      Text(
                        _formatRelativeTime(item.createdAt),
                        style: const TextStyle(
                          fontSize: 11,
                          color: LensIQColors.textMuted,
                        ),
                      ),
                      const Spacer(),
                      GestureDetector(
                        onTap: onToggleBookmark,
                        behavior: HitTestBehavior.opaque,
                        child: Padding(
                          padding: const EdgeInsets.only(left: 6, bottom: 4),
                          child: Icon(
                            item.isBookmarked
                                ? Icons.bookmark_rounded
                                : Icons.bookmark_border_rounded,
                            size: 18,
                            color: item.isBookmarked
                                ? LensIQColors.neonCyan
                                : LensIQColors.textMuted,
                          ),
                        ),
                      ),
                      GestureDetector(
                        onTap: onDelete,
                        behavior: HitTestBehavior.opaque,
                        child: const Padding(
                          padding: EdgeInsets.only(left: 8, bottom: 4),
                          child: Icon(
                            Icons.delete_outline_rounded,
                            size: 18,
                            color: LensIQColors.textMuted,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 6),
                  Text(
                    item.title,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w700,
                      color: LensIQColors.textPrimary,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    item.answer,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontSize: 12.5,
                      height: 1.35,
                      color: LensIQColors.textSecondary,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _ScanThumbnail extends StatelessWidget {
  const _ScanThumbnail({required this.item});

  final ScanHistoryItem item;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 68,
      height: 68,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(14),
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
        borderRadius: BorderRadius.circular(13),
        child: item.imageBytes != null
            ? Image.memory(
                item.imageBytes!,
                fit: BoxFit.cover,
              )
            : Icon(
                item.mode.icon,
                color: LensIQColors.neonCyan,
                size: 28,
              ),
      ),
    );
  }
}

class _ModeBadge extends StatelessWidget {
  const _ModeBadge({required this.label});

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

class _EmptyHistoryState extends StatelessWidget {
  const _EmptyHistoryState({required this.onGoToLens});

  final VoidCallback onGoToLens;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: GlassContainer(
        borderRadius: 24,
        padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 28),
        borderColor: LensIQColors.neonCyan.withValues(alpha: 0.35),
        glowColor: LensIQColors.neonCyan,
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
              child: const Icon(
                Icons.history_rounded,
                size: 30,
                color: LensIQColors.neonCyan,
              ),
            ),
            const SizedBox(height: 16),
            const Text(
              'No Recent Scans Yet',
              style: TextStyle(
                fontSize: 17,
                fontWeight: FontWeight.w700,
                color: LensIQColors.textPrimary,
              ),
            ),
            const SizedBox(height: 8),
            const Text(
              'Snap or upload a photo to save your scans and AI answers offline.',
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 13,
                height: 1.4,
                color: LensIQColors.textSecondary,
              ),
            ),
            const SizedBox(height: 18),
            GestureDetector(
              onTap: onGoToLens,
              child: Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 20,
                  vertical: 11,
                ),
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(14),
                  gradient: LensIQColors.primaryGlowGradient,
                  boxShadow: [
                    BoxShadow(
                      color: LensIQColors.neonViolet.withValues(alpha: 0.38),
                      blurRadius: 14,
                      offset: const Offset(0, 4),
                    ),
                  ],
                ),
                child: const Text(
                  'Go to Lens',
                  style: TextStyle(
                    fontSize: 13.5,
                    fontWeight: FontWeight.w700,
                    color: Colors.white,
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _ScanDetailSheet extends StatelessWidget {
  const _ScanDetailSheet({
    required this.item,
    required this.onOpenInLens,
  });

  final ScanHistoryItem item;
  final VoidCallback onOpenInLens;

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.fromLTRB(12, 0, 12, 12),
      child: GlassContainer(
        borderRadius: 26,
        padding: const EdgeInsets.all(20),
        backgroundColor: LensIQColors.bgIndigo.withValues(alpha: 0.94),
        borderColor: LensIQColors.neonCyan.withValues(alpha: 0.45),
        glowColor: LensIQColors.neonViolet,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                _ModeBadge(label: item.mode.label),
                const SizedBox(width: 8),
                Text(
                  _formatRelativeTime(item.createdAt),
                  style: const TextStyle(
                    fontSize: 11.5,
                    color: LensIQColors.textMuted,
                  ),
                ),
                const Spacer(),
                IconButton(
                  onPressed: () => Navigator.of(context).pop(),
                  icon: const Icon(
                    Icons.close_rounded,
                    color: LensIQColors.textSecondary,
                    size: 20,
                  ),
                  visualDensity: VisualDensity.compact,
                ),
              ],
            ),
            const SizedBox(height: 10),
            if (item.imageBytes != null) ...[
              ClipRRect(
                borderRadius: BorderRadius.circular(16),
                child: Image.memory(
                  item.imageBytes!,
                  height: 170,
                  width: double.infinity,
                  fit: BoxFit.cover,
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
                      LensIQColors.neonViolet.withValues(alpha: 0.22),
                      LensIQColors.neonCyan.withValues(alpha: 0.14),
                    ],
                  ),
                  border: Border.all(
                    color: LensIQColors.neonCyan.withValues(alpha: 0.35),
                  ),
                ),
                child: Text(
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
            SelectableText(
              item.answer,
              style: const TextStyle(
                fontSize: 13.5,
                height: 1.45,
                color: LensIQColors.textSecondary,
              ),
            ),
            const SizedBox(height: 18),
            SizedBox(
              width: double.infinity,
              child: GestureDetector(
                onTap: onOpenInLens,
                child: Container(
                  height: 46,
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(14),
                    gradient: LensIQColors.primaryGlowGradient,
                  ),
                  alignment: Alignment.center,
                  child: const Text(
                    'Open in Lens',
                    style: TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w700,
                      color: Colors.white,
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

String _formatRelativeTime(DateTime time) {
  final diff = DateTime.now().difference(time);
  if (diff.inMinutes < 1) return 'Just now';
  if (diff.inHours < 1) return '${diff.inMinutes}m ago';
  if (diff.inDays < 1) return '${diff.inHours}h ago';
  if (diff.inDays < 7) return '${diff.inDays}d ago';
  return '${time.day}/${time.month}/${time.year}';
}
