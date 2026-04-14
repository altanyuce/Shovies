import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:shovies/src/data/services/library_service.dart';
import 'package:shovies/src/models/media.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() {
    SharedPreferences.setMockInitialValues(<String, Object>{});
  });

  group('LibraryService', () {
    test('migrates legacy category storage into saved items', () async {
      SharedPreferences.setMockInitialValues(<String, Object>{
        'user_library': json.encode(<String, dynamic>{
          'Watch Later': <Map<String, dynamic>>[
            <String, dynamic>{
              'id': 'movie-1',
              'title': 'Arrival',
              'description': 'Sci-fi drama',
              'imdbRating': 8.2,
              'cast': <String>['Amy Adams'],
              'posterUrl': '/arrival.jpg',
              'mediaType': 'movie',
            },
          ],
          'Watched': <Map<String, dynamic>>[
            <String, dynamic>{
              'id': 'tv-1',
              'title': 'Dark',
              'description': 'Mind-bending mystery',
              'imdbRating': 8.7,
              'cast': <String>['Louis Hofmann'],
              'posterUrl': '/dark.jpg',
              'mediaType': 'tv',
            },
          ],
        }),
      });

      final List<MediaItem> items = await LibraryService.getSavedItems();

      expect(items, hasLength(2));
      expect(
        items.firstWhere((item) => item.id == 'movie-1').watchStatus,
        WatchStatus.wantToWatch,
      );
      expect(
        items.firstWhere((item) => item.id == 'tv-1').watchStatus,
        WatchStatus.completed,
      );
      expect(items.every((item) => item.addedAt != null), isTrue);

      final SharedPreferences prefs = await SharedPreferences.getInstance();
      final Map<String, dynamic> stored =
          json.decode(prefs.getString('user_library')!) as Map<String, dynamic>;

      expect(stored['version'], 2);
      expect(stored['items'], isA<List<dynamic>>());
    });

    test('saves new items with default status and preserves updates', () async {
      final MediaItem item = MediaItem(
        id: 'movie-2',
        title: 'Heat',
        description: 'Crime thriller',
        imdbRating: 8.3,
        cast: const <String>[],
        posterUrl: '/heat.jpg',
      );

      final MediaItem savedItem = await LibraryService.saveToLibrary(item);
      expect(savedItem.watchStatus, WatchStatus.wantToWatch);
      expect(savedItem.addedAt, isNotNull);

      await LibraryService.updateWatchStatus(item.id, WatchStatus.watching);
      await LibraryService.saveToLibrary(item.copyWith(title: 'Heat (1995)'));

      final MediaItem? refreshed = await LibraryService.getSavedItem(item.id);
      expect(refreshed, isNotNull);
      expect(refreshed!.title, 'Heat (1995)');
      expect(refreshed.watchStatus, WatchStatus.watching);
    });
  });
}
