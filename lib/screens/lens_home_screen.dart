import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:image_picker/image_picker.dart';

import '../cubit/lens_cubit.dart';
import '../cubit/lens_state.dart';
import '../theme/lensiq_theme.dart';
import '../widgets/ai_insight_card.dart';
import '../widgets/bottom_action_bar.dart';
import '../widgets/captured_preview_card.dart';
import '../widgets/cosmic_background.dart';
import '../widgets/mode_selector.dart';
import '../widgets/recent_scans_view.dart';
import '../widgets/saved_insights_view.dart';
import '../widgets/settings_view.dart';

/// Main LensIQ UI screen matching the cosmic neon glassmorphism design.
class LensHomeScreen extends StatelessWidget {
  const LensHomeScreen({super.key});

  void _showUiNotice(BuildContext context, String message) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text(message),
          behavior: SnackBarBehavior.floating,
          backgroundColor: LensIQColors.bgIndigo,
        ),
      );
  }

  Future<void> _pickImage(BuildContext context, ImageSource source) async {
    final error = await context.read<LensCubit>().pickImage(source);
    if (error != null && context.mounted) {
      _showUiNotice(context, error);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: LensIQColors.bgDeep,
      extendBodyBehindAppBar: true,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        scrolledUnderElevation: 0,
        surfaceTintColor: Colors.transparent,
        toolbarHeight: 64,
        titleSpacing: 0,
        centerTitle: false,
        title: const _TopBrandHeader(),
      ),
      body: CosmicBackground(
        child: BlocBuilder<LensCubit, LensState>(
          builder: (context, state) {
            final cubit = context.read<LensCubit>();
            return Column(
              children: [
                Expanded(
                  child: SafeArea(
                    bottom: false,
                    child: switch (state.selectedTabIndex) {
                      1 => RecentScansView(
                          items: state.scanHistory,
                          onOpenItem: cubit.openHistoryItem,
                          onToggleBookmark: cubit.toggleBookmark,
                          onDeleteItem: cubit.deleteHistoryItem,
                          onClearAll: cubit.clearHistory,
                          onGoToLens: () => cubit.selectTab(0),
                        ),
                      2 => SavedInsightsView(
                          items: state.bookmarkedInsights,
                          onOpenItem: cubit.openHistoryItem,
                          onRemoveBookmark: cubit.toggleBookmark,
                          onGoToLens: () => cubit.selectTab(0),
                        ),
                      3 => SettingsView(
                          apiKey: state.apiKey,
                          aiLanguage: state.aiLanguage,
                          outputLength: state.outputLength,
                          historyCount: state.scanHistory.length,
                          onSaveApiKey: (key) async {
                            await cubit.updateApiKey(key);
                            if (context.mounted) {
                              _showUiNotice(
                                context,
                                key.trim().isEmpty
                                    ? 'API key cleared'
                                    : 'API key saved',
                              );
                            }
                          },
                          onLanguageChanged: cubit.selectAiLanguage,
                          onOutputLengthChanged: cubit.selectOutputLength,
                          onClearHistory: () async {
                            await cubit.clearHistory();
                            if (context.mounted) {
                              _showUiNotice(context, 'Scan history cleared');
                            }
                          },
                        ),
                      _ => SingleChildScrollView(
                          padding: const EdgeInsets.only(bottom: 20),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              const SizedBox(height: 8),
                              ModeSelector(
                                selectedMode: state.selectedMode,
                                onModeSelected: cubit.selectMode,
                              ),
                              const SizedBox(height: 18),
                              Padding(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 20,
                                ),
                                child: CapturedPreviewCard(
                                  imageBytes: state.capturedImageBytes,
                                  onClear: cubit.clearCapturedImage,
                                ),
                              ),
                              const SizedBox(height: 16),
                              Padding(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 20,
                                ),
                                child: AiInsightCard(
                                  mode: state.selectedMode,
                                  activeAction: state.activeInsightAction,
                                  isBookmarked:
                                      state.isCurrentInsightBookmarked,
                                  onBookmarkTap: () async {
                                    final saved = await cubit
                                        .toggleCurrentInsightBookmark();
                                    if (context.mounted) {
                                      _showUiNotice(
                                        context,
                                        saved
                                            ? 'Saved to Bookmarks'
                                            : 'Removed from Bookmarks',
                                      );
                                    }
                                  },
                                  onActionTap: (action) {
                                    cubit.triggerInsightAction(action);
                                    _showUiNotice(
                                      context,
                                      '$action selected',
                                    );
                                  },
                                ),
                              ),
                            ],
                          ),
                        ),
                    },
                  ),
                ),
                BottomActionSection(
                  selectedTabIndex: state.selectedTabIndex,
                  onTabSelected: cubit.selectTab,
                  onSnapPhoto: () => _pickImage(context, ImageSource.camera),
                  onUpload: () => _pickImage(context, ImageSource.gallery),
                ),
              ],
            );
          },
        ),
      ),
    );
  }
}

class _TopBrandHeader extends StatelessWidget {
  const _TopBrandHeader();

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 20),
      child: Row(
        children: [
          Container(
            width: 44,
            height: 44,
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(14),
              boxShadow: [
                BoxShadow(
                  color: LensIQColors.neonViolet.withValues(alpha: 0.45),
                  blurRadius: 16,
                ),
                BoxShadow(
                  color: LensIQColors.neonCyan.withValues(alpha: 0.25),
                  blurRadius: 14,
                  offset: const Offset(3, 2),
                ),
              ],
            ),
            child: ClipRRect(
              borderRadius: BorderRadius.circular(14),
              child: Image.asset(
                'assets/images/logo.png',
                fit: BoxFit.cover,
              ),
            ),
          ),
          const SizedBox(width: 12),
          const Text(
            'LensIQ',
            style: TextStyle(
              fontSize: 22,
              fontWeight: FontWeight.w800,
              color: LensIQColors.textPrimary,
              letterSpacing: -0.3,
            ),
          ),
          const SizedBox(width: 10),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(999),
              color: LensIQColors.surfaceGlassLight,
              border: Border.all(
                color: LensIQColors.neonCyan.withValues(alpha: 0.45),
              ),
            ),
            child: ShaderMask(
              shaderCallback: (bounds) =>
                  LensIQColors.primaryGlowGradient.createShader(bounds),
              child: const Text(
                'AntiGravity AI',
                style: TextStyle(
                  fontSize: 11,
                  fontWeight: FontWeight.w700,
                  color: Colors.white,
                  letterSpacing: 0.2,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
