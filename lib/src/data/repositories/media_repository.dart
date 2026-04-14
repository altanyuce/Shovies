import 'dart:convert';
import 'package:flutter/services.dart' show rootBundle;
import '../../models/media.dart';
import '../tmdb_api.dart';

class MediaRepository {
  static final TmdbApiClient _tmdb = TmdbApiClient();
  static Map<String, List<MediaItem>>? _homeCache;
  static final Map<String, List<MediaItem>> _searchCache =
      <String, List<MediaItem>>{};

  static const List<_HomeSectionConfig> _curatedHomeSections =
      <_HomeSectionConfig>[
        _HomeSectionConfig(
          title: 'Popular Action Movies',
          genreId: '28',
          mediaType: MediaType.movie,
        ),
        _HomeSectionConfig(
          title: 'Prestige Drama Series',
          genreId: '18',
          mediaType: MediaType.tv,
        ),
        _HomeSectionConfig(
          title: 'Family Animation Picks',
          genreId: '16',
          mediaType: MediaType.movie,
        ),
        _HomeSectionConfig(
          title: 'Must-Watch Sci-Fi Series',
          genreId: '10765',
          mediaType: MediaType.tv,
        ),
        _HomeSectionConfig(
          title: 'High-Tension Thriller Movies',
          genreId: '53',
          mediaType: MediaType.movie,
        ),
      ];

  static bool get isLive => _tmdb.hasCredentials;

  static Future<Map<String, List<MediaItem>>> loadHomeSections({
    bool forceRefresh = false,
  }) async {
    if (!forceRefresh && _homeCache != null) {
      return _homeCache!;
    }

    if (isLive) {
      try {
        final List<MapEntry<String, List<MediaItem>>> entries =
            await Future.wait(_curatedHomeSections.map(_fetchHomeSection));
        final Map<String, List<MediaItem>> sections =
            Map<String, List<MediaItem>>.fromEntries(
              entries.where((entry) => entry.value.isNotEmpty),
            );
        if (sections.isNotEmpty) {
          _homeCache = sections;
          return sections;
        }
      } on TmdbApiException {
        // Fall back to bundled mock data below.
      }
    }

    final Map<String, List<MediaItem>> mockSections =
        await _loadMockHomeSections();
    _homeCache = mockSections;
    return mockSections;
  }

  static Future<List<MediaItem>> search(String query) async {
    final String normalizedQuery = query.trim();
    if (normalizedQuery.isEmpty) {
      return const <MediaItem>[];
    }

    final String cacheKey = normalizedQuery.toLowerCase();
    final List<MediaItem>? cachedResults = _searchCache[cacheKey];
    if (cachedResults != null) {
      return cachedResults;
    }

    if (isLive) {
      try {
        final List<Map<String, dynamic>> results = await _tmdb.searchMulti(
          normalizedQuery,
        );
        final List<MediaItem> items = results
            .where(
              (result) =>
                  result['media_type'] == 'movie' ||
                  result['media_type'] == 'tv',
            )
            .map(_mapToMediaItem)
            .toList();
        _searchCache[cacheKey] = items;
        return items;
      } on TmdbApiException {
        // Fall back to bundled mock data below.
      }
    }

    final String raw = await rootBundle.loadString(
      'assets/data/all_media.json',
    );
    final List<dynamic> decoded = json.decode(raw) as List<dynamic>;
    final List<MediaItem> items = decoded
        .map((e) => MediaItem.fromJson(e as Map<String, dynamic>))
        .where((item) => item.title.toLowerCase().contains(cacheKey))
        .toList();
    _searchCache[cacheKey] = items;
    return items;
  }

  static Future<List<String>> fetchCredits({
    required String id,
    required MediaType mediaType,
  }) async {
    if (!isLive) {
      return const <String>[];
    }

    final List<Map<String, dynamic>> cast = await _tmdb.credits(
      mediaType: mediaType == MediaType.tv ? 'tv' : 'movie',
      id: id,
    );
    return cast
        .take(10)
        .map((c) => (c['name'] ?? '') as String)
        .where((n) => n.isNotEmpty)
        .toList();
  }

  static Future<MapEntry<String, List<MediaItem>>> _fetchHomeSection(
    _HomeSectionConfig config,
  ) async {
    final List<Map<String, dynamic>> results =
        config.mediaType == MediaType.movie
        ? await _tmdb.discoverMovies(withGenres: config.genreId)
        : await _tmdb.discoverTv(withGenres: config.genreId);

    final List<MediaItem> items = results
        .take(20)
        .map(
          (entry) =>
              _mapToMediaItem(entry, mediaTypeOverride: config.mediaType),
        )
        .toList();

    return MapEntry<String, List<MediaItem>>(config.title, items);
  }

  static Future<Map<String, List<MediaItem>>> _loadMockHomeSections() async {
    final String raw = await rootBundle.loadString(
      'assets/data/home_sections.json',
    );
    final Map<String, dynamic> decoded =
        json.decode(raw) as Map<String, dynamic>;

    return decoded.map((key, value) {
      final List<dynamic> list = value as List<dynamic>;
      return MapEntry(
        key,
        list.map((e) => MediaItem.fromJson(e as Map<String, dynamic>)).toList(),
      );
    });
  }

  static MediaItem _mapToMediaItem(
    Map<String, dynamic> json, {
    MediaType? mediaTypeOverride,
  }) {
    final String? title = (json['title'] ?? json['name']) as String?;
    final String overview = (json['overview'] ?? '') as String;
    final num rating = (json['vote_average'] ?? 0) as num;
    final String? posterPath = json['poster_path'] as String?;
    final String? backdropPath = json['backdrop_path'] as String?;
    final String? mediaType = json['media_type'] as String?;

    return MediaItem(
      id: (json['id'] ?? '').toString(),
      title: title ?? 'Untitled',
      description: overview.isNotEmpty ? overview : 'No description available.',
      imdbRating: rating.toDouble(),
      cast: const <String>[],
      posterUrl: posterPath != null
          ? '${TmdbApiClient.imageBaseW342}$posterPath'
          : '',
      backdropUrl: backdropPath != null
          ? '${TmdbApiClient.imageBaseW780}$backdropPath'
          : null,
      mediaType:
          mediaTypeOverride ??
          (mediaType == 'tv' ? MediaType.tv : MediaType.movie),
    );
  }
}

class _HomeSectionConfig {
  const _HomeSectionConfig({
    required this.title,
    required this.genreId,
    required this.mediaType,
  });

  final String title;
  final String genreId;
  final MediaType mediaType;
}
