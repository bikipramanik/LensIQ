import 'dart:async';
import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:image_picker/image_picker.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:lensiq/cubit/lens_cubit.dart';
import 'package:lensiq/cubit/lens_state.dart';
import 'package:lensiq/models/scan_history_item.dart';
import 'package:lensiq/services/gemini_ai_service.dart';
import 'package:lensiq/services/image_file_storage.dart';
import 'package:lensiq/services/scan_history_storage.dart';
import 'package:lensiq/services/settings_storage.dart';

class _InMemoryImageFileStorage extends ImageFileStorage {
  final Map<String, Uint8List> files = {};

  @override
  bool get supportsFiles => true;

  @override
  Future<void> clearAll() async => files.clear();

  @override
  Future<void> deleteImage(String path) async => files.remove(path);

  @override
  Future<Uint8List?> readImage(String path) async => files[path];

  @override
  Future<String?> saveImage(
    String id,
    Uint8List bytes, {
    String? preferredName,
  }) async {
    final path = '/mem/lensiq_scans/$id.png';
    files[path] = bytes;
    return path;
  }
}

class _DelayedHistoryStorage extends ScanHistoryStorage {
  _DelayedHistoryStorage(this._completer, {super.imageFileStorage});

  final Completer<List<ScanHistoryItem>> _completer;

  @override
  Future<List<ScanHistoryItem>> loadHistory() => _completer.future;
}

class _FakeSecureStore extends SecureKeyValueStore {
  final Map<String, String> values = {};

  @override
  Future<void> delete(String key) async => values.remove(key);

  @override
  Future<String?> read(String key) async => values[key];

  @override
  Future<void> write(String key, String value) async => values[key] = value;
}

GeminiAiService _mockSuccessGemini() {
  return GeminiAiService(
    envApiKeyOverride: 'test-key',
    clientFactory: () => MockClient.streaming((_, _) async {
      final sse = 'data: ${jsonEncode({
        'candidates': [
          {
            'content': {
              'parts': [
                {'text': 'HIGHLIGHT: Summary ready\n\n- Key point'},
              ],
            },
          },
        ],
      })}\n\ndata: [DONE]\n\n';
      return http.StreamedResponse(Stream.value(utf8.encode(sse)), 200);
    }),
  );
}

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  test('LensState and ScanHistoryItem implement value equality for bytes', () {
    final itemA = ScanHistoryItem(
      id: '1',
      mode: AnalysisMode.solveAndExplain,
      title: 'Test',
      answer: 'Answer',
      createdAt: DateTime(2026, 1, 1),
      imageBytes: Uint8List.fromList([1, 2, 3]),
    );
    final itemB = ScanHistoryItem(
      id: '1',
      mode: AnalysisMode.solveAndExplain,
      title: 'Test',
      answer: 'Answer',
      createdAt: DateTime(2026, 1, 1),
      imageBytes: Uint8List.fromList([1, 2, 3]),
    );

    expect(itemA, equals(itemB));
    expect(itemA.hashCode, equals(itemB.hashCode));

    final stateA = LensState(
      capturedImageBytes: Uint8List.fromList([9, 8, 7]),
      scanHistory: [itemA],
    );
    final stateB = LensState(
      capturedImageBytes: Uint8List.fromList([9, 8, 7]),
      scanHistory: [itemB],
    );

    expect(stateA, equals(stateB));
    expect(stateA.hashCode, equals(stateB.hashCode));
  });

  test('Mode switching on new capture updates in place without duplicates', () async {
    final fileStorage = _InMemoryImageFileStorage();
    final geminiService = GeminiAiService(
      envApiKeyOverride: 'test-key',
      clientFactory: () => MockClient.streaming((_, _) async {
        final sse = 'data: ${jsonEncode({
          'candidates': [
            {
              'content': {
                'parts': [
                  {'text': 'HIGHLIGHT: Summary ready\n\n- Key point'},
                ],
              },
            },
          ],
        })}\n\ndata: [DONE]\n\n';
        return http.StreamedResponse(Stream.value(utf8.encode(sse)), 200);
      }),
    );

    final cubit = LensCubit(
      pickImage: (_) async => XFile.fromData(
        Uint8List.fromList([10, 20, 30]),
        name: 'math.png',
      ),
      historyStorage: ScanHistoryStorage(imageFileStorage: fileStorage),
      settingsStorage: SettingsStorage(
        secureStore: _FakeSecureStore(),
        isWebOverride: false,
      ),
      geminiService: geminiService,
      autoLoad: false,
    );
    addTearDown(cubit.close);

    await cubit.pickImage(ImageSource.gallery);
    await Future<void>.delayed(Duration.zero);
    expect(cubit.state.scanHistory.length, 1);
    final originalId = cubit.state.activeScanId;
    expect(originalId, isNotNull);

    // Switch mode and bookmark; should still be 1 item, not duplicated
    await cubit.selectMode(AnalysisMode.summarize);
    expect(cubit.state.scanHistory.length, 1);
    expect(cubit.state.activeScanId, originalId);
    expect(cubit.state.scanHistory.first.mode, AnalysisMode.summarize);

    final bookmarked = await cubit.toggleCurrentInsightBookmark();
    expect(bookmarked, isTrue);
    expect(cubit.state.scanHistory.length, 1);
    expect(cubit.state.isCurrentInsightBookmarked, isTrue);

    // Toggling again unbookmarks instead of duplicating
    final unbookmarked = await cubit.toggleCurrentInsightBookmark();
    expect(unbookmarked, isFalse);
    expect(cubit.state.scanHistory.length, 1);
  });

  test('Startup loadHistory merge does not overwrite early captured scans', () async {
    final completer = Completer<List<ScanHistoryItem>>();
    final fileStorage = _InMemoryImageFileStorage();
    final cubit = LensCubit(
      pickImage: (_) async => XFile.fromData(
        Uint8List.fromList([4, 5, 6]),
        name: 'early.png',
      ),
      historyStorage: _DelayedHistoryStorage(
        completer,
        imageFileStorage: fileStorage,
      ),
      settingsStorage: SettingsStorage(
        secureStore: _FakeSecureStore(),
        isWebOverride: false,
      ),
      geminiService: _mockSuccessGemini(),
      autoLoad: false,
    );
    addTearDown(cubit.close);

    final loadFuture = cubit.loadHistory();
    await cubit.pickImage(ImageSource.camera);
    await Future<void>.delayed(Duration.zero);
    expect(cubit.state.scanHistory.length, 1);

    completer.complete([
      ScanHistoryItem(
        id: 'disk_1',
        mode: AnalysisMode.extractData,
        title: 'OldDisk.png',
        answer: 'Old answer',
        createdAt: DateTime(2026, 1, 1),
      ),
    ]);
    await loadFuture;

    expect(cubit.state.scanHistory.length, 2);
    expect(cubit.state.scanHistory.first.title, 'early.png');
    expect(cubit.state.scanHistory.last.id, 'disk_1');
  });

  test('deleteHistoryItem clears activeScanId, deletes file, and restoreHistoryItem restores both', () async {
    final fileStorage = _InMemoryImageFileStorage();
    final cubit = LensCubit(
      pickImage: (_) async => XFile.fromData(
        Uint8List.fromList([7, 8, 9]),
        name: 'undo.png',
      ),
      historyStorage: ScanHistoryStorage(imageFileStorage: fileStorage),
      settingsStorage: SettingsStorage(
        secureStore: _FakeSecureStore(),
        isWebOverride: false,
      ),
      geminiService: _mockSuccessGemini(),
      autoLoad: false,
    );
    addTearDown(cubit.close);

    await cubit.pickImage(ImageSource.gallery);
    await Future<void>.delayed(Duration.zero);
    final scanId = cubit.state.activeScanId!;
    final savedPath = cubit.state.capturedImagePath!;
    expect(fileStorage.files.containsKey(savedPath), isTrue);

    final deleted = await cubit.deleteHistoryItem(scanId);
    expect(deleted, isNotNull);
    expect(cubit.state.scanHistory, isEmpty);
    expect(cubit.state.activeScanId, isNull);
    expect(fileStorage.files.containsKey(savedPath), isFalse);

    await cubit.restoreHistoryItem(deleted!.item, index: deleted.index);
    expect(cubit.state.scanHistory.length, 1);
    expect(fileStorage.files.containsKey(savedPath), isTrue);
  });

  test('openHistoryItem restores mode, tab, activeScanId, and reads image from disk', () async {
    final fileStorage = _InMemoryImageFileStorage();
    final path = await fileStorage.saveImage(
      'disk_item',
      Uint8List.fromList([11, 22, 33]),
    );

    final cubit = LensCubit(
      historyStorage: ScanHistoryStorage(imageFileStorage: fileStorage),
      settingsStorage: SettingsStorage(
        secureStore: _FakeSecureStore(),
        isWebOverride: false,
      ),
      autoLoad: false,
    );
    addTearDown(cubit.close);

    final item = ScanHistoryItem(
      id: 'disk_item',
      mode: AnalysisMode.extractData,
      title: 'Invoice.png',
      highlight: 'Total \$99',
      answer: 'Amount: \$99',
      createdAt: DateTime(2026, 2, 1),
      imagePath: path,
      isBookmarked: true,
    );
    await cubit.restoreHistoryItem(item);
    cubit.selectTab(2);

    await cubit.openHistoryItem(item);

    expect(cubit.state.selectedTabIndex, 0);
    expect(cubit.state.selectedMode, AnalysisMode.extractData);
    expect(cubit.state.activeScanId, 'disk_item');
    expect(cubit.state.capturedImageBytes, equals(Uint8List.fromList([11, 22, 33])));
    expect(cubit.buildCurrentInsight().highlight, 'Total \$99');
  });

  test('clearHistory clears activeScanId and removes all disk files', () async {
    final fileStorage = _InMemoryImageFileStorage();
    final cubit = LensCubit(
      pickImage: (_) async => XFile.fromData(
        Uint8List.fromList([1, 2, 3]),
        name: 'sample.png',
      ),
      historyStorage: ScanHistoryStorage(imageFileStorage: fileStorage),
      settingsStorage: SettingsStorage(
        secureStore: _FakeSecureStore(),
        isWebOverride: false,
      ),
      geminiService: _mockSuccessGemini(),
      autoLoad: false,
    );
    addTearDown(cubit.close);

    await cubit.pickImage(ImageSource.camera);
    await Future<void>.delayed(Duration.zero);
    expect(fileStorage.files, isNotEmpty);

    await cubit.clearHistory();
    expect(cubit.state.scanHistory, isEmpty);
    expect(cubit.state.activeScanId, isNull);
    expect(fileStorage.files, isEmpty);
  });

  test('Gemini streaming updates state, handles missing key, and cancels stale requests on mode switch', () async {
    var apiCalls = 0;
    final firstChunkController = StreamController<List<int>>();

    final geminiService = GeminiAiService(
      envApiKeyOverride: 'env-test-key',
      clientFactory: () => MockClient.streaming((_, _) async {
        apiCalls += 1;
        if (apiCalls == 1) {
          return http.StreamedResponse(firstChunkController.stream, 200);
        }
        final sse = 'data: ${jsonEncode({
          'candidates': [
            {
              'content': {
                'parts': [
                  {'text': 'HIGHLIGHT: Second mode result\n\n**Done**'},
                ],
              },
            },
          ],
        })}\n\ndata: [DONE]\n\n';
        return http.StreamedResponse(Stream.value(utf8.encode(sse)), 200);
      }),
    );

    final cubit = LensCubit(
      pickImage: (_) async => XFile.fromData(
        Uint8List.fromList([0x89, 0x50, 0x4E, 0x47]),
        name: 'equation.png',
      ),
      historyStorage: ScanHistoryStorage(
        imageFileStorage: _InMemoryImageFileStorage(),
      ),
      settingsStorage: SettingsStorage(
        secureStore: _FakeSecureStore(),
        isWebOverride: false,
      ),
      geminiService: geminiService,
      autoLoad: false,
    );
    addTearDown(() async {
      await firstChunkController.close();
      await cubit.close();
    });

    await cubit.pickImage(ImageSource.camera);
    expect(cubit.state.isAnalyzing, isTrue);
    // Incomplete streaming response must not be saved to history yet
    expect(cubit.state.scanHistory, isEmpty);

    // Switch mode before first stream finishes -> cancels first, runs second
    await cubit.selectMode(AnalysisMode.extractData);
    expect(cubit.state.isAnalyzing, isFalse);
    expect(cubit.state.streamedHighlight, 'Second mode result');
    expect(cubit.state.scanHistory.length, 1);
    expect(cubit.state.scanHistory.first.answer, '**Done**');
    expect(cubit.state.scanHistory.first.isAiGenerated, isTrue);

    // Switching tabs must NOT trigger extra API calls
    final callsBeforeTabSwitch = apiCalls;
    cubit.selectTab(1);
    cubit.selectTab(0);
    expect(apiCalls, callsBeforeTabSwitch);
  });

  test('Missing API key sets errorMessage and isMissingApiKeyError without mock fallback', () async {
    final cubit = LensCubit(
      pickImage: (_) async => XFile.fromData(
        Uint8List.fromList([0x89, 0x50, 0x4E, 0x47]),
        name: 'nokey.png',
      ),
      historyStorage: ScanHistoryStorage(
        imageFileStorage: _InMemoryImageFileStorage(),
      ),
      settingsStorage: SettingsStorage(
        secureStore: _FakeSecureStore(),
        isWebOverride: false,
      ),
      geminiService: GeminiAiService(envApiKeyOverride: ''),
      autoLoad: false,
    );
    addTearDown(cubit.close);

    await cubit.pickImage(ImageSource.gallery);
    await Future<void>.delayed(Duration.zero);

    expect(cubit.state.isAnalyzing, isFalse);
    expect(cubit.state.isMissingApiKeyError, isTrue);
    expect(cubit.state.errorMessage, contains('Settings'));
    expect(cubit.buildCurrentInsight().isMockPreview, isFalse);
    // Failed analysis must not leave an empty/incomplete scan in history
    expect(cubit.state.scanHistory, isEmpty);
  });

  test('retryAnalysis recovers from failure and persists completed result', () async {
    var attempt = 0;
    final geminiService = GeminiAiService(
      envApiKeyOverride: 'env-key',
      clientFactory: () => MockClient.streaming((_, _) async {
        attempt += 1;
        if (attempt == 1) {
          throw http.ClientException('Temporary offline');
        }
        final sse = 'data: ${jsonEncode({
          'candidates': [
            {
              'content': {
                'parts': [
                  {'text': 'HIGHLIGHT: Retried success\n\n### Steps\n1. Solved'},
                ],
              },
            },
          ],
        })}\n\ndata: [DONE]\n\n';
        return http.StreamedResponse(Stream.value(utf8.encode(sse)), 200);
      }),
    );

    final cubit = LensCubit(
      pickImage: (_) async => XFile.fromData(
        Uint8List.fromList([0x89, 0x50, 0x4E, 0x47]),
        name: 'retry.png',
      ),
      historyStorage: ScanHistoryStorage(
        imageFileStorage: _InMemoryImageFileStorage(),
      ),
      settingsStorage: SettingsStorage(
        secureStore: _FakeSecureStore(),
        isWebOverride: false,
      ),
      geminiService: geminiService,
      autoLoad: false,
    );
    addTearDown(cubit.close);

    await cubit.pickImage(ImageSource.gallery);
    await Future<void>.delayed(Duration.zero);

    expect(cubit.state.isAnalyzing, isFalse);
    expect(cubit.state.errorMessage, isNotNull);
    expect(cubit.state.scanHistory, isEmpty);

    await cubit.retryAnalysis();
    expect(cubit.state.isAnalyzing, isFalse);
    expect(cubit.state.errorMessage, isNull);
    expect(cubit.state.streamedHighlight, 'Retried success');
    expect(cubit.state.scanHistory.length, 1);
    expect(cubit.state.scanHistory.first.isAiGenerated, isTrue);
    expect(cubit.state.scanHistory.first.answer, contains('### Steps'));
  });

  test('clearCapturedImage cancels active analysis and cleans orphan image', () async {
    final fileStorage = _InMemoryImageFileStorage();
    final pendingController = StreamController<List<int>>();

    final cubit = LensCubit(
      pickImage: (_) async => XFile.fromData(
        Uint8List.fromList([0x89, 0x50, 0x4E, 0x47]),
        name: 'cancel.png',
      ),
      historyStorage: ScanHistoryStorage(imageFileStorage: fileStorage),
      settingsStorage: SettingsStorage(
        secureStore: _FakeSecureStore(),
        isWebOverride: false,
      ),
      geminiService: GeminiAiService(
        envApiKeyOverride: 'env-key',
        clientFactory: () => MockClient.streaming(
          (_, _) async => http.StreamedResponse(pendingController.stream, 200),
        ),
      ),
      autoLoad: false,
    );
    addTearDown(() async {
      await pendingController.close();
      await cubit.close();
    });

    await cubit.pickImage(ImageSource.camera);
    expect(cubit.state.isAnalyzing, isTrue);
    expect(fileStorage.files, isNotEmpty);

    await cubit.clearCapturedImage();
    expect(cubit.state.isAnalyzing, isFalse);
    expect(cubit.state.hasActiveImage, isFalse);
    expect(cubit.state.scanHistory, isEmpty);
    expect(fileStorage.files, isEmpty);
  });
}
