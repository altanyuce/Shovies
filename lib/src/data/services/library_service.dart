import 'dart:convert';
import 'package:shared_preferences/shared_preferences.dart';
import '../../models/media.dart';

class LibraryService {
  static const String _libraryKey = 'user_library';
  static const int _storageVersion = 2;

  static Future<List<MediaItem>> getSavedItems() async {
    final SharedPreferences prefs = await SharedPreferences.getInstance();
    final String? libraryJson = prefs.getString(_libraryKey);

    if (libraryJson == null || libraryJson.isEmpty) {
      return <MediaItem>[];
    }

    final dynamic decoded = json.decode(libraryJson);
    final _DecodedLibraryResult result = _decodeLibrary(decoded);

    if (result.shouldResave) {
      await _saveLibrary(result.items);
    }

    return result.items;
  }

  static Future<MediaItem?> getSavedItem(String itemId) async {
    final List<MediaItem> items = await getSavedItems();
    for (final MediaItem item in items) {
      if (item.id == itemId) {
        return item;
      }
    }
    return null;
  }

  static Future<MediaItem> saveToLibrary(
    MediaItem item, {
    WatchStatus status = WatchStatus.wantToWatch,
  }) async {
    final List<MediaItem> items = await getSavedItems();
    final int existingIndex = items.indexWhere((saved) => saved.id == item.id);

    final MediaItem savedItem;
    if (existingIndex >= 0) {
      final MediaItem existingItem = items[existingIndex];
      savedItem = item.copyWith(
        watchStatus: existingItem.watchStatus,
        addedAt: existingItem.addedAt,
      );
      items[existingIndex] = savedItem;
    } else {
      savedItem = item.copyWith(watchStatus: status, addedAt: DateTime.now());
      items.insert(0, savedItem);
    }

    await _saveLibrary(items);
    return savedItem;
  }

  static Future<void> removeFromLibrary(String itemId) async {
    final List<MediaItem> items = await getSavedItems();
    items.removeWhere((item) => item.id == itemId);
    await _saveLibrary(items);
  }

  static Future<bool> isInLibrary(String itemId) async {
    final List<MediaItem> items = await getSavedItems();
    return items.any((item) => item.id == itemId);
  }

  static Future<MediaItem?> updateWatchStatus(
    String itemId,
    WatchStatus status,
  ) async {
    final List<MediaItem> items = await getSavedItems();
    final int index = items.indexWhere((item) => item.id == itemId);
    if (index < 0) {
      return null;
    }

    final MediaItem updatedItem = items[index].copyWith(watchStatus: status);
    items[index] = updatedItem;
    await _saveLibrary(items);
    return updatedItem;
  }

  static _DecodedLibraryResult _decodeLibrary(dynamic decoded) {
    if (decoded is! Map<String, dynamic>) {
      return const _DecodedLibraryResult(items: <MediaItem>[]);
    }

    final dynamic itemsJson = decoded['items'];
    if (itemsJson is List<dynamic>) {
      final bool hasMissingMetadata = itemsJson.any((entry) {
        if (entry is! Map<String, dynamic>) {
          return false;
        }
        return entry['addedAt'] == null || entry['watchStatus'] == null;
      });
      final List<MediaItem> items = _normalizeItems(
        itemsJson
            .whereType<Map<String, dynamic>>()
            .map(MediaItem.fromJson)
            .toList(),
      );
      final bool shouldResave =
          decoded['version'] != _storageVersion || hasMissingMetadata;
      return _DecodedLibraryResult(items: items, shouldResave: shouldResave);
    }

    return _DecodedLibraryResult(
      items: _migrateLegacyLibrary(decoded),
      shouldResave: true,
    );
  }

  static List<MediaItem> _migrateLegacyLibrary(Map<String, dynamic> legacy) {
    final Map<String, MediaItem> migratedItems = <String, MediaItem>{};
    int offset = 0;

    legacy.forEach((category, dynamic itemsJson) {
      if (itemsJson is! List<dynamic>) {
        return;
      }

      final WatchStatus legacyStatus = _legacyCategoryStatus(category);

      for (final dynamic entry in itemsJson) {
        if (entry is! Map<String, dynamic>) {
          continue;
        }

        final MediaItem candidate = MediaItem.fromJson(entry).copyWith(
          watchStatus: legacyStatus,
          addedAt: DateTime.now().subtract(Duration(minutes: offset)),
        );
        offset++;

        final MediaItem? existing = migratedItems[candidate.id];
        if (existing == null ||
            candidate.watchStatus.progressOrder >
                existing.watchStatus.progressOrder) {
          migratedItems[candidate.id] = candidate;
        }
      }
    });

    return _normalizeItems(migratedItems.values.toList());
  }

  static WatchStatus _legacyCategoryStatus(String category) {
    switch (category.trim().toLowerCase()) {
      case 'watched':
        return WatchStatus.completed;
      case 'watch later':
        return WatchStatus.wantToWatch;
      default:
        return WatchStatus.wantToWatch;
    }
  }

  static List<MediaItem> _normalizeItems(List<MediaItem> items) {
    final DateTime now = DateTime.now();
    return items.asMap().entries.map((entry) {
      final DateTime fallbackAddedAt = now.subtract(
        Duration(minutes: entry.key),
      );
      return entry.value.copyWith(
        addedAt: entry.value.addedAt ?? fallbackAddedAt,
      );
    }).toList()..sort((a, b) {
      final DateTime aAddedAt =
          a.addedAt ?? DateTime.fromMillisecondsSinceEpoch(0);
      final DateTime bAddedAt =
          b.addedAt ?? DateTime.fromMillisecondsSinceEpoch(0);
      return bAddedAt.compareTo(aAddedAt);
    });
  }

  static Future<void> _saveLibrary(List<MediaItem> items) async {
    final SharedPreferences prefs = await SharedPreferences.getInstance();
    final Map<String, dynamic> encoded = <String, dynamic>{
      'version': _storageVersion,
      'items': items.map((item) => item.toJson()).toList(),
    };
    await prefs.setString(_libraryKey, json.encode(encoded));
  }
}

class _DecodedLibraryResult {
  const _DecodedLibraryResult({required this.items, this.shouldResave = false});

  final List<MediaItem> items;
  final bool shouldResave;
}
