import 'dart:typed_data';

import 'package:material_ui/material_ui.dart';

import '../cubit/lens_state.dart';
import '../services/ai_analysis_service.dart';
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
    this.capturedImagePath,
    this.capturedImageName,
    required this.insightContent,
    required this.activeInsightAction,
    required this.isCurrentInsightBookmarked,
    this.isLoadingImage = false,
    this.isAnalyzing = false,
    this.errorMessage,
    this.isMissingApiKeyError = false,
    this.customPrompt = '',
    this.onCustomPromptChanged,
    this.onSubmitCustomPrompt,
    this.onDismissError,
    this.onRetry,
    this.onOpenSettings,
    required this.onModeSelected,
    required this.onClearCapturedImage,
    required this.onBookmarkTap,
    required this.onActionTap,
    required this.onSnapPhoto,
    required this.onUpload,
  });

  final AnalysisMode selectedMode;
  final Uint8List? capturedImageBytes;
  final String? capturedImagePath;
  final String? capturedImageName;
  final AiInsightContent insightContent;
  final String? activeInsightAction;
  final bool isCurrentInsightBookmarked;
  final bool isLoadingImage;
  final bool isAnalyzing;
  final String? errorMessage;
  final bool isMissingApiKeyError;
  final String customPrompt;
  final ValueChanged<String>? onCustomPromptChanged;
  final VoidCallback? onSubmitCustomPrompt;
  final VoidCallback? onDismissError;
  final VoidCallback? onRetry;
  final VoidCallback? onOpenSettings;
  final ValueChanged<AnalysisMode> onModeSelected;
  final VoidCallback onClearCapturedImage;
  final VoidCallback onBookmarkTap;
  final ValueChanged<InsightAction> onActionTap;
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
                ModeSelector(
                  selectedMode: selectedMode,
                  onModeSelected: onModeSelected,
                ),
                const SizedBox(height: 16),
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 20),
                  child: CapturedPreviewCard(
                    imageBytes: capturedImageBytes,
                    imagePath: capturedImagePath,
                    imageName: capturedImageName,
                    isLoading: isLoadingImage,
                    onClear: onClearCapturedImage,
                  ),
                ),
                const SizedBox(height: 16),
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 20),
                  child: AiInsightCard(
                    content: insightContent,
                    activeAction: activeInsightAction,
                    isBookmarked: isCurrentInsightBookmarked,
                    isAnalyzing: isAnalyzing,
                    errorMessage: errorMessage,
                    isMissingApiKeyError: isMissingApiKeyError,
                    customPrompt: customPrompt,
                    onCustomPromptChanged: onCustomPromptChanged,
                    onSubmitCustomPrompt: onSubmitCustomPrompt,
                    onDismissError: onDismissError,
                    onRetry: onRetry,
                    onOpenSettings: onOpenSettings,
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
            isLoading: isLoadingImage,
            onSnapPhoto: onSnapPhoto,
            onUpload: onUpload,
          ),
        ),
      ],
    );
  }
}
