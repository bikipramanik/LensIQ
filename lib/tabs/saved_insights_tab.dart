import 'package:material_ui/material_ui.dart';

import '../cubit/lens_state.dart';
import '../models/scan_history_item.dart';
import '../theme/lensiq_theme.dart';
import '../widgets/glass_container.dart';

/// Collection of starred/bookmarked AI solutions, summaries, and extracted data.
class SavedInsightsTab extends StatefulWidget {
  const SavedInsightsTab({
    super.key,
    required this.items,
    required this.onOpenItem,
    required this.onRemoveBookmark,
    required this.onGoToLens,
  });

  final List<ScanHistoryItem> items;
  final ValueChanged<ScanHistoryItem> onOpenItem;
  final ValueChanged<String> onRemoveBookmark;
  final VoidCallback onGoToLens;

  @override
  State<SavedInsightsTab> createState() => _SavedInsightsTabState();
}

class _SavedInsightsTabState extends State<SavedInsightsTab> {
  AnalysisMode? _selectedFilter;

  @override
  Widget build(BuildContext context) {
    final filteredItems = _selectedFilter == null
        ? widget.items
        : widget.items
            .where((item) => item.mode == _selectedFilter)
            .toList(growable: false);

    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 8, 20, 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _SavedHeader(count: widget.items.length),
          const SizedBox(height: 14),
          if (widget.items.isNotEmpty) ...[
            _ModeFilterRow(
              selectedFilter: _selectedFilter,
              onFilterSelected: (mode) => setState(() => _selectedFilter = mode),
            ),
            const SizedBox(height: 14),
          ],
          Expanded(
            child: filteredItems.isEmpty
                ? _EmptySavedState(
                    hasAnySaved: widget.items.isNotEmpty,
                    onResetFilter: () => setState(() => _selectedFilter = null),
                    onGoToLens: widget.onGoToLens,
                  )
                : ListView.separated(
                    padding: const EdgeInsets.only(bottom: 12),
                    itemCount: filteredItems.length,
                    separatorBuilder: (_, _) => const SizedBox(height: 12),
                    itemBuilder: (context, index) {
                      final item = filteredItems[index];
                      return _SavedInsightCard(
                        item: item,
                        onTap: () => _showDetailSheet(context, item),
                        onRemoveBookmark: () => widget.onRemoveBookmark(item.id),
                      );
                    },
                  ),
          ),
        ],
      ),
    );
  }

  void _showDetailSheet(BuildContext context, ScanHistoryItem item) {
    showModalBottomSheet<void>(
      context: context,
      backgroundColor: Colors.transparent,
      isScrollControlled: true,
      builder: (sheetContext) => _SavedDetailSheet(
        item: item,
        onOpenInLens: () {
          Navigator.of(sheetContext).pop();
          widget.onOpenItem(item);
        },
        onRemoveBookmark: () {
          Navigator.of(sheetContext).pop();
          widget.onRemoveBookmark(item.id);
        },
      ),
    );
  }
}

class _SavedHeader extends StatelessWidget {
  const _SavedHeader({required this.count});

  final int count;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        ShaderMask(
          shaderCallback: (bounds) =>
              LensIQColors.primaryGlowGradient.createShader(bounds),
          child: const Text(
            'Saved Insights',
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
              color: LensIQColors.neonCyan.withValues(alpha: 0.45),
            ),
          ),
          child: Text(
            '$count starred',
            style: const TextStyle(
              fontSize: 11,
              fontWeight: FontWeight.w600,
              color: LensIQColors.neonCyan,
            ),
          ),
        ),
      ],
    );
  }
}

class _ModeFilterRow extends StatelessWidget {
  const _ModeFilterRow({
    required this.selectedFilter,
    required this.onFilterSelected,
  });

  final AnalysisMode? selectedFilter;
  final ValueChanged<AnalysisMode?> onFilterSelected;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 36,
      child: ListView(
        scrollDirection: Axis.horizontal,
        children: [
          _FilterChip(
            label: 'All',
            isSelected: selectedFilter == null,
            onTap: () => onFilterSelected(null),
          ),
          ...AnalysisMode.values.map(
            (mode) => Padding(
              padding: const EdgeInsets.only(left: 8),
              child: _FilterChip(
                label: mode.label,
                isSelected: selectedFilter == mode,
                onTap: () => onFilterSelected(mode),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _FilterChip extends StatelessWidget {
  const _FilterChip({
    required this.label,
    required this.isSelected,
    required this.onTap,
  });

  final String label;
  final bool isSelected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 180),
        padding: const EdgeInsets.symmetric(horizontal: 13, vertical: 7),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(999),
          gradient: isSelected ? LensIQColors.primaryGlowGradient : null,
          color: isSelected ? null : LensIQColors.surfaceGlassLight,
          border: Border.all(
            color: isSelected
                ? Colors.transparent
                : LensIQColors.neonViolet.withValues(alpha: 0.35),
          ),
        ),
        child: Text(
          label,
          style: TextStyle(
            fontSize: 12,
            fontWeight: isSelected ? FontWeight.w700 : FontWeight.w500,
            color: isSelected ? Colors.white : LensIQColors.textSecondary,
          ),
        ),
      ),
    );
  }
}

class _SavedInsightCard extends StatelessWidget {
  const _SavedInsightCard({
    required this.item,
    required this.onTap,
    required this.onRemoveBookmark,
  });

  final ScanHistoryItem item;
  final VoidCallback onTap;
  final VoidCallback onRemoveBookmark;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: GlassContainer(
        borderRadius: 20,
        padding: const EdgeInsets.all(14),
        borderColor: LensIQColors.neonCyan.withValues(alpha: 0.38),
        glowColor: LensIQColors.neonCyan,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                _SavedThumbnail(item: item),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 8,
                              vertical: 3,
                            ),
                            decoration: BoxDecoration(
                              borderRadius: BorderRadius.circular(999),
                              color: LensIQColors.neonViolet
                                  .withValues(alpha: 0.20),
                              border: Border.all(
                                color: LensIQColors.neonViolet
                                    .withValues(alpha: 0.45),
                              ),
                            ),
                            child: Text(
                              item.mode.label,
                              style: const TextStyle(
                                fontSize: 10.5,
                                fontWeight: FontWeight.w600,
                                color: LensIQColors.textPrimary,
                              ),
                            ),
                          ),
                          const Spacer(),
                          GestureDetector(
                            onTap: onRemoveBookmark,
                            behavior: HitTestBehavior.opaque,
                            child: const Padding(
                              padding: EdgeInsets.only(left: 8, bottom: 2),
                              child: Icon(
                                Icons.bookmark_rounded,
                                size: 20,
                                color: LensIQColors.neonCyan,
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
                          fontSize: 14.5,
                          fontWeight: FontWeight.w700,
                          color: LensIQColors.textPrimary,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            if (item.highlight != null) ...[
              const SizedBox(height: 10),
              Container(
                width: double.infinity,
                padding: const EdgeInsets.symmetric(
                  horizontal: 11,
                  vertical: 7,
                ),
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(11),
                  gradient: LinearGradient(
                    colors: [
                      LensIQColors.neonViolet.withValues(alpha: 0.18),
                      LensIQColors.neonCyan.withValues(alpha: 0.12),
                    ],
                  ),
                  border: Border.all(
                    color: LensIQColors.neonCyan.withValues(alpha: 0.30),
                  ),
                ),
                child: Text(
                  item.highlight!,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 12.5,
                    fontWeight: FontWeight.w600,
                    color: LensIQColors.textPrimary,
                  ),
                ),
              ),
            ],
            const SizedBox(height: 8),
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
    );
  }
}

class _SavedThumbnail extends StatelessWidget {
  const _SavedThumbnail({required this.item});

  final ScanHistoryItem item;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 48,
      height: 48,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(12),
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
        borderRadius: BorderRadius.circular(11),
        child: item.imageBytes != null
            ? Image.memory(item.imageBytes!, fit: BoxFit.cover)
            : Icon(
                item.mode.icon,
                color: LensIQColors.neonCyan,
                size: 22,
              ),
      ),
    );
  }
}

class _EmptySavedState extends StatelessWidget {
  const _EmptySavedState({
    required this.hasAnySaved,
    required this.onResetFilter,
    required this.onGoToLens,
  });

  final bool hasAnySaved;
  final VoidCallback onResetFilter;
  final VoidCallback onGoToLens;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: GlassContainer(
        borderRadius: 24,
        padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 28),
        borderColor: LensIQColors.neonViolet.withValues(alpha: 0.4),
        glowColor: LensIQColors.neonViolet,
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
                Icons.bookmark_border_rounded,
                size: 30,
                color: LensIQColors.neonCyan,
              ),
            ),
            const SizedBox(height: 16),
            Text(
              hasAnySaved ? 'No Matches in This Mode' : 'No Saved Insights Yet',
              style: const TextStyle(
                fontSize: 17,
                fontWeight: FontWeight.w700,
                color: LensIQColors.textPrimary,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              hasAnySaved
                  ? 'Try switching filters to view your other starred insights.'
                  : 'Tap the bookmark icon on any AI insight or recent scan to save solutions, summaries, and receipts here.',
              textAlign: TextAlign.center,
              style: const TextStyle(
                fontSize: 13,
                height: 1.4,
                color: LensIQColors.textSecondary,
              ),
            ),
            const SizedBox(height: 18),
            GestureDetector(
              onTap: hasAnySaved ? onResetFilter : onGoToLens,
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
                child: Text(
                  hasAnySaved ? 'Show All Saved' : 'Go to Lens',
                  style: const TextStyle(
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

class _SavedDetailSheet extends StatelessWidget {
  const _SavedDetailSheet({
    required this.item,
    required this.onOpenInLens,
    required this.onRemoveBookmark,
  });

  final ScanHistoryItem item;
  final VoidCallback onOpenInLens;
  final VoidCallback onRemoveBookmark;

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
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 8,
                    vertical: 3,
                  ),
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(999),
                    color: LensIQColors.neonViolet.withValues(alpha: 0.22),
                    border: Border.all(
                      color: LensIQColors.neonViolet.withValues(alpha: 0.45),
                    ),
                  ),
                  child: Text(
                    item.mode.label,
                    style: const TextStyle(
                      fontSize: 10.5,
                      fontWeight: FontWeight.w600,
                      color: LensIQColors.textPrimary,
                    ),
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
            Row(
              children: [
                Expanded(
                  child: GestureDetector(
                    onTap: onRemoveBookmark,
                    child: Container(
                      height: 46,
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(14),
                        color: LensIQColors.surfaceGlassLight,
                        border: Border.all(
                          color: LensIQColors.neonViolet.withValues(alpha: 0.45),
                        ),
                      ),
                      alignment: Alignment.center,
                      child: const Text(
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
                const SizedBox(width: 12),
                Expanded(
                  flex: 2,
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
          ],
        ),
      ),
    );
  }
}
