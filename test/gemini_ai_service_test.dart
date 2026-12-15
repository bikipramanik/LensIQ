import 'dart:async';
import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

import 'package:lensiq/cubit/lens_state.dart';
import 'package:lensiq/services/gemini_ai_service.dart';

void main() {
  test('detectImageMimeType identifies PNG, JPEG, WebP, and filename fallbacks', () {
    expect(
      GeminiAiService.detectImageMimeType(
        Uint8List.fromList([0x89, 0x50, 0x4E, 0x47, 0x0D]),
      ),
      'image/png',
    );
    expect(
      GeminiAiService.detectImageMimeType(
        Uint8List.fromList([0xFF, 0xD8, 0xFF, 0xE0]),
      ),
      'image/jpeg',
    );
    expect(
      GeminiAiService.detectImageMimeType(
        Uint8List.fromList([
          0x52, 0x49, 0x46, 0x46, 0x00, 0x00, 0x00, 0x00,
          0x57, 0x45, 0x42, 0x50,
        ]),
      ),
      'image/webp',
    );
    expect(
      GeminiAiService.detectImageMimeType(
        Uint8List.fromList([1, 2, 3]),
        fileName: 'photo.heic',
      ),
      'image/heic',
    );
  });

  test('resolveApiKey prioritizes Settings key over --dart-define env key', () {
    final service = GeminiAiService(envApiKeyOverride: 'env-key');
    expect(service.resolveApiKey(settingsApiKey: '  settings-key  '), 'settings-key');
    expect(service.resolveApiKey(settingsApiKey: '   '), 'env-key');

    final noEnvService = GeminiAiService(envApiKeyOverride: '');
    expect(noEnvService.resolveApiKey(settingsApiKey: ''), isEmpty);
  });

  test('streamAnalyzeImage fails with missingApiKey when no key is set', () async {
    final service = GeminiAiService(envApiKeyOverride: '');

    await expectLater(
      service
          .streamAnalyzeImage(
            imageBytes: Uint8List.fromList([0x89, 0x50, 0x4E, 0x47]),
            mode: AnalysisMode.solveAndExplain,
            language: AiLanguage.english,
            outputLength: OutputLength.detailed,
            settingsApiKey: '',
          )
          .toList(),
      throwsA(
        isA<GeminiServiceException>().having(
          (e) => e.kind,
          'kind',
          GeminiErrorKind.missingApiKey,
        ),
      ),
    );
  });

  test('streamAnalyzeImage parses SSE chunks and sends Base64 image + headers', () async {
    String? capturedKeyHeader;
    String? capturedUrl;
    Map<String, dynamic>? capturedBody;

    final service = GeminiAiService(
      envApiKeyOverride: '',
      clientFactory: () => MockClient.streaming((request, bodyStream) async {
        capturedKeyHeader = request.headers['x-goog-api-key'];
        capturedUrl = request.url.toString();
        final bodyText = await bodyStream.bytesToString();
        capturedBody = jsonDecode(bodyText) as Map<String, dynamic>;

        final ssePayload = [
          'data: ${jsonEncode({
            'candidates': [
              {
                'content': {
                  'parts': [
                    {'text': 'HIGHLIGHT: Answer is 42\n\n'},
                  ],
                },
              },
            ],
          })}\n\n',
          'data: ${jsonEncode({
            'candidates': [
              {
                'content': {
                  'parts': [
                    {'text': 'Step 1: Verified.'},
                  ],
                },
              },
            ],
          })}\n\n',
          'data: [DONE]\n\n',
        ].join();

        return http.StreamedResponse(
          Stream.value(utf8.encode(ssePayload)),
          200,
        );
      }),
    );

    final chunks = await service
        .streamAnalyzeImage(
          imageBytes: Uint8List.fromList([0x89, 0x50, 0x4E, 0x47]),
          imageName: 'test.png',
          mode: AnalysisMode.solveAndExplain,
          language: AiLanguage.english,
          outputLength: OutputLength.detailed,
          settingsApiKey: 'my-secret-key',
        )
        .toList();

    expect(chunks.join(), 'HIGHLIGHT: Answer is 42\n\nStep 1: Verified.');
    expect(capturedKeyHeader, 'my-secret-key');
    expect(capturedUrl, contains('gemini-2.5-flash:streamGenerateContent?alt=sse'));
    final parts = (capturedBody!['contents'] as List).first['parts'] as List;
    expect(parts[1]['inlineData']['mimeType'], 'image/png');
    expect(parts[1]['inlineData']['data'], base64Encode([0x89, 0x50, 0x4E, 0x47]));
  });

  test('streamAnalyzeImage maps invalid key, rate limit, malformed, and empty responses', () async {
    GeminiAiService serviceWithStatus(int status, String body) {
      return GeminiAiService(
        envApiKeyOverride: 'env-key',
        clientFactory: () => MockClient.streaming((_, _) async {
          return http.StreamedResponse(Stream.value(utf8.encode(body)), status);
        }),
      );
    }

    await expectLater(
      serviceWithStatus(400, '{"error":{"message":"API key not valid."}}')
          .streamAnalyzeImage(
            imageBytes: Uint8List.fromList([1, 2, 3]),
            mode: AnalysisMode.summarize,
            language: AiLanguage.english,
            outputLength: OutputLength.short,
            settingsApiKey: '',
          )
          .toList(),
      throwsA(
        isA<GeminiServiceException>().having(
          (e) => e.kind,
          'kind',
          GeminiErrorKind.invalidApiKey,
        ),
      ),
    );

    await expectLater(
      serviceWithStatus(429, '{"error":{"status":"RESOURCE_EXHAUSTED"}}')
          .streamAnalyzeImage(
            imageBytes: Uint8List.fromList([1, 2, 3]),
            mode: AnalysisMode.summarize,
            language: AiLanguage.english,
            outputLength: OutputLength.short,
            settingsApiKey: '',
          )
          .toList(),
      throwsA(
        isA<GeminiServiceException>().having(
          (e) => e.kind,
          'kind',
          GeminiErrorKind.rateLimited,
        ),
      ),
    );

    await expectLater(
      serviceWithStatus(200, 'data: {not-valid-json}\n\n')
          .streamAnalyzeImage(
            imageBytes: Uint8List.fromList([1, 2, 3]),
            mode: AnalysisMode.summarize,
            language: AiLanguage.english,
            outputLength: OutputLength.short,
            settingsApiKey: '',
          )
          .toList(),
      throwsA(
        isA<GeminiServiceException>().having(
          (e) => e.kind,
          'kind',
          GeminiErrorKind.malformedResponse,
        ),
      ),
    );

    await expectLater(
      serviceWithStatus(200, 'data: [DONE]\n\n')
          .streamAnalyzeImage(
            imageBytes: Uint8List.fromList([1, 2, 3]),
            mode: AnalysisMode.summarize,
            language: AiLanguage.english,
            outputLength: OutputLength.short,
            settingsApiKey: '',
          )
          .toList(),
      throwsA(
        isA<GeminiServiceException>().having(
          (e) => e.kind,
          'kind',
          GeminiErrorKind.emptyResponse,
        ),
      ),
    );
  });

  test('streamAnalyzeImage maps network ClientException and TimeoutException', () async {
    final networkErrorService = GeminiAiService(
      envApiKeyOverride: 'env-key',
      clientFactory: () => MockClient.streaming((_, _) async {
        throw http.ClientException('Connection failed');
      }),
    );

    await expectLater(
      networkErrorService
          .streamAnalyzeImage(
            imageBytes: Uint8List.fromList([1, 2, 3]),
            mode: AnalysisMode.solveAndExplain,
            language: AiLanguage.english,
            outputLength: OutputLength.detailed,
            settingsApiKey: '',
          )
          .toList(),
      throwsA(
        isA<GeminiServiceException>().having(
          (e) => e.kind,
          'kind',
          GeminiErrorKind.network,
        ),
      ),
    );

    final timeoutService = GeminiAiService(
      envApiKeyOverride: 'env-key',
      clientFactory: () => MockClient.streaming((_, _) async {
        throw TimeoutException('Timed out');
      }),
    );

    await expectLater(
      timeoutService
          .streamAnalyzeImage(
            imageBytes: Uint8List.fromList([1, 2, 3]),
            mode: AnalysisMode.solveAndExplain,
            language: AiLanguage.english,
            outputLength: OutputLength.detailed,
            settingsApiKey: '',
          )
          .toList(),
      throwsA(
        isA<GeminiServiceException>().having(
          (e) => e.kind,
          'kind',
          GeminiErrorKind.network,
        ),
      ),
    );
  });
}
