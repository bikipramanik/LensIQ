import 'dart:typed_data';

import 'package:flutter/material.dart';

/// Supported smart analysis modes shown in the horizontal mode selector.
enum AnalysisMode {
  solveAndExplain(
    label: 'Solve & Explain',
    icon: Icons.lightbulb_outline_rounded,
  ),
  summarize(
    label: 'Summarize',
    icon: Icons.auto_awesome_outlined,
  ),
  extractData(
    label: 'Extract Data',
    icon: Icons.description_outlined,
  ),
  askAnything(
    label: 'Ask Anything',
    icon: Icons.chat_bubble_outline_rounded,
  );

  const AnalysisMode({
    required this.label,
    required this.icon,
  });

  final String label;
  final IconData icon;
}

/// Immutable UI state for [LensCubit].
@immutable
class LensState {
  const LensState({
    this.selectedMode = AnalysisMode.solveAndExplain,
    this.selectedTabIndex = 0,
    this.activeInsightAction,
    this.capturedImageBytes,
    this.capturedImageName,
  });

  final AnalysisMode selectedMode;
  final int selectedTabIndex;
  final String? activeInsightAction;
  final Uint8List? capturedImageBytes;
  final String? capturedImageName;

  LensState copyWith({
    AnalysisMode? selectedMode,
    int? selectedTabIndex,
    String? activeInsightAction,
    bool clearInsightAction = false,
    Uint8List? capturedImageBytes,
    String? capturedImageName,
    bool clearCapturedImage = false,
  }) {
    return LensState(
      selectedMode: selectedMode ?? this.selectedMode,
      selectedTabIndex: selectedTabIndex ?? this.selectedTabIndex,
      activeInsightAction: clearInsightAction
          ? null
          : (activeInsightAction ?? this.activeInsightAction),
      capturedImageBytes: clearCapturedImage
          ? null
          : (capturedImageBytes ?? this.capturedImageBytes),
      capturedImageName: clearCapturedImage
          ? null
          : (capturedImageName ?? this.capturedImageName),
    );
  }

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is LensState &&
          runtimeType == other.runtimeType &&
          selectedMode == other.selectedMode &&
          selectedTabIndex == other.selectedTabIndex &&
          activeInsightAction == other.activeInsightAction &&
          capturedImageBytes == other.capturedImageBytes &&
          capturedImageName == other.capturedImageName;

  @override
  int get hashCode => Object.hash(
        selectedMode,
        selectedTabIndex,
        activeInsightAction,
        capturedImageBytes,
        capturedImageName,
      );
}
