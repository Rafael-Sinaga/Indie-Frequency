import 'dart:async';
import 'package:flutter/foundation.dart';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:go_router/go_router.dart';
import 'package:google_fonts/google_fonts.dart';

import '../../../app/router/router_names.dart';
import '../../../app/theme/app_colors.dart';
import '../../../app/theme/app_decorations.dart';
import '../../../app/theme/app_spacing.dart';
import '../../../app/motion/app_motion.dart';
import '../../../core/auth/auth_gate.dart';
import '../../../core/services/indie_catalog_api_service.dart';
import '../../../core/services/indie_community_service.dart';
import '../../../core/services/in_app_audio_player_service.dart';
import '../../../core/services/indie_concert_service.dart';
import '../../../core/services/indie_story_service.dart';
import '../../../core/services/github_release_service.dart';
import '../../../core/services/push_notification_service.dart';
import '../../../core/supabase/supabase_service.dart';
import '../../../shared/widgets/app_feedback_popup.dart';
import '../../../shared/widgets/app_skeleton.dart';
import '../../../shared/widgets/catalog_empty_state.dart';
import '../../../shared/widgets/catalog_music_widgets.dart';
import '../../../shared/widgets/editorial_refresh_wrapper.dart';
import '../../../shared/widgets/profile_avatar.dart';
import '../../profile/ticket_navigation.dart';
import '../../concerts/data/concert_demo_data.dart';
import '../../concerts/data/demo_booking_store.dart';
import '../../profile/data/local_profile_store.dart';
import '../../community/community_feed_screen.dart' show CreateStorySheet;
import '../../community/data/community_feed_data.dart';
import '../../community/story_viewer_screen.dart';
import '../../community/widgets/community_stories_bar.dart';
import '../../discover/data/demo_artist_data.dart';
import '../data/home_catalog_sections.dart';

enum _HomeConcertSort { soonest }

enum _HomeVibe { all, local, newReleases, popular, chill }

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  final _HomeConcertSort _concertSort = _HomeConcertSort.soonest;
  int _refreshTick = 0;
  IndieCatalogSnapshot _catalog = const IndieCatalogSnapshot();
  Map<String, String> _artistArtwork = const {};
  bool _catalogLoading = true;
  List<ConcertEvent> _concerts = const [];
  bool _concertLoading = true;
  CommunityPost? _communityHighlight;
  List<CommunityPost> _communityPosts = const [];
  bool _communityLoading = true;
  _HomeVibe _selectedVibe = _HomeVibe.all;
  List<CommunityStory> _stories = const [];
  String _currentUserId = 'guest-session';
  String _currentUserName = 'Cerita Anda';
  String? _currentUserAvatar;
  Uint8List? _currentUserAvatarBytes;
  GithubReleaseUpdate? _releaseUpdate;
  bool _updateUnread = false;
  bool _releaseDialogShowing = false;
  bool _releasePromptHandled = false;

  @override
  void initState() {
    super.initState();
    _loadCatalog();
    _loadConcerts();
    _loadCommunityHighlight();
    _loadStories();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      unawaited(PushNotificationService.instance.initialize());
      _checkReleaseUpdate();
    });
  }

  Future<void> _checkReleaseUpdate() async {
    final update = await GithubReleaseService.instance.checkForUpdate();
    if (!mounted) return;
    setState(() {
      _releaseUpdate = update;
      _updateUnread =
          update != null && GithubReleaseService.instance.hasUnreadUpdate;
    });
    if (update == null || _releasePromptHandled) return;
    _releasePromptHandled = true;
    await _showReleaseUpdateDialog(update);
  }

  Future<void> _showReleaseUpdateDialog(GithubReleaseUpdate update) async {
    if (_releaseDialogShowing || !mounted) return;
    _releaseDialogShowing = true;
    final changelog = GithubReleaseService.instance.cleanChangelog(
      update.changelog,
    );
    final shouldUpdate = await showDialog<bool>(
      context: context,
      barrierDismissible: false,
      useRootNavigator: true,
      builder: (dialogContext) => Dialog(
        backgroundColor: Colors.transparent,
        insetPadding: const EdgeInsets.symmetric(horizontal: 24, vertical: 24),
        child: Container(
          padding: const EdgeInsets.all(22),
          decoration: AppDecorations.glossyCard(radius: 24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 6,
                    ),
                    decoration: AppDecorations.glossyChipActive(),
                    child: Text(
                      'UPDATE TERSEDIA',
                      style: _bodyStyle(
                        fontSize: 9,
                        color: Colors.white,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Text(
                    update.version,
                    style: _bodyStyle(
                      fontSize: 11,
                      color: AppColors.homeSecondaryText,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 16),
              Text(
                'Versi ${update.version} tersedia',
                style: _bodyStyle(
                  fontSize: 20,
                  color: AppColors.homePrimaryText,
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: 8),
              Text(
                changelog.isEmpty ? 'Pembaruan aplikasi tersedia.' : changelog,
                maxLines: 4,
                overflow: TextOverflow.ellipsis,
                style: _bodyStyle(
                  fontSize: 13,
                  color: AppColors.homeSecondaryText,
                ),
              ),
              const SizedBox(height: 20),
              SizedBox(
                width: double.infinity,
                child: ElevatedButton(
                  onPressed: () => Navigator.pop(dialogContext, true),
                  style:
                      ElevatedButton.styleFrom(
                        foregroundColor: Colors.white,
                        padding: const EdgeInsets.symmetric(vertical: 13),
                        shape: const StadiumBorder(),
                      ).copyWith(
                        backgroundBuilder:
                            AppDecorations.filledButtonBackground,
                      ),
                  child: const Text('Update'),
                ),
              ),
              const SizedBox(height: 10),
              SizedBox(
                width: double.infinity,
                child: OutlinedButton(
                  onPressed: () async {
                    if (dialogContext.mounted) Navigator.pop(dialogContext);
                  },
                  style:
                      OutlinedButton.styleFrom(
                        foregroundColor: AppColors.homePrimaryText,
                        padding: const EdgeInsets.symmetric(vertical: 13),
                        side: BorderSide.none,
                        shape: const StadiumBorder(),
                      ).copyWith(
                        backgroundBuilder:
                            AppDecorations.secondaryButtonBackground,
                      ),
                  child: const Text('Lanjut jelajah'),
                ),
              ),
            ],
          ),
        ),
      ),
    );
    _releaseDialogShowing = false;
    if (shouldUpdate == true) {
      await GithubReleaseService.instance.openUpdate();
      if (mounted) setState(() => _updateUnread = false);
    }
  }

  Future<void> _loadStories() async {
    final profile = await LocalProfileStore().load();
    final avatar = await LocalProfileStore().loadAvatarUrl();
    final avatarBytes = await LocalProfileStore().loadAvatarBytes();
    final remoteProfile =
        avatarBytes == null && (avatar?.trim().isNotEmpty != true)
        ? await SupabaseService.fetchProfile().catchError((_) => null)
        : null;
    final resolvedAvatar = avatar?.trim().isNotEmpty == true
        ? avatar
        : SupabaseService.normalizeAvatarUrl(remoteProfile?['avatar_url']);
    final followed = await LocalProfileStore().loadFollowedArtistNames();
    final userId = SupabaseService.currentUser?.id ?? 'guest-session';
    final stories = await IndieStoryService.instance.fetchActiveStories(
      viewerId: userId,
    );
    if (!mounted) return;
    final following = followed.map((name) => name.trim().toLowerCase()).toSet();
    setState(() {
      _currentUserId = userId;
      _currentUserName = (profile['name'] as String?)?.trim().isNotEmpty == true
          ? (profile['name'] as String).trim()
          : 'Cerita Anda';
      _currentUserAvatar = resolvedAvatar;
      _currentUserAvatarBytes = avatarBytes;
      _stories = stories
          .where(
            (story) =>
                story.ownerId == userId ||
                (story.authorRole == 'artist' &&
                    following.contains(story.userName.trim().toLowerCase())) ||
                LocalProfileStore.followedCommunityPeople.value.contains(
                  story.ownerId,
                ),
          )
          .toList(growable: false);
    });
  }

  Future<void> _createStory() async {
    if (!requireAuthPrompt(context)) return;
    final draft = await Navigator.of(context, rootNavigator: true)
        .push<CommunityStory>(
          MaterialPageRoute(
            fullscreenDialog: true,
            builder: (_) => const CreateStorySheet(),
          ),
        );
    if (!mounted || draft == null) return;
    final story = await IndieStoryService.instance.createStory(
      authorId: _currentUserId,
      authorName: _currentUserName,
      authorAvatar: _currentUserAvatar,
      authorRole: 'user',
      caption: draft.caption,
      imageBytes: draft.imageBytes,
      trackTitle: draft.trackTitle,
      artistName: draft.artistName,
      trackAttachment: draft.trackAttachment,
    );
    if (!mounted) return;
    setState(() => _stories = [story, ..._stories]);
    if (story.isSessionOnly) {
      await AppFeedbackPopup.warning(
        context,
        title: 'Cerita Tersimpan',
        message:
            'Cerita tersimpan di perangkat ini. Supabase belum menerima publikasinya.',
      );
    }
  }

  Future<void> _openStory(CommunityStory story) async {
    final index = _stories.indexWhere((item) => item.id == story.id);
    if (index < 0) return;
    final deleted = await openStoryViewer(
      context,
      stories: _stories,
      initialIndex: index,
      onViewed: (id) async {
        final viewed = _stories.firstWhere((item) => item.id == id);
        final recorded = await IndieStoryService.instance.recordView(
          viewed,
          viewerId: _currentUserId,
          viewerName: _currentUserName,
        );
        if (mounted && recorded)
          setState(
            () => _stories = _stories
                .map(
                  (item) =>
                      item.id == id ? item.copyWith(isViewed: true) : item,
                )
                .toList(),
          );
      },
    );
    if (deleted == true) await _loadStories();
  }

  Future<void> _loadConcerts({bool forceRefresh = false}) async {
    final events = await IndieConcertService.instance.fetchConcerts(
      forceRefresh: forceRefresh,
    );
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
    final artwork = await Future.wait(
      catalog.artists.map((artist) async {
        final existing = artist.imageUrl?.trim();
        if (existing != null && Uri.tryParse(existing)?.hasScheme == true)
          return MapEntry(artist.name.toLowerCase(), existing);
        final url = await IndieCatalogApiService.instance.lookupArtistArtwork(
          artist.name,
        );
        return url == null ? null : MapEntry(artist.name.toLowerCase(), url);
      }),
    );
    if (!mounted) return;
    setState(() {
      _catalog = catalog;
      _artistArtwork = Map.unmodifiable({
        for (final entry in artwork.whereType<MapEntry<String, String>>())
          entry.key: entry.value,
      });
      _catalogLoading = false;
    });
  }

  Future<void> _loadCommunityHighlight() async {
    final posts = await IndieCommunityService.instance.fetchPosts();
    if (!mounted) return;
    setState(() {
      _communityPosts = posts;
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
      _loadStories(),
    ]);
    if (!mounted) return;
    setState(() => _refreshTick++);
  }

  IndieCatalogSnapshot _catalogForSelectedVibe() {
    if (_selectedVibe == _HomeVibe.all || _selectedVibe == _HomeVibe.popular) {
      return _catalog;
    }
    final artists = switch (_selectedVibe) {
      _HomeVibe.local =>
        _catalog.artists.where(_isIndonesianArtist).toList(growable: false),
      _ => _catalog.artists,
    };
    final artistNames = artists
        .map((artist) => artist.name.toLowerCase())
        .toSet();
    final tracks = switch (_selectedVibe) {
      _HomeVibe.local =>
        _catalog.tracks
            .where(
              (track) => artistNames.contains(track.artistName.toLowerCase()),
            )
            .toList(growable: false),
      _HomeVibe.newReleases =>
        _catalog.tracks
            .where((track) => track.releaseDate != null)
            .toList(growable: false),
      _HomeVibe.chill =>
        _catalog.tracks
            .where((track) {
              final genre = track.genre.toLowerCase();
              return const [
                'chill',
                'lo-fi',
                'lofi',
                'folk',
                'acoustic',
                'ambient',
                'dream pop',
                'bedroom pop',
              ].any(genre.contains);
            })
            .toList(growable: false),
      _ => _catalog.tracks,
    };
    final visibleArtistNames = tracks
        .map((track) => track.artistName.toLowerCase())
        .toSet();
    final visibleArtists = _selectedVibe == _HomeVibe.local
        ? artists
        : _catalog.artists
              .where(
                (artist) =>
                    visibleArtistNames.contains(artist.name.toLowerCase()),
              )
              .toList(growable: false);
    if (visibleArtists.isEmpty && tracks.isEmpty && !_catalog.isEmpty) {
      return _catalog;
    }
    return IndieCatalogSnapshot(artists: visibleArtists, tracks: tracks);
  }

  bool _isIndonesianArtist(DemoArtistProfile artist) =>
      '${artist.location ?? ''} ${artist.origin ?? ''}'.toLowerCase().contains(
        'indonesia',
      );

  @override
  Widget build(BuildContext context) {
    final filteredCatalog = _catalogForSelectedVibe();
    final sections = HomeCatalogSections.fromSnapshot(filteredCatalog);
    final popularPost = _communityPosts.isEmpty
        ? null
        : (_communityPosts.toList()..sort((a, b) => b.likes.compareTo(a.likes)))
              .first;
    final communityHighlight = _selectedVibe == _HomeVibe.popular
        ? popularPost
        : _communityHighlight;
    final localArtist = _catalog.artists.where(_isIndonesianArtist).firstOrNull;
    final localConcert = _concerts.firstOrNull;
    final concertSpotlight =
        localArtist == null &&
            localConcert != null &&
            localConcert.location.toLowerCase().contains('indonesia')
        ? DemoArtistProfile(
            name: localConcert.artist,
            imageUrl: localConcert.artistImageUrl ?? localConcert.posterUrl,
            genre: localConcert.genre,
            location: localConcert.location,
            origin: localConcert.location,
            bio: localConcert.artistDescription,
            releases: const [],
            gallery: const [],
            similar: const [],
          )
        : null;
    final spotlight =
        localArtist ??
        concertSpotlight ??
        sections.musicians.firstOrNull ??
        sections.featuredArtist;
    final spotlightIsLocal = localArtist != null || concertSpotlight != null;
    final homeContent = <Widget>[
      _HomeHeader(
        update: _releaseUpdate,
        updateUnread: _updateUnread,
        onRead: () => setState(() => _updateUnread = false),
      ),
      const SizedBox(height: 16),
      CommunityStoriesBar(
        key: const ValueKey('home-stories-bar'),
        scrollKey: const ValueKey('home-story-scroll'),
        stories: _stories,
        currentUserId: _currentUserId,
        currentUserName: _currentUserName,
        currentUserAvatar: _currentUserAvatar,
        currentUserAvatarBytes: _currentUserAvatarBytes,
        onAdd: _createStory,
        onOpen: _openStory,
      ),
      const SizedBox(height: 20),
      _RadarHero(
        tracks: sections.heroTracks,
        artist: sections.featuredArtist,
        loading: _catalogLoading,
      ),
      const SizedBox(height: 15),
      _QuickVibePills(
        selected: _selectedVibe,
        onSelected: (vibe) => setState(() => _selectedVibe = vibe),
      ),
      if (_catalogLoading || sections.musicians.isNotEmpty) ...[
        const SizedBox(height: 28),
        _ArtistSection(
          artists: sections.musicians,
          artworkUrls: _artistArtwork,
          tracks: _catalog.tracks,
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
          title: switch (_selectedVibe) {
            _HomeVibe.local => 'FREKUENSI LOKAL',
            _HomeVibe.newReleases => 'BARU DIRILIS',
            _HomeVibe.chill => 'PILIHAN CHILL',
            _ => 'RILISAN PILIHAN',
          },
        ),
      ],
      if (spotlight != null) ...[
        const SizedBox(height: 28),
        _FeaturedArtistSpotlight(
          artist: spotlight,
          tracks: _catalog.tracks,
          isLocal: spotlightIsLocal,
        ),
      ],
      const SizedBox(height: 28),
      _UpcomingConcertsSection(
        events: _concerts,
        loading: _concertLoading,
        sortOrder: _concertSort,
      ),
      const SizedBox(height: 28),
      _HomeCommunityHighlight(
        post: communityHighlight,
        loading: _communityLoading,
      ),
    ];
    return Scaffold(
      backgroundColor: AppColors.homeBackground,
      body: SafeArea(
        bottom: false,
        child: EditorialRefreshWrapper(
          onRefresh: _handleRefresh,
          child: ValueListenableBuilder<TrackItem?>(
            valueListenable:
                InAppAudioPlayerService.instance.activeTrackNotifier,
            builder: (context, activeTrack, _) => ListView(
              key: ValueKey('home-feed-$_refreshTick'),
              physics: const AlwaysScrollableScrollPhysics(
                parent: BouncingScrollPhysics(),
              ),
              padding: EdgeInsets.fromLTRB(
                20,
                24,
                20,
                MediaQuery.paddingOf(context).bottom +
                    110 +
                    (activeTrack == null ? 0 : 96),
              ),
              children: homeContent,
            ),
          ),
        ),
      ),
    );
  }
}

class _HomeHeader extends StatelessWidget {
  const _HomeHeader({
    required this.update,
    required this.updateUnread,
    required this.onRead,
  });
  final GithubReleaseUpdate? update;
  final bool updateUnread;
  final VoidCallback onRead;
  @override
  Widget build(BuildContext context) {
    final hour = DateTime.now().hour;
    final greeting = hour < 11
        ? 'Selamat pagi'
        : hour < 15
        ? 'Selamat siang'
        : hour < 18
        ? 'Selamat sore'
        : 'Selamat malam';
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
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
                IconButton(
                  tooltip: 'Notifikasi',
                  onPressed: () async {
                    await GithubReleaseService.instance.markRead();
                    onRead();
                    await PushNotificationService.instance
                        .refreshUnreadNotifications();
                    if (!context.mounted) return;
                    await showModalBottomSheet<void>(
                      context: context,
                      showDragHandle: true,
                      isScrollControlled: true,
                      backgroundColor: AppColors.homeSurface,
                      builder: (_) => _NotificationCenterSheet(
                        update: update,
                        onRead: onRead,
                      ),
                    );
                  },
                  icon: Stack(
                    clipBehavior: Clip.none,
                    children: [
                      Icon(Icons.notifications_none_rounded),
                      if (updateUnread)
                        Positioned(
                          right: -1,
                          top: 0,
                          child: CircleAvatar(
                            radius: 5,
                            backgroundColor: Colors.white,
                            child: CircleAvatar(
                              radius: 3.5,
                              backgroundColor: AppColors.crimson,
                            ),
                          ),
                        ),
                      ValueListenableBuilder<bool>(
                        valueListenable: PushNotificationService
                            .instance
                            .hasUnreadSocialNotifications,
                        builder: (context, hasUnreadSocial, _) =>
                            hasUnreadSocial
                            ? const Positioned(
                                right: -1,
                                top: 0,
                                child: CircleAvatar(
                                  radius: 5,
                                  backgroundColor: Colors.white,
                                  child: CircleAvatar(
                                    radius: 3.5,
                                    backgroundColor: AppColors.crimson,
                                  ),
                                ),
                              )
                            : const SizedBox.shrink(),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: AppSpacing.xs),
                _HeaderIconButton(
                  label: 'Tiket saya',
                  iconPath: 'assets/icons/tickets.svg',
                  bordered: false,
                  onTap: () => openMyTickets(context),
                ),
                const SizedBox(width: AppSpacing.sm),
                ValueListenableBuilder<int>(
                  valueListenable: LocalProfileStore.revision,
                  builder: (context, _, _) => FutureBuilder<List<Object?>>(
                    future: Future.wait<Object?>([
                      LocalProfileStore().loadAvatarBytes(),
                      LocalProfileStore().loadAvatarUrl(),
                    ]),
                    builder: (context, snapshot) {
                      final bytes = snapshot.data?.first as Uint8List?;
                      final avatarUrl = snapshot.data?.last as String?;
                      return Semantics(
                        button: true,
                        label: 'Profil',
                        child: AppPressScale(
                          child: InkWell(
                            onTap: () => context.go(RouteNames.profile),
                            borderRadius: BorderRadius.circular(20),
                            child: ProfileAvatar(
                              size: 40,
                              displayName: 'Profil',
                              avatarBytes: bytes,
                              avatarUrl: avatarUrl,
                              fallback: const Icon(
                                Icons.person_outline_rounded,
                                color: Color(0xFF77716C),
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
        ),
        const SizedBox(height: 15),
        Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    greeting,
                    style: GoogleFonts.oswald(
                      fontSize: 24,
                      fontWeight: FontWeight.w600,
                      color: AppColors.homePrimaryText,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    'Temukan suara baru dari skena indie hari ini.',
                    style: _bodyStyle(
                      fontSize: 12,
                      color: AppColors.homeSecondaryText,
                    ),
                  ),
                ],
              ),
            ),
            AppPressScale(
              child: IconButton(
                tooltip: 'Cari musik',
                onPressed: () => context.go(RouteNames.discover),
                icon: const Icon(
                  Icons.search_rounded,
                  color: AppColors.homeAccent,
                ),
                style: IconButton.styleFrom(
                  backgroundColor: AppColors.homeSurface,
                  shape: const CircleBorder(),
                ),
              ),
            ),
          ],
        ),
      ],
    );
  }
}

Future<void> _showThesisNoticeDialog(BuildContext context) => showDialog<void>(
  context: context,
  builder: (dialogContext) => Dialog(
    backgroundColor: Colors.transparent,
    insetPadding: const EdgeInsets.symmetric(horizontal: 24, vertical: 24),
    child: Container(
      padding: const EdgeInsets.all(22),
      decoration: AppDecorations.glossyCard(radius: 24),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
            decoration: AppDecorations.glossyChipActive(),
            child: Text(
              'INFO TESTING',
              style: _bodyStyle(
                fontSize: 9,
                color: Colors.white,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
          const SizedBox(height: 16),
          Text(
            'Tentang Versi Uji Coba (Skripsi)',
            style: _bodyStyle(
              fontSize: 20,
              color: AppColors.homePrimaryText,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 10),
          Text(
            'Selamat datang di Indie Frequency! Aplikasi ini dikembangkan sebagai bagian dari penelitian tugas akhir (skripsi) dan saat ini berada dalam tahap pengujian pengguna (testing). Seluruh fitur dapat dicoba secara bebas untuk keperluan evaluasi. Jika Anda menemukan kendala atau memiliki masukan, silakan sampaikan melalui kuesioner penelitian. Terima kasih atas partisipasi Anda!',
            style: _bodyStyle(fontSize: 13, color: AppColors.homeSecondaryText),
          ),
          const SizedBox(height: 20),
          SizedBox(
            width: double.infinity,
            child: ElevatedButton(
              onPressed: () => Navigator.pop(dialogContext),
              style:
                  ElevatedButton.styleFrom(
                    foregroundColor: Colors.white,
                    padding: const EdgeInsets.symmetric(vertical: 13),
                    shape: const StadiumBorder(),
                  ).copyWith(
                    backgroundBuilder: AppDecorations.filledButtonBackground,
                  ),
              child: const Text('Mengerti'),
            ),
          ),
        ],
      ),
    ),
  ),
);

class _ThesisNoticeCard extends StatelessWidget {
  const _ThesisNoticeCard({required this.onTap});
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => Material(
    color: Colors.transparent,
    child: InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(18),
      child: Container(
        padding: const EdgeInsets.all(16),
        decoration: AppDecorations.glossyCard(radius: 18),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
              decoration: AppDecorations.glossyChipActive(),
              child: Text(
                'INFO TESTING',
                style: _bodyStyle(
                  fontSize: 9,
                  color: Colors.white,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
            const SizedBox(height: 12),
            Text(
              'Tentang Versi Uji Coba (Skripsi)',
              style: _bodyStyle(
                fontSize: 15,
                color: AppColors.homePrimaryText,
                fontWeight: FontWeight.w700,
              ),
            ),
            const SizedBox(height: 5),
            Text(
              'Aplikasi ini sedang dalam tahap pengujian pengguna. Ketuk untuk membaca informasi selengkapnya.',
              style: _bodyStyle(
                fontSize: 12,
                color: AppColors.homeSecondaryText,
              ),
            ),
          ],
        ),
      ),
    ),
  );
}

class _NotificationCenterSheet extends StatelessWidget {
  const _NotificationCenterSheet({required this.update, required this.onRead});

  final GithubReleaseUpdate? update;
  final VoidCallback onRead;

  @override
  Widget build(BuildContext context) => DraggableScrollableSheet(
    initialChildSize: .82,
    minChildSize: .45,
    maxChildSize: .95,
    expand: false,
    builder: (sheetContext, scrollController) => SafeArea(
      child: ListView(
        controller: scrollController,
        padding: const EdgeInsets.fromLTRB(22, 12, 22, 32),
        children: [
          Text(
            'NOTIFIKASI',
            style: GoogleFonts.oswald(
              fontSize: 20,
              fontWeight: FontWeight.w700,
              color: AppColors.homePrimaryText,
            ),
          ),
          const SizedBox(height: 16),
          _ThesisNoticeCard(
            onTap: () => _showThesisNoticeDialog(sheetContext),
          ),
          const SizedBox(height: 12),
          if (update != null)
            _ReleaseNotificationCard(
              update: update!,
              onUpdate: () async {
                await GithubReleaseService.instance.openUpdate();
                if (sheetContext.mounted) Navigator.pop(sheetContext);
                onRead();
              },
            ),
          const SizedBox(height: 18),
          const _SocialActivitySection(),
        ],
      ),
    ),
  );
}

class _SocialActivitySection extends StatefulWidget {
  const _SocialActivitySection();

  @override
  State<_SocialActivitySection> createState() => _SocialActivitySectionState();
}

class _SocialActivitySectionState extends State<_SocialActivitySection> {
  late Future<List<InAppNotification>> _notifications;

  @override
  void initState() {
    super.initState();
    _notifications = PushNotificationService.instance.fetchNotifications();
  }

  Future<void> _openNotification(InAppNotification notification) async {
    await PushNotificationService.instance.handleNotificationTap({
      ...notification.data,
      'notification_id': notification.id,
    });
    if (!mounted) return;
    setState(() {
      _notifications = PushNotificationService.instance.fetchNotifications();
    });
  }

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Text(
        'AKTIVITAS SOSIAL',
        style: GoogleFonts.oswald(
          fontSize: 17,
          fontWeight: FontWeight.w700,
          color: AppColors.homePrimaryText,
        ),
      ),
      const SizedBox(height: 8),
      FutureBuilder<List<InAppNotification>>(
        future: _notifications,
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Padding(
              padding: EdgeInsets.symmetric(vertical: 18),
              child: Center(child: CircularProgressIndicator()),
            );
          }
          final notifications = snapshot.data ?? const <InAppNotification>[];
          if (notifications.isEmpty) {
            return const ListTile(
              contentPadding: EdgeInsets.zero,
              leading: Icon(
                Icons.notifications_none_rounded,
                color: AppColors.homeAccent,
              ),
              title: Text('Belum ada aktivitas sosial.'),
              subtitle: Text('Notifikasi follow dan pesan akan muncul di sini.'),
            );
          }
          return Column(
            children: [
              for (final notification in notifications)
                Container(
                  margin: const EdgeInsets.only(bottom: 8),
                  decoration: AppDecorations.glossyCard(radius: 16),
                  child: ListTile(
                    onTap: () => _openNotification(notification),
                    leading: Icon(
                      notification.isRead
                          ? Icons.notifications_none_rounded
                          : Icons.notifications_active_rounded,
                      color: notification.isRead
                          ? AppColors.homeSecondaryText
                          : AppColors.crimson,
                    ),
                    title: Text(
                      notification.title,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        color: AppColors.homePrimaryText,
                        fontWeight: notification.isRead
                            ? FontWeight.w500
                            : FontWeight.w700,
                      ),
                    ),
                    subtitle: Text(
                      notification.body.isEmpty
                          ? 'Ketuk untuk melihat aktivitas.'
                          : notification.body,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                    ),
                    trailing: notification.isRead
                        ? null
                        : const CircleAvatar(
                            radius: 4,
                            backgroundColor: AppColors.crimson,
                          ),
                  ),
                ),
            ],
          );
        },
      ),
    ],
  );
}

class _ReleaseNotificationCard extends StatelessWidget {
  const _ReleaseNotificationCard({
    required this.update,
    required this.onUpdate,
  });

  final GithubReleaseUpdate update;
  final VoidCallback onUpdate;

  @override
  Widget build(BuildContext context) {
    final changelog = GithubReleaseService.instance.cleanChangelog(
      update.changelog,
    );
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: AppDecorations.glossyCard(radius: 18),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 5,
                ),
                decoration: AppDecorations.glossyChipActive(),
                child: Text(
                  'Update',
                  style: _bodyStyle(
                    fontSize: 10,
                    color: Colors.white,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 6,
                  ),
                  decoration: AppDecorations.glossyChipInactive(),
                  child: Text(
                    '${update.version} • Indie Frequency',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: _bodyStyle(
                      fontSize: 10,
                      color: AppColors.homeSecondaryText,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          Text(
            'Versi ${update.version} Tersedia',
            style: _bodyStyle(
              fontSize: 16,
              color: AppColors.homePrimaryText,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            changelog.isEmpty ? 'Pembaruan aplikasi tersedia.' : changelog,
            maxLines: 3,
            overflow: TextOverflow.ellipsis,
            style: _bodyStyle(fontSize: 12, color: AppColors.homeSecondaryText),
          ),
          const SizedBox(height: 10),
          Align(
            alignment: Alignment.centerRight,
            child: ElevatedButton(
              onPressed: onUpdate,
              style:
                  ElevatedButton.styleFrom(
                    foregroundColor: Colors.white,
                    padding: const EdgeInsets.symmetric(
                      horizontal: 18,
                      vertical: 9,
                    ),
                    shape: const StadiumBorder(),
                  ).copyWith(
                    backgroundBuilder: AppDecorations.filledButtonBackground,
                  ),
              child: const Text('Update'),
            ),
          ),
        ],
      ),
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

class _QuickVibePills extends StatelessWidget {
  const _QuickVibePills({required this.selected, required this.onSelected});
  final _HomeVibe selected;
  final ValueChanged<_HomeVibe> onSelected;

  static const _items = <(_HomeVibe, String)>[
    (_HomeVibe.all, 'Semua'),
    (_HomeVibe.local, 'Lokal'),
    (_HomeVibe.newReleases, 'Baru Rilis'),
    (_HomeVibe.popular, 'Paling Ramai'),
    (_HomeVibe.chill, 'Chill'),
  ];

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(bottom: 10),
    child: SizedBox(
      height: 40,
      child: ListView.separated(
        key: const ValueKey('home-quick-vibes'),
        scrollDirection: Axis.horizontal,
        itemCount: _items.length,
        separatorBuilder: (_, _) => const SizedBox(width: 8),
        itemBuilder: (context, index) {
          final item = _items[index];
          final active = item.$1 == selected;
          return AppPressScale(
            child: AnimatedContainer(
              duration: AppMotion.stateDuration,
              curve: AppMotion.easeOut,
              decoration: active
                  ? AppDecorations.glossyChipActive()
                  : AppDecorations.glossyChipInactive(),
              child: Material(
                color: Colors.transparent,
                child: InkWell(
                  onTap: () => onSelected(item.$1),
                  borderRadius: BorderRadius.circular(999),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 15,
                      vertical: 9,
                    ),
                    child: Text(
                      item.$2,
                      style: _bodyStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.w700,
                        color: active
                            ? const Color(0xFFFFFAF6)
                            : AppColors.homeSecondaryText,
                      ),
                    ),
                  ),
                ),
              ),
            ),
          );
        },
      ),
    ),
  );
}

class _HomeSectionEntrance extends StatefulWidget {
  const _HomeSectionEntrance({required this.index, required this.child});
  final int index;
  final Widget child;

  @override
  State<_HomeSectionEntrance> createState() => _HomeSectionEntranceState();
}

class _HomeSectionEntranceState extends State<_HomeSectionEntrance>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 320),
  );
  late final Animation<double> _opacity = CurvedAnimation(
    parent: _controller,
    curve: Curves.easeOutCubic,
  );
  late final Animation<Offset> _offset = Tween(
    begin: const Offset(0, .035),
    end: Offset.zero,
  ).animate(_opacity);
  Timer? _entranceDelay;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      if (MediaQuery.disableAnimationsOf(context)) {
        _controller.value = 1;
      } else {
        _entranceDelay = Timer(Duration(milliseconds: widget.index * 45), () {
          if (mounted) _controller.forward();
        });
      }
    });
  }

  @override
  void dispose() {
    _entranceDelay?.cancel();
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => FadeTransition(
    opacity: _opacity,
    child: SlideTransition(position: _offset, child: widget.child),
  );
}

class _HomeHorizontalSkeleton extends StatelessWidget {
  const _HomeHorizontalSkeleton({required this.height, this.cardWidth = 150});
  final double height;
  final double cardWidth;

  @override
  Widget build(BuildContext context) => SizedBox(
    height: height,
    child: ListView.separated(
      scrollDirection: Axis.horizontal,
      itemCount: 3,
      separatorBuilder: (_, _) => const SizedBox(width: 12),
      itemBuilder: (context, index) => SizedBox(
        width: cardWidth,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            AppSkeleton(
              width: cardWidth,
              height: height - 62,
              borderRadius: 16,
            ),
            const SizedBox(height: 10),
            const AppSkeleton(width: 120, height: 13, borderRadius: 6),
            const SizedBox(height: 7),
            const AppSkeleton(width: 82, height: 11, borderRadius: 6),
          ],
        ),
      ),
    ),
  );
}

class _RadarHero extends StatefulWidget {
  const _RadarHero({
    required this.tracks,
    required this.artist,
    required this.loading,
  });

  final List<IndieCatalogTrack> tracks;
  final DemoArtistProfile? artist;
  final bool loading;

  @override
  State<_RadarHero> createState() => _RadarHeroState();
}

class _RadarHeroState extends State<_RadarHero> {
  late final PageController _pageController;
  Timer? _autoScrollTimer;
  bool _isInteracting = false;
  int _page = 0;

  @override
  void initState() {
    super.initState();
    _pageController = PageController(viewportFraction: .9);
    _syncAutoScroll();
  }

  @override
  void didUpdateWidget(covariant _RadarHero oldWidget) {
    super.didUpdateWidget(oldWidget);
    final oldTrackIds = oldWidget.tracks.map((track) => track.id).join('|');
    final newTrackIds = widget.tracks.map((track) => track.id).join('|');
    if (oldTrackIds != newTrackIds) {
      _page = 0;
      if (_pageController.hasClients) _pageController.jumpToPage(0);
      _syncAutoScroll();
    }
    if (widget.tracks.length <= 1 && _page != 0) {
      _page = 0;
      if (_pageController.hasClients) _pageController.jumpToPage(0);
    }
  }

  @override
  void dispose() {
    _autoScrollTimer?.cancel();
    _pageController.dispose();
    super.dispose();
  }

  void _syncAutoScroll() {
    _autoScrollTimer?.cancel();
    if (widget.tracks.length < 2) return;
    _autoScrollTimer = Timer.periodic(const Duration(seconds: 4), (_) {
      if (!mounted || _isInteracting || !_pageController.hasClients) return;
      final count = widget.tracks.length;
      final next = _page + 1 < count ? _page + 1 : 0;
      _pageController.animateToPage(
        next,
        duration: const Duration(milliseconds: 500),
        curve: Curves.easeInOutCubic,
      );
    });
  }

  void _pauseAutoScroll() {
    _isInteracting = true;
    _autoScrollTimer?.cancel();
  }

  void _resumeAutoScroll() {
    if (!_isInteracting) return;
    _isInteracting = false;
    _syncAutoScroll();
  }

  void _openArtist(String name, String genre) {
    final query = Uri(queryParameters: {'name': name, 'genre': genre}).query;
    context.push('${RouteNames.artistDetails}?$query');
  }

  @override
  Widget build(BuildContext context) {
    final pageCount = widget.tracks.isNotEmpty
        ? widget.tracks.length
        : widget.artist == null
        ? 1
        : 1;
    return SizedBox(
      key: const ValueKey('home-featured-hero'),
      height: 340,
      child: Column(
        children: [
          Expanded(
            child: ClipRRect(
              borderRadius: BorderRadius.circular(20),
              child: Listener(
                onPointerDown: (_) => _pauseAutoScroll(),
                onPointerUp: (_) => _resumeAutoScroll(),
                onPointerCancel: (_) => _resumeAutoScroll(),
                child: PageView.builder(
                  key: const ValueKey('home-highlight-carousel'),
                  controller: _pageController,
                  padEnds: false,
                  itemCount: pageCount,
                  onPageChanged: (page) => setState(() => _page = page),
                  itemBuilder: (context, index) {
                    final track = widget.tracks.isEmpty
                        ? null
                        : widget.tracks[index];
                    final artist = track == null ? widget.artist : null;
                    final artistName = track?.artistName ?? artist?.name;
                    final title = track?.title ?? artist?.name;
                    final genre = track?.genre ?? artist?.genre ?? 'Indie';
                    final imageUrl =
                        track?.artworkUrl ??
                        track?.artistImageUrl ??
                        artist?.imageUrl;
                    final canPlay = track?.audioUrl?.trim().isNotEmpty == true;

                    return Padding(
                      padding: const EdgeInsets.only(right: 12, bottom: 3),
                      child: Material(
                        key: ValueKey('home-highlight-slide-$index'),
                        color: const Color(0xFF21191A),
                        borderRadius: BorderRadius.circular(18),
                        clipBehavior: Clip.antiAlias,
                        child: InkWell(
                          onTap: artistName == null
                              ? null
                              : () => _openArtist(artistName, genre),
                          child: Stack(
                            fit: StackFit.passthrough,
                            children: [
                              CatalogArtwork(
                                url: imageUrl,
                                fallbackUrl:
                                    track?.artistImageUrl ?? track?.artworkUrl,
                                textFreeFallback: true,
                                label: title ?? 'Musik',
                              ),
                              const DecoratedBox(
                                decoration: BoxDecoration(
                                  gradient: LinearGradient(
                                    begin: Alignment.topCenter,
                                    end: Alignment.bottomCenter,
                                    colors: [
                                      Color(0x12000000),
                                      Color(0x40000000),
                                      Color(0xE6000000),
                                    ],
                                    stops: [0, .42, 1],
                                  ),
                                ),
                              ),
                              if (widget.loading)
                                const Padding(
                                  padding: EdgeInsets.all(16),
                                  child: AppSkeleton(
                                    height: 260,
                                    borderRadius: 16,
                                  ),
                                )
                              else if (artistName == null)
                                const Center(
                                  child: Padding(
                                    padding: EdgeInsets.all(20),
                                    child: CatalogEmptyState(
                                      title: 'Katalog Musisi Belum Tersedia',
                                    ),
                                  ),
                                )
                              else
                                Positioned(
                                  left: 18,
                                  right: 18,
                                  bottom: 17,
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      Container(
                                        padding: const EdgeInsets.symmetric(
                                          horizontal: 9,
                                          vertical: 5,
                                        ),
                                        decoration: BoxDecoration(
                                          color: const Color(0xFFF3DDE0),
                                          borderRadius: BorderRadius.circular(
                                            20,
                                          ),
                                        ),
                                        child: Text(
                                          genre.toUpperCase(),
                                          maxLines: 1,
                                          overflow: TextOverflow.ellipsis,
                                          style: const TextStyle(
                                            color: Color(0xFFC42537),
                                            fontSize: 10,
                                            fontWeight: FontWeight.w700,
                                          ),
                                        ),
                                      ),
                                      const SizedBox(height: 8),
                                      Text(
                                        artistName,
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                        style: const TextStyle(
                                          color: Colors.white,
                                          fontSize: 13,
                                          fontWeight: FontWeight.w600,
                                        ),
                                      ),
                                      const SizedBox(height: 2),
                                      Text(
                                        title ?? 'Temukan rilisan terbaru',
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                        style: const TextStyle(
                                          color: Colors.white,
                                          fontSize: 23,
                                          fontWeight: FontWeight.w800,
                                        ),
                                      ),
                                      const SizedBox(height: 9),
                                      FilledButton.icon(
                                        key: ValueKey(
                                          'home-highlight-play-$index',
                                        ),
                                        onPressed: () {
                                          if (track != null && canPlay) {
                                            InAppAudioPlayerService.instance
                                                .playTrack(
                                                  TrackItem.fromCatalog(track),
                                                );
                                          } else {
                                            AppFeedbackPopup.warning(
                                              context,
                                              title: 'Pratinjau Belum Tersedia',
                                              message:
                                                  'Pratinjau audio belum tersedia untuk rilisan ini.',
                                            );
                                          }
                                        },
                                        icon: const Icon(
                                          Icons.play_arrow_rounded,
                                        ),
                                        label: const Text('Dengarkan'),
                                        style: FilledButton.styleFrom(
                                          backgroundColor: const Color(
                                            0xFFC42537,
                                          ),
                                          foregroundColor: Colors.white,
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
                  },
                ),
              ),
            ),
          ),
          if (pageCount > 1) ...[
            const SizedBox(height: 9),
            Row(
              key: const ValueKey('home-highlight-page-indicator'),
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                for (var index = 0; index < pageCount; index++)
                  AnimatedContainer(
                    key: ValueKey('home-highlight-dot-$index'),
                    duration: const Duration(milliseconds: 180),
                    width: index == _page ? 18 : 6,
                    height: 6,
                    margin: const EdgeInsets.symmetric(horizontal: 3),
                    decoration: BoxDecoration(
                      color: index == _page
                          ? AppColors.homeAccent
                          : AppColors.homeBorder,
                      borderRadius: BorderRadius.circular(99),
                    ),
                  ),
              ],
            ),
          ],
        ],
      ),
    );
  }
}

class _ArtistSection extends StatelessWidget {
  const _ArtistSection({
    required this.artists,
    required this.artworkUrls,
    required this.tracks,
    required this.loading,
    required this.onSeeAll,
  });

  final List<DemoArtistProfile> artists;
  final Map<String, String> artworkUrls;
  final List<IndieCatalogTrack> tracks;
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
          const _HomeHorizontalSkeleton(height: 214, cardWidth: 164)
        else if (artists.isEmpty)
          const CatalogEmptyState()
        else
          _HomeSectionEntrance(
            index: 1,
            child: SizedBox(
              height: 238,
              child: ListView.separated(
                scrollDirection: Axis.horizontal,
                clipBehavior: Clip.none,
                padding: const EdgeInsets.fromLTRB(8, 8, 8, 16),
                itemCount: artists.length,
                separatorBuilder: (_, _) =>
                    const SizedBox(width: AppSpacing.sm),
                itemBuilder: (context, index) {
                  final artist = artists[index];
                  final artistKey = artist.name.trim().toLowerCase();
                  final primaryImageUrl = artist.imageUrl?.trim();
                  String? catalogCover = artist.releases
                      .map((release) => release.coverUrl?.trim())
                      .whereType<String>()
                      .where((url) => url.isNotEmpty && url != primaryImageUrl)
                      .firstOrNull;
                  for (final track in tracks) {
                    final trackArtistKey = track.artistName
                        .trim()
                        .toLowerCase();
                    if ((trackArtistKey == artistKey ||
                            trackArtistKey.replaceAll(
                                  RegExp(r'[^a-z0-9]'),
                                  '',
                                ) ==
                                artistKey.replaceAll(
                                  RegExp(r'[^a-z0-9]'),
                                  '',
                                )) &&
                        track.artworkUrl?.trim().isNotEmpty == true &&
                        track.artworkUrl!.trim() != primaryImageUrl) {
                      catalogCover ??= track.artworkUrl!.trim();
                    }
                  }
                  return _HomeArtistCard(
                    artist: artist,
                    artworkUrl: artworkUrls[artistKey],
                    fallbackImageUrl: catalogCover,
                    onTap: () {
                      final query = Uri(
                        queryParameters: {
                          'name': artist.name,
                          'genre': artist.genre,
                        },
                      ).query;
                      context.push('${RouteNames.artistDetails}?$query');
                    },
                  );
                },
              ),
            ),
          ),
      ],
    );
  }
}

class _HomeArtistCard extends StatelessWidget {
  const _HomeArtistCard({
    required this.artist,
    required this.artworkUrl,
    required this.fallbackImageUrl,
    required this.onTap,
  });
  final DemoArtistProfile artist;
  final String? artworkUrl;
  final String? fallbackImageUrl;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => AppPressScale(
    child: SizedBox(
      width: 164,
      child: Container(
        decoration: AppDecorations.glossyCard(radius: 16).copyWith(
          boxShadow: const [
            BoxShadow(
              color: Color(0x0F000000),
              blurRadius: 14,
              offset: Offset(0, 6),
            ),
          ],
        ),
        child: Material(
          color: Colors.transparent,
          borderRadius: BorderRadius.circular(16),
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
                      url: artworkUrl ?? artist.imageUrl,
                      fallbackUrl: fallbackImageUrl,
                      label: artist.name,
                      textFreeFallback: true,
                    ),
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.fromLTRB(11, 9, 10, 10),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        artist.name,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: _bodyStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w700,
                          color: AppColors.homePrimaryText,
                        ),
                      ),
                      const SizedBox(height: 3),
                      Text(
                        '${artist.genre} · ${artist.origin ?? artist.location ?? 'Musisi indie'}',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: _bodyStyle(
                          fontSize: 10,
                          color: AppColors.homeSecondaryText,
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

class _FeaturedArtistSpotlight extends StatelessWidget {
  const _FeaturedArtistSpotlight({
    required this.artist,
    required this.tracks,
    required this.isLocal,
  });
  final DemoArtistProfile artist;
  final List<IndieCatalogTrack> tracks;
  final bool isLocal;

  @override
  Widget build(BuildContext context) {
    IndieCatalogTrack? previewTrack;
    for (final track in tracks) {
      if (track.artistName.toLowerCase() == artist.name.toLowerCase() &&
          track.audioUrl?.trim().isNotEmpty == true) {
        previewTrack = track;
        break;
      }
    }
    final image = artist.imageUrl?.trim() ?? '';
    return _HomeSectionEntrance(
      index: 4,
      child: AppPressScale(
        child: Container(
          decoration: AppDecorations.glossyCard(radius: 18),
          child: Material(
            color: Colors.transparent,
            borderRadius: BorderRadius.circular(18),
            clipBehavior: Clip.antiAlias,
            child: InkWell(
              onTap: () => context.push(
                Uri(
                  path: RouteNames.artistDetails,
                  queryParameters: {'name': artist.name, 'genre': artist.genre},
                ).toString(),
              ),
              borderRadius: BorderRadius.circular(18),
              child: Padding(
                padding: const EdgeInsets.all(15),
                child: Row(
                  children: [
                    ClipOval(
                      child: image.isEmpty
                          ? const SizedBox(
                              width: 62,
                              height: 62,
                              child: CatalogAbstractArtwork(),
                            )
                          : Image.network(
                              image,
                              width: 62,
                              height: 62,
                              fit: BoxFit.cover,
                              errorBuilder: (_, _, _) => const SizedBox(
                                width: 62,
                                height: 62,
                                child: CatalogAbstractArtwork(),
                              ),
                            ),
                    ),
                    const SizedBox(width: 13),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(
                            isLocal ? 'SOROTAN MUSISI LOKAL' : 'SOROTAN MUSISI',
                            style: _bodyStyle(
                              fontSize: 9,
                              fontWeight: FontWeight.w700,
                              color: AppColors.homeAccent,
                            ),
                          ),
                          const SizedBox(height: 3),
                          Text(
                            artist.name,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: GoogleFonts.oswald(
                              fontSize: 19,
                              fontWeight: FontWeight.w600,
                              color: AppColors.homePrimaryText,
                            ),
                          ),
                          Text(
                            '${artist.genre} · ${artist.location ?? artist.origin ?? 'Skena independen'}',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: _bodyStyle(
                              fontSize: 10,
                              color: AppColors.homeSecondaryText,
                            ),
                          ),
                          const SizedBox(height: 7),
                          FilledButton.tonalIcon(
                            onPressed: previewTrack == null
                                ? null
                                : () => InAppAudioPlayerService.instance
                                      .playTrack(
                                        TrackItem.fromCatalog(previewTrack!),
                                      ),
                            icon: const Icon(
                              Icons.play_arrow_rounded,
                              size: 17,
                            ),
                            label: Text(
                              previewTrack == null
                                  ? 'Preview belum tersedia'
                                  : 'Putar preview',
                            ),
                            style: FilledButton.styleFrom(
                              minimumSize: const Size(0, 34),
                              padding: const EdgeInsets.symmetric(
                                horizontal: 11,
                              ),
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
      ),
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
          const _HomeHorizontalSkeleton(height: 208, cardWidth: 154)
        else
          _HomeSectionEntrance(
            index: 2,
            child: SizedBox(
              height: 204,
              child: ListView.separated(
                scrollDirection: Axis.horizontal,
                padding: const EdgeInsets.fromLTRB(4, 4, 4, 16),
                itemCount: picks.length,
                separatorBuilder: (_, _) => const SizedBox(width: 14),
                itemBuilder: (context, index) => _HomeCatalogTrackCard(
                  track: picks[index].track,
                  eyebrow: picks[index].genre,
                  onTap: () => context.go(
                    Uri(
                      path: RouteNames.discover,
                      queryParameters: {'q': picks[index].genre},
                    ).toString(),
                  ),
                ),
              ),
            ),
          ),
      ],
    );
  }
}

class _HomeLatestReleasesSection extends StatelessWidget {
  const _HomeLatestReleasesSection({
    required this.tracks,
    required this.loading,
    required this.title,
  });
  final List<IndieCatalogTrack> tracks;
  final bool loading;
  final String title;

  @override
  Widget build(BuildContext context) {
    if (!loading && tracks.isEmpty) return const SizedBox.shrink();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _SectionHeading(title: title),
        const SizedBox(height: 11),
        if (loading)
          const _HomeHorizontalSkeleton(height: 232, cardWidth: 156)
        else
          _HomeSectionEntrance(
            index: 3,
            child: SizedBox(
              height: 232,
              child: ListView.separated(
                scrollDirection: Axis.horizontal,
                itemCount: tracks.length,
                separatorBuilder: (_, _) => const SizedBox(width: 14),
                itemBuilder: (context, index) => _HomeSquareReleaseCard(
                  track: tracks[index],
                  onTap: () => context.push(
                    Uri(
                      path: RouteNames.artistDetails,
                      queryParameters: {
                        'name': tracks[index].artistName,
                        'genre': tracks[index].genre,
                      },
                    ).toString(),
                  ),
                ),
              ),
            ),
          ),
      ],
    );
  }
}

class _HomeSquareReleaseCard extends StatelessWidget {
  const _HomeSquareReleaseCard({required this.track, required this.onTap});
  final IndieCatalogTrack track;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => AppPressScale(
    child: SizedBox(
      width: 156,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(
            child: Container(
              decoration: AppDecorations.glossyCard(radius: 16),
              child: ClipRRect(
                borderRadius: BorderRadius.circular(16),
                child: Stack(
                  fit: StackFit.passthrough,
                  children: [
                    Material(
                      color: AppColors.homeRaisedSurface,
                      child: InkWell(
                        onTap: onTap,
                        child: CatalogArtwork(
                          url: track.artworkUrl,
                          fallbackUrl: track.artistImageUrl,
                          label: track.title,
                          textFreeFallback: true,
                        ),
                      ),
                    ),
                    if (track.audioUrl?.trim().isNotEmpty == true)
                      Positioned(
                        right: 8,
                        bottom: 8,
                        child: _HomeTrackPlayButton(track: track),
                      ),
                  ],
                ),
              ),
            ),
          ),
          const SizedBox(height: 8),
          Text(
            track.title,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: _bodyStyle(
              fontSize: 12,
              fontWeight: FontWeight.w700,
              color: AppColors.homePrimaryText,
            ),
          ),
          const SizedBox(height: 2),
          Text(
            track.artistName,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: _bodyStyle(fontSize: 10, color: AppColors.homeSecondaryText),
          ),
        ],
      ),
    ),
  );
}

class _HomeTrackPlayButton extends StatelessWidget {
  const _HomeTrackPlayButton({required this.track});
  final IndieCatalogTrack track;

  @override
  Widget build(BuildContext context) => AnimatedBuilder(
    animation: InAppAudioPlayerService.instance,
    builder: (context, _) {
      final player = InAppAudioPlayerService.instance;
      final active = player.currentTrack?.id == track.id;
      final playing = active && player.isPlaying;
      return Material(
        color: AppColors.homeSurface.withValues(alpha: .94),
        shape: const CircleBorder(),
        child: InkWell(
          key: ValueKey('home-release-play-${track.id}'),
          customBorder: const CircleBorder(),
          onTap: () {
            if (active) {
              player.togglePlayPause();
            } else {
              player.playTrack(TrackItem.fromCatalog(track));
            }
          },
          child: SizedBox(
            width: 38,
            height: 38,
            child: Center(
              child: playing
                  ? const _HomeEqualizerBars(active: true)
                  : const Icon(
                      Icons.play_arrow_rounded,
                      color: AppColors.homeAccent,
                      size: 23,
                    ),
            ),
          ),
        ),
      );
    },
  );
}

class _HomeEqualizerBars extends StatefulWidget {
  const _HomeEqualizerBars({required this.active});
  final bool active;
  @override
  State<_HomeEqualizerBars> createState() => _HomeEqualizerBarsState();
}

class _HomeEqualizerBarsState extends State<_HomeEqualizerBars>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;
  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 650),
    );
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _sync();
  }

  @override
  void didUpdateWidget(covariant _HomeEqualizerBars oldWidget) {
    super.didUpdateWidget(oldWidget);
    _sync();
  }

  void _sync() {
    if (widget.active && !MediaQuery.disableAnimationsOf(context)) {
      if (!_controller.isAnimating) _controller.repeat();
    } else {
      _controller.stop();
      _controller.value = 0;
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => AnimatedBuilder(
    animation: _controller,
    builder: (context, _) => SizedBox(
      width: 18,
      height: 18,
      child: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          for (var index = 0; index < 3; index++)
            Container(
              width: 3,
              height: widget.active
                  ? 5 +
                        (math
                                .sin(
                                  (_controller.value * 2 * math.pi) +
                                      index * 1.8,
                                )
                                .abs() *
                            11)
                  : 5,
              margin: const EdgeInsets.symmetric(horizontal: 1),
              decoration: BoxDecoration(
                color: AppColors.homeAccent,
                borderRadius: BorderRadius.circular(3),
              ),
            ),
        ],
      ),
    ),
  );
}

class _HomeCatalogTrackCard extends StatelessWidget {
  const _HomeCatalogTrackCard({
    required this.track,
    required this.eyebrow,
    required this.onTap,
  });
  final IndieCatalogTrack track;
  final String eyebrow;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => AppPressScale(
    child: SizedBox(
      width: 164,
      child: Container(
        decoration: AppDecorations.glossyCompactCard(radius: 15),
        child: Material(
          color: Colors.transparent,
          borderRadius: BorderRadius.circular(15),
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
                            Text(
                              eyebrow.toUpperCase(),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                color: Color(0xFFC42537),
                                fontSize: 9,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                            const SizedBox(height: 2),
                            Text(
                              track.title,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                color: Color(0xFF181615),
                                fontSize: 12,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                            Text(
                              track.artistName,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                color: Color(0xFF655F5A),
                                fontSize: 10,
                              ),
                            ),
                          ],
                        ),
                      ),
                      if (track.audioUrl?.trim().isNotEmpty == true)
                        _HomeTrackPlayButton(track: track),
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
        const _HomeHorizontalSkeleton(height: 105, cardWidth: 260)
      else if (post == null)
        const CatalogEmptyState(title: 'Belum Ada Diskusi Komunitas')
      else
        _HomeSectionEntrance(
          index: 6,
          child: Container(
            decoration: AppDecorations.glossyCard(radius: 16),
            child: Material(
              color: Colors.transparent,
              borderRadius: BorderRadius.circular(16),
              clipBehavior: Clip.antiAlias,
              child: InkWell(
                onTap: () => context.go(RouteNames.community),
                borderRadius: BorderRadius.circular(16),
                child: Padding(
                  padding: const EdgeInsets.all(15),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        post!.author,
                        style: _bodyStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.w700,
                          color: AppColors.homeAccent,
                        ),
                      ),
                      const SizedBox(height: 5),
                      Text(
                        post!.caption,
                        maxLines: 3,
                        overflow: TextOverflow.ellipsis,
                        style: _bodyStyle(
                          fontSize: 13,
                          color: AppColors.homePrimaryText,
                          height: 1.4,
                        ),
                      ),
                      const SizedBox(height: 7),
                      Text(
                        '${post!.timestamp}  ·  Buka diskusi',
                        style: _bodyStyle(
                          fontSize: 10,
                          color: AppColors.homeSecondaryText,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
    ],
  );
}

class _UpcomingConcertsSection extends StatelessWidget {
  const _UpcomingConcertsSection({
    required this.events,
    required this.loading,
    required this.sortOrder,
  });

  final List<ConcertEvent> events;
  final bool loading;
  final _HomeConcertSort sortOrder;

  @override
  Widget build(BuildContext context) {
    final orderedEvents = events.toList()
      ..sort(
        (a, b) => sortOrder == _HomeConcertSort.soonest
            ? a.dateTime.compareTo(b.dateTime)
            : b.dateTime.compareTo(a.dateTime),
      );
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
          const _HomeHorizontalSkeleton(height: 118, cardWidth: 260)
        else if (visibleEvents.isEmpty)
          const CatalogEmptyState(title: 'Belum Ada Jadwal Konser')
        else
          _HomeSectionEntrance(
            index: 5,
            child: Column(
              children: [
                for (var index = 0; index < visibleEvents.length; index++) ...[
                  if (index > 0) const SizedBox(height: 10),
                  _ConcertCard(event: visibleEvents[index]),
                ],
              ],
            ),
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
    child: Container(
      decoration: AppDecorations.glossyCard(radius: 16),
      child: Material(
        color: Colors.transparent,
        borderRadius: BorderRadius.circular(16),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          key: ValueKey('home-concert-${event.id}'),
          onTap: () => context.push(RouteNames.concertDetailsPath(event.id)),
          borderRadius: BorderRadius.circular(16),
          child: Padding(
            padding: const EdgeInsets.all(12),
            child: Row(
              children: [
                Container(
                  width: 58,
                  height: 66,
                  decoration: BoxDecoration(
                    color: AppColors.brandSubtleLight,
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Text(
                        '${event.dateTime.day}',
                        style: GoogleFonts.oswald(
                          fontSize: 24,
                          height: 1,
                          fontWeight: FontWeight.w700,
                          color: AppColors.homeAccent,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        _homeMonth(event.dateTime.month),
                        style: _bodyStyle(
                          fontSize: 9,
                          fontWeight: FontWeight.w700,
                          color: AppColors.homeSecondaryText,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 13),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      if (event.isDemoSchedule)
                        Text(
                          'KURASI ILUSTRATIF',
                          style: _bodyStyle(
                            fontSize: 8,
                            fontWeight: FontWeight.w700,
                            color: AppColors.homeAccent,
                          ),
                        ),
                      Text(
                        event.title,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: _bodyStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w700,
                          color: AppColors.homePrimaryText,
                        ),
                      ),
                      const SizedBox(height: 3),
                      Text(
                        '${event.venue} · ${event.location}',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: _bodyStyle(
                          fontSize: 10,
                          color: AppColors.homeSecondaryText,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 5),
                TextButton(
                  onPressed: () =>
                      context.push(RouteNames.concertDetailsPath(event.id)),
                  style: TextButton.styleFrom(
                    minimumSize: const Size(48, 40),
                    padding: const EdgeInsets.symmetric(horizontal: 8),
                  ),
                  child: const Text('Lihat'),
                ),
              ],
            ),
          ),
        ),
      ),
    ),
  );
}

String _homeMonth(int month) => const [
  'JAN',
  'FEB',
  'MAR',
  'APR',
  'MEI',
  'JUN',
  'JUL',
  'AGU',
  'SEP',
  'OKT',
  'NOV',
  'DES',
][month - 1];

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
