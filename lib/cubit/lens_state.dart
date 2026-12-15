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
    this.capturedImagePath,
    this.activeScanId,
    this.customPrompt = '',
    this.scanHistory = const [],
    this.apiKey = '',
    this.isEnvApiKeyConfigured = false,
    this.aiLanguage = AiLanguage.english,
    this.outputLength = OutputLength.detailed,
    this.isLoadingHistory = false,
    this.isLoadingImage = false,
    this.isAnalyzing = false,
    this.streamedResponse = '',
    this.streamedHighlight,
    this.isMissingApiKeyError = false,
    this.errorMessage,
  });

  final AnalysisMode selectedMode;
  final int selectedTabIndex;
  final String? activeInsightAction;
  final Uint8List? capturedImageBytes;
  final String? capturedImageName;
  final String? capturedImagePath;
  final String? activeScanId;
  final String customPrompt;
  final List<ScanHistoryItem> scanHistory;
  final String apiKey;
  final bool isEnvApiKeyConfigured;
  final AiLanguage aiLanguage;
  final OutputLength outputLength;
  final bool isLoadingHistory;
  final bool isLoadingImage;
  final bool isAnalyzing;
  final String streamedResponse;
  final String? streamedHighlight;
  final bool isMissingApiKeyError;
  final String? errorMessage;

  bool get hasActiveImage =>
      (capturedImageBytes != null && capturedImageBytes!.isNotEmpty) ||
      (capturedImagePath != null && capturedImagePath!.isNotEmpty);

  ScanHistoryItem? get activeScanItem {
    final id = activeScanId;
    if (id == null) return null;
    for (final item in scanHistory) {
      if (item.id == id) return item;
    }
    return null;
  }

  bool get isCurrentInsightBookmarked => activeScanItem?.isBookmarked ?? false;

  List<ScanHistoryItem> get bookmarkedInsights =>
      scanHistory.where((item) => item.isBookmarked).toList(growable: false);

  LensState copyWith({
    AnalysisMode? selectedMode,
    int? selectedTabIndex,
    String? activeInsightAction,
    bool clearInsightAction = false,
    Uint8List? capturedImageBytes,
    String? capturedImageName,
    String? capturedImagePath,
    bool clearCapturedImagePath = false,
    bool clearCapturedImage = false,
    String? activeScanId,
    bool clearActiveScanId = false,
    String? customPrompt,
    List<ScanHistoryItem>? scanHistory,
    String? apiKey,
    bool? isEnvApiKeyConfigured,
    AiLanguage? aiLanguage,
    OutputLength? outputLength,
    bool? isLoadingHistory,
    bool? isLoadingImage,
    bool? isAnalyzing,
    String? streamedResponse,
    String? streamedHighlight,
    bool clearStreamedResponse = false,
    bool? isMissingApiKeyError,
    String? errorMessage,
    bool clearErrorMessage = false,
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
      capturedImagePath: clearCapturedImage || clearCapturedImagePath
          ? null
          : (capturedImagePath ?? this.capturedImagePath),
      activeScanId:
          clearActiveScanId ? null : (activeScanId ?? this.activeScanId),
      customPrompt: customPrompt ?? this.customPrompt,
      scanHistory: scanHistory ?? this.scanHistory,
      apiKey: apiKey ?? this.apiKey,
      isEnvApiKeyConfigured:
          isEnvApiKeyConfigured ?? this.isEnvApiKeyConfigured,
      aiLanguage: aiLanguage ?? this.aiLanguage,
      outputLength: outputLength ?? this.outputLength,
      isLoadingHistory: isLoadingHistory ?? this.isLoadingHistory,
      isLoadingImage: isLoadingImage ?? this.isLoadingImage,
      isAnalyzing: isAnalyzing ?? this.isAnalyzing,
      streamedResponse: clearStreamedResponse
          ? ''
          : (streamedResponse ?? this.streamedResponse),
      streamedHighlight: clearStreamedResponse
          ? null
          : (streamedHighlight ?? this.streamedHighlight),
      isMissingApiKeyError: isMissingApiKeyError ?? this.isMissingApiKeyError,
      errorMessage:
          clearErrorMessage ? null : (errorMessage ?? this.errorMessage),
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
          listEquals(capturedImageBytes, other.capturedImageBytes) &&
          capturedImageName == other.capturedImageName &&
          capturedImagePath == other.capturedImagePath &&
          activeScanId == other.activeScanId &&
          customPrompt == other.customPrompt &&
          listEquals(scanHistory, other.scanHistory) &&
          apiKey == other.apiKey &&
          isEnvApiKeyConfigured == other.isEnvApiKeyConfigured &&
          aiLanguage == other.aiLanguage &&
          outputLength == other.outputLength &&
          isLoadingHistory == other.isLoadingHistory &&
          isLoadingImage == other.isLoadingImage &&
          isAnalyzing == other.isAnalyzing &&
          streamedResponse == other.streamedResponse &&
          streamedHighlight == other.streamedHighlight &&
          isMissingApiKeyError == other.isMissingApiKeyError &&
          errorMessage == other.errorMessage;

  @override
  int get hashCode => Object.hashAll([
        selectedMode,
        selectedTabIndex,
        activeInsightAction,
        capturedImageBytes?.length,
        capturedImageBytes != null && capturedImageBytes!.isNotEmpty
            ? capturedImageBytes!.first
            : null,
        capturedImageBytes != null && capturedImageBytes!.isNotEmpty
            ? capturedImageBytes!.last
            : null,
        capturedImageName,
        capturedImagePath,
        activeScanId,
        customPrompt,
        Object.hashAll(scanHistory),
        apiKey,
        isEnvApiKeyConfigured,
        aiLanguage,
        outputLength,
        isLoadingHistory,
        isLoadingImage,
        isAnalyzing,
        streamedResponse,
        streamedHighlight,
        isMissingApiKeyError,
        errorMessage,
      ]);
}
