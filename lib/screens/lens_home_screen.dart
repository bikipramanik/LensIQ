import 'package:material_ui/material_ui.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:image_picker/image_picker.dart';

import '../cubit/lens_cubit.dart';
import '../cubit/lens_state.dart';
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

  void _showUiNotice(BuildContext context, String message) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(message), behavior: SnackBarBehavior.floating, backgroundColor: LensIQColors.bgIndigo));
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
      appBar: const _LensAppBar(),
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
                      1 => RecentScansTab(
                        items: state.scanHistory,
                        onOpenItem: cubit.openHistoryItem,
                        onToggleBookmark: cubit.toggleBookmark,
                        onDeleteItem: cubit.deleteHistoryItem,
                        onClearAll: cubit.clearHistory,
                        onGoToLens: () => cubit.selectTab(0),
                      ),
                      2 => SavedInsightsTab(
                        items: state.bookmarkedInsights,
                        onOpenItem: cubit.openHistoryItem,
                        onRemoveBookmark: cubit.toggleBookmark,
                        onGoToLens: () => cubit.selectTab(0),
                      ),
                      3 => SettingsTab(
                        apiKey: state.apiKey,
                        aiLanguage: state.aiLanguage,
                        outputLength: state.outputLength,
                        historyCount: state.scanHistory.length,
                        onSaveApiKey: (key) async {
                          await cubit.updateApiKey(key);
                          if (context.mounted) {
                            _showUiNotice(context, key.trim().isEmpty ? 'API key cleared' : 'API key saved');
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
                      _ => LensTab(
                        selectedMode: state.selectedMode,
                        capturedImageBytes: state.capturedImageBytes,
                        activeInsightAction: state.activeInsightAction,
                        isCurrentInsightBookmarked: state.isCurrentInsightBookmarked,
                        onModeSelected: cubit.selectMode,
                        onClearCapturedImage: cubit.clearCapturedImage,
                        onBookmarkTap: () async {
                          final saved = await cubit.toggleCurrentInsightBookmark();
                          if (context.mounted) {
                            _showUiNotice(context, saved ? 'Saved to Bookmarks' : 'Removed from Bookmarks');
                          }
                        },
                        onActionTap: (action) {
                          cubit.triggerInsightAction(action);
                          _showUiNotice(context, '$action selected');
                        },
                        onSnapPhoto: () => _pickImage(context, ImageSource.camera),
                        onUpload: () => _pickImage(context, ImageSource.gallery),
                      ),
                    },
                  ),
                ),
                BottomActionSection(
                  selectedTabIndex: state.selectedTabIndex,
                  onTabSelected: cubit.selectTab,
                ),
              ],
            );
          },
        ),
      ),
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
                  BoxShadow(color: LensIQColors.neonViolet.withValues(alpha: 0.45), blurRadius: 16),
                  BoxShadow(color: LensIQColors.neonCyan.withValues(alpha: 0.25), blurRadius: 14, offset: const Offset(3, 2)),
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
              style: TextStyle(fontSize: 22, fontWeight: FontWeight.w800, color: LensIQColors.textPrimary, letterSpacing: -0.3),
            ),
            const SizedBox(width: 10),
          ],
        ),
      ),
    );
  }
}
