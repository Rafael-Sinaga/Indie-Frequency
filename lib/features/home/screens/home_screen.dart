import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:go_router/go_router.dart';
import 'package:google_fonts/google_fonts.dart';

import '../../../app/router/router_names.dart';
import '../../../app/theme/app_colors.dart';
import '../../../app/theme/app_spacing.dart';
import '../../../app/motion/app_motion.dart';
import '../../../core/services/indie_catalog_api_service.dart';
import '../../../core/services/indie_community_service.dart';
import '../../../core/services/in_app_audio_player_service.dart';
import '../../../core/services/indie_concert_service.dart';
import '../../concerts/widgets/concert_event_poster.dart';
import '../../../shared/widgets/catalog_empty_state.dart';
import '../../../shared/widgets/catalog_music_widgets.dart';
import '../../../shared/widgets/editorial_refresh_wrapper.dart';
import '../../profile/ticket_navigation.dart';
import '../../concerts/data/concert_demo_data.dart';
import '../../concerts/data/demo_booking_store.dart';
import '../../profile/data/local_profile_store.dart';
import '../../discover/data/demo_artist_data.dart';
import '../../community/data/community_feed_data.dart';
import '../data/home_catalog_sections.dart';

enum _HomeConcertSort { soonest }

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  final _HomeConcertSort _concertSort = _HomeConcertSort.soonest;
  int _refreshTick = 0;
  IndieCatalogSnapshot _catalog = const IndieCatalogSnapshot();
  bool _catalogLoading = true;
  List<ConcertEvent> _concerts = const [];
  bool _concertLoading = true;
  CommunityPost? _communityHighlight;
  bool _communityLoading = true;

  @override
  void initState() {
    super.initState();
    _loadCatalog();
    _loadConcerts();
    _loadCommunityHighlight();
  }

  Future<void> _loadConcerts({bool forceRefresh = false}) async {
    final events = await IndieConcertService.instance.fetchConcerts(forceRefresh: forceRefresh);
    if (!mounted) return;
    setState(() {
      _concerts = events;
      _concertLoading = false;
    });
  }

  Future<void> _loadCatalog({bool forceRefresh = false}) async {
    final catalog = await IndieCatalogApiService.instance.fetchCatalog(
      forceRefresh: forceRefresh,
    );
    if (!mounted) return;
    setState(() {
      _catalog = catalog;
      _catalogLoading = false;
    });
  }

  Future<void> _loadCommunityHighlight() async {
    final posts = await IndieCommunityService.instance.fetchPosts();
    if (!mounted) return;
    setState(() {
      _communityHighlight = posts.firstOrNull;
      _communityLoading = false;
    });
  }

  Future<void> _handleRefresh() async {
    await Future.wait([
      LocalProfileStore().refresh(),
      DemoBookingStore().getBookings(),
      _loadCatalog(forceRefresh: true),
      _loadConcerts(forceRefresh: true),
      _loadCommunityHighlight(),
    ]);
    if (!mounted) return;
    setState(() => _refreshTick++);
  }

  @override
  Widget build(BuildContext context) {
    final sections = HomeCatalogSections.fromSnapshot(_catalog);
    return Scaffold(
      backgroundColor: AppColors.homeBackground,
      body: SafeArea(
        bottom: false,
        child: EditorialRefreshWrapper(
          onRefresh: _handleRefresh,
          child: ListView(
            key: ValueKey('home-feed-$_refreshTick'),
            physics: const AlwaysScrollableScrollPhysics(
              parent: BouncingScrollPhysics(),
            ),
            padding: EdgeInsets.fromLTRB(
              20,
              24,
              20,
              MediaQuery.of(context).padding.bottom + 96,
            ),
            children: [
              _HomeHeader(),
              const SizedBox(height: 20),
              _RadarHero(
                track: sections.featuredTrack,
                artist: sections.featuredArtist,
                loading: _catalogLoading,
              ),
              if (_catalogLoading || sections.musicians.isNotEmpty) ...[
                const SizedBox(height: 28),
                _ArtistSection(
                  artists: sections.musicians,
                  loading: _catalogLoading,
                  onSeeAll: () => context.go(RouteNames.discover),
                ),
              ],
              if (_catalogLoading || sections.genrePicks.isNotEmpty) ...[
                const SizedBox(height: 28),
                _HomeGenrePicksSection(
                  picks: sections.genrePicks,
                  loading: _catalogLoading,
                ),
              ],
              if (_catalogLoading || sections.latestReleases.isNotEmpty) ...[
                const SizedBox(height: 28),
                _HomeLatestReleasesSection(
                  tracks: sections.latestReleases,
                  loading: _catalogLoading,
                ),
              ],
              const SizedBox(height: 28),
              _UpcomingConcertsSection(events: _concerts, loading: _concertLoading, sortOrder: _concertSort),
              const SizedBox(height: 28),
              _HomeCommunityHighlight(
                post: _communityHighlight,
                loading: _communityLoading,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _HomeHeader extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'INDIE FREQUENCY',
                style: GoogleFonts.oswald(
                  fontSize: 25,
                  height: 1,
                  fontWeight: FontWeight.w700,
                  letterSpacing: .6,
                  color: AppColors.homePrimaryText,
                ),
              ),
              const SizedBox(height: 5),
              Text(
                'SUARA DARI LUAR ARUS UTAMA',
                style: _bodyStyle(
                  fontSize: 9,
                  fontWeight: FontWeight.w700,
                  color: AppColors.red500,
                ),
              ),
            ],
          ),
        ),
        Row(
          children: [
            _HeaderIconButton(
              label: 'Tiket saya',
              iconPath: 'assets/icons/tickets.svg',
              bordered: false,
              onTap: () => openMyTickets(context),
            ),
            const SizedBox(width: AppSpacing.sm),
            ValueListenableBuilder<int>(
              valueListenable: LocalProfileStore.revision,
              builder: (context, _, _) => FutureBuilder<Uint8List?>(
                future: LocalProfileStore().loadAvatarBytes(),
                builder: (context, snapshot) {
                  final bytes = snapshot.data;
                  return Semantics(
                    button: true,
                    label: 'Profil',
                    child: AppPressScale(
                      child: InkWell(
                        onTap: () => context.go(RouteNames.profile),
                        borderRadius: BorderRadius.circular(20),
                        child: ClipOval(
                          child: bytes != null
                              ? Image.memory(
                                  bytes,
                                  width: 40,
                                  height: 40,
                                  fit: BoxFit.cover,
                                )
                              : const CircleAvatar(
                                  radius: 20,
                                  backgroundColor: Color(0xFFF1EEE8),
                                  child: Icon(Icons.person_outline_rounded, color: Color(0xFF77716C)),
                                ),
                        ),
                      ),
                    ),
                  );
                },
              ),
            ),
          ],
        ),
      ],
    );
  }
}

class _HeaderIconButton extends StatelessWidget {
  const _HeaderIconButton({
    required this.label,
    required this.iconPath,
    required this.bordered,
    required this.onTap,
  });

  final String label;
  final String iconPath;
  final bool bordered;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Tooltip(
      message: label,
      child: Semantics(
        button: true,
        label: label,
        child: AppPressScale(
          child: Material(
            color: bordered ? AppColors.homeSurface : Colors.transparent,
            borderRadius: BorderRadius.circular(20),
            child: InkWell(
              onTap: onTap,
              borderRadius: BorderRadius.circular(20),
              child: Container(
                width: 40,
                height: 40,
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(20),
                  border: bordered
                      ? Border.all(color: AppColors.homeBorder)
                      : null,
                ),
                alignment: Alignment.center,
                child: SvgPicture.asset(iconPath),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _RadarHero extends StatelessWidget {
  const _RadarHero({required this.track, required this.artist, required this.loading});

  final IndieCatalogTrack? track;
  final DemoArtistProfile? artist;
  final bool loading;

  @override
  Widget build(BuildContext context) {
    final title = track?.title ?? artist?.name;
    final subtitle = track?.artistName ?? artist?.genre;
    final artwork = artist?.imageUrl ?? track?.artistImageUrl ?? track?.artworkUrl;
    return Material(
      key: const ValueKey('home-featured-hero'),
      color: const Color(0xFFFFFDF9),
      borderRadius: BorderRadius.circular(10),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: artist == null ? null : () => context.push(
          '${RouteNames.artistDetails}?${Uri(queryParameters: {'name': artist!.name, 'genre': artist!.genre}).query}',
        ),
        child: Container(
          decoration: BoxDecoration(border: Border.all(color: const Color(0x1A181615)), borderRadius: BorderRadius.circular(10)),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            SizedBox(
              height: 190,
              width: double.infinity,
              child: CatalogArtwork(
                url: artwork,
                fallbackUrl: track?.artworkUrl,
                label: title ?? 'Musik',
              ),
            ),
            Padding(
              padding: const EdgeInsets.all(16),
              child: loading ? const CatalogLoadingState() : track == null && artist == null
                  ? const CatalogEmptyState(title: 'Katalog Musisi Belum Tersedia')
                  : Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                      Container(padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 5), decoration: BoxDecoration(color: const Color(0xFFF3DDE0), borderRadius: BorderRadius.circular(20)), child: Text((track?.genre ?? artist?.genre ?? 'Indie').toUpperCase(), style: const TextStyle(color: Color(0xFFC42537), fontSize: 10, fontWeight: FontWeight.w700))),
                      const SizedBox(height: 10),
                      Text(subtitle ?? 'Artis independen', style: const TextStyle(color: Color(0xFF181615), fontSize: 13, fontWeight: FontWeight.w600)),
                      const SizedBox(height: 3),
                      Text(title ?? 'Temukan rilisan terbaru', maxLines: 2, overflow: TextOverflow.ellipsis, style: const TextStyle(color: Color(0xFF181615), fontSize: 21, fontWeight: FontWeight.w800)),
                      const SizedBox(height: 12),
                      if (track?.audioUrl?.trim().isNotEmpty == true)
                        FilledButton.icon(
                          onPressed: () => InAppAudioPlayerService.instance.playTrack(TrackItem.fromCatalog(track!)),
                          icon: const Icon(Icons.play_arrow_rounded),
                          label: const Text('Dengarkan'),
                          style: FilledButton.styleFrom(backgroundColor: const Color(0xFFC42537), foregroundColor: Colors.white),
                        ),
                    ]),
            ),
          ]),
        ),
      ),
    );
  }
}

class _ArtistSection extends StatelessWidget {
  const _ArtistSection({
    required this.artists,
    required this.loading,
    required this.onSeeAll,
  });

  final List<DemoArtistProfile> artists;
  final bool loading;
  final VoidCallback onSeeAll;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _SectionHeading(
          title: 'MUSISI INDIE',
          actionLabel: 'Lihat Semua',
          onAction: onSeeAll,
        ),
        const SizedBox(height: AppSpacing.sm),
        if (loading)
          const CatalogLoadingState()
        else if (artists.isEmpty)
          const CatalogEmptyState()
        else
          SizedBox(
            height: 214,
            child: ListView.separated(
              scrollDirection: Axis.horizontal,
              itemCount: artists.length,
              separatorBuilder: (_, _) => const SizedBox(width: AppSpacing.sm),
              itemBuilder: (context, index) {
                final artist = artists[index];
                return CatalogArtistCard(
                  name: artist.name,
                  genre: artist.genre,
                  origin: artist.origin ?? artist.location,
                  imageUrl: artist.imageUrl,
                  onTap: () {
                    final query = Uri(queryParameters: {
                      'name': artist.name,
                      'genre': artist.genre,
                    }).query;
                    context.push('${RouteNames.artistDetails}?$query');
                  },
                );
              },
            ),
          ),
      ],
    );
  }
}

class _SectionHeading extends StatelessWidget {
  const _SectionHeading({required this.title, this.actionLabel, this.onAction});

  final String title;
  final String? actionLabel;
  final VoidCallback? onAction;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Expanded(
          child: Text(
            title,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: GoogleFonts.oswald(
              fontSize: 18,
              height: 1.2,
              fontWeight: FontWeight.w600,
              color: AppColors.homePrimaryText,
            ),
          ),
        ),
        if (actionLabel != null) ...[
          const SizedBox(width: AppSpacing.sm),
          Semantics(
            button: true,
            label: actionLabel,
            child: AppPressScale(
              child: InkWell(
                onTap: onAction,
                borderRadius: BorderRadius.circular(4),
                child: Padding(
                  padding: const EdgeInsets.symmetric(vertical: 4),
                  child: Text(
                    actionLabel!,
                    style: _bodyStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w700,
                      color: AppColors.homeAccent,
                    ),
                  ),
                ),
              ),
            ),
          ),
        ],
      ],
    );
  }
}

class _HomeGenrePicksSection extends StatelessWidget {
  const _HomeGenrePicksSection({required this.picks, required this.loading});
  final List<HomeGenrePick> picks;
  final bool loading;

  @override
  Widget build(BuildContext context) {
    if (!loading && picks.isEmpty) return const SizedBox.shrink();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const _SectionHeading(title: 'PILIHAN GENRE'),
        const SizedBox(height: 11),
        if (loading)
          const CatalogLoadingState()
        else
          SizedBox(
            height: 204,
            child: ListView.separated(
              scrollDirection: Axis.horizontal,
              itemCount: picks.length,
              separatorBuilder: (_, _) => const SizedBox(width: 12),
              itemBuilder: (context, index) => _HomeCatalogTrackCard(
                track: picks[index].track,
                eyebrow: picks[index].genre,
                onTap: () => context.go(Uri(
                  path: RouteNames.discover,
                  queryParameters: {'q': picks[index].genre},
                ).toString()),
              ),
            ),
          ),
      ],
    );
  }
}

class _HomeLatestReleasesSection extends StatelessWidget {
  const _HomeLatestReleasesSection({required this.tracks, required this.loading});
  final List<IndieCatalogTrack> tracks;
  final bool loading;

  @override
  Widget build(BuildContext context) {
    if (!loading && tracks.isEmpty) return const SizedBox.shrink();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const _SectionHeading(title: 'RILISAN TERBARU'),
        const SizedBox(height: 11),
        if (loading)
          const CatalogLoadingState()
        else
          SizedBox(
            height: 204,
            child: ListView.separated(
              scrollDirection: Axis.horizontal,
              itemCount: tracks.length,
              separatorBuilder: (_, _) => const SizedBox(width: 12),
              itemBuilder: (context, index) => _HomeCatalogTrackCard(
                track: tracks[index],
                eyebrow: tracks[index].genre,
                onTap: () => context.push(Uri(
                  path: RouteNames.artistDetails,
                  queryParameters: {
                    'name': tracks[index].artistName,
                    'genre': tracks[index].genre,
                  },
                ).toString()),
              ),
            ),
          ),
      ],
    );
  }
}

class _HomeCatalogTrackCard extends StatelessWidget {
  const _HomeCatalogTrackCard({required this.track, required this.eyebrow, required this.onTap});
  final IndieCatalogTrack track;
  final String eyebrow;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => SizedBox(
    width: 164,
    child: Material(
      color: const Color(0xFFFFFDF9),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(9),
        side: const BorderSide(color: Color(0x1A181615)),
      ),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(
              child: SizedBox(
                width: double.infinity,
                child: CatalogArtwork(
                  url: track.artistImageUrl ?? track.artworkUrl,
                  fallbackUrl: track.artworkUrl,
                  label: track.title,
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(10, 8, 8, 8),
              child: Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(eyebrow.toUpperCase(), maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(color: Color(0xFFC42537), fontSize: 9, fontWeight: FontWeight.w700)),
                        const SizedBox(height: 2),
                        Text(track.title, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(color: Color(0xFF181615), fontSize: 12, fontWeight: FontWeight.w700)),
                        Text(track.artistName, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(color: Color(0xFF655F5A), fontSize: 10)),
                      ],
                    ),
                  ),
                  if (track.audioUrl?.trim().isNotEmpty == true)
                    IconButton(
                      key: ValueKey('home-track-play-${track.id}'),
                      tooltip: 'Putar ${track.title}',
                      visualDensity: VisualDensity.compact,
                      onPressed: () => InAppAudioPlayerService.instance.playTrack(TrackItem.fromCatalog(track)),
                      color: const Color(0xFFC42537),
                      icon: const Icon(Icons.play_circle_fill_rounded),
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

class _HomeCommunityHighlight extends StatelessWidget {
  const _HomeCommunityHighlight({required this.post, required this.loading});
  final CommunityPost? post;
  final bool loading;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      const _SectionHeading(title: 'SOROTAN KOMUNITAS'),
      const SizedBox(height: 11),
      if (loading)
        const CatalogLoadingState()
      else if (post == null)
        const CatalogEmptyState(title: 'Belum Ada Diskusi Komunitas')
      else
        Material(
          color: const Color(0xFFFFFDF9),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(9),
            side: const BorderSide(color: Color(0x1A181615)),
          ),
          child: InkWell(
            onTap: () => context.go(RouteNames.community),
            borderRadius: BorderRadius.circular(9),
            child: Padding(
              padding: const EdgeInsets.all(14),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(post!.author, style: const TextStyle(color: Color(0xFFC42537), fontWeight: FontWeight.w700, fontSize: 11)),
                  const SizedBox(height: 5),
                  Text(post!.caption, maxLines: 3, overflow: TextOverflow.ellipsis, style: const TextStyle(color: Color(0xFF181615), fontSize: 13, height: 1.4)),
                  const SizedBox(height: 7),
                  Text('${post!.timestamp}  ·  Buka diskusi', style: const TextStyle(color: Color(0xFF655F5A), fontSize: 10)),
                ],
              ),
            ),
          ),
        ),
    ],
  );
}

class _UpcomingConcertsSection extends StatelessWidget {
  const _UpcomingConcertsSection({required this.events, required this.loading, required this.sortOrder});

  final List<ConcertEvent> events;
  final bool loading;
  final _HomeConcertSort sortOrder;

  @override
  Widget build(BuildContext context) {
    final orderedEvents = events.toList()
      ..sort((a, b) => sortOrder == _HomeConcertSort.soonest
          ? a.dateTime.compareTo(b.dateTime)
          : b.dateTime.compareTo(a.dateTime));
    final visibleEvents = orderedEvents.take(2).toList();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _SectionHeading(
          title: 'KONSER MENDATANG',
          actionLabel: 'Lihat Semua',
          onAction: () => context.go(RouteNames.concerts),
        ),
        const SizedBox(height: 12),
        if (loading)
          const CatalogLoadingState()
        else if (visibleEvents.isEmpty)
          const CatalogEmptyState(title: 'Belum Ada Jadwal Konser')
        else if (visibleEvents.length == 1)
          _ConcertCard(event: visibleEvents.first)
        else
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(child: _ConcertCard(event: visibleEvents[0])),
            const SizedBox(width: AppSpacing.sm),
            Expanded(child: _ConcertCard(event: visibleEvents[1])),
          ],
        ),
      ],
    );
  }
}

class _ConcertCard extends StatelessWidget {
  const _ConcertCard({required this.event});
  final ConcertEvent event;

  @override
  Widget build(BuildContext context) => AppPressScale(
    child: Material(
      color: AppColors.homeSurface,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(3),
        side: const BorderSide(color: AppColors.homeBorder),
      ),
      child: InkWell(
        onTap: () => context.push(RouteNames.concertDetailsPath(event.id)),
        borderRadius: BorderRadius.circular(3),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(2),
          child: AspectRatio(
            aspectRatio: 153 / 240,
            child: Stack(
              fit: StackFit.expand,
              children: [
                ConcertEventPoster(event: event),
                const DecoratedBox(
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment.topCenter,
                      end: Alignment.bottomCenter,
                      stops: [0.35, 1],
                      colors: [Color(0x00000000), Color(0xD1000000)],
                    ),
                  ),
                ),
                Positioned(
                  left: 10,
                  right: 8,
                  bottom: 9,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        event.dateLabel.split('\u00B7').first.trim(),
                        style: _bodyStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.w700,
                          color: const Color(0xFFFFFAF6),
                        ),
                      ),
                      Text(
                        event.title.toUpperCase(),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: GoogleFonts.oswald(
                          fontSize: 16,
                          height: 22 / 16,
                          fontWeight: FontWeight.w600,
                          color: const Color(0xFFFFFAF6),
                        ),
                      ),
                      Text(
                        event.venue,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: _bodyStyle(
                          fontSize: 11,
                          color: const Color(0xFFFFFAF6),
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        'LIHAT DETAIL  â†’',
                        style: _bodyStyle(
                          fontSize: 10,
                          fontWeight: FontWeight.w700,
                          color: AppColors.homeAccent,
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
    ),
  );
}

TextStyle _bodyStyle({
  required double fontSize,
  required Color color,
  FontWeight? fontWeight,
  double? height,
}) {
  return GoogleFonts.spaceGrotesk(
    fontSize: fontSize,
    color: color,
    fontWeight: fontWeight ?? FontWeight.w400,
    height: height,
  );
}
