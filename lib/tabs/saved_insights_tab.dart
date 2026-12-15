import 'package:material_ui/material_ui.dart';

import '../cubit/lens_state.dart';
import '../models/scan_history_item.dart';
import '../theme/lensiq_theme.dart';
import '../widgets/glass_container.dart';
import '../widgets/scan_common_widgets.dart';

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
                ? EmptyStateCard(
                    icon: Icons.bookmark_border_rounded,
                    title: widget.items.isNotEmpty
                        ? 'No Matches in This Mode'
                        : 'No Saved Insights Yet',
                    description: widget.items.isNotEmpty
                        ? 'Try switching filters to view your other starred insights.'
                        : 'Tap the bookmark icon on any AI insight or recent scan to save solutions, summaries, and receipts here.',
                    actionLabel: widget.items.isNotEmpty
                        ? 'Show All Saved'
                        : 'Go to Lens',
                    onAction: widget.items.isNotEmpty
                        ? () => setState(() => _selectedFilter = null)
                        : widget.onGoToLens,
                    accentColor: LensIQColors.neonViolet,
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
      builder: (sheetContext) => ScanDetailSheet(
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
      height: 44,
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
    return Semantics(
      button: true,
      selected: isSelected,
      label: 'Filter saved insights by $label',
      child: Material(
        color: Colors.transparent,
        borderRadius: BorderRadius.circular(999),
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(999),
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 180),
            constraints: const BoxConstraints(minHeight: 42),
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 9),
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
            alignment: Alignment.center,
            child: Text(
              label,
              style: TextStyle(
                fontSize: 12,
                fontWeight: isSelected ? FontWeight.w700 : FontWeight.w500,
                color: isSelected ? Colors.white : LensIQColors.textSecondary,
              ),
            ),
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
    return Semantics(
      button: true,
      label: 'Open saved insight ${item.title}',
      child: Material(
        color: Colors.transparent,
        borderRadius: BorderRadius.circular(20),
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(20),
          child: GlassContainer(
            borderRadius: 20,
            padding: const EdgeInsets.fromLTRB(14, 12, 10, 14),
            borderColor: LensIQColors.neonCyan.withValues(alpha: 0.38),
            glowColor: LensIQColors.neonCyan,
            enableBlur: false,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    ScanThumbnail(
                      item: item,
                      size: 48,
                      borderRadius: 12,
                      iconSize: 22,
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              ModeBadge(label: item.mode.label),
                              const Spacer(),
                              IconButton(
                                tooltip: 'Remove bookmark',
                                constraints: const BoxConstraints(
                                  minWidth: 44,
                                  minHeight: 44,
                                ),
                                padding: EdgeInsets.zero,
                                visualDensity: VisualDensity.compact,
                                onPressed: onRemoveBookmark,
                                icon: const Icon(
                                  Icons.bookmark_rounded,
                                  size: 20,
                                  color: LensIQColors.neonCyan,
                                ),
                              ),
                            ],
                          ),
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
        ),
      ),
    );
  }
}
