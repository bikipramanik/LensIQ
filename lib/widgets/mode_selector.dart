import 'package:material_ui/material_ui.dart';

import '../cubit/lens_state.dart';
import '../theme/lensiq_theme.dart';

/// Horizontal scrollable capsule chips for switching LensIQ analysis modes.
class ModeSelector extends StatelessWidget {
  const ModeSelector({
    super.key,
    required this.selectedMode,
    required this.onModeSelected,
  });

  final AnalysisMode selectedMode;
  final ValueChanged<AnalysisMode> onModeSelected;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 48,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(horizontal: 20),
        itemCount: AnalysisMode.values.length,
        separatorBuilder: (_, _) => const SizedBox(width: 10),
        itemBuilder: (context, index) {
          final mode = AnalysisMode.values[index];
          final isSelected = mode == selectedMode;
          return _ModeChip(
            mode: mode,
            isSelected: isSelected,
            onTap: () => onModeSelected(mode),
          );
        },
      ),
    );
  }
}

class _ModeChip extends StatelessWidget {
  const _ModeChip({
    required this.mode,
    required this.isSelected,
    required this.onTap,
  });

  final AnalysisMode mode;
  final bool isSelected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      selected: isSelected,
      label: '${mode.label} analysis mode',
      child: Material(
        color: Colors.transparent,
        borderRadius: BorderRadius.circular(999),
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(999),
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 220),
            curve: Curves.easeOutCubic,
            constraints: const BoxConstraints(minHeight: 48),
            padding: const EdgeInsets.symmetric(horizontal: 15, vertical: 10),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(999),
              gradient: isSelected ? LensIQColors.primaryGlowGradient : null,
              color: isSelected ? null : LensIQColors.surfaceGlassLight,
              border: Border.all(
                color: isSelected
                    ? Colors.white.withValues(alpha: 0.45)
                    : LensIQColors.neonViolet.withValues(alpha: 0.30),
                width: 1,
              ),
              boxShadow: isSelected
                  ? [
                      BoxShadow(
                        color: LensIQColors.neonViolet.withValues(alpha: 0.42),
                        blurRadius: 16,
                        offset: const Offset(0, 4),
                      ),
                      BoxShadow(
                        color: LensIQColors.neonCyan.withValues(alpha: 0.25),
                        blurRadius: 14,
                        offset: const Offset(4, 2),
                      ),
                    ]
                  : null,
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(
                  mode.icon,
                  size: 16,
                  color: isSelected ? Colors.white : LensIQColors.textSecondary,
                ),
                const SizedBox(width: 7),
                Text(
                  mode.label,
                  style: TextStyle(
                    fontSize: 13,
                    fontWeight: isSelected ? FontWeight.w600 : FontWeight.w500,
                    color: isSelected ? Colors.white : LensIQColors.textSecondary,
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
