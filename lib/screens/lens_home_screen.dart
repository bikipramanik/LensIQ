import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:image_picker/image_picker.dart';
import 'package:material_ui/material_ui.dart';

import '../cubit/lens_cubit.dart';
import '../cubit/lens_state.dart';
import '../services/ai_analysis_service.dart';
import '../tabs/lens_tab.dart';
import '../tabs/recent_scans_tab.dart';
import '../tabs/saved_insights_tab.dart';
import '../tabs/settings_tab.dart';
import '../theme/lensiq_theme.dart';
import '../widgets/bottom_action_bar.dart';
import '../widgets/cosmic_background.dart';

/// Main LensIQ UI screen matching the cosmic neon glassmorphism design.
class LensHomeScreen extends StatelessWidget {
  const LensHomeScreen({super.key});

  void _showUiNotice(
    BuildContext context,
    String message, {
    SnackBarAction? action,
  }) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text(message),
          action: action,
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

  Future<void> _handleInsightAction(
    BuildContext context,
    InsightAction action,
    AiInsightContent content,
  ) async {
    final cubit = context.read<LensCubit>();
    switch (action.kind) {
      case InsightActionKind.copyText:
        await Clipboard.setData(ClipboardData(text: content.formattedCopyText));
        if (context.mounted) {
          _showUiNotice(context, 'Copied to clipboard');
        }
      case InsightActionKind.copyJson:
        await Clipboard.setData(
          ClipboardData(
            text: content.toExportJson(
              timestamp: cubit.state.activeScanItem?.createdAt,
            ),
          ),
        );
        if (context.mounted) {
          _showUiNotice(context, 'JSON copied to clipboard');
        }
      case InsightActionKind.exportTable:
        await Clipboard.setData(
          ClipboardData(text: content.formattedMarkdownTable),
        );
        if (context.mounted) {
          _showUiNotice(context, 'Markdown table copied to clipboard');
        }
      case InsightActionKind.explainMore:
      case InsightActionKind.customPrompt:
        cubit.triggerInsightAction(action.label);
      case InsightActionKind.listen:
        cubit.triggerInsightAction(action.label);
        _showUiNotice(
          context,
          'Read aloud will be available in a future update',
        );
      case InsightActionKind.voiceAsk:
        cubit.triggerInsightAction(action.label);
        _showUiNotice(
          context,
          'Voice input will be available in a future update',
        );
    }
  }

  Future<void> _deleteWithUndo(BuildContext context, String id) async {
    final cubit = context.read<LensCubit>();
    final deleted = await cubit.deleteHistoryItem(id);
    if (deleted == null || !context.mounted) return;

    _showUiNotice(
      context,
      'Deleted "${deleted.item.title}"',
      action: SnackBarAction(
        label: 'Undo',
        textColor: LensIQColors.neonCyan,
        onPressed: () {
          cubit.restoreHistoryItem(deleted.item, index: deleted.index);
        },
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return BlocSelector<LensCubit, LensState, int>(
      selector: (state) => state.selectedTabIndex,
      builder: (context, selectedTabIndex) {
        final cubit = context.read<LensCubit>();
        return PopScope<Object?>(
          canPop: selectedTabIndex == 0,
          onPopInvokedWithResult: (didPop, _) {
            if (!didPop && selectedTabIndex != 0) {
              cubit.selectTab(0);
            }
          },
          child: Scaffold(
            backgroundColor: LensIQColors.bgDeep,
            extendBodyBehindAppBar: true,
            appBar: const _LensAppBar(),
            body: CosmicBackground(
              child: Column(
                children: [
                  Expanded(
                    child: SafeArea(
                      bottom: false,
                      child: IndexedStack(
                        index: selectedTabIndex,
                        children: [
                          BlocBuilder<LensCubit, LensState>(
                            buildWhen: (prev, curr) =>
                                prev.selectedMode != curr.selectedMode ||
                                prev.capturedImageBytes !=
                                    curr.capturedImageBytes ||
                                prev.capturedImagePath !=
                                    curr.capturedImagePath ||
                                prev.capturedImageName !=
                                    curr.capturedImageName ||
                                prev.activeInsightAction !=
                                    curr.activeInsightAction ||
                                prev.activeScanId != curr.activeScanId ||
                                prev.scanHistory != curr.scanHistory ||
                                prev.isLoadingImage != curr.isLoadingImage ||
                                prev.isAnalyzing != curr.isAnalyzing ||
                                prev.streamedResponse !=
                                    curr.streamedResponse ||
                                prev.streamedHighlight !=
                                    curr.streamedHighlight ||
                                prev.isMissingApiKeyError !=
                                    curr.isMissingApiKeyError ||
                                prev.errorMessage != curr.errorMessage ||
                                prev.customPrompt != curr.customPrompt ||
                                prev.aiLanguage != curr.aiLanguage ||
                                prev.outputLength != curr.outputLength,
                            builder: (context, state) {
                              final insightContent =
                                  cubit.buildCurrentInsight();
                              return LensTab(
                                selectedMode: state.selectedMode,
                                capturedImageBytes: state.capturedImageBytes,
                                capturedImagePath: state.capturedImagePath,
                                capturedImageName: state.capturedImageName,
                                insightContent: insightContent,
                                activeInsightAction: state.activeInsightAction,
                                isCurrentInsightBookmarked:
                                    state.isCurrentInsightBookmarked,
                                isLoadingImage: state.isLoadingImage,
                                isAnalyzing: state.isAnalyzing,
                                errorMessage: state.errorMessage,
                                isMissingApiKeyError:
                                    state.isMissingApiKeyError,
                                customPrompt: state.customPrompt,
                                onCustomPromptChanged: cubit.updateCustomPrompt,
                                onSubmitCustomPrompt: cubit.submitCustomPrompt,
                                onDismissError: cubit.clearError,
                                onRetry: cubit.retryAnalysis,
                                onOpenSettings: () => cubit.selectTab(3),
                                onModeSelected: cubit.selectMode,
                                onClearCapturedImage: cubit.clearCapturedImage,
                                onBookmarkTap: () async {
                                  final saved =
                                      await cubit.toggleCurrentInsightBookmark();
                                  if (context.mounted) {
                                    _showUiNotice(
                                      context,
                                      saved
                                          ? 'Saved to Bookmarks'
                                          : 'Removed from Bookmarks',
                                    );
                                  }
                                },
                                onActionTap: (action) => _handleInsightAction(
                                  context,
                                  action,
                                  insightContent,
                                ),
                                onSnapPhoto: () =>
                                    _pickImage(context, ImageSource.camera),
                                onUpload: () =>
                                    _pickImage(context, ImageSource.gallery),
                              );
                            },
                          ),
                          BlocBuilder<LensCubit, LensState>(
                            buildWhen: (prev, curr) =>
                                prev.scanHistory != curr.scanHistory ||
                                prev.isLoadingHistory != curr.isLoadingHistory,
                            builder: (context, state) => RecentScansTab(
                              items: state.scanHistory,
                              isLoading: state.isLoadingHistory,
                              onOpenItem: cubit.openHistoryItem,
                              onToggleBookmark: cubit.toggleBookmark,
                              onDeleteItem: (id) =>
                                  _deleteWithUndo(context, id),
                              onClearAll: () async {
                                await cubit.clearHistory();
                                if (context.mounted) {
                                  _showUiNotice(context, 'Scan history cleared');
                                }
                              },
                              onGoToLens: () => cubit.selectTab(0),
                            ),
                          ),
                          BlocBuilder<LensCubit, LensState>(
                            buildWhen: (prev, curr) =>
                                prev.scanHistory != curr.scanHistory,
                            builder: (context, state) => SavedInsightsTab(
                              items: state.bookmarkedInsights,
                              onOpenItem: cubit.openHistoryItem,
                              onRemoveBookmark: cubit.toggleBookmark,
                              onGoToLens: () => cubit.selectTab(0),
                            ),
                          ),
                          BlocBuilder<LensCubit, LensState>(
                            buildWhen: (prev, curr) =>
                                prev.apiKey != curr.apiKey ||
                                prev.isEnvApiKeyConfigured !=
                                    curr.isEnvApiKeyConfigured ||
                                prev.aiLanguage != curr.aiLanguage ||
                                prev.outputLength != curr.outputLength ||
                                prev.scanHistory.length !=
                                    curr.scanHistory.length,
                            builder: (context, state) => SettingsTab(
                              apiKey: state.apiKey,
                              isEnvApiKeyConfigured: state.isEnvApiKeyConfigured,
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
                          ),
                        ],
                      ),
                    ),
                  ),
                  BottomActionSection(
                    selectedTabIndex: selectedTabIndex,
                    onTabSelected: cubit.selectTab,
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }
}

class _LensAppBar extends StatelessWidget implements PreferredSizeWidget {
  const _LensAppBar();

  @override
  Size get preferredSize => const Size.fromHeight(64);

  @override
  Widget build(BuildContext context) {
    return AppBar(
      backgroundColor: Colors.transparent,
      elevation: 0,
      scrolledUnderElevation: 0,
      surfaceTintColor: Colors.transparent,
      toolbarHeight: 64,
      titleSpacing: 0,
      centerTitle: false,
      title: Padding(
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
                child: Image.asset('assets/images/logo.png', fit: BoxFit.cover),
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
          ],
        ),
      ),
    );
  }
}
