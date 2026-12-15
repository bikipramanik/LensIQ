import 'dart:ui';

import 'package:material_ui/material_ui.dart';

import '../theme/lensiq_theme.dart';

/// Minimalist glowing bottom tab bar with accessible labels and >=48dp touch targets.
class BottomActionSection extends StatelessWidget {
  const BottomActionSection({
    super.key,
    required this.selectedTabIndex,
    required this.onTabSelected,
  });

  final int selectedTabIndex;
  final ValueChanged<int> onTabSelected;

  @override
  Widget build(BuildContext context) {
    return ClipRRect(
      borderRadius: const BorderRadius.vertical(top: Radius.circular(28)),
      child: BackdropFilter(
        filter: ImageFilter.blur(sigmaX: 18, sigmaY: 18),
        child: Container(
          padding: const EdgeInsets.fromLTRB(12, 8, 12, 8),
          decoration: BoxDecoration(
            color: LensIQColors.bgDeep.withValues(alpha: 0.80),
            border: Border(
              top: BorderSide(
                color: LensIQColors.neonViolet.withValues(alpha: 0.30),
              ),
            ),
          ),
          child: SafeArea(
            top: false,
            child: _MinimalTabBar(
              selectedIndex: selectedTabIndex,
              onTap: onTabSelected,
            ),
          ),
        ),
      ),
    );
  }
}

/// Primary capture action row ('Snap Photo' & 'Upload') for the Lens tab.
class SnapUploadButtons extends StatelessWidget {
  const SnapUploadButtons({
    super.key,
    required this.onSnapPhoto,
    required this.onUpload,
    this.isLoading = false,
  });

  final VoidCallback onSnapPhoto;
  final VoidCallback onUpload;
  final bool isLoading;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Expanded(
          flex: 3,
          child: _SnapPhotoButton(
            onTap: isLoading ? null : onSnapPhoto,
          ),
        ),
        const SizedBox(width: 12),
        Expanded(
          flex: 2,
          child: _UploadButton(
            onTap: isLoading ? null : onUpload,
          ),
        ),
      ],
    );
  }
}

class _SnapPhotoButton extends StatelessWidget {
  const _SnapPhotoButton({required this.onTap});

  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      enabled: onTap != null,
      label: 'Snap Photo with camera',
      child: Material(
        color: Colors.transparent,
        borderRadius: BorderRadius.circular(16),
        child: Ink(
          height: 50,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(16),
            gradient: LensIQColors.primaryGlowGradient,
            boxShadow: [
              BoxShadow(
                color: LensIQColors.neonViolet.withValues(alpha: 0.45),
                blurRadius: 18,
                offset: const Offset(0, 6),
              ),
              BoxShadow(
                color: LensIQColors.neonCyan.withValues(alpha: 0.25),
                blurRadius: 14,
                offset: const Offset(4, 4),
              ),
            ],
          ),
          child: InkWell(
            onTap: onTap,
            borderRadius: BorderRadius.circular(16),
            child: const Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(Icons.camera_alt_rounded, color: Colors.white, size: 20),
                SizedBox(width: 8),
                Text(
                  'Snap Photo',
                  style: TextStyle(
                    fontSize: 14.5,
                    fontWeight: FontWeight.w700,
                    color: Colors.white,
                    letterSpacing: 0.2,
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

class _UploadButton extends StatelessWidget {
  const _UploadButton({required this.onTap});

  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      enabled: onTap != null,
      label: 'Upload photo from gallery',
      child: Material(
        color: Colors.transparent,
        borderRadius: BorderRadius.circular(16),
        child: Ink(
          height: 50,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(16),
            color: LensIQColors.surfaceGlassLight,
            border: Border.all(
              color: LensIQColors.neonViolet.withValues(alpha: 0.55),
              width: 1.2,
            ),
          ),
          child: InkWell(
            onTap: onTap,
            borderRadius: BorderRadius.circular(16),
            child: const Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(
                  Icons.photo_library_outlined,
                  color: LensIQColors.textPrimary,
                  size: 19,
                ),
                SizedBox(width: 7),
                Text(
                  'Upload',
                  style: TextStyle(
                    fontSize: 14.5,
                    fontWeight: FontWeight.w600,
                    color: LensIQColors.textPrimary,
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

class _MinimalTabBar extends StatelessWidget {
  const _MinimalTabBar({
    required this.selectedIndex,
    required this.onTap,
  });

  final int selectedIndex;
  final ValueChanged<int> onTap;

  static const _items = [
    (icon: Icons.center_focus_strong_rounded, label: 'Lens'),
    (icon: Icons.history_rounded, label: 'History'),
    (icon: Icons.bookmark_border_rounded, label: 'Saved'),
    (icon: Icons.tune_rounded, label: 'Settings'),
  ];

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceAround,
      children: List.generate(_items.length, (index) {
        final item = _items[index];
        final isActive = index == selectedIndex;
        return Expanded(
          child: Tooltip(
            message: item.label,
            child: Semantics(
              button: true,
              selected: isActive,
              label: '${item.label} tab',
              child: Material(
                color: Colors.transparent,
                child: InkWell(
                  borderRadius: BorderRadius.circular(16),
                  onTap: () => onTap(index),
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(
                      minWidth: 48,
                      minHeight: 48,
                    ),
                    child: Padding(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 6,
                        vertical: 4,
                      ),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Icon(
                            item.icon,
                            size: 21,
                            color: isActive
                                ? LensIQColors.neonCyan
                                : LensIQColors.textMuted,
                          ),
                          const SizedBox(height: 3),
                          Text(
                            item.label,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              fontSize: 10.5,
                              fontWeight:
                                  isActive ? FontWeight.w700 : FontWeight.w500,
                              color: isActive
                                  ? LensIQColors.neonCyan
                                  : LensIQColors.textMuted,
                            ),
                          ),
                          const SizedBox(height: 3),
                          AnimatedContainer(
                            duration: const Duration(milliseconds: 200),
                            width: isActive ? 18 : 0,
                            height: 2.5,
                            decoration: BoxDecoration(
                              borderRadius: BorderRadius.circular(999),
                              gradient: LensIQColors.primaryGlowGradient,
                              boxShadow: isActive
                                  ? [
                                      BoxShadow(
                                        color: LensIQColors.neonCyan
                                            .withValues(alpha: 0.7),
                                        blurRadius: 8,
                                      ),
                                    ]
                                  : null,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
        );
      }),
    );
  }
}
