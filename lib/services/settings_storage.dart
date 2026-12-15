import 'package:flutter/foundation.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../cubit/lens_state.dart';

/// Build-time Gemini key passed via `--dart-define=GEMINI_API_KEY=...`.
const String kEnvGeminiApiKey = String.fromEnvironment('GEMINI_API_KEY');

/// Abstraction over platform-encrypted key-value persistence for API keys.
abstract class SecureKeyValueStore {
  const SecureKeyValueStore();

  Future<String?> read(String key);
  Future<void> write(String key, String value);
  Future<void> delete(String key);
}

/// Default [SecureKeyValueStore] backed by [FlutterSecureStorage] on native
/// platforms (Android Keystore, iOS/macOS Keychain, Windows/Linux secret store).
class FlutterSecureKeyValueStore extends SecureKeyValueStore {
  const FlutterSecureKeyValueStore([
    this._storage = const FlutterSecureStorage(),
  ]);

  final FlutterSecureStorage _storage;

  @override
  Future<String?> read(String key) async {
    try {
      return await _storage.read(key: key);
    } catch (_) {
      return null;
    }
  }

  @override
  Future<void> write(String key, String value) async {
    try {
      await _storage.write(key: key, value: value);
    } catch (_) {
      // Ignore plugin errors in unsupported environments/tests.
    }
  }

  @override
  Future<void> delete(String key) async {
    try {
      await _storage.delete(key: key);
    } catch (_) {
      // Ignore plugin errors in unsupported environments/tests.
    }
  }
}

/// Persisted user preferences for API testing key, language, and output length.
class LensSettingsData {
  const LensSettingsData({
    required this.apiKey,
    required this.aiLanguage,
    required this.outputLength,
    this.isEnvKeyConfigured = false,
  });

  final String apiKey;
  final AiLanguage aiLanguage;
  final OutputLength outputLength;
  final bool isEnvKeyConfigured;
}

/// Local offline storage for Settings.
///
/// Language and output length use [SharedPreferences]. Testing API keys use
/// encrypted [SecureKeyValueStore] on native platforms and stay session-only in
/// memory on Web so secrets are never written to browser `localStorage`.
class SettingsStorage {
  SettingsStorage({
    SecureKeyValueStore? secureStore,
    bool? isWebOverride,
    String? envApiKeyOverride,
  })  : _secureStore = secureStore,
        _isWebOverride = isWebOverride,
        _envApiKeyOverride = envApiKeyOverride;

  final SecureKeyValueStore? _secureStore;
  final bool? _isWebOverride;
  final String? _envApiKeyOverride;

  SecureKeyValueStore get _effectiveSecureStore =>
      _secureStore ?? const FlutterSecureKeyValueStore();

  bool get isWebPlatform => _isWebOverride ?? kIsWeb;

  String get _envApiKey => (_envApiKeyOverride ?? kEnvGeminiApiKey).trim();

  static const String _legacyApiKeyPrefsKey = 'lensiq_api_key_v1';
  static const String _secureApiKeyName = 'lensiq_secure_api_key_v1';
  static const String _languageKey = 'lensiq_ai_language_v1';
  static const String _outputLengthKey = 'lensiq_output_length_v1';

  Future<LensSettingsData> loadSettings() async {
    final prefs = await SharedPreferences.getInstance();
    final legacyPlaintextKey = prefs.getString(_legacyApiKeyPrefsKey);

    var apiKey = '';
    if (isWebPlatform) {
      // Never persist API keys in Web localStorage; scrub legacy values if found.
      if (legacyPlaintextKey != null) {
        await prefs.remove(_legacyApiKeyPrefsKey);
      }
    } else {
      apiKey = (await _effectiveSecureStore.read(_secureApiKeyName)) ?? '';
      if (apiKey.isEmpty &&
          legacyPlaintextKey != null &&
          legacyPlaintextKey.trim().isNotEmpty) {
        apiKey = legacyPlaintextKey.trim();
        await _effectiveSecureStore.write(_secureApiKeyName, apiKey);
      }
      if (legacyPlaintextKey != null) {
        await prefs.remove(_legacyApiKeyPrefsKey);
      }
    }

    final languageName = prefs.getString(_languageKey);
    final aiLanguage = AiLanguage.values.firstWhere(
      (lang) => lang.name == languageName,
      orElse: () => AiLanguage.english,
    );

    final lengthName = prefs.getString(_outputLengthKey);
    final outputLength = OutputLength.values.firstWhere(
      (len) => len.name == lengthName,
      orElse: () => OutputLength.detailed,
    );

    return LensSettingsData(
      apiKey: apiKey,
      aiLanguage: aiLanguage,
      outputLength: outputLength,
      isEnvKeyConfigured: _envApiKey.isNotEmpty,
    );
  }

  Future<void> saveApiKey(String apiKey) async {
    final prefs = await SharedPreferences.getInstance();
    if (prefs.containsKey(_legacyApiKeyPrefsKey)) {
      await prefs.remove(_legacyApiKeyPrefsKey);
    }

    if (isWebPlatform) {
      // Keep Web API keys strictly in memory for the current session.
      return;
    }

    final trimmed = apiKey.trim();
    if (trimmed.isEmpty) {
      await _effectiveSecureStore.delete(_secureApiKeyName);
    } else {
      await _effectiveSecureStore.write(_secureApiKeyName, trimmed);
    }
  }

  Future<void> saveAiLanguage(AiLanguage language) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_languageKey, language.name);
  }

  Future<void> saveOutputLength(OutputLength length) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_outputLengthKey, length.name);
  }
}
