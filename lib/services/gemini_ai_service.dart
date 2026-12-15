import 'dart:async';
import 'dart:convert';
import 'dart:typed_data';

import 'package:http/http.dart' as http;

import '../cubit/lens_state.dart';
import 'gemini_prompt_builder.dart';
import 'settings_storage.dart';

/// Typed failure categories for [GeminiAiService].
enum GeminiErrorKind {
  missingApiKey,
  invalidApiKey,
  rateLimited,
  network,
  modelUnavailable,
  blockedContent,
  emptyResponse,
  malformedResponse,
  serverError,
  cancelled,
}

/// Structured exception thrown by [GeminiAiService] so the UI can guide the user
/// clearly without silently falling back to mock AI results.
class GeminiServiceException implements Exception {
  const GeminiServiceException({
    required this.kind,
    required this.message,
    this.statusCode,
  });

  final GeminiErrorKind kind;
  final String message;
  final int? statusCode;

  @override
  String toString() => 'GeminiServiceException($kind, $statusCode): $message';
}

/// Cooperative cancellation token for aborting an in-flight Gemini request.
class GeminiCancelToken {
  bool _isCancelled = false;
  void Function()? _onCancel;

  bool get isCancelled => _isCancelled;

  void attach(void Function() onCancel) {
    _onCancel = onCancel;
    if (_isCancelled) {
      _onCancel?.call();
    }
  }

  void cancel() {
    if (_isCancelled) return;
    _isCancelled = true;
    _onCancel?.call();
  }
}

/// Direct Google Gemini REST API client supporting Base64 multimodal image
/// input, MIME detection, SSE streaming, cancellation, and error mapping.
class GeminiAiService {
  GeminiAiService({
    this.model = defaultModel,
    GeminiPromptBuilder? promptBuilder,
    http.Client Function()? clientFactory,
    this.requestTimeout = const Duration(seconds: 45),
    String? envApiKeyOverride,
  })  : _promptBuilder = promptBuilder ?? const GeminiPromptBuilder(),
        _clientFactory = clientFactory ?? http.Client.new,
        _envApiKeyOverride = envApiKeyOverride;

  static const String defaultModel = 'gemini-2.5-flash';
  static const String _baseUrl =
      'https://generativelanguage.googleapis.com/v1beta';

  final String model;
  final GeminiPromptBuilder _promptBuilder;
  final http.Client Function() _clientFactory;
  final Duration requestTimeout;
  final String? _envApiKeyOverride;

  /// Resolves API key priority:
  /// 1. Key entered in Settings
  /// 2. Key passed via `--dart-define=GEMINI_API_KEY=...`
  String resolveApiKey({required String settingsApiKey}) {
    final fromSettings = settingsApiKey.trim();
    if (fromSettings.isNotEmpty) {
      return fromSettings;
    }
    final fromEnv = (_envApiKeyOverride ?? kEnvGeminiApiKey).trim();
    return fromEnv;
  }

  /// Detects the image MIME type from magic bytes first, then filename fallback.
  static String detectImageMimeType(
    Uint8List bytes, {
    String? fileName,
  }) {
    if (bytes.length >= 4 &&
        bytes[0] == 0x89 &&
        bytes[1] == 0x50 &&
        bytes[2] == 0x4E &&
        bytes[3] == 0x47) {
      return 'image/png';
    }
    if (bytes.length >= 3 &&
        bytes[0] == 0xFF &&
        bytes[1] == 0xD8 &&
        bytes[2] == 0xFF) {
      return 'image/jpeg';
    }
    if (bytes.length >= 12 &&
        bytes[0] == 0x52 &&
        bytes[1] == 0x49 &&
        bytes[2] == 0x46 &&
        bytes[3] == 0x46 &&
        bytes[8] == 0x57 &&
        bytes[9] == 0x45 &&
        bytes[10] == 0x42 &&
        bytes[11] == 0x50) {
      return 'image/webp';
    }
    if (bytes.length >= 6 &&
        bytes[0] == 0x47 &&
        bytes[1] == 0x49 &&
        bytes[2] == 0x46) {
      return 'image/gif';
    }
    if (bytes.length >= 12 &&
        bytes[4] == 0x66 &&
        bytes[5] == 0x74 &&
        bytes[6] == 0x79 &&
        bytes[7] == 0x70) {
      final brand = String.fromCharCodes(bytes.sublist(8, 12)).toLowerCase();
      if (brand.startsWith('heic') ||
          brand.startsWith('heix') ||
          brand.startsWith('mif1')) {
        return 'image/heic';
      }
    }

    final lower = fileName?.toLowerCase() ?? '';
    if (lower.endsWith('.png')) return 'image/png';
    if (lower.endsWith('.webp')) return 'image/webp';
    if (lower.endsWith('.gif')) return 'image/gif';
    if (lower.endsWith('.heic') || lower.endsWith('.heif')) return 'image/heic';
    return 'image/jpeg';
  }

  /// Verifies that the configured [model] is available for the active key.
  Future<bool> verifyModelAvailability({
    required String settingsApiKey,
  }) async {
    final apiKey = resolveApiKey(settingsApiKey: settingsApiKey);
    if (apiKey.isEmpty) {
      throw const GeminiServiceException(
        kind: GeminiErrorKind.missingApiKey,
        message: 'No Gemini API key configured. Open Settings to add your key.',
      );
    }

    final client = _clientFactory();
    try {
      final uri = Uri.parse('$_baseUrl/models/$model');
      final response = await client.get(
        uri,
        headers: {'x-goog-api-key': apiKey},
      ).timeout(requestTimeout);

      if (response.statusCode == 200) {
        return true;
      }
      throw _mapHttpError(response.statusCode, response.body);
    } on GeminiServiceException {
      rethrow;
    } on TimeoutException {
      throw const GeminiServiceException(
        kind: GeminiErrorKind.network,
        message: 'Connection timed out while checking Gemini model availability.',
      );
    } on http.ClientException catch (e) {
      throw GeminiServiceException(
        kind: GeminiErrorKind.network,
        message: 'Network error while connecting to Gemini: ${e.message}',
      );
    } catch (e) {
      if (_isNetworkError(e)) {
        throw const GeminiServiceException(
          kind: GeminiErrorKind.network,
          message: 'No internet connection. Please check your network and retry.',
        );
      }
      rethrow;
    } finally {
      client.close();
    }
  }

  /// Streams Markdown text deltas from Gemini for the given [imageBytes].
  Stream<String> streamAnalyzeImage({
    required Uint8List imageBytes,
    String? imageName,
    required AnalysisMode mode,
    required AiLanguage language,
    required OutputLength outputLength,
    required String settingsApiKey,
    String customPrompt = '',
    GeminiCancelToken? cancelToken,
  }) {
    final controller = StreamController<String>();
    http.Client? activeClient;
    StreamSubscription<String>? lineSub;
    var closed = false;

    void safeCloseClient() {
      activeClient?.close();
      activeClient = null;
    }

    Future<void> closeController() async {
      if (closed) return;
      closed = true;
      await lineSub?.cancel();
      safeCloseClient();
      if (!controller.isClosed) {
        await controller.close();
      }
    }

    cancelToken?.attach(() {
      if (!closed && !controller.isClosed) {
        controller.addError(
          const GeminiServiceException(
            kind: GeminiErrorKind.cancelled,
            message: 'Analysis cancelled.',
          ),
        );
      }
      closeController();
    });

    controller.onCancel = () async {
      await closeController();
    };

    () async {
      try {
        if (cancelToken?.isCancelled ?? false) {
          throw const GeminiServiceException(
            kind: GeminiErrorKind.cancelled,
            message: 'Analysis cancelled.',
          );
        }

        if (imageBytes.isEmpty) {
          throw const GeminiServiceException(
            kind: GeminiErrorKind.emptyResponse,
            message: 'No image data available to analyze.',
          );
        }

        final apiKey = resolveApiKey(settingsApiKey: settingsApiKey);
        if (apiKey.isEmpty) {
          throw const GeminiServiceException(
            kind: GeminiErrorKind.missingApiKey,
            message:
                'Gemini API key is missing. Add your key in Settings to run AI analysis.',
          );
        }

        final promptSpec = _promptBuilder.build(
          mode: mode,
          language: language,
          outputLength: outputLength,
          customPrompt: customPrompt,
        );
        final mimeType = detectImageMimeType(imageBytes, fileName: imageName);
        final uri = Uri.parse(
          '$_baseUrl/models/$model:streamGenerateContent?alt=sse',
        );

        final request = http.Request('POST', uri)
          ..headers['Content-Type'] = 'application/json'
          ..headers['Accept'] = 'text/event-stream'
          ..headers['x-goog-api-key'] = apiKey
          ..body = jsonEncode({
            'systemInstruction': {
              'parts': [
                {'text': promptSpec.systemInstruction},
              ],
            },
            'contents': [
              {
                'role': 'user',
                'parts': [
                  {'text': promptSpec.userPrompt},
                  {
                    'inlineData': {
                      'mimeType': mimeType,
                      'data': base64Encode(imageBytes),
                    },
                  },
                ],
              },
            ],
          });

        final client = _clientFactory();
        activeClient = client;

        final response = await client.send(request).timeout(requestTimeout);

        if (cancelToken?.isCancelled ?? false) {
          return;
        }

        if (response.statusCode != 200) {
          final errorBody = await response.stream.bytesToString();
          throw _mapHttpError(response.statusCode, errorBody);
        }

        var emittedAnyText = false;
        final dataBuffer = StringBuffer();

        void processBufferedEvent() {
          final rawData = dataBuffer.toString().trim();
          dataBuffer.clear();
          if (rawData.isEmpty || rawData == '[DONE]') {
            return;
          }

          final chunkText = _extractTextFromSseJson(rawData);
          if (chunkText.isNotEmpty && !closed && !controller.isClosed) {
            emittedAnyText = true;
            controller.add(chunkText);
          }
        }

        final lineStream =
            response.stream.transform(utf8.decoder).transform(const LineSplitter());

        final done = Completer<void>();
        lineSub = lineStream.listen(
          (line) {
            if (closed || (cancelToken?.isCancelled ?? false)) return;
            if (line.isEmpty) {
              processBufferedEvent();
              return;
            }
            if (line.startsWith('data:')) {
              final payload = line.substring(5).trimLeft();
              if (dataBuffer.isNotEmpty) {
                dataBuffer.writeln();
              }
              dataBuffer.write(payload);
            }
          },
          onError: (Object error, StackTrace stackTrace) {
            if (!done.isCompleted) {
              done.completeError(error, stackTrace);
            }
          },
          onDone: () {
            if (!done.isCompleted) {
              processBufferedEvent();
              done.complete();
            }
          },
          cancelOnError: true,
        );

        await done.future;

        if (!emittedAnyText && !closed && !(cancelToken?.isCancelled ?? false)) {
          throw const GeminiServiceException(
            kind: GeminiErrorKind.emptyResponse,
            message: 'Gemini returned an empty response. Please try again.',
          );
        }
      } on GeminiServiceException catch (e) {
        if (!closed && !controller.isClosed) {
          controller.addError(e);
        }
      } on TimeoutException {
        if (!closed && !controller.isClosed) {
          controller.addError(
            const GeminiServiceException(
              kind: GeminiErrorKind.network,
              message:
                  'Request timed out. Please check your connection and try again.',
            ),
          );
        }
      } on http.ClientException catch (e) {
        if (!closed && !controller.isClosed && !(cancelToken?.isCancelled ?? false)) {
          controller.addError(
            GeminiServiceException(
              kind: GeminiErrorKind.network,
              message: 'Unable to reach Gemini API: ${e.message}',
            ),
          );
        }
      } catch (e) {
        if (!closed && !controller.isClosed && !(cancelToken?.isCancelled ?? false)) {
          controller.addError(
            _isNetworkError(e)
                ? const GeminiServiceException(
                    kind: GeminiErrorKind.network,
                    message:
                        'No internet connection. Please check your network and retry.',
                  )
                : GeminiServiceException(
                    kind: GeminiErrorKind.serverError,
                    message: 'Unexpected Gemini error: $e',
                  ),
          );
        }
      } finally {
        await closeController();
      }
    }();

    return controller.stream;
  }

  String _extractTextFromSseJson(String rawJson) {
    final Object? decoded;
    try {
      decoded = jsonDecode(rawJson);
    } catch (_) {
      throw const GeminiServiceException(
        kind: GeminiErrorKind.malformedResponse,
        message: 'Received malformed streaming data from Gemini.',
      );
    }

    if (decoded is! Map<String, dynamic>) {
      throw const GeminiServiceException(
        kind: GeminiErrorKind.malformedResponse,
        message: 'Unexpected response format from Gemini.',
      );
    }

    if (decoded['error'] is Map<String, dynamic>) {
      final err = decoded['error'] as Map<String, dynamic>;
      final code = err['code'] as int? ?? 500;
      throw _mapHttpError(code, rawJson);
    }

    final promptFeedback = decoded['promptFeedback'];
    if (promptFeedback is Map<String, dynamic> &&
        promptFeedback['blockReason'] != null) {
      throw GeminiServiceException(
        kind: GeminiErrorKind.blockedContent,
        message:
            'Gemini could not process this image (${promptFeedback['blockReason']}).',
      );
    }

    final candidates = decoded['candidates'];
    if (candidates is! List || candidates.isEmpty) {
      return '';
    }

    final first = candidates.first;
    if (first is! Map<String, dynamic>) {
      return '';
    }

    final content = first['content'];
    if (content is Map<String, dynamic> && content['parts'] is List) {
      final buffer = StringBuffer();
      for (final part in content['parts'] as List) {
        if (part is Map<String, dynamic> && part['text'] is String) {
          buffer.write(part['text'] as String);
        }
      }
      return buffer.toString();
    }

    final finishReason = first['finishReason'] as String?;
    if (finishReason == 'SAFETY' || finishReason == 'RECITATION') {
      throw GeminiServiceException(
        kind: GeminiErrorKind.blockedContent,
        message: 'Response was stopped by Gemini safety filters ($finishReason).',
      );
    }

    return '';
  }

  GeminiServiceException _mapHttpError(int statusCode, String body) {
    String? apiMessage;
    String? apiStatus;
    try {
      final decoded = jsonDecode(body);
      if (decoded is Map<String, dynamic> &&
          decoded['error'] is Map<String, dynamic>) {
        final err = decoded['error'] as Map<String, dynamic>;
        apiMessage = err['message'] as String?;
        apiStatus = err['status'] as String?;
      }
    } catch (_) {
      // Fall back to status-code mapping below.
    }

    final lowerMsg = (apiMessage ?? body).toLowerCase();
    if (statusCode == 401 ||
        statusCode == 403 ||
        apiStatus == 'PERMISSION_DENIED' ||
        apiStatus == 'UNAUTHENTICATED' ||
        lowerMsg.contains('api key not valid') ||
        lowerMsg.contains('api_key_invalid')) {
      return GeminiServiceException(
        kind: GeminiErrorKind.invalidApiKey,
        statusCode: statusCode,
        message:
            'Invalid Gemini API key. Please check your key in Settings.',
      );
    }

    if (statusCode == 429 || apiStatus == 'RESOURCE_EXHAUSTED') {
      return GeminiServiceException(
        kind: GeminiErrorKind.rateLimited,
        statusCode: statusCode,
        message:
            'Gemini quota or rate limit exceeded. Please wait a moment and retry.',
      );
    }

    if (statusCode == 404 || apiStatus == 'NOT_FOUND') {
      return GeminiServiceException(
        kind: GeminiErrorKind.modelUnavailable,
        statusCode: statusCode,
        message:
            'Gemini model "$model" is unavailable for this API key.',
      );
    }

    return GeminiServiceException(
      kind: GeminiErrorKind.serverError,
      statusCode: statusCode,
      message: apiMessage != null && apiMessage.isNotEmpty
          ? 'Gemini error ($statusCode): $apiMessage'
          : 'Gemini request failed with HTTP $statusCode.',
    );
  }

  bool _isNetworkError(Object error) {
    final name = error.runtimeType.toString().toLowerCase();
    return name.contains('socketexception') ||
        name.contains('handshakeexception');
  }
}
