import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:image_picker/image_picker.dart';

import '../models/scan_history_item.dart';
import '../services/ai_analysis_service.dart';
import '../services/gemini_ai_service.dart';
import '../services/gemini_prompt_builder.dart';
import '../services/image_file_storage.dart';
import '../services/scan_history_storage.dart';
import '../services/settings_storage.dart';
import 'lens_state.dart';

/// Signature for picking an image from camera or gallery.
typedef PickImageCallback = Future<XFile?> Function(ImageSource source);

/// Record returned when a scan item is deleted so UI can offer Undo.
typedef DeletedHistoryRecord = ({ScanHistoryItem item, int index});

/// UI Cubit managing active mode selection, bottom tab, captured image,
/// live Gemini streaming analysis, offline scan history, and settings.
class LensCubit extends Cubit<LensState> {
  LensCubit({
    PickImageCallback? pickImage,
    ScanHistoryStorage? historyStorage,
    ImageFileStorage? imageFileStorage,
    SettingsStorage? settingsStorage,
    AiAnalysisService? aiService,
    GeminiAiService? geminiService,
    bool autoLoad = true,
  })  : _pickImage = pickImage ?? _defaultPickImage,
        _historyStorage = historyStorage ??
            ScanHistoryStorage(imageFileStorage: imageFileStorage),
        _settingsStorage = settingsStorage ?? SettingsStorage(),
        _aiService = aiService ?? const MockAiAnalysisService(),
        _geminiService = geminiService ?? GeminiAiService(),
        super(
          LensState(
            isEnvApiKeyConfigured: kEnvGeminiApiKey.trim().isNotEmpty,
          ),
        ) {
    if (autoLoad) {
      loadHistory();
      loadSettings();
    }
  }

  final PickImageCallback _pickImage;
  final ScanHistoryStorage _historyStorage;
  final SettingsStorage _settingsStorage;
  final AiAnalysisService _aiService;
  final GeminiAiService _geminiService;

  ImageFileStorage get _imageFileStorage => _historyStorage.imageFileStorage;

  int _idSequence = 0;
  String? _sessionScanId;
  bool _historyClearedByUser = false;
  final Set<String> _deletedHistoryIds = <String>{};

  bool _apiKeyModified = false;
  bool _languageModified = false;
  bool _outputLengthModified = false;

  int _analysisGeneration = 0;
  GeminiCancelToken? _activeCancelToken;
  StreamSubscription<String>? _analysisSubscription;

  static Future<XFile?> _defaultPickImage(ImageSource source) {
    return ImagePicker().pickImage(
      source: source,
      maxWidth: 1440,
      maxHeight: 1440,
      imageQuality: 85,
    );
  }

  String _nextScanId(DateTime now) {
    _idSequence += 1;
    return '${now.microsecondsSinceEpoch}_$_idSequence';
  }

  Future<void> _cancelActiveAnalysis() async {
    _analysisGeneration += 1;
    _activeCancelToken?.cancel();
    _activeCancelToken = null;
    await _analysisSubscription?.cancel();
    _analysisSubscription = null;
  }

  @override
  Future<void> close() async {
    await _cancelActiveAnalysis();
    return super.close();
  }

  Future<void> loadHistory() async {
    if (isClosed) return;
    emit(state.copyWith(isLoadingHistory: true));
    try {
      final loadedItems = await _historyStorage.loadHistory();
      if (isClosed) return;

      if (_historyClearedByUser) {
        emit(state.copyWith(isLoadingHistory: false));
        return;
      }

      final existingIds = state.scanHistory.map((item) => item.id).toSet();
      final merged = <ScanHistoryItem>[
        ...state.scanHistory,
        for (final item in loadedItems)
          if (!existingIds.contains(item.id) &&
              !_deletedHistoryIds.contains(item.id))
            item,
      ];

      emit(
        state.copyWith(
          scanHistory: merged,
          isLoadingHistory: false,
        ),
      );
    } catch (_) {
      if (!isClosed) {
        emit(state.copyWith(isLoadingHistory: false));
      }
    }
  }

  Future<void> loadSettings() async {
    try {
      final settings = await _settingsStorage.loadSettings();
      if (!isClosed) {
        emit(
          state.copyWith(
            apiKey: _apiKeyModified ? state.apiKey : settings.apiKey,
            isEnvApiKeyConfigured: settings.isEnvKeyConfigured,
            aiLanguage:
                _languageModified ? state.aiLanguage : settings.aiLanguage,
            outputLength: _outputLengthModified
                ? state.outputLength
                : settings.outputLength,
          ),
        );
      }
    } catch (_) {
      // Ignore storage errors on unsupported/uninitialized test bindings.
    }
  }

  Future<void> updateApiKey(String apiKey) async {
    _apiKeyModified = true;
    final trimmed = apiKey.trim();
    emit(
      state.copyWith(
        apiKey: trimmed,
        isMissingApiKeyError: false,
      ),
    );
    try {
      await _settingsStorage.saveApiKey(trimmed);
    } catch (_) {
      // Keep in-memory state even if local persistence fails.
    }
  }

  Future<void> selectAiLanguage(AiLanguage language) async {
    _languageModified = true;
    emit(state.copyWith(aiLanguage: language));
    try {
      await _settingsStorage.saveAiLanguage(language);
    } catch (_) {
      // Keep in-memory state even if local persistence fails.
    }
  }

  Future<void> selectOutputLength(OutputLength length) async {
    _outputLengthModified = true;
    emit(state.copyWith(outputLength: length));
    try {
      await _settingsStorage.saveOutputLength(length);
    } catch (_) {
      // Keep in-memory state even if local persistence fails.
    }
  }

  void updateCustomPrompt(String prompt) {
    emit(state.copyWith(customPrompt: prompt));
  }

  /// Submits the custom prompt in Ask Anything mode (or re-analyzes the active image).
  Future<void> submitCustomPrompt() async {
    if (!state.hasActiveImage) return;
    await analyzeCurrentImage();
  }

  /// Retries the current image analysis in the selected mode.
  Future<void> retryAnalysis() async {
    if (!state.hasActiveImage) return;
    await analyzeCurrentImage();
  }

  /// Builds the current [AiInsightContent] for display in `AiInsightCard`.
  AiInsightContent buildCurrentInsight() {
    if (state.hasActiveImage) {
      if (state.isAnalyzing || state.streamedResponse.isNotEmpty) {
        final parsed = GeminiPromptBuilder.parseHighlightAndBody(
          state.streamedResponse,
        );
        return AiInsightContent.fromGeminiResult(
          mode: state.selectedMode,
          highlight: state.streamedHighlight ?? parsed.highlight,
          markdownBody: parsed.body,
          sourceTitle: state.capturedImageName,
          isStreaming: state.isAnalyzing,
        );
      }

      final active = state.activeScanItem;
      if (active != null &&
          active.mode == state.selectedMode &&
          active.answer.trim().isNotEmpty &&
          state.errorMessage == null) {
        final isLegacyMock = active.answer.contains('Mock Preview') ||
            active.answer.contains('requires Gemini AI');
        if (!isLegacyMock) {
          return AiInsightContent.fromGeminiResult(
            mode: active.mode,
            highlight: active.highlight,
            markdownBody: active.answer,
            sourceTitle: active.title,
            isStreaming: false,
          );
        }
        return _aiService.buildInsight(
          mode: state.selectedMode,
          imageBytes: state.capturedImageBytes,
          imagePath: state.capturedImagePath,
          imageName: state.capturedImageName,
          restoredItem: active,
          language: state.aiLanguage,
          outputLength: state.outputLength,
          customPrompt: state.customPrompt,
        );
      }

      return AiInsightContent.fromGeminiResult(
        mode: state.selectedMode,
        highlight: state.errorMessage != null
            ? 'Unable to complete Gemini analysis'
            : 'Ready to analyze "${state.capturedImageName ?? 'Captured Scan'}"',
        markdownBody: '',
        sourceTitle: state.capturedImageName,
        isStreaming: false,
      );
    }

    return _aiService.buildInsight(
      mode: state.selectedMode,
      imageBytes: state.capturedImageBytes,
      imagePath: state.capturedImagePath,
      imageName: state.capturedImageName,
      restoredItem: state.activeScanItem,
      language: state.aiLanguage,
      outputLength: state.outputLength,
      customPrompt: state.customPrompt,
    );
  }

  /// Runs live Gemini streaming analysis on the currently active image,
  /// cancelling any outdated in-flight request first.
  Future<void> analyzeCurrentImage() async {
    if (!state.hasActiveImage || isClosed) return;

    await _cancelActiveAnalysis();
    if (isClosed) return;

    final generation = ++_analysisGeneration;
    final mode = state.selectedMode;
    final imageName = state.capturedImageName ?? 'Captured Scan';
    final customPrompt = state.customPrompt;

    var bytes = state.capturedImageBytes;
    if ((bytes == null || bytes.isEmpty) &&
        state.capturedImagePath != null &&
        state.capturedImagePath!.isNotEmpty) {
      bytes = await _imageFileStorage.readImage(state.capturedImagePath!);
      if (isClosed || generation != _analysisGeneration) return;
      if (bytes != null && bytes.isNotEmpty) {
        emit(state.copyWith(capturedImageBytes: bytes));
      }
    }

    if (bytes == null || bytes.isEmpty) {
      emit(
        state.copyWith(
          isAnalyzing: false,
          errorMessage: 'Image data is unavailable. Please re-upload or snap again.',
          isMissingApiKeyError: false,
        ),
      );
      return;
    }

    final token = GeminiCancelToken();
    _activeCancelToken = token;

    emit(
      state.copyWith(
        isAnalyzing: true,
        clearStreamedResponse: true,
        clearErrorMessage: true,
        isMissingApiKeyError: false,
        clearInsightAction: true,
      ),
    );

    final buffer = StringBuffer();
    final completer = Completer<void>();

    _analysisSubscription = _geminiService
        .streamAnalyzeImage(
          imageBytes: bytes,
          imageName: imageName,
          mode: mode,
          language: state.aiLanguage,
          outputLength: state.outputLength,
          settingsApiKey: state.apiKey,
          customPrompt: customPrompt,
          cancelToken: token,
        )
        .listen(
      (chunk) {
        if (isClosed || generation != _analysisGeneration || token.isCancelled) {
          return;
        }
        buffer.write(chunk);
        final raw = buffer.toString();
        final parsed = GeminiPromptBuilder.parseHighlightAndBody(raw);
        emit(
          state.copyWith(
            streamedResponse: raw,
            streamedHighlight: parsed.highlight,
          ),
        );
      },
      onError: (Object error) {
        if (isClosed || generation != _analysisGeneration) {
          if (!completer.isCompleted) completer.complete();
          return;
        }
        if (error is GeminiServiceException &&
            error.kind == GeminiErrorKind.cancelled) {
          if (!completer.isCompleted) completer.complete();
          return;
        }

        final message = error is GeminiServiceException
            ? error.message
            : 'Failed to analyze image with Gemini. Please try again.';
        final missingOrInvalidKey = error is GeminiServiceException &&
            (error.kind == GeminiErrorKind.missingApiKey ||
                error.kind == GeminiErrorKind.invalidApiKey);

        emit(
          state.copyWith(
            isAnalyzing: false,
            errorMessage: message,
            isMissingApiKeyError: missingOrInvalidKey,
          ),
        );
        if (!completer.isCompleted) completer.complete();
      },
      onDone: () async {
        if (isClosed || generation != _analysisGeneration || token.isCancelled) {
          if (!completer.isCompleted) completer.complete();
          return;
        }

        final raw = buffer.toString().trim();
        if (raw.isEmpty) {
          emit(
            state.copyWith(
              isAnalyzing: false,
              errorMessage:
                  state.errorMessage ?? 'Gemini returned an empty response.',
            ),
          );
          if (!completer.isCompleted) completer.complete();
          return;
        }

        final parsed = GeminiPromptBuilder.parseHighlightAndBody(raw);
        final highlight = parsed.highlight ?? '${mode.label} Result';
        final answerBody = parsed.body.isNotEmpty ? parsed.body : raw;

        await _saveCompletedAnalysisToHistory(
          mode: mode,
          highlight: highlight,
          answer: answerBody,
          imageBytes: bytes!,
          imageName: imageName,
          customPrompt: customPrompt,
        );

        if (!isClosed && generation == _analysisGeneration) {
          emit(
            state.copyWith(
              isAnalyzing: false,
              streamedResponse: raw,
              streamedHighlight: highlight,
              clearErrorMessage: true,
              isMissingApiKeyError: false,
            ),
          );
        }
        if (!completer.isCompleted) completer.complete();
      },
      cancelOnError: true,
    );

    await completer.future;
  }

  Future<void> _saveCompletedAnalysisToHistory({
    required AnalysisMode mode,
    required String highlight,
    required String answer,
    required Uint8List imageBytes,
    required String imageName,
    required String customPrompt,
  }) async {
    final activeItem = state.activeScanItem;
    if (activeItem != null &&
        !activeItem.isBookmarked &&
        activeItem.id == _sessionScanId) {
      final updatedItem = activeItem.copyWith(
        mode: mode,
        highlight: highlight,
        answer: answer,
        customPrompt:
            mode == AnalysisMode.askAnything && customPrompt.trim().isNotEmpty
                ? customPrompt.trim()
                : null,
        clearCustomPrompt: mode != AnalysisMode.askAnything,
      );
      final candidate = state.scanHistory
          .map((item) => item.id == activeItem.id ? updatedItem : item)
          .toList(growable: false);
      final retained = await _persistHistory(candidate);
      if (!isClosed) {
        emit(
          state.copyWith(
            scanHistory: retained,
            activeScanId: updatedItem.id,
          ),
        );
      }
      return;
    }

    final existingMatch = _findMatchingScanForMode(mode);
    if (existingMatch != null) {
      final updatedItem = existingMatch.copyWith(
        highlight: highlight,
        answer: answer,
        customPrompt:
            mode == AnalysisMode.askAnything && customPrompt.trim().isNotEmpty
                ? customPrompt.trim()
                : null,
        clearCustomPrompt: mode != AnalysisMode.askAnything,
      );
      final candidate = state.scanHistory
          .map((item) => item.id == existingMatch.id ? updatedItem : item)
          .toList(growable: false);
      final retained = await _persistHistory(candidate);
      if (!isClosed) {
        emit(
          state.copyWith(
            scanHistory: retained,
            activeScanId: updatedItem.id,
          ),
        );
      }
      return;
    }

    final now = DateTime.now();
    final scanId = _nextScanId(now);
    var savedPath = state.capturedImagePath;
    if ((savedPath == null || savedPath.isEmpty) &&
        _imageFileStorage.supportsFiles) {
      savedPath = await _imageFileStorage.saveImage(
        scanId,
        imageBytes,
        preferredName: imageName,
      );
    }

    final newItem = ScanHistoryItem(
      id: scanId,
      mode: mode,
      title: imageName.isNotEmpty ? imageName : 'Captured Scan',
      highlight: highlight,
      answer: answer,
      createdAt: now,
      imageBytes: savedPath == null ? imageBytes : null,
      imagePath: savedPath,
      customPrompt:
          mode == AnalysisMode.askAnything && customPrompt.trim().isNotEmpty
              ? customPrompt.trim()
              : null,
    );
    _sessionScanId = newItem.id;
    _historyClearedByUser = false;

    final candidate = [newItem, ...state.scanHistory];
    final retained = await _persistHistory(candidate);
    if (!isClosed) {
      emit(
        state.copyWith(
          scanHistory: retained,
          activeScanId: newItem.id,
          capturedImagePath: savedPath ?? state.capturedImagePath,
        ),
      );
    }
  }

  Future<void> selectMode(AnalysisMode mode) async {
    if (state.selectedMode == mode && !state.hasActiveImage) return;

    await _cancelActiveAnalysis();
    if (isClosed) return;

    if (!state.hasActiveImage) {
      emit(
        state.copyWith(
          selectedMode: mode,
          clearInsightAction: true,
          clearActiveScanId: true,
          clearStreamedResponse: true,
          clearErrorMessage: true,
          isAnalyzing: false,
          isMissingApiKeyError: false,
        ),
      );
      return;
    }

    // Re-link to an existing analyzed scan for (image, mode) if present,
    // avoiding duplicate API calls when toggling back and forth.
    final existingMatch = _findMatchingScanForMode(mode);
    if (existingMatch != null &&
        existingMatch.answer.trim().isNotEmpty &&
        !existingMatch.answer.contains('Mock Preview') &&
        !existingMatch.answer.contains('requires Gemini AI')) {
      emit(
        state.copyWith(
          selectedMode: mode,
          activeScanId: existingMatch.id,
          isAnalyzing: false,
          clearStreamedResponse: true,
          clearInsightAction: true,
          clearErrorMessage: true,
          isMissingApiKeyError: false,
        ),
      );
      return;
    }

    emit(
      state.copyWith(
        selectedMode: mode,
        clearInsightAction: true,
        clearStreamedResponse: true,
        clearErrorMessage: true,
        isAnalyzing: false,
        isMissingApiKeyError: false,
        clearActiveScanId: state.activeScanItem?.isBookmarked == true,
      ),
    );

    await analyzeCurrentImage();
  }

  ScanHistoryItem? _findMatchingScanForMode(AnalysisMode mode) {
    final activePath = state.capturedImagePath;
    final activeBytes = state.capturedImageBytes;
    for (final item in state.scanHistory) {
      if (item.mode != mode) continue;
      if (activePath != null &&
          activePath.isNotEmpty &&
          item.imagePath == activePath) {
        return item;
      }
      if (activeBytes != null &&
          item.imageBytes != null &&
          listEquals(item.imageBytes, activeBytes)) {
        return item;
      }
    }
    return null;
  }

  void selectTab(int index) {
    emit(state.copyWith(selectedTabIndex: index));
  }

  void triggerInsightAction(String action) {
    final next = state.activeInsightAction == action ? null : action;
    emit(
      state.copyWith(
        activeInsightAction: next,
        clearInsightAction: next == null,
      ),
    );
  }

  void clearError() {
    if (state.errorMessage != null || state.isMissingApiKeyError) {
      emit(
        state.copyWith(
          clearErrorMessage: true,
          isMissingApiKeyError: false,
        ),
      );
    }
  }

  /// Picks an image from [source], persists it locally, and starts Gemini analysis.
  Future<String?> pickImage(ImageSource source) async {
    emit(state.copyWith(isLoadingImage: true, clearErrorMessage: true));
    try {
      final file = await _pickImage(source);
      if (file == null) {
        if (!isClosed) {
          emit(state.copyWith(isLoadingImage: false));
        }
        return null;
      }

      final bytes = await file.readAsBytes();
      if (bytes.isEmpty) {
        const message = 'Selected image appears to be empty.';
        if (!isClosed) {
          emit(state.copyWith(isLoadingImage: false, errorMessage: message));
        }
        return message;
      }

      await _cancelActiveAnalysis();
      if (isClosed) return null;

      final now = DateTime.now();
      final scanId = _nextScanId(now);
      final savedPath = await _imageFileStorage.saveImage(
        scanId,
        bytes,
        preferredName: file.name,
      );

      final newItem = _buildHistoryItem(
        id: scanId,
        createdAt: now,
        bytes: savedPath == null ? bytes : null,
        imagePath: savedPath,
        fileName: file.name,
        mode: state.selectedMode,
      );
      _sessionScanId = newItem.id;
      _historyClearedByUser = false;

      final candidateHistory = [newItem, ...state.scanHistory];
      final policy = _historyStorage.applyRetentionPolicy(candidateHistory);

      if (!isClosed) {
        emit(
          state.copyWith(
            capturedImageBytes: bytes,
            capturedImageName: file.name,
            capturedImagePath: savedPath,
            activeScanId: newItem.id,
            scanHistory: policy.retained,
            isLoadingImage: false,
            clearStreamedResponse: true,
            clearInsightAction: true,
            clearErrorMessage: true,
            isMissingApiKeyError: false,
          ),
        );
      }

      await _persistHistory(candidateHistory);
      if (!isClosed) {
        unawaited(analyzeCurrentImage());
      }
      return null;
    } on PlatformException catch (e) {
      final message = e.message ?? 'Unable to access ${source.name}.';
      if (!isClosed) {
        emit(state.copyWith(isLoadingImage: false, errorMessage: message));
      }
      return message;
    } catch (_) {
      final message = 'Failed to load image from ${source.name}.';
      if (!isClosed) {
        emit(state.copyWith(isLoadingImage: false, errorMessage: message));
      }
      return message;
    }
  }

  Future<void> clearCapturedImage() async {
    await _cancelActiveAnalysis();
    if (isClosed) return;
    _sessionScanId = null;
    emit(
      state.copyWith(
        clearCapturedImage: true,
        clearActiveScanId: true,
        clearStreamedResponse: true,
        clearInsightAction: true,
        clearErrorMessage: true,
        isAnalyzing: false,
        isMissingApiKeyError: false,
      ),
    );
  }

  /// Restores a past scan into the active Lens tab without re-calling Gemini.
  Future<void> openHistoryItem(ScanHistoryItem item) async {
    await _cancelActiveAnalysis();
    if (isClosed) return;
    _sessionScanId = null;
    emit(
      state.copyWith(
        selectedMode: item.mode,
        selectedTabIndex: 0,
        capturedImageBytes: item.imageBytes,
        capturedImageName: item.title,
        capturedImagePath: item.imagePath,
        activeScanId: item.id,
        customPrompt: item.customPrompt ?? state.customPrompt,
        clearCapturedImage: !item.hasImage,
        clearStreamedResponse: true,
        clearInsightAction: true,
        clearErrorMessage: true,
        isAnalyzing: false,
        isMissingApiKeyError: false,
      ),
    );

    if (item.imageBytes == null &&
        item.imagePath != null &&
        item.imagePath!.isNotEmpty) {
      final diskBytes = await _imageFileStorage.readImage(item.imagePath!);
      if (!isClosed &&
          diskBytes != null &&
          state.activeScanId == item.id &&
          state.capturedImageBytes == null) {
        emit(state.copyWith(capturedImageBytes: diskBytes));
      }
    }
  }

  /// Toggles bookmark status for a scan in history and persists it.
  Future<bool> toggleBookmark(String id) async {
    var nextBookmarked = false;
    final updated = state.scanHistory.map((item) {
      if (item.id == id) {
        nextBookmarked = !item.isBookmarked;
        return item.copyWith(isBookmarked: nextBookmarked);
      }
      return item;
    }).toList(growable: false);

    final retained = await _persistHistory(updated);
    if (!isClosed) {
      emit(state.copyWith(scanHistory: retained));
    }
    return nextBookmarked;
  }

  /// Bookmarks or unbookmarks the currently displayed AI insight.
  Future<bool> toggleCurrentInsightBookmark() async {
    final activeId = state.activeScanId;
    if (activeId != null &&
        state.scanHistory.any((item) => item.id == activeId)) {
      return toggleBookmark(activeId);
    }

    if (state.hasActiveImage) {
      final existingMatch = _findMatchingScanForMode(state.selectedMode);
      if (existingMatch != null) {
        emit(state.copyWith(activeScanId: existingMatch.id));
        return toggleBookmark(existingMatch.id);
      }
    }

    final now = DateTime.now();
    final scanId = _nextScanId(now);
    var savedPath = state.capturedImagePath;
    if ((savedPath == null || savedPath.isEmpty) &&
        state.capturedImageBytes != null &&
        state.capturedImageBytes!.isNotEmpty) {
      savedPath = await _imageFileStorage.saveImage(
        scanId,
        state.capturedImageBytes!,
        preferredName: state.capturedImageName,
      );
    }

    final currentInsight = buildCurrentInsight();
    final newItem = ScanHistoryItem(
      id: scanId,
      mode: state.selectedMode,
      title:
          state.capturedImageName ?? _defaultTitleForMode(state.selectedMode),
      highlight: currentInsight.highlight,
      answer: currentInsight.formattedCopyText,
      createdAt: now,
      imageBytes: savedPath == null ? state.capturedImageBytes : null,
      imagePath: savedPath,
      customPrompt: state.selectedMode == AnalysisMode.askAnything &&
              state.customPrompt.trim().isNotEmpty
          ? state.customPrompt.trim()
          : null,
      isBookmarked: true,
    );
    _historyClearedByUser = false;

    final retained = await _persistHistory([newItem, ...state.scanHistory]);
    if (!isClosed) {
      emit(
        state.copyWith(
          activeScanId: newItem.id,
          capturedImagePath: savedPath ?? state.capturedImagePath,
          scanHistory: retained,
        ),
      );
    }
    return true;
  }

  /// Deletes a scan item (and unreferenced image file) and returns a record for Undo.
  Future<DeletedHistoryRecord?> deleteHistoryItem(String id) async {
    final index = state.scanHistory.indexWhere((item) => item.id == id);
    if (index == -1) return null;

    var removed = state.scanHistory[index];
    _deletedHistoryIds.add(id);
    if (_sessionScanId == id) {
      _sessionScanId = null;
    }

    final updated =
        state.scanHistory.where((item) => item.id != id).toList(growable: false);
    final clearActive = state.activeScanId == id;

    final removedPath = removed.imagePath;
    final stillReferencedByHistory = removedPath != null &&
        removedPath.isNotEmpty &&
        updated.any((item) => item.imagePath == removedPath);
    final activeUsesSamePath = removedPath != null &&
        removedPath.isNotEmpty &&
        state.capturedImagePath == removedPath;

    if (removedPath != null &&
        removedPath.isNotEmpty &&
        !stillReferencedByHistory &&
        (!activeUsesSamePath || clearActive)) {
      if (removed.imageBytes == null) {
        final bytes = await _imageFileStorage.readImage(removedPath);
        if (bytes != null) {
          removed = removed.copyWith(imageBytes: bytes);
        }
      }
      await _imageFileStorage.deleteImage(removedPath);
    }

    if (!isClosed) {
      emit(
        state.copyWith(
          scanHistory: updated,
          clearActiveScanId: clearActive,
          capturedImageBytes: clearActive && state.capturedImageBytes == null
              ? removed.imageBytes
              : null,
          clearCapturedImagePath: clearActive && !stillReferencedByHistory,
        ),
      );
    }
    await _persistHistory(updated);
    return (item: removed, index: index);
  }

  /// Restores a previously deleted scan item (e.g., from an Undo SnackBar).
  Future<void> restoreHistoryItem(
    ScanHistoryItem item, {
    int index = 0,
  }) async {
    _deletedHistoryIds.remove(item.id);
    _historyClearedByUser = false;

    if (state.scanHistory.any((existing) => existing.id == item.id)) {
      return;
    }

    var restored = item;
    if (restored.imageBytes != null &&
        restored.imageBytes!.isNotEmpty &&
        _imageFileStorage.supportsFiles) {
      final restoredPath = await _imageFileStorage.saveImage(
        restored.id,
        restored.imageBytes!,
        preferredName: restored.title,
      );
      if (restoredPath != null) {
        restored = restored.copyWith(
          imagePath: restoredPath,
          clearImageBytes: true,
        );
      }
    }

    final updated = [...state.scanHistory];
    final targetIndex = index.clamp(0, updated.length);
    updated.insert(targetIndex, restored);

    final retained = await _persistHistory(updated);
    if (!isClosed) {
      emit(state.copyWith(scanHistory: retained));
    }
  }

  Future<void> clearHistory() async {
    await _cancelActiveAnalysis();
    if (isClosed) return;
    _historyClearedByUser = true;
    _sessionScanId = null;

    final hasActive = state.hasActiveImage;
    emit(
      state.copyWith(
        scanHistory: const [],
        clearActiveScanId: true,
        clearCapturedImage: !hasActive || state.capturedImageBytes == null,
        clearCapturedImagePath: true,
      ),
    );
    await _imageFileStorage.clearAll();
    await _persistHistory(const []);
  }

  Future<List<ScanHistoryItem>> _persistHistory(
    List<ScanHistoryItem> items,
  ) async {
    try {
      return await _historyStorage.saveHistory(items);
    } catch (_) {
      return items;
    }
  }

  ScanHistoryItem _buildHistoryItem({
    required String id,
    required DateTime createdAt,
    required Uint8List? bytes,
    String? imagePath,
    required String fileName,
    required AnalysisMode mode,
    bool isBookmarked = false,
  }) {
    return ScanHistoryItem(
      id: id,
      mode: mode,
      title: fileName.isNotEmpty ? fileName : 'Captured Scan',
      highlight: 'Analyzing in ${mode.label} mode...',
      answer: '',
      createdAt: createdAt,
      imageBytes: bytes,
      imagePath: imagePath,
      customPrompt: mode == AnalysisMode.askAnything &&
              state.customPrompt.trim().isNotEmpty
          ? state.customPrompt.trim()
          : null,
      isBookmarked: isBookmarked,
    );
  }

  String _defaultTitleForMode(AnalysisMode mode) {
    return switch (mode) {
      AnalysisMode.solveAndExplain => 'Definite Integral Solution',
      AnalysisMode.summarize => 'Calculus Summary',
      AnalysisMode.extractData => 'Extracted Math Data',
      AnalysisMode.askAnything => 'AI Q&A Insight',
    };
  }
}
