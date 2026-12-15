import 'package:flutter/foundation.dart';
import 'package:material_ui/material_ui.dart';

import '../models/scan_history_item.dart';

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

/// Supported AI response languages in Settings.
enum AiLanguage {
  english(label: 'English'),
  bengali(label: 'Bengali'),
  hindi(label: 'Hindi');

  const AiLanguage({required this.label});

  final String label;
}

/// Preferred AI response verbosity in Settings.
enum OutputLength {
  short(label: 'Short'),
  detailed(label: 'Detailed');

  const OutputLength({required this.label});

  final String label;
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
    this.activeScanId,
    this.scanHistory = const [],
    this.apiKey = '',
    this.aiLanguage = AiLanguage.english,
    this.outputLength = OutputLength.detailed,
  });

  final AnalysisMode selectedMode;
  final int selectedTabIndex;
  final String? activeInsightAction;
  final Uint8List? capturedImageBytes;
  final String? capturedImageName;
  final String? activeScanId;
  final List<ScanHistoryItem> scanHistory;
  final String apiKey;
  final AiLanguage aiLanguage;
  final OutputLength outputLength;

  bool get isCurrentInsightBookmarked {
    if (activeScanId == null) return false;
    for (final item in scanHistory) {
      if (item.id == activeScanId) return item.isBookmarked;
    }
    return false;
  }

  List<ScanHistoryItem> get bookmarkedInsights =>
      scanHistory.where((item) => item.isBookmarked).toList(growable: false);

  LensState copyWith({
    AnalysisMode? selectedMode,
    int? selectedTabIndex,
    String? activeInsightAction,
    bool clearInsightAction = false,
    Uint8List? capturedImageBytes,
    String? capturedImageName,
    bool clearCapturedImage = false,
    String? activeScanId,
    bool clearActiveScanId = false,
    List<ScanHistoryItem>? scanHistory,
    String? apiKey,
    AiLanguage? aiLanguage,
    OutputLength? outputLength,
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
      activeScanId:
          clearActiveScanId ? null : (activeScanId ?? this.activeScanId),
      scanHistory: scanHistory ?? this.scanHistory,
      apiKey: apiKey ?? this.apiKey,
      aiLanguage: aiLanguage ?? this.aiLanguage,
      outputLength: outputLength ?? this.outputLength,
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
          capturedImageName == other.capturedImageName &&
          activeScanId == other.activeScanId &&
          listEquals(scanHistory, other.scanHistory) &&
          apiKey == other.apiKey &&
          aiLanguage == other.aiLanguage &&
          outputLength == other.outputLength;

  @override
  int get hashCode => Object.hash(
        selectedMode,
        selectedTabIndex,
        activeInsightAction,
        capturedImageBytes,
        capturedImageName,
        activeScanId,
        Object.hashAll(scanHistory),
        apiKey,
        aiLanguage,
        outputLength,
      );
}
