import 'package:flutter/material.dart';
import '../../core/constants/app_constants.dart';
import '../../models/media.dart';
import 'media_artwork.dart';

class MediaHorizontalSection extends StatelessWidget {
  const MediaHorizontalSection({
    super.key,
    required this.title,
    required this.items,
    required this.onTap,
    this.itemCountLabel,
  });

  final String title;
  final List<MediaItem> items;
  final ValueChanged<MediaItem> onTap;
  final String? itemCountLabel;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(top: AppSpacing.medium),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: AppSpacing.medium),
            child: Row(
              children: [
                Expanded(
                  child: Text(
                    title,
                    style: Theme.of(context).textTheme.titleLarge,
                  ),
                ),
                if (itemCountLabel != null)
                  Text(
                    itemCountLabel!,
                    style: Theme.of(
                      context,
                    ).textTheme.bodySmall?.copyWith(color: Colors.white60),
                  ),
              ],
            ),
          ),
          const SizedBox(height: AppSpacing.small),
          SizedBox(
            height: 200,
            child: ListView.separated(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(
                horizontal: AppSpacing.medium,
              ),
              itemBuilder: (context, index) {
                final MediaItem item = items[index];
                return GestureDetector(
                  onTap: () => onTap(item),
                  child: MediaArtwork(
                    imageUrl: item.posterUrl,
                    aspectRatio: 2 / 3,
                    borderRadius: BorderRadius.circular(6),
                  ),
                );
              },
              separatorBuilder: (_, __) => const SizedBox(width: 10),
              itemCount: items.length,
            ),
          ),
        ],
      ),
    );
  }
}
