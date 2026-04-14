import 'dart:async';
import 'dart:convert';
import 'package:http/http.dart' as http;

class TmdbApiException implements Exception {
  const TmdbApiException(this.message);

  final String message;

  @override
  String toString() => message;
}

class TmdbApiClient {
  TmdbApiClient({http.Client? client}) : _client = client ?? http.Client();

  static const String _baseUrl = 'https://api.themoviedb.org/3';
  static const String imageBaseW342 = 'https://image.tmdb.org/t/p/w342';
  static const String imageBaseW780 = 'https://image.tmdb.org/t/p/w780';
  static const Duration _requestTimeout = Duration(seconds: 10);

  final http.Client _client;

  String get _apiKeyV3 => const String.fromEnvironment('TMDB_API_KEY');
  String get _bearerV4 => const String.fromEnvironment('TMDB_BEARER');

  bool get hasCredentials => _apiKeyV3.isNotEmpty || _bearerV4.isNotEmpty;

  Future<Map<String, dynamic>> _get(
    String path, {
    Map<String, String>? params,
  }) async {
    if (!hasCredentials) {
      throw const TmdbApiException(
        'TMDB credentials are missing. Provide them with --dart-define.',
      );
    }

    final bool useBearer = _bearerV4.isNotEmpty;
    final Map<String, String> query = <String, String>{
      'language': 'en-US',
      if (!useBearer && _apiKeyV3.isNotEmpty) 'api_key': _apiKeyV3,
      if (params != null) ...params,
    };
    final Uri uri = Uri.parse('$_baseUrl$path').replace(queryParameters: query);
    final Map<String, String> headers = <String, String>{
      if (useBearer) 'Authorization': 'Bearer $_bearerV4',
    };

    late final http.Response res;
    try {
      res = await _client.get(uri, headers: headers).timeout(_requestTimeout);
    } on TimeoutException {
      throw const TmdbApiException(
        'TMDB took too long to respond. Please try again.',
      );
    } on Exception {
      throw const TmdbApiException(
        'Unable to reach TMDB right now. Please try again.',
      );
    }

    if (res.statusCode < 200 || res.statusCode >= 300) {
      throw TmdbApiException(_messageForStatusCode(res.statusCode));
    }
    return json.decode(res.body) as Map<String, dynamic>;
  }

  String _messageForStatusCode(int statusCode) {
    if (statusCode == 401 || statusCode == 403) {
      return 'TMDB rejected the provided credentials.';
    }
    if (statusCode >= 500) {
      return 'TMDB is currently unavailable.';
    }
    return 'TMDB request failed. Please try again.';
  }

  Future<List<Map<String, dynamic>>> discoverMovies({
    required String withGenres,
    int page = 1,
  }) async {
    final data = await _get(
      '/discover/movie',
      params: {
        'with_genres': withGenres,
        'sort_by': 'vote_average.desc',
        'vote_count.gte': '1000',
        'page': '$page',
      },
    );
    return (data['results'] as List).cast<Map<String, dynamic>>();
  }

  Future<List<Map<String, dynamic>>> discoverTv({
    required String withGenres,
    int page = 1,
  }) async {
    final data = await _get(
      '/discover/tv',
      params: {
        'with_genres': withGenres,
        'sort_by': 'vote_average.desc',
        'vote_count.gte': '500',
        'page': '$page',
      },
    );
    return (data['results'] as List).cast<Map<String, dynamic>>();
  }

  Future<List<Map<String, dynamic>>> searchMulti(
    String query, {
    int page = 1,
  }) async {
    final data = await _get(
      '/search/multi',
      params: {'query': query, 'include_adult': 'false', 'page': '$page'},
    );
    return (data['results'] as List).cast<Map<String, dynamic>>();
  }

  Future<List<Map<String, dynamic>>> credits({
    required String mediaType,
    required String id,
  }) async {
    final data = await _get('/$mediaType/$id/credits');
    return (data['cast'] as List).cast<Map<String, dynamic>>();
  }
}
