import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:image_picker/image_picker.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:lensiq/cubit/lens_cubit.dart';
import 'package:lensiq/cubit/lens_state.dart';
import 'package:lensiq/main.dart';
import 'package:lensiq/models/scan_history_item.dart';
import 'package:lensiq/screens/lens_home_screen.dart';
import 'package:lensiq/screens/splash_screen.dart';
import 'package:lensiq/services/gemini_ai_service.dart';
import 'package:lensiq/services/image_file_storage_web.dart';
import 'package:lensiq/services/scan_history_storage.dart';
import 'package:lensiq/services/settings_storage.dart';
import 'package:lensiq/tabs/recent_scans_tab.dart';
import 'package:lensiq/tabs/saved_insights_tab.dart';
import 'package:lensiq/tabs/settings_tab.dart';

final Uint8List _valid1x1Png = Uint8List.fromList([
  0x89, 0x50, 0x4e, 0x47, 0x0d, 0x0a, 0x1a, 0x0a,
  0x00, 0x00, 0x00, 0x0d, 0x49, 0x48, 0x44, 0x52,
  0x00, 0x00, 0x00, 0x01, 0x00, 0x00, 0x00, 0x01,
  0x08, 0x06, 0x00, 0x00, 0x00, 0x1f, 0x15, 0xc4,
  0x89, 0x00, 0x00, 0x00, 0x0d, 0x49, 0x44, 0x41,
  0x54, 0x78, 0x9c, 0x63, 0x60, 0x60, 0x60, 0x60,
  0x00, 0x00, 0x00, 0x05, 0x00, 0x01, 0xa5, 0xf6,
  0x45, 0x40, 0x00, 0x00, 0x00, 0x00, 0x49, 0x45,
  0x4e, 0x44, 0xae, 0x42, 0x60, 0x82,
]);

class _MemorySecureStore extends SecureKeyValueStore {
  final Map<String, String> _data = {};

  @override
  Future<void> delete(String key) async => _data.remove(key);

  @override
  Future<String?> read(String key) async => _data[key];

  @override
  Future<void> write(String key, String value) async => _data[key] = value;
}

LensCubit _createTestCubit({
  PickImageCallback? pickImage,
  GeminiAiService? geminiService,
}) {
  return LensCubit(
    pickImage: pickImage,
    historyStorage: ScanHistoryStorage(
      imageFileStorage: const WebImageFileStorage(),
    ),
    settingsStorage: SettingsStorage(
      secureStore: _MemorySecureStore(),
      isWebOverride: false,
      envApiKeyOverride: '',
    ),
    geminiService: geminiService ??
        GeminiAiService(
          envApiKeyOverride: 'test-gemini-key',
          clientFactory: () => MockClient.streaming((_, _) async {
            final sse = 'data: ${jsonEncode({
              'candidates': [
                {
                  'content': {
                    'parts': [
                      {'text': 'HIGHLIGHT: Receipt analyzed\n\n- Total: **\$12.00**'},
                    ],
                  },
                },
              ],
            })}\n\ndata: [DONE]\n\n';
            return http.StreamedResponse(Stream.value(utf8.encode(sse)), 200);
          }),
        ),
    autoLoad: false,
  );
}

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  testWidgets('SplashScreen renders and allows tapping to skip to LensHomeScreen', (
    WidgetTester tester,
  ) async {
    final cubit = _createTestCubit();
    addTearDown(cubit.close);

    await tester.pumpWidget(LensIQApp(cubit: cubit));
    await tester.pump(const Duration(milliseconds: 250));

    expect(find.byType(SplashScreen), findsOneWidget);
    expect(find.text('LensIQ'), findsOneWidget);
    expect(find.text('VISUAL AI ASSISTANT'), findsOneWidget);
    expect(find.text('Tap anywhere to skip'), findsOneWidget);

    await tester.tap(find.byType(SplashScreen));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 600));

    expect(find.byType(LensHomeScreen), findsOneWidget);
  });

  testWidgets('SplashScreen auto-navigates to LensHomeScreen after timer', (
    WidgetTester tester,
  ) async {
    final cubit = _createTestCubit();
    addTearDown(cubit.close);

    await tester.pumpWidget(LensIQApp(cubit: cubit));
    await tester.pump(const Duration(milliseconds: 2300));
    await tester.pump(const Duration(milliseconds: 600));

    expect(find.byType(LensHomeScreen), findsOneWidget);
  });

  testWidgets('LensHomeScreen renders core sections, labels, and switches modes', (
    WidgetTester tester,
  ) async {
    final cubit = _createTestCubit();
    addTearDown(cubit.close);

    await tester.pumpWidget(
      LensIQApp(cubit: cubit, home: const LensHomeScreen()),
    );
    await tester.pumpAndSettle();

    expect(find.text('LensIQ'), findsOneWidget);
    expect(find.text('Solve & Explain'), findsWidgets);
    expect(find.text('Summarize'), findsOneWidget);
    expect(find.text('Extract Data'), findsOneWidget);
    expect(find.text('Ask Anything'), findsOneWidget);
    expect(find.text('Sample Demo'), findsOneWidget);
    expect(find.text('✦ AI Insight'), findsOneWidget);
    expect(find.text('Demo'), findsOneWidget);
    expect(find.text('Snap Photo'), findsOneWidget);
    expect(find.text('Upload'), findsOneWidget);
    expect(find.text('Lens'), findsOneWidget);
    expect(find.text('History'), findsOneWidget);
    expect(find.text('Saved'), findsOneWidget);
    expect(find.text('Settings'), findsOneWidget);

    await tester.tap(find.text('Summarize'));
    await tester.pumpAndSettle();

    expect(
      find.text('Definite Integral & Area Under a Parabolic Curve'),
      findsOneWidget,
    );
  });

  testWidgets('Picking image updates badge to Captured and displays filename', (
    WidgetTester tester,
  ) async {
    final cubit = _createTestCubit(
      pickImage: (_) async => XFile.fromData(
        _valid1x1Png,
        name: 'receipt_scan.png',
      ),
    );
    addTearDown(cubit.close);

    await tester.pumpWidget(
      LensIQApp(cubit: cubit, home: const LensHomeScreen()),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.text('Upload'));
    await tester.pumpAndSettle();

    expect(find.text('Captured'), findsOneWidget);
    expect(find.text('receipt_scan.png'), findsOneWidget);
    expect(find.text('Gemini AI'), findsOneWidget);
    expect(find.text('Receipt analyzed'), findsOneWidget);
    expect(cubit.state.scanHistory.length, 1);
  });

  testWidgets('Missing API key shows error with Open Settings and Retry actions', (
    WidgetTester tester,
  ) async {
    final cubit = _createTestCubit(
      pickImage: (_) async => XFile.fromData(
        _valid1x1Png,
        name: 'no_key.png',
      ),
      geminiService: GeminiAiService(envApiKeyOverride: ''),
    );
    addTearDown(cubit.close);

    await tester.pumpWidget(
      LensIQApp(cubit: cubit, home: const LensHomeScreen()),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.text('Upload'));
    await tester.pumpAndSettle();

    expect(find.text('Open Settings'), findsOneWidget);
    expect(find.text('Retry'), findsOneWidget);

    await tester.tap(find.text('Open Settings'));
    await tester.pumpAndSettle();
    expect(cubit.state.selectedTabIndex, 3);
  });

  testWidgets('Copy Solution copies formatted text to clipboard', (
    WidgetTester tester,
  ) async {
    String? copiedClipboardText;
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(SystemChannels.platform, (call) async {
      if (call.method == 'Clipboard.setData') {
        final args = call.arguments as Map<dynamic, dynamic>;
        copiedClipboardText = args['text'] as String?;
      }
      return null;
    });
    addTearDown(() {
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(SystemChannels.platform, null);
    });

    final cubit = _createTestCubit();
    addTearDown(cubit.close);

    await tester.pumpWidget(
      LensIQApp(cubit: cubit, home: const LensHomeScreen()),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.text('Copy Solution'));
    await tester.pumpAndSettle();

    expect(copiedClipboardText, contains('∫₀² (3x² + 2x) dx'));
    expect(find.text('Copied to clipboard'), findsOneWidget);
  });

  testWidgets(
    'Recent Scans supports search, undo delete, Clear All confirmation, and Open in Lens',
    (WidgetTester tester) async {
      final cubit = _createTestCubit();
      addTearDown(cubit.close);

      await cubit.restoreHistoryItem(
        ScanHistoryItem(
          id: 'item_1',
          mode: AnalysisMode.extractData,
          title: 'Coffee_Receipt.png',
          highlight: 'Total: \$18.50',
          answer: 'Latte: \$5.50\nCroissant: \$4.00',
          createdAt: DateTime.now(),
          imageBytes: _valid1x1Png,
        ),
      );
      await cubit.restoreHistoryItem(
        ScanHistoryItem(
          id: 'item_2',
          mode: AnalysisMode.summarize,
          title: 'Physics_Notes.png',
          highlight: 'Newton Second Law Summary',
          answer: 'F = ma relates force, mass, and acceleration.',
          createdAt: DateTime.now(),
          imageBytes: _valid1x1Png,
        ),
      );

      await tester.pumpWidget(
        LensIQApp(cubit: cubit, home: const LensHomeScreen()),
      );
      await tester.pumpAndSettle();

      // Switch to History tab
      await tester.tap(find.text('History'));
      await tester.pumpAndSettle();

      expect(find.text('Recent Scans'), findsOneWidget);
      expect(find.text('Coffee_Receipt.png'), findsOneWidget);
      expect(find.text('Physics_Notes.png'), findsOneWidget);

      // Search filters items
      await tester.enterText(
        find.descendant(
          of: find.byType(RecentScansTab),
          matching: find.byType(TextField),
        ),
        'Coffee',
      );
      await tester.pumpAndSettle();

      expect(find.text('Coffee_Receipt.png'), findsOneWidget);
      expect(find.text('Physics_Notes.png'), findsNothing);

      // Clear search
      await tester.tap(find.byTooltip('Clear search'));
      await tester.pumpAndSettle();
      expect(find.text('Physics_Notes.png'), findsOneWidget);

      // Delete first item and undo
      await tester.tap(find.byTooltip('Delete scan').first);
      await tester.pumpAndSettle();
      expect(cubit.state.scanHistory.length, 1);
      expect(find.text('Undo'), findsOneWidget);

      await tester.tap(find.text('Undo'));
      await tester.pumpAndSettle();
      expect(cubit.state.scanHistory.length, 2);

      // Open Coffee_Receipt.png in detail sheet -> Open in Lens
      await tester.tap(find.text('Coffee_Receipt.png'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Open in Lens'));
      await tester.pumpAndSettle();

      expect(find.text('Total: \$18.50'), findsOneWidget);
      expect(find.text('Coffee_Receipt.png'), findsOneWidget);

      // Go back to History and test Clear All confirmation dialog
      await tester.tap(find.text('History'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Clear All'));
      await tester.pumpAndSettle();

      expect(find.text('Clear Scan History?'), findsOneWidget);
      await tester.tap(find.text('Cancel'));
      await tester.pumpAndSettle();
      expect(cubit.state.scanHistory.length, 2);

      await tester.tap(find.text('Clear All'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Clear'));
      await tester.pumpAndSettle();
      expect(cubit.state.scanHistory, isEmpty);
      expect(find.text('No Recent Scans Yet'), findsOneWidget);
    },
  );

  testWidgets(
    'Saved Insights filters by mode, Settings persists API key, and tab state + back navigation work',
    (WidgetTester tester) async {
      final cubit = _createTestCubit();
      addTearDown(cubit.close);

      await cubit.restoreHistoryItem(
        ScanHistoryItem(
          id: 'saved_1',
          mode: AnalysisMode.summarize,
          title: 'Bio_Chapter.png',
          highlight: 'Cell Mitosis Summary',
          answer: 'Prophase, metaphase, anaphase, telophase.',
          createdAt: DateTime.now(),
          isBookmarked: true,
        ),
      );

      await tester.pumpWidget(
        LensIQApp(cubit: cubit, home: const LensHomeScreen()),
      );
      await tester.pumpAndSettle();

      // Switch to Saved tab and check filtering
      await tester.tap(find.text('Saved'));
      await tester.pumpAndSettle();
      expect(find.text('Saved Insights'), findsOneWidget);
      expect(find.text('Bio_Chapter.png'), findsOneWidget);

      await tester.tap(
        find.descendant(
          of: find.byType(SavedInsightsTab),
          matching: find.text('Extract Data'),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text('No Matches in This Mode'), findsOneWidget);

      // Switch to Settings, type API key, switch away and back -> IndexedStack preserves it
      await tester.tap(find.text('Settings'));
      await tester.pumpAndSettle();
      await tester.enterText(
        find.descendant(
          of: find.byType(SettingsTab),
          matching: find.byType(TextField),
        ),
        'test-gemini-key',
      );
      await tester.pumpAndSettle();
      expect(find.text('Unsaved'), findsOneWidget);

      await tester.tap(find.text('Lens'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Settings'));
      await tester.pumpAndSettle();
      expect(find.text('Unsaved'), findsOneWidget);

      await tester.tap(find.text('Save'));
      await tester.pumpAndSettle();
      expect(cubit.state.apiKey, 'test-gemini-key');

      // System back route from Settings returns to Lens tab (index 0)
      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();
      expect(cubit.state.selectedTabIndex, 0);
      expect(find.text('Snap Photo'), findsOneWidget);
    },
  );
}
