import 'dart:typed_data';

import 'package:material_ui/material_ui.dart';

import '../cubit/lens_state.dart';
import '../widgets/ai_insight_card.dart';
import '../widgets/bottom_action_bar.dart';
import '../widgets/captured_preview_card.dart';
import '../widgets/mode_selector.dart';

/// Main Lens tab displaying the mode selector, captured preview, and AI insight card.
class LensTab extends StatelessWidget {
  const LensTab({
    super.key,
    required this.selectedMode,
    required this.capturedImageBytes,
    required this.activeInsightAction,
    required this.isCurrentInsightBookmarked,
    required this.onModeSelected,
    required this.onClearCapturedImage,
    required this.onBookmarkTap,
    required this.onActionTap,
    required this.onSnapPhoto,
    required this.onUpload,
  });

  final AnalysisMode selectedMode;
  final Uint8List? capturedImageBytes;
  final String? activeInsightAction;
  final bool isCurrentInsightBookmarked;
  final ValueChanged<AnalysisMode> onModeSelected;
  final VoidCallback onClearCapturedImage;
  final VoidCallback onBookmarkTap;
  final ValueChanged<String> onActionTap;
  final VoidCallback onSnapPhoto;
  final VoidCallback onUpload;

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Expanded(
          child: SingleChildScrollView(
            padding: const EdgeInsets.only(bottom: 20),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const SizedBox(height: 8),
                ModeSelector(selectedMode: selectedMode, onModeSelected: onModeSelected),
                const SizedBox(height: 18),
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 20),
                  child: CapturedPreviewCard(imageBytes: capturedImageBytes, onClear: onClearCapturedImage),
                ),
                const SizedBox(height: 16),
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 20),
                  child: AiInsightCard(
                    mode: selectedMode,
                    activeAction: activeInsightAction,
                    isBookmarked: isCurrentInsightBookmarked,
                    onBookmarkTap: onBookmarkTap,
                    onActionTap: onActionTap,
                  ),
                ),
              ],
            ),
          ),
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(20, 10, 20, 12),
          child: SnapUploadButtons(
            onSnapPhoto: onSnapPhoto,
            onUpload: onUpload,
          ),
        ),
      ],
    );
  }
}
