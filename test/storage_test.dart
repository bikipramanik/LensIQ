import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:lensiq/cubit/lens_state.dart';
import 'package:lensiq/models/scan_history_item.dart';
import 'package:lensiq/services/image_file_storage_io.dart';
import 'package:lensiq/services/scan_history_storage.dart';
import 'package:lensiq/services/settings_storage.dart';

class _FakeSecureStore extends SecureKeyValueStore {
  final Map<String, String> data = {};

  @override
  Future<void> delete(String key) async => data.remove(key);

  @override
  Future<String?> read(String key) async => data[key];

  @override
  Future<void> write(String key, String value) async => data[key] = value;
}

void main() {
  late Directory tempDir;

  setUp(() {
    SharedPreferences.setMockInitialValues({});
    tempDir = Directory.systemTemp.createTempSync('lensiq_storage_test_');
  });

  tearDown(() async {
    if (await tempDir.exists()) {
      await tempDir.delete(recursive: true);
    }
  });

  test('ScanHistoryItem handles malformed Base64 gracefully', () {
    final item = ScanHistoryItem.fromJson({
      'id': 'bad_1',
      'mode': 'summarize',
      'title': 'Corrupt Image Scan',
      'answer': 'Summary text',
      'createdAt': '2026-01-01T00:00:00.000',
      'imageBase64': '!!!not-valid-base64!!!',
      'isBookmarked': true,
    });

    expect(item.id, 'bad_1');
    expect(item.mode, AnalysisMode.summarize);
    expect(item.imageBytes, isNull);
    expect(item.isBookmarked, isTrue);
  });

  test('IoImageFileStorage saves, reads, deletes, and clears scan files', () async {
    final storage = IoImageFileStorage(
      directoryPathProvider: () async => tempDir.path,
    );

    final bytes = Uint8List.fromList([1, 2, 3, 4, 5]);
    final path = await storage.saveImage(
      'scan_1',
      bytes,
      preferredName: 'notes.png',
    );
    expect(path, isNotNull);
    expect(await storage.readImage(path!), equals(bytes));

    await storage.deleteImage(path);
    expect(await storage.readImage(path), isNull);

    final p2 = await storage.saveImage('scan_2', bytes);
    expect(p2, isNotNull);
    await storage.clearAll();
    expect(await storage.readImage(p2!), isNull);
  });

  test('ScanHistoryStorage stores metadata without Base64 and never drops bookmarks', () async {
    final fileStorage = IoImageFileStorage(
      directoryPathProvider: () async => tempDir.path,
    );
    final historyStorage = ScanHistoryStorage(imageFileStorage: fileStorage);

    final items = <ScanHistoryItem>[];
    for (var i = 0; i < 35; i++) {
      final isBookmarked = i == 34; // Oldest item is bookmarked!
      final path = await fileStorage.saveImage(
        'id_$i',
        Uint8List.fromList([i, i + 1]),
      );
      items.add(
        ScanHistoryItem(
          id: 'id_$i',
          mode: AnalysisMode.solveAndExplain,
          title: 'Scan $i',
          answer: 'Answer $i',
          createdAt: DateTime(2026, 1, 1).subtract(Duration(minutes: i)),
          imagePath: path,
          isBookmarked: isBookmarked,
        ),
      );
    }

    final retained = await historyStorage.saveHistory(items);
    // 30 unbookmarked + 1 bookmarked = 31 retained
    expect(retained.length, 31);
    expect(retained.any((item) => item.id == 'id_34'), isTrue);

    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getStringList('lensiq_scan_history_v1')!;
    expect(raw.any((entry) => entry.contains('imageBase64')), isFalse);
  });

  test('ScanHistoryStorage migrates legacy imageBase64 items to local files', () async {
    final legacyBytes = Uint8List.fromList([42, 43, 44]);
    SharedPreferences.setMockInitialValues({
      'lensiq_scan_history_v1': [
        jsonEncode({
          'id': 'legacy_1',
          'mode': 'extractData',
          'title': 'LegacyScan.jpg',
          'answer': 'Legacy answer',
          'createdAt': '2026-01-02T10:00:00.000',
          'imageBase64': base64Encode(legacyBytes),
          'isBookmarked': true,
        }),
      ],
    });

    final fileStorage = IoImageFileStorage(
      directoryPathProvider: () async => tempDir.path,
    );
    final historyStorage = ScanHistoryStorage(imageFileStorage: fileStorage);

    final loaded = await historyStorage.loadHistory();
    expect(loaded.length, 1);
    expect(loaded.first.imagePath, isNotNull);
    expect(loaded.first.imageBytes, isNull);
    expect(await fileStorage.readImage(loaded.first.imagePath!), equals(legacyBytes));

    // Verify SharedPreferences was scrubbed of inline Base64 after migration
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getStringList('lensiq_scan_history_v1')!;
    expect(raw.first.contains('imageBase64'), isFalse);
  });

  test('SettingsStorage protects API key in secure store and scrubs legacy plaintext key', () async {
    SharedPreferences.setMockInitialValues({
      'lensiq_api_key_v1': 'legacy-secret-key',
      'lensiq_ai_language_v1': 'bengali',
      'lensiq_output_length_v1': 'short',
    });

    final secureStore = _FakeSecureStore();
    final storage = SettingsStorage(
      secureStore: secureStore,
      isWebOverride: false,
      envApiKeyOverride: '',
    );

    final settings = await storage.loadSettings();
    expect(settings.apiKey, 'legacy-secret-key');
    expect(settings.aiLanguage, AiLanguage.bengali);
    expect(settings.outputLength, OutputLength.short);
    expect(secureStore.data['lensiq_secure_api_key_v1'], 'legacy-secret-key');

    final prefs = await SharedPreferences.getInstance();
    expect(prefs.containsKey('lensiq_api_key_v1'), isFalse);

    // On Web, API keys must not persist in SharedPreferences
    SharedPreferences.setMockInitialValues({
      'lensiq_api_key_v1': 'web-legacy-key',
    });
    final webStorage = SettingsStorage(
      secureStore: secureStore,
      isWebOverride: true,
      envApiKeyOverride: '',
    );
    final webSettings = await webStorage.loadSettings();
    expect(webSettings.apiKey, isEmpty);
    await webStorage.saveApiKey('session-only-key');
    final prefsAfterWebSave = await SharedPreferences.getInstance();
    expect(prefsAfterWebSave.containsKey('lensiq_api_key_v1'), isFalse);
  });
}
