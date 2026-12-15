import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

import '../models/scan_history_item.dart';
import 'image_file_storage.dart';

/// Result of applying history retention rules, separating kept items from
/// pruned image paths eligible for file cleanup.
typedef RetentionResult = ({
  List<ScanHistoryItem> retained,
  List<String> orphanedImagePaths,
});

/// Local offline storage for [ScanHistoryItem] metadata backed by
/// [SharedPreferences], paired with [ImageFileStorage] for image files.
class ScanHistoryStorage {
  ScanHistoryStorage({
    ImageFileStorage? imageFileStorage,
  }) : _imageFileStorage = imageFileStorage;

  final ImageFileStorage? _imageFileStorage;

  ImageFileStorage get imageFileStorage =>
      _imageFileStorage ?? createPlatformImageFileStorage();

  static const String _storageKey = 'lensiq_scan_history_v1';

  /// Keeps all bookmarked insights plus up to 30 most recent unbookmarked scans.
  static const int maxUnbookmarkedItems = 30;

  /// Maximum inline byte threshold when local filesystem is unavailable (e.g., Web).
  static const int maxInlineWebBytes = 96 * 1024;

  /// Applies retention without silently discarding bookmarked insights.
  RetentionResult applyRetentionPolicy(List<ScanHistoryItem> items) {
    final retained = <ScanHistoryItem>[];
    final dropped = <ScanHistoryItem>[];
    var unbookmarkedCount = 0;

    for (final item in items) {
      if (item.isBookmarked) {
        retained.add(item);
      } else if (unbookmarkedCount < maxUnbookmarkedItems) {
        retained.add(item);
        unbookmarkedCount += 1;
      } else {
        dropped.add(item);
      }
    }

    final retainedPaths = retained
        .map((item) => item.imagePath)
        .whereType<String>()
        .where((path) => path.isNotEmpty)
        .toSet();

    final orphanedPaths = <String>[];
    for (final item in dropped) {
      final path = item.imagePath;
      if (path != null && path.isNotEmpty && !retainedPaths.contains(path)) {
        orphanedPaths.add(path);
      }
    }

    return (retained: retained, orphanedImagePaths: orphanedPaths);
  }

  Future<List<ScanHistoryItem>> loadHistory() async {
    final prefs = await SharedPreferences.getInstance();
    final rawList = prefs.getStringList(_storageKey);
    if (rawList == null || rawList.isEmpty) {
      return const [];
    }

    final fileStorage = imageFileStorage;
    final items = <ScanHistoryItem>[];
    var migratedLegacyInlineImages = false;

    for (final raw in rawList) {
      try {
        final decoded = jsonDecode(raw);
        if (decoded is Map<String, dynamic>) {
          var item = ScanHistoryItem.fromJson(decoded);

          // Migrate legacy Base64-in-SharedPreferences items to local files.
          if (fileStorage.supportsFiles &&
              item.imageBytes != null &&
              item.imageBytes!.isNotEmpty &&
              (item.imagePath == null || item.imagePath!.isEmpty)) {
            final savedPath = await fileStorage.saveImage(
              item.id.isNotEmpty
                  ? item.id
                  : DateTime.now().microsecondsSinceEpoch.toString(),
              item.imageBytes!,
              preferredName: item.title,
            );
            if (savedPath != null) {
              item = item.copyWith(
                imagePath: savedPath,
                clearImageBytes: true,
              );
              migratedLegacyInlineImages = true;
            }
          }

          items.add(item);
        }
      } catch (_) {
        // Skip malformed entries without breaking the rest of history.
      }
    }

    if (migratedLegacyInlineImages) {
      await saveHistory(items);
    }

    return items;
  }

  Future<List<ScanHistoryItem>> saveHistory(List<ScanHistoryItem> items) async {
    final prefs = await SharedPreferences.getInstance();
    final fileStorage = imageFileStorage;
    final policy = applyRetentionPolicy(items);

    final encoded = policy.retained.map((item) {
      final allowInlineBytes = !fileStorage.supportsFiles &&
          item.imageBytes != null &&
          item.imageBytes!.lengthInBytes <= maxInlineWebBytes;
      return jsonEncode(item.toJson(includeInlineBytes: allowInlineBytes));
    }).toList(growable: false);

    await prefs.setStringList(_storageKey, encoded);

    for (final orphanPath in policy.orphanedImagePaths) {
      await fileStorage.deleteImage(orphanPath);
    }

    return policy.retained;
  }
}
