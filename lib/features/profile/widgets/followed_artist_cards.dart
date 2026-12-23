import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

import '../../../app/theme/app_colors.dart';
import '../../../core/services/indie_catalog_api_service.dart';

class FollowedArtistCards extends StatefulWidget {
  const FollowedArtistCards({required this.artists, this.onTap, super.key});

  final List<String> artists;
  final ValueChanged<String>? onTap;

  @override
  State<FollowedArtistCards> createState() => _FollowedArtistCardsState();
}

class _FollowedArtistCardsState extends State<FollowedArtistCards> {
  late Future<Map<String, String>> _images;

  @override
  void initState() {
    super.initState();
    _images = _loadImages();
  }

  @override
  void didUpdateWidget(covariant FollowedArtistCards oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (!_sameArtists(oldWidget.artists, widget.artists)) {
      _images = _loadImages();
    }
  }

  bool _sameArtists(List<String> first, List<String> second) =>
      first.length == second.length &&
      List.generate(first.length, (index) => index).every(
        (index) =>
            first[index].trim().toLowerCase() ==
            second[index].trim().toLowerCase(),
      );

  Future<Map<String, String>> _loadImages() =>
      IndieCatalogApiService.instance.fetchArtistImageUrls(widget.artists);

  @override
  Widget build(BuildContext context) => FutureBuilder<Map<String, String>>(
    future: _images,
    builder: (context, snapshot) {
      if (widget.artists.isEmpty) {
        return const SizedBox.shrink();
      }
      final images = snapshot.data ?? const <String, String>{};
      return SizedBox(
        height: 132,
        child: ListView.separated(
          scrollDirection: Axis.horizontal,
          itemCount: widget.artists.length,
          separatorBuilder: (_, _) => const SizedBox(width: 10),
          itemBuilder: (context, index) {
            final name = _displayName(widget.artists[index]);
            final imageUrl = images[name.toLowerCase()];
            return InkWell(
              borderRadius: BorderRadius.circular(12),
              onTap: widget.onTap == null ? null : () => widget.onTap!(name),
              child: SizedBox(
                width: 112,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    ClipRRect(
                      borderRadius: BorderRadius.circular(12),
                      child: SizedBox(
                        width: 112,
                        height: 92,
                        child: imageUrl?.trim().isNotEmpty == true
                            ? Image.network(
                                imageUrl!,
                                key: ValueKey(
                                  'followed-artist-image-$imageUrl',
                                ),
                                fit: BoxFit.cover,
                                gaplessPlayback: true,
                                errorBuilder: (_, _, _) => _fallback(name),
                              )
                            : _fallback(name),
                      ),
                    ),
                    const SizedBox(height: 7),
                    Text(
                      name,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: GoogleFonts.spaceGrotesk(
                        fontSize: 11,
                        fontWeight: FontWeight.w700,
                        color: AppColors.homePrimaryText,
                      ),
                    ),
                  ],
                ),
              ),
            );
          },
        ),
      );
    },
  );

  String _displayName(String raw) => raw
      .trim()
      .split(RegExp(r'\s+'))
      .map(
        (word) => word.isEmpty
            ? word
            : '${word[0].toUpperCase()}${word.substring(1).toLowerCase()}',
      )
      .join(' ');

  Widget _fallback(String name) => ColoredBox(
    color: AppColors.brandSubtleLight,
    child: Center(
      child: Text(
        name
            .split(RegExp(r'\s+'))
            .take(2)
            .map((part) => part[0])
            .join()
            .toUpperCase(),
        style: GoogleFonts.oswald(
          fontSize: 23,
          fontWeight: FontWeight.w700,
          color: AppColors.primary,
        ),
      ),
    ),
  );
}
