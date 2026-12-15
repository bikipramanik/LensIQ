import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:image_picker/image_picker.dart';

import '../models/scan_history_item.dart';
import '../services/scan_history_storage.dart';
import '../services/settings_storage.dart';
import 'lens_state.dart';

/// Signature for picking an image from camera or gallery.
typedef PickImageCallback = Future<XFile?> Function(ImageSource source);

/// UI Cubit managing active mode selection, bottom tab, captured image,
/// offline scan history, settings, and insight actions.
class LensCubit extends Cubit<LensState> {
  LensCubit({
    PickImageCallback? pickImage,
    ScanHistoryStorage? historyStorage,
    SettingsStorage? settingsStorage,
  })  : _pickImage = pickImage ?? _defaultPickImage,
        _historyStorage = historyStorage ?? const ScanHistoryStorage(),
        _settingsStorage = settingsStorage ?? const SettingsStorage(),
        super(const LensState()) {
    loadHistory();
    loadSettings();
  }

  final PickImageCallback _pickImage;
  final ScanHistoryStorage _historyStorage;
  final SettingsStorage _settingsStorage;

  static Future<XFile?> _defaultPickImage(ImageSource source) {
    return ImagePicker().pickImage(
      source: source,
      imageQuality: 90,
    );
  }

  Future<void> loadHistory() async {
    try {
      final items = await _historyStorage.loadHistory();
      if (!isClosed && items.isNotEmpty) {
        emit(state.copyWith(scanHistory: items));
      }
    } catch (_) {
      // Ignore storage errors on unsupported/uninitialized test bindings.
    }
  }

  Future<void> loadSettings() async {
    try {
      final settings = await _settingsStorage.loadSettings();
      if (!isClosed) {
        emit(
          state.copyWith(
            apiKey: settings.apiKey,
            aiLanguage: settings.aiLanguage,
            outputLength: settings.outputLength,
          ),
        );
      }
    } catch (_) {
      // Ignore storage errors on unsupported/uninitialized test bindings.
    }
  }

  Future<void> updateApiKey(String apiKey) async {
    final trimmed = apiKey.trim();
    emit(state.copyWith(apiKey: trimmed));
    try {
      await _settingsStorage.saveApiKey(trimmed);
    } catch (_) {
      // Keep in-memory state even if local persistence fails.
    }
  }

  Future<void> selectAiLanguage(AiLanguage language) async {
    emit(state.copyWith(aiLanguage: language));
    try {
      await _settingsStorage.saveAiLanguage(language);
    } catch (_) {
      // Keep in-memory state even if local persistence fails.
    }
  }

  Future<void> selectOutputLength(OutputLength length) async {
    emit(state.copyWith(outputLength: length));
    try {
      await _settingsStorage.saveOutputLength(length);
    } catch (_) {
      // Keep in-memory state even if local persistence fails.
    }
  }

  void selectMode(AnalysisMode mode) {
    emit(
      state.copyWith(
        selectedMode: mode,
        clearInsightAction: true,
        clearActiveScanId: true,
      ),
    );
  }

  void selectTab(int index) {
    emit(state.copyWith(selectedTabIndex: index));
  }

  void triggerInsightAction(String action) {
    emit(state.copyWith(activeInsightAction: action));
  }

  /// Picks an image from [source], stores its bytes in state, and saves a
  /// scan entry to local offline history.
  Future<String?> pickImage(ImageSource source) async {
    try {
      final file = await _pickImage(source);
      if (file == null) return null;

      final bytes = await file.readAsBytes();
      final newItem = _buildHistoryItem(
        bytes: bytes,
        fileName: file.name,
        mode: state.selectedMode,
      );
      final updatedHistory = [newItem, ...state.scanHistory];

      emit(
        state.copyWith(
          capturedImageBytes: bytes,
          capturedImageName: file.name,
          activeScanId: newItem.id,
          scanHistory: updatedHistory,
          clearInsightAction: true,
        ),
      );

      await _persistHistory(updatedHistory);
      return null;
    } on PlatformException catch (e) {
      return e.message ?? 'Unable to access ${source.name}.';
    } catch (_) {
      return 'Failed to load image from ${source.name}.';
    }
  }

  void clearCapturedImage() {
    emit(
      state.copyWith(
        clearCapturedImage: true,
        clearActiveScanId: true,
      ),
    );
  }

  /// Restores a past scan into the active Lens tab.
  void openHistoryItem(ScanHistoryItem item) {
    emit(
      state.copyWith(
        selectedMode: item.mode,
        selectedTabIndex: 0,
        capturedImageBytes: item.imageBytes,
        capturedImageName: item.title,
        activeScanId: item.id,
        clearCapturedImage: item.imageBytes == null,
        clearInsightAction: true,
      ),
    );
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

    emit(state.copyWith(scanHistory: updated));
    await _persistHistory(updated);
    return nextBookmarked;
  }

  /// Bookmarks or unbookmarks the currently displayed AI insight.
  Future<bool> toggleCurrentInsightBookmark() async {
    final activeId = state.activeScanId;
    if (activeId != null &&
        state.scanHistory.any((item) => item.id == activeId)) {
      return toggleBookmark(activeId);
    }

    final newItem = _buildHistoryItem(
      bytes: state.capturedImageBytes,
      fileName: state.capturedImageName ?? _defaultTitleForMode(state.selectedMode),
      mode: state.selectedMode,
      isBookmarked: true,
    );
    final updated = [newItem, ...state.scanHistory];
    emit(
      state.copyWith(
        activeScanId: newItem.id,
        scanHistory: updated,
      ),
    );
    await _persistHistory(updated);
    return true;
  }

  Future<void> deleteHistoryItem(String id) async {
    final updated =
        state.scanHistory.where((item) => item.id != id).toList(growable: false);
    emit(state.copyWith(scanHistory: updated));
    await _persistHistory(updated);
  }

  Future<void> clearHistory() async {
    emit(state.copyWith(scanHistory: const []));
    await _persistHistory(const []);
  }

  Future<void> _persistHistory(List<ScanHistoryItem> items) async {
    try {
      await _historyStorage.saveHistory(items);
    } catch (_) {
      // Keep in-memory state even if local persistence fails.
    }
  }

  ScanHistoryItem _buildHistoryItem({
    required Uint8List? bytes,
    required String fileName,
    required AnalysisMode mode,
    bool isBookmarked = false,
  }) {
    final now = DateTime.now();
    final (highlight, answer) = switch (mode) {
      AnalysisMode.solveAndExplain => (
          'Step-by-step solution ready',
          'Analyzed visual problem in ${mode.label} mode with full step breakdown and final verification.',
        ),
      AnalysisMode.summarize => (
          'Key takeaways extracted',
          'Condensed the scanned content into concise bullet points and core concepts for quick review.',
        ),
      AnalysisMode.extractData => (
          'Structured data captured',
          'Extracted equations, labels, and key values from the scanned image into clean structured text.',
        ),
      AnalysisMode.askAnything => (
          'Interactive Q&A ready',
          'Indexed the scanned image context so you can ask follow-up questions anytime offline.',
        ),
    };

    return ScanHistoryItem(
      id: now.microsecondsSinceEpoch.toString(),
      mode: mode,
      title: fileName.isNotEmpty ? fileName : 'Captured Scan',
      highlight: highlight,
      answer: answer,
      createdAt: now,
      imageBytes: bytes,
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
