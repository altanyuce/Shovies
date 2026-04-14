import 'package:flutter/material.dart';
import '../../core/constants/app_constants.dart';
import '../../data/services/library_service.dart';
import '../../models/media.dart';
import '../../shared/widgets/content_state.dart';
import '../../shared/widgets/media_artwork.dart';
import '../../shared/widgets/watch_status_badge.dart';
import '../../shared/widgets/watch_status_selector.dart';
import '../media_detail/media_detail_screen.dart';

class LibraryScreen extends StatefulWidget {
  const LibraryScreen({super.key});

  @override
  State<LibraryScreen> createState() => _LibraryScreenState();
}

class _LibraryScreenState extends State<LibraryScreen> {
  late Future<List<MediaItem>> _libraryFuture;
  LibraryFilter _selectedFilter = LibraryFilter.all;
  LibrarySort _selectedSort = LibrarySort.recentlyAdded;

  @override
  void initState() {
    super.initState();
    _libraryFuture = LibraryService.getSavedItems();
  }

  void _refreshLibrary() {
    setState(() {
      _libraryFuture = LibraryService.getSavedItems();
    });
  }

  List<MediaItem> _applyFilterAndSort(List<MediaItem> items) {
    final List<MediaItem> filteredItems = items
        .where(_selectedFilter.matches)
        .toList();

    filteredItems.sort(_selectedSort.compare);
    return filteredItems;
  }

  Future<void> _openDetail(MediaItem item) async {
    await Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => MediaDetailScreen(item: item)),
    );
    _refreshLibrary();
  }

  Future<void> _showStatusSheet(MediaItem item) async {
    await showModalBottomSheet<void>(
      context: context,
      showDragHandle: true,
      builder: (context) {
        return SafeArea(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(20, 8, 20, 24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(item.title, style: Theme.of(context).textTheme.titleLarge),
                const SizedBox(height: 6),
                Text(
                  'Update watch status',
                  style: Theme.of(
                    context,
                  ).textTheme.bodyMedium?.copyWith(color: Colors.white70),
                ),
                const SizedBox(height: 16),
                WatchStatusSelector(
                  selectedStatus: item.watchStatus,
                  onSelected: (status) async {
                    final NavigatorState navigator = Navigator.of(context);
                    await LibraryService.updateWatchStatus(item.id, status);
                    if (!navigator.mounted) {
                      return;
                    }
                    navigator.pop();
                    _refreshLibrary();
                  },
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _buildFilterChips() {
    return Wrap(
      spacing: 8,
      runSpacing: 8,
      children: LibraryFilter.values.map((filter) {
        return ChoiceChip(
          label: Text(filter.label),
          selected: filter == _selectedFilter,
          onSelected: (_) => setState(() => _selectedFilter = filter),
        );
      }).toList(),
    );
  }

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: FutureBuilder<List<MediaItem>>(
        future: _libraryFuture,
        builder: (context, snapshot) {
          if (snapshot.connectionState != ConnectionState.done) {
            return const Center(child: CircularProgressIndicator());
          }
          if (snapshot.hasError) {
            return ContentState(
              icon: Icons.error_outline,
              title: 'Could not load your library',
              message:
                  'Saved titles are unavailable right now. Try reloading the screen.',
              actionLabel: 'Retry',
              onAction: _refreshLibrary,
            );
          }

          final List<MediaItem> savedItems = snapshot.data ?? <MediaItem>[];
          final List<MediaItem> visibleItems = _applyFilterAndSort(savedItems);

          if (savedItems.isEmpty) {
            return const ContentState(
              icon: Icons.local_library_outlined,
              title: 'Your library is empty',
              message:
                  'Save movies and TV shows from the detail screen to start tracking what you want to watch.',
            );
          }

          return CustomScrollView(
            slivers: [
              SliverAppBar(
                floating: true,
                snap: true,
                title: const Text('My Library'),
                actions: [
                  PopupMenuButton<LibrarySort>(
                    tooltip: 'Sort library',
                    initialValue: _selectedSort,
                    onSelected: (sort) => setState(() => _selectedSort = sort),
                    itemBuilder: (context) {
                      return LibrarySort.values.map((sort) {
                        return PopupMenuItem<LibrarySort>(
                          value: sort,
                          child: Text(sort.label),
                        );
                      }).toList();
                    },
                    icon: const Icon(Icons.swap_vert_rounded),
                  ),
                  IconButton(
                    icon: const Icon(Icons.refresh),
                    onPressed: _refreshLibrary,
                  ),
                ],
              ),
              SliverToBoxAdapter(
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(16, 8, 16, 12),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        '${visibleItems.length} titles',
                        style: Theme.of(
                          context,
                        ).textTheme.bodySmall?.copyWith(color: Colors.white70),
                      ),
                      const SizedBox(height: 12),
                      _buildFilterChips(),
                      const SizedBox(height: 12),
                      Text(
                        'Sorted by ${_selectedSort.label}',
                        style: Theme.of(
                          context,
                        ).textTheme.bodySmall?.copyWith(color: Colors.white60),
                      ),
                    ],
                  ),
                ),
              ),
              if (visibleItems.isEmpty)
                SliverFillRemaining(
                  hasScrollBody: false,
                  child: _FilteredLibraryEmptyState(
                    filter: _selectedFilter,
                    onReset: _selectedFilter == LibraryFilter.all
                        ? null
                        : () => setState(
                            () => _selectedFilter = LibraryFilter.all,
                          ),
                  ),
                )
              else
                SliverPadding(
                  padding: const EdgeInsets.fromLTRB(16, 0, 16, 24),
                  sliver: SliverList(
                    delegate: SliverChildBuilderDelegate((context, index) {
                      final MediaItem item = visibleItems[index];
                      return Padding(
                        padding: const EdgeInsets.only(bottom: 12),
                        child: _LibraryMediaCard(
                          item: item,
                          onTap: () => _openDetail(item),
                          onStatusTap: () => _showStatusSheet(item),
                        ),
                      );
                    }, childCount: visibleItems.length),
                  ),
                ),
            ],
          );
        },
      ),
    );
  }
}

enum LibraryFilter {
  all('All'),
  movies('Movies'),
  tvShows('TV Shows'),
  wantToWatch('Want to Watch'),
  watching('Watching'),
  completed('Completed');

  const LibraryFilter(this.label);

  final String label;

  bool matches(MediaItem item) {
    switch (this) {
      case LibraryFilter.all:
        return true;
      case LibraryFilter.movies:
        return item.mediaType == MediaType.movie;
      case LibraryFilter.tvShows:
        return item.mediaType == MediaType.tv;
      case LibraryFilter.wantToWatch:
        return item.watchStatus == WatchStatus.wantToWatch;
      case LibraryFilter.watching:
        return item.watchStatus == WatchStatus.watching;
      case LibraryFilter.completed:
        return item.watchStatus == WatchStatus.completed;
    }
  }

  String get emptyTitle {
    switch (this) {
      case LibraryFilter.all:
        return 'Nothing saved yet';
      case LibraryFilter.movies:
        return 'No saved movies';
      case LibraryFilter.tvShows:
        return 'No saved TV shows';
      case LibraryFilter.wantToWatch:
        return 'Nothing queued up';
      case LibraryFilter.watching:
        return 'Nothing in progress';
      case LibraryFilter.completed:
        return 'Nothing completed yet';
    }
  }

  String get emptyMessage {
    switch (this) {
      case LibraryFilter.all:
        return 'Save a title from the detail screen to start building your tracking library.';
      case LibraryFilter.movies:
        return 'Save a movie to keep it in your personal library.';
      case LibraryFilter.tvShows:
        return 'Save a TV show to track it alongside your movies.';
      case LibraryFilter.wantToWatch:
        return 'Titles you save start here by default until you begin watching them.';
      case LibraryFilter.watching:
        return 'Move a title to Watching when you start it so your in-progress list stays useful.';
      case LibraryFilter.completed:
        return 'Completed titles will show up here once you finish them.';
    }
  }
}

enum LibrarySort {
  recentlyAdded('Recently Added'),
  title('Title A-Z'),
  rating('Rating');

  const LibrarySort(this.label);

  final String label;

  int compare(MediaItem a, MediaItem b) {
    switch (this) {
      case LibrarySort.recentlyAdded:
        final DateTime aAddedAt =
            a.addedAt ?? DateTime.fromMillisecondsSinceEpoch(0);
        final DateTime bAddedAt =
            b.addedAt ?? DateTime.fromMillisecondsSinceEpoch(0);
        return bAddedAt.compareTo(aAddedAt);
      case LibrarySort.title:
        return a.title.toLowerCase().compareTo(b.title.toLowerCase());
      case LibrarySort.rating:
        final int ratingComparison = b.imdbRating.compareTo(a.imdbRating);
        if (ratingComparison != 0) {
          return ratingComparison;
        }
        return a.title.toLowerCase().compareTo(b.title.toLowerCase());
    }
  }
}

class _LibraryMediaCard extends StatelessWidget {
  const _LibraryMediaCard({
    required this.item,
    required this.onTap,
    required this.onStatusTap,
  });

  final MediaItem item;
  final VoidCallback onTap;
  final VoidCallback onStatusTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Theme.of(context).colorScheme.surface,
      borderRadius: BorderRadius.circular(18),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(18),
        child: Padding(
          padding: const EdgeInsets.all(AppSpacing.small),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              MediaArtwork(
                imageUrl: item.posterUrl,
                aspectRatio: 2 / 3,
                width: 76,
                borderRadius: BorderRadius.circular(12),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      item.title,
                      style: Theme.of(context).textTheme.titleMedium,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                    ),
                    const SizedBox(height: 6),
                    Wrap(
                      spacing: 8,
                      runSpacing: 6,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      children: [
                        Text(
                          item.mediaType.label,
                          style: Theme.of(context).textTheme.bodySmall
                              ?.copyWith(color: Colors.white70),
                        ),
                        if (item.imdbRating > 0)
                          Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              const Icon(
                                Icons.star_rounded,
                                color: Colors.amber,
                                size: 16,
                              ),
                              const SizedBox(width: 4),
                              Text(
                                item.imdbRating.toStringAsFixed(1),
                                style: Theme.of(context).textTheme.bodySmall,
                              ),
                            ],
                          ),
                      ],
                    ),
                    const SizedBox(height: 10),
                    Text(
                      item.description,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: Theme.of(
                        context,
                      ).textTheme.bodyMedium?.copyWith(color: Colors.white70),
                    ),
                    const SizedBox(height: 12),
                    WatchStatusBadge(
                      status: item.watchStatus,
                      onTap: onStatusTap,
                      showChevron: true,
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _FilteredLibraryEmptyState extends StatelessWidget {
  const _FilteredLibraryEmptyState({required this.filter, this.onReset});

  final LibraryFilter filter;
  final VoidCallback? onReset;

  @override
  Widget build(BuildContext context) {
    return ContentState(
      icon: Icons.filter_alt_off_rounded,
      title: filter.emptyTitle,
      message: filter.emptyMessage,
      actionLabel: onReset == null ? null : 'Show All',
      onAction: onReset,
    );
  }
}
