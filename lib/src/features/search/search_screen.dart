import 'dart:async';
import 'package:flutter/material.dart';
import '../../core/constants/app_constants.dart';
import '../../data/repositories/media_repository.dart';
import '../../models/media.dart';
import '../media_detail/media_detail_screen.dart';
import '../../shared/widgets/content_state.dart';
import '../../shared/widgets/media_artwork.dart';

class SearchScreen extends StatefulWidget {
  const SearchScreen({super.key});

  @override
  State<SearchScreen> createState() => _SearchScreenState();
}

class _SearchScreenState extends State<SearchScreen> {
  final TextEditingController _controller = TextEditingController();
  Timer? _debounce;
  List<MediaItem> _results = <MediaItem>[];
  bool _searching = false;
  String _activeQuery = '';
  String? _errorMessage;
  int _requestId = 0;

  void _onQueryChanged(String query) {
    _debounce?.cancel();

    final String trimmedQuery = query.trim();
    if (trimmedQuery.isEmpty) {
      _requestId++;
      setState(() {
        _activeQuery = '';
        _results = <MediaItem>[];
        _searching = false;
        _errorMessage = null;
      });
      return;
    }

    setState(() {
      _activeQuery = trimmedQuery;
      _searching = true;
      _errorMessage = null;
    });

    _debounce = Timer(AppDurations.searchDebounce, () {
      _performSearch(trimmedQuery);
    });
  }

  Future<void> _performSearch(String query) async {
    final int currentRequestId = ++_requestId;

    try {
      final List<MediaItem> results = await MediaRepository.search(query);
      if (!mounted || currentRequestId != _requestId || query != _activeQuery) {
        return;
      }

      setState(() {
        _results = results;
        _searching = false;
        _errorMessage = null;
      });
    } catch (_) {
      if (!mounted || currentRequestId != _requestId || query != _activeQuery) {
        return;
      }

      setState(() {
        _results = <MediaItem>[];
        _searching = false;
        _errorMessage =
            'Search is unavailable right now. Please try again in a moment.';
      });
    }
  }

  @override
  void dispose() {
    _debounce?.cancel();
    _controller.dispose();
    super.dispose();
  }

  Widget _buildBody() {
    if (_activeQuery.isEmpty) {
      return const ContentState(
        icon: Icons.search,
        title: 'Search the catalog',
        message: 'Find movies and series by title.',
      );
    }

    if (_searching && _results.isEmpty) {
      return const Center(child: CircularProgressIndicator());
    }

    if (_errorMessage != null) {
      return ContentState(
        icon: Icons.search_off,
        title: 'Search failed',
        message: _errorMessage!,
        actionLabel: 'Retry',
        onAction: () => _performSearch(_activeQuery),
      );
    }

    if (_results.isEmpty) {
      return ContentState(
        icon: Icons.movie_filter_outlined,
        title: 'No results for "$_activeQuery"',
        message: 'Try a broader title or check the spelling.',
      );
    }

    return ListView.separated(
      itemCount: _results.length,
      separatorBuilder: (_, __) => const Divider(height: 1),
      itemBuilder: (context, index) {
        final item = _results[index];
        return ListTile(
          contentPadding: const EdgeInsets.symmetric(
            horizontal: AppSpacing.medium,
            vertical: AppSpacing.xSmall,
          ),
          leading: MediaArtwork(
            imageUrl: item.posterUrl,
            aspectRatio: 2 / 3,
            width: 52,
            borderRadius: BorderRadius.circular(AppSpacing.small),
          ),
          title: Text(item.title),
          subtitle: Row(
            children: [
              const Icon(Icons.star_rounded, color: Colors.amber, size: 16),
              const SizedBox(width: AppSpacing.xSmall),
              Text(item.imdbRating.toStringAsFixed(1)),
            ],
          ),
          onTap: () => Navigator.push(
            context,
            MaterialPageRoute(builder: (_) => MediaDetailScreen(item: item)),
          ),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: Column(
        children: [
          Padding(
            padding: const EdgeInsets.all(16),
            child: TextField(
              controller: _controller,
              onChanged: _onQueryChanged,
              decoration: InputDecoration(
                hintText: 'Search movies and series',
                prefixIcon: const Icon(Icons.search),
                filled: true,
                fillColor: const Color(0xFF1A1A1A),
                border: OutlineInputBorder(
                  borderSide: BorderSide.none,
                  borderRadius: BorderRadius.circular(8),
                ),
              ),
            ),
          ),
          if (_searching) const LinearProgressIndicator(minHeight: 2),
          Expanded(child: _buildBody()),
        ],
      ),
    );
  }
}
