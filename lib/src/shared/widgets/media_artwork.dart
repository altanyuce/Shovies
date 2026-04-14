import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';

class MediaArtwork extends StatelessWidget {
  const MediaArtwork({
    super.key,
    required this.imageUrl,
    required this.aspectRatio,
    required this.borderRadius,
    this.fit = BoxFit.cover,
    this.width,
  });

  final String imageUrl;
  final double aspectRatio;
  final BorderRadius borderRadius;
  final BoxFit fit;
  final double? width;

  @override
  Widget build(BuildContext context) {
    final Widget artwork = ClipRRect(
      borderRadius: borderRadius,
      child: AspectRatio(
        aspectRatio: aspectRatio,
        child: imageUrl.isEmpty
            ? const _ArtworkFallback()
            : CachedNetworkImage(
                imageUrl: imageUrl,
                fit: fit,
                placeholder: (context, _) =>
                    Container(color: const Color(0xFF222222)),
                errorWidget: (context, _, __) => const _ArtworkFallback(),
              ),
      ),
    );

    if (width == null) {
      return artwork;
    }

    return SizedBox(width: width, child: artwork);
  }
}

class _ArtworkFallback extends StatelessWidget {
  const _ArtworkFallback();

  @override
  Widget build(BuildContext context) {
    return Container(
      color: const Color(0xFF222222),
      alignment: Alignment.center,
      child: const Icon(Icons.broken_image, color: Colors.white54),
    );
  }
}
