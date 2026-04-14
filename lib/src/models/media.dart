enum MediaType {
  movie('movie', 'Movie'),
  tv('tv', 'TV Show');

  const MediaType(this.storageKey, this.label);

  final String storageKey;
  final String label;
}

enum WatchStatus {
  wantToWatch('want_to_watch', 'Want to Watch', 0),
  watching('watching', 'Watching', 1),
  completed('completed', 'Completed', 2);

  const WatchStatus(this.storageKey, this.label, this.progressOrder);

  final String storageKey;
  final String label;
  final int progressOrder;
}

MediaType mediaTypeFromStorage(String? value) {
  return MediaType.values.firstWhere(
    (type) => type.storageKey == value,
    orElse: () => MediaType.movie,
  );
}

WatchStatus watchStatusFromStorage(String? value) {
  return WatchStatus.values.firstWhere(
    (status) => status.storageKey == value,
    orElse: () => WatchStatus.wantToWatch,
  );
}

class MediaItem {
  final String id;
  final String title;
  final String description;
  final double imdbRating;
  final List<String> cast;
  final String posterUrl;
  final String? backdropUrl;
  final MediaType mediaType;
  final WatchStatus watchStatus;
  final DateTime? addedAt;

  const MediaItem({
    required this.id,
    required this.title,
    required this.description,
    required this.imdbRating,
    required this.cast,
    required this.posterUrl,
    this.backdropUrl,
    this.mediaType = MediaType.movie,
    this.watchStatus = WatchStatus.wantToWatch,
    this.addedAt,
  });

  factory MediaItem.fromJson(Map<String, dynamic> json) {
    return MediaItem(
      id: (json['id'] ?? '').toString(),
      title: (json['title'] ?? 'Untitled') as String,
      description:
          (json['description'] ?? 'No description available.') as String,
      imdbRating: ((json['imdbRating'] ?? 0) as num).toDouble(),
      cast: ((json['cast'] as List<dynamic>?) ?? const <dynamic>[])
          .cast<String>(),
      posterUrl: (json['posterUrl'] ?? '') as String,
      backdropUrl: json['backdropUrl'] as String?,
      mediaType: mediaTypeFromStorage(json['mediaType'] as String?),
      watchStatus: watchStatusFromStorage(json['watchStatus'] as String?),
      addedAt: _parseAddedAt(json['addedAt']),
    );
  }

  Map<String, dynamic> toJson() {
    return <String, dynamic>{
      'id': id,
      'title': title,
      'description': description,
      'imdbRating': imdbRating,
      'cast': cast,
      'posterUrl': posterUrl,
      'backdropUrl': backdropUrl,
      'mediaType': mediaType.storageKey,
      'watchStatus': watchStatus.storageKey,
      'addedAt': addedAt?.toIso8601String(),
    };
  }

  MediaItem copyWith({
    String? id,
    String? title,
    String? description,
    double? imdbRating,
    List<String>? cast,
    String? posterUrl,
    String? backdropUrl,
    MediaType? mediaType,
    WatchStatus? watchStatus,
    DateTime? addedAt,
    bool clearBackdropUrl = false,
  }) {
    return MediaItem(
      id: id ?? this.id,
      title: title ?? this.title,
      description: description ?? this.description,
      imdbRating: imdbRating ?? this.imdbRating,
      cast: cast ?? this.cast,
      posterUrl: posterUrl ?? this.posterUrl,
      backdropUrl: clearBackdropUrl ? null : backdropUrl ?? this.backdropUrl,
      mediaType: mediaType ?? this.mediaType,
      watchStatus: watchStatus ?? this.watchStatus,
      addedAt: addedAt ?? this.addedAt,
    );
  }

  static DateTime? _parseAddedAt(dynamic value) {
    if (value is String && value.isNotEmpty) {
      return DateTime.tryParse(value);
    }
    if (value is int) {
      return DateTime.fromMillisecondsSinceEpoch(value);
    }
    return null;
  }
}
