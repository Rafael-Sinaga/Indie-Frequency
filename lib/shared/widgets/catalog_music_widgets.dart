import 'package:flutter/material.dart';

import '../../app/theme/app_colors.dart';
import '../../core/services/in_app_audio_player_service.dart';
import 'catalog_empty_state.dart';

class CatalogArtistCard extends StatelessWidget {
  const CatalogArtistCard({
    required this.name,
    required this.genre,
    required this.imageUrl,
    required this.onTap,
    this.origin,
    super.key,
  });

  final String name;
  final String genre;
  final String? imageUrl;
  final String? origin;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => SizedBox(
    width: 184,
    child: Material(
      color: AppColors.homeSurface,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(8),
        side: const BorderSide(color: AppColors.homeBorder),
      ),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            SizedBox(
              width: double.infinity,
              height: 124,
              child: CatalogArtwork(url: imageUrl, label: name),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(10, 9, 10, 10),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    name,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      color: AppColors.homePrimaryText,
                      fontWeight: FontWeight.w700,
                      fontSize: 14,
                    ),
                  ),
                  const SizedBox(height: 3),
                  Text(
                    [genre, origin].where((value) => value?.trim().isNotEmpty ?? false).join(' · '),
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      color: AppColors.homeSecondaryText,
                      fontSize: 11,
                    ),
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

class CatalogTrackTile extends StatelessWidget {
  const CatalogTrackTile({
    required this.title,
    required this.artist,
    required this.album,
    required this.artworkUrl,
    required this.audioUrl,
    this.duration,
    this.source,
    this.artistImageUrl,
    super.key,
  });

  final String title;
  final String artist;
  final String album;
  final String? artworkUrl;
  final String? audioUrl;
  final Duration? duration;
  final String? source;
  final String? artistImageUrl;

  @override
  Widget build(BuildContext context) => ListTile(
    contentPadding: EdgeInsets.zero,
    leading: SizedBox(
      width: 54,
      height: 54,
      child: ClipRRect(
        borderRadius: BorderRadius.circular(5),
        child: CatalogArtwork(
          url: artistImageUrl ?? artworkUrl,
          fallbackUrl: artistImageUrl == null ? null : artworkUrl,
          label: title,
        ),
      ),
    ),
    title: Text(
      title,
      maxLines: 1,
      overflow: TextOverflow.ellipsis,
      style: const TextStyle(
        color: AppColors.homePrimaryText,
        fontWeight: FontWeight.w700,
        fontSize: 13,
      ),
    ),
    subtitle: Text(
      [artist, album, _formatDuration(duration), source]
          .where((value) => value?.trim().isNotEmpty ?? false)
          .join(' · '),
      maxLines: 2,
      overflow: TextOverflow.ellipsis,
      style: const TextStyle(color: AppColors.homeSecondaryText, fontSize: 11),
    ),
    trailing: IconButton(
      tooltip: audioUrl?.trim().isNotEmpty == true ? 'Putar cuplikan' : 'Audio tidak tersedia',
      onPressed: audioUrl?.trim().isNotEmpty == true
          ? () => InAppAudioPlayerService.instance.playTrack(TrackItem(
              id: '$artist:$title',
              title: title,
              artist: artist,
              album: album,
              artworkUrl: artworkUrl,
              audioUrl: audioUrl!,
              duration: duration,
            ))
          : null,
      icon: const Icon(Icons.play_circle_outline_rounded),
      color: AppColors.homeAccent,
    ),
  );
}

class CatalogArtwork extends StatelessWidget {
  const CatalogArtwork({required this.url, required this.label, this.fallbackUrl, this.fit = BoxFit.cover, super.key});

  final String? url;
  final String? fallbackUrl;
  final String label;
  final BoxFit fit;

  @override
  Widget build(BuildContext context) {
    final imageUrl = url?.trim();
    if (imageUrl == null || imageUrl.isEmpty) {
      return CatalogImagePlaceholder(label: label);
    }
    return Image.network(
      imageUrl,
      fit: fit,
      loadingBuilder: (context, child, progress) => progress == null
          ? child
          : CatalogImagePlaceholder(label: label),
      errorBuilder: (_, _, _) {
        final fallback = fallbackUrl?.trim();
        if (fallback == null || fallback.isEmpty || fallback == imageUrl) {
          return CatalogImagePlaceholder(label: label);
        }
        return Image.network(
          fallback,
          fit: fit,
          loadingBuilder: (context, child, progress) => progress == null
              ? child
              : CatalogImagePlaceholder(label: label),
          errorBuilder: (_, _, _) => CatalogImagePlaceholder(label: label),
        );
      },
    );
  }
}

String? _formatDuration(Duration? duration) {
  if (duration == null) return null;
  final minutes = duration.inMinutes;
  final seconds = duration.inSeconds.remainder(60).toString().padLeft(2, '0');
  return '$minutes:$seconds';
}
