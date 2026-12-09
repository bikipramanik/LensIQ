import 'dart:ui';

import 'package:flutter/material.dart';

import '../theme/lensiq_theme.dart';

/// Bottom action buttons ('Snap Photo' & 'Upload') and minimalist glowing tab bar.
class BottomActionSection extends StatelessWidget {
  const BottomActionSection({
    super.key,
    required this.selectedTabIndex,
    required this.onTabSelected,
    required this.onSnapPhoto,
    required this.onUpload,
  });

  final int selectedTabIndex;
  final ValueChanged<int> onTabSelected;
  final VoidCallback onSnapPhoto;
  final VoidCallback onUpload;

  @override
  Widget build(BuildContext context) {
    return ClipRRect(
      borderRadius: const BorderRadius.vertical(top: Radius.circular(28)),
      child: BackdropFilter(
        filter: ImageFilter.blur(sigmaX: 18, sigmaY: 18),
        child: Container(
          padding: const EdgeInsets.fromLTRB(20, 14, 20, 12),
          decoration: BoxDecoration(
            color: LensIQColors.bgDeep.withValues(alpha: 0.78),
            border: Border(
              top: BorderSide(
                color: LensIQColors.neonViolet.withValues(alpha: 0.30),
              ),
            ),
          ),
          child: SafeArea(
            top: false,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Row(
                  children: [
                    Expanded(
                      flex: 3,
                      child: _SnapPhotoButton(onTap: onSnapPhoto),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      flex: 2,
                      child: _UploadButton(onTap: onUpload),
                    ),
                  ],
                ),
                const SizedBox(height: 14),
                _MinimalTabBar(
                  selectedIndex: selectedTabIndex,
                  onTap: onTabSelected,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _SnapPhotoButton extends StatelessWidget {
  const _SnapPhotoButton({required this.onTap});

  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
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
    );
  }
}

class _UploadButton extends StatelessWidget {
  const _UploadButton({required this.onTap});

  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        height: 50,
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(16),
          color: LensIQColors.surfaceGlassLight,
          border: Border.all(
            color: LensIQColors.neonViolet.withValues(alpha: 0.55),
            width: 1.2,
          ),
        ),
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
        return GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: () => onTap(index),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(
                  item.icon,
                  size: 22,
                  color: isActive
                      ? LensIQColors.neonCyan
                      : LensIQColors.textMuted,
                ),
                const SizedBox(height: 4),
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
                              color: LensIQColors.neonCyan.withValues(alpha: 0.7),
                              blurRadius: 8,
                            ),
                          ]
                        : null,
                  ),
                ),
              ],
            ),
          ),
        );
      }),
    );
  }
}
