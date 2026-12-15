import 'package:material_ui/material_ui.dart';

import '../models/scan_history_item.dart';
import '../theme/lensiq_theme.dart';
import '../widgets/glass_container.dart';
import '../widgets/scan_common_widgets.dart';

/// Scrollable Recent Scans tab for History with search, undoable delete, and
/// confirmation before clearing all items.
class RecentScansTab extends StatefulWidget {
  const RecentScansTab({
    super.key,
    required this.items,
    this.isLoading = false,
    required this.onOpenItem,
    required this.onToggleBookmark,
    required this.onDeleteItem,
    required this.onClearAll,
    required this.onGoToLens,
  });

  final List<ScanHistoryItem> items;
  final bool isLoading;
  final ValueChanged<ScanHistoryItem> onOpenItem;
  final ValueChanged<String> onToggleBookmark;
  final ValueChanged<String> onDeleteItem;
  final VoidCallback onClearAll;
  final VoidCallback onGoToLens;

  @override
  State<RecentScansTab> createState() => _RecentScansTabState();
}

class _RecentScansTabState extends State<RecentScansTab> {
  late final TextEditingController _searchController;
  String _searchQuery = '';

  @override
  void initState() {
    super.initState();
    _searchController = TextEditingController();
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _confirmAndClearAll() async {
    final confirmed = await showClearHistoryConfirmationDialog(context);
    if (confirmed && mounted) {
      widget.onClearAll();
    }
  }

  List<ScanHistoryItem> _filterItems(List<ScanHistoryItem> items) {
    final q = _searchQuery.trim().toLowerCase();
    if (q.isEmpty) return items;
    return items.where((item) {
      return item.title.toLowerCase().contains(q) ||
          item.mode.label.toLowerCase().contains(q) ||
          (item.highlight?.toLowerCase().contains(q) ?? false) ||
          item.answer.toLowerCase().contains(q);
    }).toList(growable: false);
  }

  @override
  Widget build(BuildContext context) {
    final filteredItems = _filterItems(widget.items);

    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 8, 20, 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _HistoryHeader(
            count: widget.items.length,
            onClearAll: widget.items.isNotEmpty ? _confirmAndClearAll : null,
          ),
          if (widget.items.isNotEmpty) ...[
            const SizedBox(height: 12),
            _SearchField(
              controller: _searchController,
              query: _searchQuery,
              onChanged: (value) => setState(() => _searchQuery = value),
              onClear: () {
                _searchController.clear();
                setState(() => _searchQuery = '');
              },
            ),
          ],
          const SizedBox(height: 14),
          Expanded(
            child: widget.isLoading && widget.items.isEmpty
                ? const Center(
                    child: CircularProgressIndicator(
                      strokeWidth: 2.5,
                      color: LensIQColors.neonCyan,
                    ),
                  )
                : widget.items.isEmpty
                    ? EmptyStateCard(
                        icon: Icons.history_rounded,
                        title: 'No Recent Scans Yet',
                        description:
                            'Snap or upload a photo to save your scans and previews offline.',
                        actionLabel: 'Go to Lens',
                        onAction: widget.onGoToLens,
                      )
                    : filteredItems.isEmpty
                        ? EmptyStateCard(
                            icon: Icons.search_off_rounded,
                            title: 'No Matching Scans',
                            description:
                                'No recent scans matched "$_searchQuery".',
                            actionLabel: 'Clear Search',
                            onAction: () {
                              _searchController.clear();
                              setState(() => _searchQuery = '');
                            },
                          )
                        : ListView.separated(
                            padding: const EdgeInsets.only(bottom: 12),
                            itemCount: filteredItems.length,
                            separatorBuilder: (_, _) =>
                                const SizedBox(height: 12),
                            itemBuilder: (context, index) {
                              final item = filteredItems[index];
                              return _ScanHistoryCard(
                                item: item,
                                onTap: () => _showScanDetails(context, item),
                                onToggleBookmark: () =>
                                    widget.onToggleBookmark(item.id),
                                onDelete: () => widget.onDeleteItem(item.id),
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
      builder: (sheetContext) => ScanDetailSheet(
        item: item,
        showTimestamp: true,
        onOpenInLens: () {
          Navigator.of(sheetContext).pop();
          widget.onOpenItem(item);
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
          Semantics(
            button: true,
            label: 'Clear all recent scans',
            child: Material(
              color: Colors.transparent,
              borderRadius: BorderRadius.circular(999),
              child: InkWell(
                onTap: onClearAll,
                borderRadius: BorderRadius.circular(999),
                child: Container(
                  constraints: const BoxConstraints(minHeight: 40),
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 8,
                  ),
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(999),
                    color: LensIQColors.surfaceGlassLight,
                    border: Border.all(
                      color: LensIQColors.neonViolet.withValues(alpha: 0.4),
                    ),
                  ),
                  alignment: Alignment.center,
                  child: const Text(
                    'Clear All',
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                      color: LensIQColors.textSecondary,
                    ),
                  ),
                ),
              ),
            ),
          ),
      ],
    );
  }
}

class _SearchField extends StatelessWidget {
  const _SearchField({
    required this.controller,
    required this.query,
    required this.onChanged,
    required this.onClear,
  });

  final TextEditingController controller;
  final String query;
  final ValueChanged<String> onChanged;
  final VoidCallback onClear;

  @override
  Widget build(BuildContext context) {
    return TextField(
      controller: controller,
      onChanged: onChanged,
      textInputAction: TextInputAction.search,
      style: const TextStyle(
        color: LensIQColors.textPrimary,
        fontSize: 13.5,
      ),
      decoration: InputDecoration(
        hintText: 'Search scans, modes, or answers...',
        hintStyle: const TextStyle(
          color: LensIQColors.textMuted,
          fontSize: 13,
        ),
        prefixIcon: const Icon(
          Icons.search_rounded,
          color: LensIQColors.neonCyan,
          size: 19,
        ),
        suffixIcon: query.isNotEmpty
            ? IconButton(
                tooltip: 'Clear search',
                onPressed: onClear,
                icon: const Icon(
                  Icons.close_rounded,
                  color: LensIQColors.textMuted,
                  size: 18,
                ),
              )
            : null,
        filled: true,
        fillColor: LensIQColors.bgIndigo.withValues(alpha: 0.72),
        contentPadding: const EdgeInsets.symmetric(
          horizontal: 14,
          vertical: 12,
        ),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(16),
          borderSide: BorderSide(
            color: LensIQColors.neonViolet.withValues(alpha: 0.35),
          ),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(16),
          borderSide: BorderSide(
            color: LensIQColors.neonViolet.withValues(alpha: 0.35),
          ),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(16),
          borderSide: const BorderSide(
            color: LensIQColors.neonCyan,
            width: 1.2,
          ),
        ),
      ),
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
    return Semantics(
      button: true,
      label: 'Open ${item.title} details',
      child: Material(
        color: Colors.transparent,
        borderRadius: BorderRadius.circular(20),
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(20),
          child: GlassContainer(
            borderRadius: 20,
            padding: const EdgeInsets.fromLTRB(12, 10, 6, 12),
            borderColor: LensIQColors.neonViolet.withValues(alpha: 0.40),
            glowColor: LensIQColors.neonViolet,
            enableBlur: false,
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Padding(
                  padding: const EdgeInsets.only(top: 2),
                  child: ScanThumbnail(
                    item: item,
                    size: 68,
                    borderRadius: 14,
                    iconSize: 28,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          ModeBadge(label: item.mode.label),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Text(
                              formatRelativeTime(item.createdAt),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                fontSize: 11,
                                color: LensIQColors.textMuted,
                              ),
                            ),
                          ),
                          IconButton(
                            tooltip: item.isBookmarked
                                ? 'Remove bookmark'
                                : 'Bookmark scan',
                            constraints: const BoxConstraints(
                              minWidth: 44,
                              minHeight: 44,
                            ),
                            padding: EdgeInsets.zero,
                            visualDensity: VisualDensity.compact,
                            onPressed: onToggleBookmark,
                            icon: Icon(
                              item.isBookmarked
                                  ? Icons.bookmark_rounded
                                  : Icons.bookmark_border_rounded,
                              size: 19,
                              color: item.isBookmarked
                                  ? LensIQColors.neonCyan
                                  : LensIQColors.textMuted,
                            ),
                          ),
                          IconButton(
                            tooltip: 'Delete scan',
                            constraints: const BoxConstraints(
                              minWidth: 44,
                              minHeight: 44,
                            ),
                            padding: EdgeInsets.zero,
                            visualDensity: VisualDensity.compact,
                            onPressed: onDelete,
                            icon: const Icon(
                              Icons.delete_outline_rounded,
                              size: 19,
                              color: LensIQColors.textMuted,
                            ),
                          ),
                        ],
                      ),
                      Padding(
                        padding: const EdgeInsets.only(right: 8),
                        child: Text(
                          item.title,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            fontSize: 14,
                            fontWeight: FontWeight.w700,
                            color: LensIQColors.textPrimary,
                          ),
                        ),
                      ),
                      const SizedBox(height: 4),
                      Padding(
                        padding: const EdgeInsets.only(right: 8),
                        child: Text(
                          item.answer,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            fontSize: 12.5,
                            height: 1.35,
                            color: LensIQColors.textSecondary,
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
      ),
    );
  }
}
