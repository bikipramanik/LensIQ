import 'dart:convert';
import 'dart:typed_data';

import '../cubit/lens_state.dart';

/// Immutable model representing a past scanned photo and its saved AI answer.
class ScanHistoryItem {
  const ScanHistoryItem({
    required this.id,
    required this.mode,
    required this.title,
    required this.answer,
    required this.createdAt,
    this.highlight,
    this.imageBytes,
    this.isBookmarked = false,
  });

  final String id;
  final AnalysisMode mode;
  final String title;
  final String answer;
  final String? highlight;
  final DateTime createdAt;
  final Uint8List? imageBytes;
  final bool isBookmarked;

  ScanHistoryItem copyWith({
    bool? isBookmarked,
  }) {
    return ScanHistoryItem(
      id: id,
      mode: mode,
      title: title,
      answer: answer,
      createdAt: createdAt,
      highlight: highlight,
      imageBytes: imageBytes,
      isBookmarked: isBookmarked ?? this.isBookmarked,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'mode': mode.name,
      'title': title,
      'answer': answer,
      'highlight': highlight,
      'createdAt': createdAt.toIso8601String(),
      'imageBase64': imageBytes != null ? base64Encode(imageBytes!) : null,
      'isBookmarked': isBookmarked,
    };
  }

  factory ScanHistoryItem.fromJson(Map<String, dynamic> json) {
    final modeName = json['mode'] as String?;
    final mode = AnalysisMode.values.firstWhere(
      (m) => m.name == modeName,
      orElse: () => AnalysisMode.solveAndExplain,
    );

    final imageBase64 = json['imageBase64'] as String?;

    return ScanHistoryItem(
      id: json['id'] as String? ?? '',
      mode: mode,
      title: json['title'] as String? ?? 'Scanned Photo',
      answer: json['answer'] as String? ?? '',
      highlight: json['highlight'] as String?,
      createdAt: DateTime.tryParse(json['createdAt'] as String? ?? '') ??
          DateTime.now(),
      imageBytes: imageBase64 != null ? base64Decode(imageBase64) : null,
      isBookmarked: json['isBookmarked'] as bool? ?? false,
    );
  }
}
