import 'package:flutter/material.dart';

import '../../app/theme/app_colors.dart';
import '../../app/theme/app_decorations.dart';
import '../../core/services/in_app_audio_player_service.dart';
import 'catalog_empty_state.dart';

class CatalogArtistCard extends StatelessWidget {
  const CatalogArtistCard({
    required this.name,
    required this.genre,
    required this.imageUrl,
    required this.onTap,
    this.origin,
    this.textFreeArtworkFallback = false,
    super.key,
  });

  final String name;
  final String genre;
  final String? imageUrl;
  final String? origin;
  final bool textFreeArtworkFallback;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => SizedBox(
    width: 184,
    child: Container(
      decoration: AppDecorations.glossyCard(radius: 8),
      child: Material(
        color: Colors.transparent,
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
                child: CatalogArtwork(
                  url: imageUrl,
                  label: name,
                  textFreeFallback: textFreeArtworkFallback,
                ),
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
                      [genre, origin]
                          .where((value) => value?.trim().isNotEmpty ?? false)
                          .join(' · '),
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
    this.onTap,
    this.textFreeArtworkFallback = false,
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
  final VoidCallback? onTap;
  final bool textFreeArtworkFallback;

  @override
  Widget build(BuildContext context) => Container(
    decoration: AppDecorations.glossyTrackTile(radius: 14),
    child: Padding(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      child: ListTile(
        contentPadding: EdgeInsets.zero,
        leading: SizedBox(
          width: 48,
          height: 48,
          child: ClipRRect(
            borderRadius: BorderRadius.circular(10),
            child: CatalogArtwork(
              url: artistImageUrl ?? artworkUrl,
              fallbackUrl: artistImageUrl == null ? null : artworkUrl,
              label: title,
              textFreeFallback: textFreeArtworkFallback,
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
          [
            artist,
            _formatDuration(duration),
          ].where((value) => value?.trim().isNotEmpty ?? false).join(' · '),
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: const TextStyle(
            color: AppColors.homeSecondaryText,
            fontSize: 11,
          ),
        ),
        onTap: onTap,
        trailing: IconButton(
          tooltip: audioUrl?.trim().isNotEmpty == true
              ? 'Putar cuplikan'
              : 'Audio tidak tersedia',
          onPressed: audioUrl?.trim().isNotEmpty == true
              ? () => InAppAudioPlayerService.instance.playTrack(
                  TrackItem(
                    id: '$artist:$title',
                    title: title,
                    artist: artist,
                    album: album,
                    artworkUrl: artworkUrl,
                    audioUrl: audioUrl!,
                    duration: duration,
                  ),
                )
              : null,
          icon: const Icon(Icons.play_circle_outline_rounded),
          color: audioUrl?.trim().isNotEmpty == true
              ? AppColors.homeAccent
              : AppColors.homeSecondaryText,
        ),
      ),
    ),
  );
}

class CatalogArtwork extends StatelessWidget {
  const CatalogArtwork({
    required this.url,
    required this.label,
    this.fallbackUrl,
    this.fit = BoxFit.cover,
    this.textFreeFallback = false,
    super.key,
  });

  final String? url;
  final String? fallbackUrl;
  final String label;
  final BoxFit fit;
  final bool textFreeFallback;

  Widget _placeholder() => textFreeFallback
      ? const CatalogAbstractArtwork()
      : CatalogImagePlaceholder(label: label);

  Widget _image(String imageUrl, String? backupUrl) => Image.network(
    imageUrl,
    fit: fit,
    loadingBuilder: (context, child, progress) =>
        progress == null ? child : _placeholder(),
    errorBuilder: (_, _, _) {
      final backup = backupUrl?.trim();
      if (backup == null || backup.isEmpty || backup == imageUrl) {
        return _placeholder();
      }
      return _image(backup, null);
    },
  );

  @override
  Widget build(BuildContext context) {
    final imageUrl = url?.trim();
    if (imageUrl == null || imageUrl.isEmpty) {
      final backup = fallbackUrl?.trim();
      return backup == null || backup.isEmpty
          ? _placeholder()
          : _image(backup, null);
    }
    return _image(imageUrl, fallbackUrl);
  }
}

class CatalogAbstractArtwork extends StatelessWidget {
  const CatalogAbstractArtwork({super.key});

  @override
  Widget build(BuildContext context) => const ColoredBox(
    color: Color(0xFF2A2021),
    child: Stack(
      fit: StackFit.passthrough,
      children: [
        DecoratedBox(
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [Color(0xFF181615), Color(0xFF7D2831), Color(0xFF322426)],
            ),
          ),
        ),
        Positioned(
          left: -34,
          top: -42,
          child: _ArtworkDisc(size: 156, color: Color(0x55FFFDF9)),
        ),
        Positioned(
          right: -26,
          bottom: -50,
          child: _ArtworkDisc(size: 146, color: Color(0x99C42537)),
        ),
        Positioned(
          left: 28,
          right: 28,
          bottom: 20,
          height: 1,
          child: ColoredBox(color: Color(0x66FFFDF9)),
        ),
      ],
    ),
  );
}

class _ArtworkDisc extends StatelessWidget {
  const _ArtworkDisc({required this.size, required this.color});

  final double size;
  final Color color;

  @override
  Widget build(BuildContext context) => SizedBox.square(
    dimension: size,
    child: DecoratedBox(
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: color,
        border: Border.all(color: const Color(0x66FFFDF9), width: 1),
      ),
      child: Padding(
        padding: EdgeInsets.all(size * .22),
        child: DecoratedBox(
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            border: Border.all(color: const Color(0x77FFFDF9), width: 1),
          ),
        ),
      ),
    ),
  );
}

String? _formatDuration(Duration? duration) {
  if (duration == null) return null;
  final minutes = duration.inMinutes;
  final seconds = duration.inSeconds.remainder(60).toString().padLeft(2, '0');
  return '$minutes:$seconds';
}
