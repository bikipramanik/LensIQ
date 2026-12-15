import 'dart:convert';

import 'package:flutter/foundation.dart';

import '../cubit/lens_state.dart';

/// Immutable model representing a past scanned photo and its saved AI answer.
@immutable
class ScanHistoryItem {
  const ScanHistoryItem({
    required this.id,
    required this.mode,
    required this.title,
    required this.answer,
    required this.createdAt,
    this.highlight,
    this.imageBytes,
    this.imagePath,
    this.customPrompt,
    this.isBookmarked = false,
    this.isAiGenerated = false,
  });

  final String id;
  final AnalysisMode mode;
  final String title;
  final String answer;
  final String? highlight;
  final DateTime createdAt;

  /// Optional in-memory bytes (used for active preview, tests, or small Web thumbnails).
  final Uint8List? imageBytes;

  /// Local file path where the resized scan image is persisted on native platforms.
  final String? imagePath;

  /// Optional custom prompt used in [AnalysisMode.askAnything].
  final String? customPrompt;

  final bool isBookmarked;

  /// Whether [answer] was produced by live Gemini AI (false for legacy/mock items).
  final bool isAiGenerated;

  bool get hasImage =>
      (imageBytes != null && imageBytes!.isNotEmpty) ||
      (imagePath != null && imagePath!.isNotEmpty);

  ScanHistoryItem copyWith({
    AnalysisMode? mode,
    String? title,
    String? answer,
    String? highlight,
    bool clearHighlight = false,
    DateTime? createdAt,
    Uint8List? imageBytes,
    bool clearImageBytes = false,
    String? imagePath,
    bool clearImagePath = false,
    String? customPrompt,
    bool clearCustomPrompt = false,
    bool? isBookmarked,
    bool? isAiGenerated,
  }) {
    return ScanHistoryItem(
      id: id,
      mode: mode ?? this.mode,
      title: title ?? this.title,
      answer: answer ?? this.answer,
      highlight: clearHighlight ? null : (highlight ?? this.highlight),
      createdAt: createdAt ?? this.createdAt,
      imageBytes: clearImageBytes ? null : (imageBytes ?? this.imageBytes),
      imagePath: clearImagePath ? null : (imagePath ?? this.imagePath),
      customPrompt:
          clearCustomPrompt ? null : (customPrompt ?? this.customPrompt),
      isBookmarked: isBookmarked ?? this.isBookmarked,
      isAiGenerated: isAiGenerated ?? this.isAiGenerated,
    );
  }

  /// Serializes metadata for local storage.
  ///
  /// Full-resolution images are stored on disk via [imagePath] rather than as
  /// Base64 inside `SharedPreferences`. [includeInlineBytes] is only meant for
  /// compact fallback thumbnails (e.g., Web) or explicit serialization tests.
  Map<String, dynamic> toJson({bool includeInlineBytes = false}) {
    return {
      'id': id,
      'mode': mode.name,
      'title': title,
      'answer': answer,
      'highlight': highlight,
      'createdAt': createdAt.toIso8601String(),
      'imagePath': imagePath,
      if (includeInlineBytes && imageBytes != null)
        'imageBase64': base64Encode(imageBytes!),
      if (customPrompt != null && customPrompt!.isNotEmpty)
        'customPrompt': customPrompt,
      'isBookmarked': isBookmarked,
      'isAiGenerated': isAiGenerated,
    };
  }

  factory ScanHistoryItem.fromJson(Map<String, dynamic> json) {
    final modeName = json['mode'] as String?;
    final mode = AnalysisMode.values.firstWhere(
      (m) => m.name == modeName,
      orElse: () => AnalysisMode.solveAndExplain,
    );

    Uint8List? decodedBytes;
    final imageBase64 = json['imageBase64'] as String?;
    if (imageBase64 != null && imageBase64.isNotEmpty) {
      try {
        decodedBytes = base64Decode(imageBase64);
      } catch (_) {
        // Ignore malformed legacy Base64 data rather than discarding metadata.
        decodedBytes = null;
      }
    }

    return ScanHistoryItem(
      id: json['id'] as String? ?? '',
      mode: mode,
      title: json['title'] as String? ?? 'Scanned Photo',
      answer: json['answer'] as String? ?? '',
      highlight: json['highlight'] as String?,
      createdAt: DateTime.tryParse(json['createdAt'] as String? ?? '') ??
          DateTime.now(),
      imageBytes: decodedBytes,
      imagePath: json['imagePath'] as String?,
      customPrompt: json['customPrompt'] as String?,
      isBookmarked: json['isBookmarked'] as bool? ?? false,
      isAiGenerated: json['isAiGenerated'] as bool? ?? false,
    );
  }

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is ScanHistoryItem &&
          runtimeType == other.runtimeType &&
          id == other.id &&
          mode == other.mode &&
          title == other.title &&
          answer == other.answer &&
          highlight == other.highlight &&
          createdAt == other.createdAt &&
          listEquals(imageBytes, other.imageBytes) &&
          imagePath == other.imagePath &&
          customPrompt == other.customPrompt &&
          isBookmarked == other.isBookmarked &&
          isAiGenerated == other.isAiGenerated;

  @override
  int get hashCode => Object.hash(
        id,
        mode,
        title,
        answer,
        highlight,
        createdAt,
        imageBytes?.length,
        imageBytes != null && imageBytes!.isNotEmpty ? imageBytes!.first : null,
        imageBytes != null && imageBytes!.isNotEmpty ? imageBytes!.last : null,
        imagePath,
        customPrompt,
        isBookmarked,
        isAiGenerated,
      );
}
