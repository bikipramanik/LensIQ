import 'package:shared_preferences/shared_preferences.dart';

import '../cubit/lens_state.dart';

/// Persisted user preferences for API testing key, language, and output length.
class LensSettingsData {
  const LensSettingsData({
    required this.apiKey,
    required this.aiLanguage,
    required this.outputLength,
  });

  final String apiKey;
  final AiLanguage aiLanguage;
  final OutputLength outputLength;
}

/// Local offline storage for Settings backed by [SharedPreferences].
class SettingsStorage {
  const SettingsStorage();

  static const String _apiKeyKey = 'lensiq_api_key_v1';
  static const String _languageKey = 'lensiq_ai_language_v1';
  static const String _outputLengthKey = 'lensiq_output_length_v1';

  Future<LensSettingsData> loadSettings() async {
    final prefs = await SharedPreferences.getInstance();
    final apiKey = prefs.getString(_apiKeyKey) ?? '';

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
    );
  }

  Future<void> saveApiKey(String apiKey) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_apiKeyKey, apiKey);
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
