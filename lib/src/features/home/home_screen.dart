import 'package:flutter/material.dart';
import '../../core/constants/app_constants.dart';
import '../../data/repositories/media_repository.dart';
import '../../models/media.dart';
import '../media_detail/media_detail_screen.dart';
import '../../shared/widgets/content_state.dart';
import '../../shared/widgets/media_horizontal_section.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  late Future<Map<String, List<MediaItem>>> _sectionsFuture;

  @override
  void initState() {
    super.initState();
    _sectionsFuture = _loadSections();
  }

  Future<Map<String, List<MediaItem>>> _loadSections({
    bool forceRefresh = false,
  }) {
    return MediaRepository.loadHomeSections(forceRefresh: forceRefresh);
  }

  void _retry() {
    setState(() {
      _sectionsFuture = _loadSections(forceRefresh: true);
    });
  }

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: FutureBuilder<Map<String, List<MediaItem>>>(
        future: _sectionsFuture,
        builder: (context, snapshot) {
          if (snapshot.connectionState != ConnectionState.done) {
            return const Center(child: CircularProgressIndicator());
          }
          if (snapshot.hasError) {
            return ContentState(
              icon: Icons.wifi_tethering_error_rounded,
              title: 'Could not load Shovies',
              message:
                  'Home sections could not be loaded right now. Check your connection and try again.',
              actionLabel: 'Retry',
              onAction: _retry,
            );
          }
          final sections = snapshot.data ?? {};
          if (sections.isEmpty) {
            return ContentState(
              icon: Icons.movie_filter_outlined,
              title: 'Nothing to show yet',
              message: 'No home sections are available right now.',
              actionLabel: 'Reload',
              onAction: _retry,
            );
          }
          return CustomScrollView(
            slivers: [
              SliverAppBar(
                floating: true,
                snap: true,
                title: Row(
                  children: [
                    const Text('Shovies'),
                    const SizedBox(width: 8),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: AppSpacing.small,
                        vertical: AppSpacing.xSmall,
                      ),
                      decoration: BoxDecoration(
                        color: MediaRepository.isLive
                            ? Colors.green
                            : Colors.grey,
                        borderRadius: BorderRadius.circular(999),
                      ),
                      child: Text(
                        MediaRepository.isLive ? 'Live' : 'Mock',
                        style: const TextStyle(fontSize: 12),
                      ),
                    ),
                  ],
                ),
              ),
              SliverList(
                delegate: SliverChildBuilderDelegate((context, index) {
                  final title = sections.keys.elementAt(index);
                  final items = sections[title]!;
                  return MediaHorizontalSection(
                    title: title,
                    items: items,
                    onTap: (item) {
                      Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (_) => MediaDetailScreen(item: item),
                        ),
                      );
                    },
                  );
                }, childCount: sections.length),
              ),
              const SliverPadding(padding: EdgeInsets.only(bottom: 24)),
            ],
          );
        },
      ),
    );
  }
}
