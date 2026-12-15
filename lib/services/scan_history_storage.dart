import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

import '../models/scan_history_item.dart';

/// Local offline storage for [ScanHistoryItem]s backed by [SharedPreferences].
class ScanHistoryStorage {
  const ScanHistoryStorage();

  static const String _storageKey = 'lensiq_scan_history_v1';
  static const int _maxStoredItems = 30;

  Future<List<ScanHistoryItem>> loadHistory() async {
    final prefs = await SharedPreferences.getInstance();
    final rawList = prefs.getStringList(_storageKey);
    if (rawList == null || rawList.isEmpty) {
      return const [];
    }

    final items = <ScanHistoryItem>[];
    for (final raw in rawList) {
      try {
        final decoded = jsonDecode(raw);
        if (decoded is Map<String, dynamic>) {
          items.add(ScanHistoryItem.fromJson(decoded));
        }
      } catch (_) {
        // Skip malformed entries without breaking the rest of history.
      }
    }
    return items;
  }

  Future<void> saveHistory(List<ScanHistoryItem> items) async {
    final prefs = await SharedPreferences.getInstance();
    final encoded = items
        .take(_maxStoredItems)
        .map((item) => jsonEncode(item.toJson()))
        .toList(growable: false);
    await prefs.setStringList(_storageKey, encoded);
  }
}
