import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../cubit/lens_cubit.dart';
import '../cubit/lens_state.dart';
import '../theme/lensiq_theme.dart';
import '../widgets/ai_insight_card.dart';
import '../widgets/bottom_action_bar.dart';
import '../widgets/captured_preview_card.dart';
import '../widgets/cosmic_background.dart';
import '../widgets/mode_selector.dart';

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

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: LensIQColors.bgDeep,
      body: CosmicBackground(
        child: BlocBuilder<LensCubit, LensState>(
          builder: (context, state) {
            final cubit = context.read<LensCubit>();
            return Column(
              children: [
                Expanded(
                  child: SafeArea(
                    bottom: false,
                    child: SingleChildScrollView(
                      padding: const EdgeInsets.only(bottom: 20),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const SizedBox(height: 10),
                          const _TopBrandHeader(),
                          const SizedBox(height: 18),
                          ModeSelector(
                            selectedMode: state.selectedMode,
                            onModeSelected: cubit.selectMode,
                          ),
                          const SizedBox(height: 18),
                          const Padding(
                            padding: EdgeInsets.symmetric(horizontal: 20),
                            child: CapturedPreviewCard(),
                          ),
                          const SizedBox(height: 16),
                          Padding(
                            padding: const EdgeInsets.symmetric(horizontal: 20),
                            child: AiInsightCard(
                              mode: state.selectedMode,
                              activeAction: state.activeInsightAction,
                              onActionTap: (action) {
                                cubit.triggerInsightAction(action);
                                _showUiNotice(context, '$action selected');
                              },
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
                BottomActionSection(
                  selectedTabIndex: state.selectedTabIndex,
                  onTabSelected: cubit.selectTab,
                  onSnapPhoto: () =>
                      _showUiNotice(context, 'Camera capture UI'),
                  onUpload: () =>
                      _showUiNotice(context, 'Gallery upload UI'),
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
