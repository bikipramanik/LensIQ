import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:image_picker/image_picker.dart';

import '../models/scan_history_item.dart';
import '../services/ai_analysis_service.dart';
import '../services/image_file_storage.dart';
import '../services/scan_history_storage.dart';
import '../services/settings_storage.dart';
import 'lens_state.dart';

/// Signature for picking an image from camera or gallery.
typedef PickImageCallback = Future<XFile?> Function(ImageSource source);

/// Record returned when a scan item is deleted so UI can offer Undo.
typedef DeletedHistoryRecord = ({ScanHistoryItem item, int index});

/// UI Cubit managing active mode selection, bottom tab, captured image,
/// offline scan history, settings, and insight actions.
class LensCubit extends Cubit<LensState> {
  LensCubit({
    PickImageCallback? pickImage,
    ScanHistoryStorage? historyStorage,
    ImageFileStorage? imageFileStorage,
    SettingsStorage? settingsStorage,
    AiAnalysisService? aiService,
    bool autoLoad = true,
  })  : _pickImage = pickImage ?? _defaultPickImage,
        _historyStorage = historyStorage ??
            ScanHistoryStorage(imageFileStorage: imageFileStorage),
        _settingsStorage = settingsStorage ?? SettingsStorage(),
        _aiService = aiService ?? const MockAiAnalysisService(),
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

  ImageFileStorage get _imageFileStorage => _historyStorage.imageFileStorage;

  int _idSequence = 0;
  String? _sessionScanId;
  bool _historyClearedByUser = false;
  final Set<String> _deletedHistoryIds = <String>{};

  bool _apiKeyModified = false;
  bool _languageModified = false;
  bool _outputLengthModified = false;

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

      // Merge any items captured before startup loading completed without
      // overwriting them or resurrecting items deleted mid-load.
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
    emit(state.copyWith(apiKey: trimmed));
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
    final trimmed = prompt.trim();
    final activeItem = state.activeScanItem;
    if (activeItem != null &&
        !activeItem.isBookmarked &&
        activeItem.id == _sessionScanId &&
        state.selectedMode == AnalysisMode.askAnything) {
      final insight = _aiService.buildInsight(
        mode: AnalysisMode.askAnything,
        imageBytes: state.capturedImageBytes,
        imagePath: state.capturedImagePath,
        imageName: state.capturedImageName,
        language: state.aiLanguage,
        outputLength: state.outputLength,
        customPrompt: trimmed,
      );
      final updatedItem = activeItem.copyWith(
        highlight: insight.highlight,
        answer: insight.formattedCopyText,
        customPrompt: trimmed,
      );
      final updatedHistory = state.scanHistory
          .map((item) => item.id == activeItem.id ? updatedItem : item)
          .toList(growable: false);
      emit(
        state.copyWith(
          customPrompt: prompt,
          scanHistory: updatedHistory,
        ),
      );
      _persistHistory(updatedHistory);
      return;
    }
    emit(state.copyWith(customPrompt: prompt));
  }

  /// Builds the current [AiInsightContent] via the injected [AiAnalysisService].
  AiInsightContent buildCurrentInsight() {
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

  void selectMode(AnalysisMode mode) {
    if (!state.hasActiveImage) {
      emit(
        state.copyWith(
          selectedMode: mode,
          clearInsightAction: true,
          clearActiveScanId: true,
          clearErrorMessage: true,
        ),
      );
      return;
    }

    // If an existing scan in history matches the active image and new mode,
    // re-link to it instead of duplicating entries.
    final existingMatch = _findMatchingScanForMode(mode);
    if (existingMatch != null) {
      emit(
        state.copyWith(
          selectedMode: mode,
          activeScanId: existingMatch.id,
          clearInsightAction: true,
          clearErrorMessage: true,
        ),
      );
      return;
    }

    // If the active scan was captured in this session and isn't bookmarked yet,
    // update it in place so switching modes doesn't create duplicate scans.
    final activeItem = state.activeScanItem;
    if (activeItem != null &&
        !activeItem.isBookmarked &&
        activeItem.id == _sessionScanId) {
      final insight = _aiService.buildInsight(
        mode: mode,
        imageBytes: state.capturedImageBytes,
        imagePath: state.capturedImagePath,
        imageName: state.capturedImageName,
        language: state.aiLanguage,
        outputLength: state.outputLength,
        customPrompt: state.customPrompt,
      );
      final updatedItem = activeItem.copyWith(
        mode: mode,
        highlight: insight.highlight,
        answer: insight.formattedCopyText,
        customPrompt:
            mode == AnalysisMode.askAnything ? state.customPrompt : null,
        clearCustomPrompt: mode != AnalysisMode.askAnything,
      );
      final updatedHistory = state.scanHistory
          .map((item) => item.id == activeItem.id ? updatedItem : item)
          .toList(growable: false);

      emit(
        state.copyWith(
          selectedMode: mode,
          scanHistory: updatedHistory,
          activeScanId: updatedItem.id,
          clearInsightAction: true,
          clearErrorMessage: true,
        ),
      );
      _persistHistory(updatedHistory);
      return;
    }

    // Preserve any opened/bookmarked scan untouched while previewing another mode.
    emit(
      state.copyWith(
        selectedMode: mode,
        clearInsightAction: true,
        clearActiveScanId: true,
        clearErrorMessage: true,
      ),
    );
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
    if (state.errorMessage != null) {
      emit(state.copyWith(clearErrorMessage: true));
    }
  }

  /// Picks an image from [source], persists it locally (when supported), and
  /// saves a scan entry to offline history.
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
        // Keep bytes in item only when local file storage isn't active (e.g., Web/tests).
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
            clearInsightAction: true,
            clearErrorMessage: true,
          ),
        );
      }

      await _persistHistory(candidateHistory);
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

  void clearCapturedImage() {
    _sessionScanId = null;
    emit(
      state.copyWith(
        clearCapturedImage: true,
        clearActiveScanId: true,
        clearInsightAction: true,
        clearErrorMessage: true,
      ),
    );
  }

  /// Restores a past scan into the active Lens tab.
  Future<void> openHistoryItem(ScanHistoryItem item) async {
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
        clearInsightAction: true,
        clearErrorMessage: true,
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

    // If an image + mode match already exists in history, toggle that item
    // instead of creating a duplicate entry.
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

    final newItem = _buildHistoryItem(
      id: scanId,
      createdAt: now,
      bytes: savedPath == null ? state.capturedImageBytes : null,
      imagePath: savedPath,
      fileName:
          state.capturedImageName ?? _defaultTitleForMode(state.selectedMode),
      mode: state.selectedMode,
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
    final activeUsesSamePath =
        removedPath != null && removedPath.isNotEmpty && state.capturedImagePath == removedPath;

    if (removedPath != null &&
        removedPath.isNotEmpty &&
        !stillReferencedByHistory &&
        (!activeUsesSamePath || clearActive)) {
      // Load bytes before deleting file so Undo and any active preview stay intact.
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
    _historyClearedByUser = true;
    _sessionScanId = null;

    // Clear active image path reference because image files are wiped from disk;
    // keep in-memory bytes if an active preview is displayed without dangling path.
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
      // Keep in-memory state even if local persistence fails.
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
    final insight = _aiService.buildInsight(
      mode: mode,
      imageBytes: bytes ?? state.capturedImageBytes,
      imagePath: imagePath,
      imageName: fileName,
      language: state.aiLanguage,
      outputLength: state.outputLength,
      customPrompt: state.customPrompt,
    );

    return ScanHistoryItem(
      id: id,
      mode: mode,
      title: fileName.isNotEmpty ? fileName : 'Captured Scan',
      highlight: insight.highlight,
      answer: insight.formattedCopyText,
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
