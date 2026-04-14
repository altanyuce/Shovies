import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import '../../core/constants/app_constants.dart';
import '../../data/repositories/media_repository.dart';
import '../../data/services/library_service.dart';
import '../../models/media.dart';
import '../../shared/widgets/content_state.dart';
import '../../shared/widgets/watch_status_badge.dart';
import '../../shared/widgets/watch_status_selector.dart';

class MediaDetailScreen extends StatefulWidget {
  final MediaItem item;

  const MediaDetailScreen({super.key, required this.item});

  @override
  State<MediaDetailScreen> createState() => _MediaDetailScreenState();
}

class _MediaDetailScreenState extends State<MediaDetailScreen> {
  late Future<List<String>> _castFuture;
  MediaItem? _savedItem;

  bool get _isInLibrary => _savedItem != null;
  WatchStatus get _currentStatus =>
      _savedItem?.watchStatus ?? WatchStatus.wantToWatch;

  @override
  void initState() {
    super.initState();
    _castFuture = MediaRepository.fetchCredits(
      id: widget.item.id,
      mediaType: widget.item.mediaType,
    );
    _loadSavedItem();
  }

  void _reloadCast() {
    setState(() {
      _castFuture = MediaRepository.fetchCredits(
        id: widget.item.id,
        mediaType: widget.item.mediaType,
      );
    });
  }

  Future<void> _loadSavedItem() async {
    final MediaItem? savedItem = await LibraryService.getSavedItem(
      widget.item.id,
    );
    if (!mounted) {
      return;
    }
    setState(() => _savedItem = savedItem);
  }

  Future<void> _saveToLibrary() async {
    final MediaItem savedItem = await LibraryService.saveToLibrary(widget.item);
    if (!mounted) {
      return;
    }
    setState(() => _savedItem = savedItem);
    ScaffoldMessenger.of(
      context,
    ).showSnackBar(const SnackBar(content: Text('Saved to your library')));
  }

  Future<void> _removeFromLibrary() async {
    await LibraryService.removeFromLibrary(widget.item.id);
    if (!mounted) {
      return;
    }
    setState(() => _savedItem = null);
    ScaffoldMessenger.of(
      context,
    ).showSnackBar(const SnackBar(content: Text('Removed from your library')));
  }

  Future<void> _updateWatchStatus(WatchStatus status) async {
    final MediaItem? updatedItem = await LibraryService.updateWatchStatus(
      widget.item.id,
      status,
    );
    if (!mounted || updatedItem == null) {
      return;
    }
    setState(() => _savedItem = updatedItem);
  }

  Widget _buildLibraryPanel(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(AppSpacing.medium),
      decoration: BoxDecoration(
        color: Theme.of(context).colorScheme.surface,
        borderRadius: BorderRadius.circular(20),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(
                _isInLibrary
                    ? Icons.check_circle_rounded
                    : Icons.bookmark_add_outlined,
                color: _isInLibrary ? const Color(0xFF1DB954) : Colors.white70,
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  _isInLibrary ? 'Saved in your library' : 'Track this title',
                  style: Theme.of(context).textTheme.titleMedium,
                ),
              ),
              if (_isInLibrary) WatchStatusBadge(status: _currentStatus),
            ],
          ),
          const SizedBox(height: 8),
          Text(
            _isInLibrary
                ? 'Update the watch status as you move from planning to finished.'
                : 'Save it once and it will start in Want to Watch by default.',
            style: Theme.of(
              context,
            ).textTheme.bodyMedium?.copyWith(color: Colors.white70),
          ),
          const SizedBox(height: 16),
          if (_isInLibrary) ...[
            Text('Watch status', style: Theme.of(context).textTheme.titleSmall),
            const SizedBox(height: 10),
            WatchStatusSelector(
              selectedStatus: _currentStatus,
              onSelected: _updateWatchStatus,
            ),
            const SizedBox(height: 16),
            OutlinedButton.icon(
              onPressed: _removeFromLibrary,
              icon: const Icon(Icons.delete_outline_rounded),
              label: const Text('Remove from Library'),
            ),
          ] else
            FilledButton.icon(
              onPressed: _saveToLibrary,
              icon: const Icon(Icons.add_rounded),
              label: const Text('Save to Library'),
            ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: CustomScrollView(
        slivers: [
          SliverAppBar(
            pinned: true,
            expandedHeight: 320,
            flexibleSpace: FlexibleSpaceBar(
              background: CachedNetworkImage(
                imageUrl: widget.item.backdropUrl ?? widget.item.posterUrl,
                fit: BoxFit.cover,
                placeholder: (context, _) =>
                    Container(color: Theme.of(context).colorScheme.surface),
                errorWidget: (context, _, __) => Container(
                  color: Theme.of(context).colorScheme.surface,
                  alignment: Alignment.center,
                  child: const Icon(
                    Icons.movie_creation_outlined,
                    size: 48,
                    color: Colors.white54,
                  ),
                ),
              ),
            ),
          ),
          SliverPadding(
            padding: const EdgeInsets.all(AppSpacing.medium),
            sliver: SliverList(
              delegate: SliverChildListDelegate([
                Text(
                  widget.item.title,
                  style: Theme.of(context).textTheme.headlineMedium,
                ),
                const SizedBox(height: AppSpacing.small),
                Wrap(
                  spacing: 10,
                  runSpacing: 10,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 8,
                      ),
                      decoration: BoxDecoration(
                        color: Colors.white10,
                        borderRadius: BorderRadius.circular(999),
                      ),
                      child: Text(widget.item.mediaType.label),
                    ),
                    Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const Icon(Icons.star_rounded, color: Colors.amber),
                        const SizedBox(width: 6),
                        Text(widget.item.imdbRating.toStringAsFixed(1)),
                      ],
                    ),
                    if (_isInLibrary) WatchStatusBadge(status: _currentStatus),
                  ],
                ),
                const SizedBox(height: AppSpacing.medium),
                _buildLibraryPanel(context),
                const SizedBox(height: 12),
                Text(widget.item.description),
                const SizedBox(height: AppSpacing.medium),
                Text('Cast', style: Theme.of(context).textTheme.titleLarge),
                const SizedBox(height: AppSpacing.small),
                FutureBuilder<List<String>>(
                  future: _castFuture,
                  builder: (context, snapshot) {
                    final List<String> names =
                        snapshot.data ?? widget.item.cast;
                    final bool isLoading =
                        snapshot.connectionState != ConnectionState.done;

                    if (isLoading && names.isEmpty) {
                      return const LinearProgressIndicator(minHeight: 2);
                    }
                    if (snapshot.hasError && names.isEmpty) {
                      return ContentState.inline(
                        icon: Icons.groups_outlined,
                        title: 'Cast unavailable',
                        message: 'Cast details could not be loaded right now.',
                        actionLabel: 'Retry',
                        onAction: _reloadCast,
                      );
                    }
                    if (names.isEmpty) {
                      return const Text('Cast details are not available.');
                    }
                    return Wrap(
                      spacing: AppSpacing.small,
                      runSpacing: AppSpacing.small,
                      children: names
                          .map((name) => Chip(label: Text(name)))
                          .toList(),
                    );
                  },
                ),
              ]),
            ),
          ),
        ],
      ),
    );
  }
}
