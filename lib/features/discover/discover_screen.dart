import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:go_router/go_router.dart';
import 'package:google_fonts/google_fonts.dart';

import '../../app/router/router_names.dart';
import '../../app/theme/app_colors.dart';
import '../../app/theme/app_decorations.dart';
import '../../app/theme/app_spacing.dart';
import '../../app/motion/app_motion.dart';
import '../../core/auth/auth_gate.dart';
import '../../core/services/indie_catalog_api_service.dart';
import '../../core/services/in_app_audio_player_service.dart';
import '../../core/services/indie_community_service.dart';
import '../../core/services/music_genres.dart';
import '../../core/services/taste_recommendation_service.dart';
import '../../core/supabase/supabase_service.dart';
import '../../shared/widgets/app_feedback_popup.dart';
import '../../shared/widgets/app_search_field.dart';
import '../../shared/widgets/app_skeleton.dart';
import '../../shared/widgets/catalog_empty_state.dart';
import '../../shared/widgets/catalog_music_widgets.dart';
import '../../shared/widgets/editorial_refresh_wrapper.dart';
import '../../shared/widgets/profile_avatar.dart';
import '../concerts/data/demo_booking_store.dart';
import '../profile/data/local_profile_store.dart';
import 'data/demo_artist_data.dart';
import 'data/discover_people_data.dart';
import 'widgets/shared_taste_badges.dart';
import 'data/genre_spotlight_selection.dart';
import 'data/track_diversification.dart';

const _discoverGenreQueries = <(String, String, String)>[
  ('Indie', 'Rilisan independen lintas bunyi', 'indie'),
  ('Indie Rock', 'Gitar dan energi independen', 'indie rock'),
  ('Indie Pop', 'Melodi pop dari skena independen', 'indie pop'),
  ('Folk', 'Ruang akustik dan cerita', 'folk'),
  ('Alternative', 'Suara alternatif lintas skena', 'alternative'),
  ('Electronic', 'Ritme elektronik independen', 'electronic'),
  ('Lo-Fi', 'Rekaman intim dan personal', 'lo-fi'),
  ('Shoegaze', 'Lapisan gitar dan atmosfer luas', 'shoegaze'),
];

const _fallbackGenreArtistQueries = <String, List<String>>{
  'Indie': ['Pamungkas', 'Mocca', 'Reality Club'],
  'Indie Rock': ['Sajama Cut', 'The Adams', 'Sore'],
  'Indie Pop': ['Mocca', 'Reality Club', 'White Shoes & The Couples Company'],
  'Folk': ['Banda Neira', 'Payung Teduh', 'Fourtwnty'],
  'Alternative': ['Reality Club', 'Sajama Cut', 'The Adams'],
  'Electronic': ['HMGNC', 'Bottlesmoker', 'Soundwave'],
  'Lo-Fi': ['Mondo Gascaro', 'Float', 'Fourtwnty'],
  'Shoegaze': ['Jirapah', 'Enola', 'Seaside', 'Sajama Cut'],
};

class DiscoverScreen extends StatefulWidget {
  const DiscoverScreen({this.initialQuery = '', super.key});

  final String initialQuery;

  @override
  State<DiscoverScreen> createState() => _DiscoverScreenState();
}

class _DiscoverScreenState extends State<DiscoverScreen> {
  late final TextEditingController _searchController;
  late final FocusNode _searchFocusNode;
  int _selectedCategory = 0;
  Set<String> _selectedGenres = <String>{};
  bool _isRefreshing = false;
  int _peopleRefreshVersion = 0;
  IndieCatalogSnapshot _catalog = const IndieCatalogSnapshot();
  bool _catalogLoading = true;
  Timer? _searchDebounce;
  int _catalogRequestGeneration = 0;
  String _loadedCatalogQuery = 'indie indonesia';
  List<UserTasteProfile> _peopleProfiles = const [];
  UserTasteProfile? _currentTaste;
  Map<String, IndieCatalogTrack?> _genrePicks = const {};
  Map<String, int> _genreCounts = const {};

  @override
  void initState() {
    super.initState();
    _searchController = TextEditingController(text: widget.initialQuery);
    _searchFocusNode = FocusNode();
    _loadedCatalogQuery = widget.initialQuery.trim();
    _loadCatalog(query: widget.initialQuery);
    _loadGenrePicks();
    _loadPeople();
  }

  Future<void> _loadGenrePicks() async {
    final snapshots = await Future.wait(
      _discoverGenreQueries.map(
        (genre) async => MapEntry(
          genre.$1,
          await IndieCatalogApiService.instance.searchIndonesianGenre(
            genre.$3,
            limit: 8,
            allowedArtists: _fallbackGenreArtistQueries[genre.$1] ?? const [],
          ),
        ),
      ),
    );
    if (!mounted) return;
    final resultsByGenre = <String, List<IndieCatalogTrack>>{};
    final counts = <String, int>{};
    for (final entry in snapshots) {
      counts[entry.key] = entry.value.tracks.length;
      var tracks = entry.value.tracks;
      if (tracks.isEmpty) {
        for (final artist
            in _fallbackGenreArtistQueries[entry.key] ?? const <String>[]) {
          final representative = await IndieCatalogApiService.instance
              .lookupIndonesianRepresentativeTrack(artist);
          if (representative?.artworkUrl?.isNotEmpty == true) {
            tracks = [representative!];
            break;
          }
        }
      }
      resultsByGenre[entry.key] = tracks;
    }
    final picks = selectDistinctGenreSpotlightTracks(resultsByGenre);
    setState(() {
      _genrePicks = picks;
      _genreCounts = Map.unmodifiable(counts);
    });
  }

  Future<void> _loadPeople() async {
    final values = await Future.wait([
      IndieCommunityService.instance.fetchProfiles(),
      LocalProfileStore().load(),
      LocalProfileStore().loadFollowedArtistNames(),
      LocalProfileStore().loadSavedCommunityMusicPosts(),
    ]);
    if (!mounted) return;
    final local = values[1] as Map<String, dynamic>;
    final followed = values[2] as List<String>;
    final saved = (values[3] as List<Map<String, dynamic>>)
        .map((row) => row['trackId'])
        .whereType<String>()
        .toList(growable: false);
    final id = SupabaseService.currentUser?.id ?? 'local-current-session';
    final current = UserTasteProfile(
      id: id,
      displayName: local['name'] as String? ?? 'Pengguna',
      username: local['username'] as String? ?? '@guest',
      preferredGenres:
          (local['genres'] as List?)?.whereType<String>().toList() ?? const [],
      followedArtists: followed,
      savedTrackIds: saved,
    );
    setState(() {
      _currentTaste = current;
      _peopleProfiles = (values[0] as List<UserTasteProfile>)
          .where((profile) => profile.id != id)
          .toList(growable: false);
    });
  }

  @override
  void didUpdateWidget(covariant DiscoverScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.initialQuery != widget.initialQuery) {
      _searchController.value = TextEditingValue(
        text: widget.initialQuery,
        selection: TextSelection.collapsed(offset: widget.initialQuery.length),
      );
      _scheduleSearch(widget.initialQuery);
    }
  }

  @override
  void dispose() {
    _searchController.dispose();
    _searchFocusNode.dispose();
    _searchDebounce?.cancel();
    super.dispose();
  }

  void _submitSearch(String value) {
    final keyword = value.trim();
    setState(() => _selectedGenres = <String>{});
    _scheduleSearch(keyword);
    if (keyword.isEmpty) return;

    final location = Uri(
      path: RouteNames.discover,
      queryParameters: {'q': keyword},
    );
    context.go(location.toString());
  }

  static String _queryFor(String value) =>
      value.trim().isEmpty ? 'indie indonesia' : value.trim();

  void _scheduleSearch(String value) {
    _searchDebounce?.cancel();
    _searchDebounce = Timer(const Duration(milliseconds: 350), () {
      _loadCatalog(query: value);
    });
  }

  Future<void> _loadCatalog({
    String? query,
    Set<String>? genres,
    bool forceRefresh = false,
  }) async {
    final generation = ++_catalogRequestGeneration;
    final displayQuery = (query ?? _searchController.text).trim();
    final requestedQuery = _queryFor(displayQuery);
    if (mounted && _catalog.isEmpty) setState(() => _catalogLoading = true);
    final genreItem = _discoverGenreQueries
        .where(
          (item) =>
              item.$3.toLowerCase() == requestedQuery.toLowerCase() ||
              item.$1.toLowerCase() == requestedQuery.toLowerCase(),
        )
        .firstOrNull;
    var result = genres == null && genreItem == null
        ? await IndieCatalogApiService.instance.searchCatalog(
            requestedQuery,
            forceRefresh: forceRefresh,
          )
        : genres == null
        ? await IndieCatalogApiService.instance.searchIndonesianGenre(
            genreItem!.$3,
            allowedArtists:
                _fallbackGenreArtistQueries[genreItem.$1] ?? const [],
          )
        : await IndieCatalogApiService.instance.searchCatalogByGenres(
            genres,
            forceRefresh: forceRefresh,
          );
    if (genres != null) {
      final allowed = genres
          .expand(
            (genre) => _fallbackGenreArtistQueries[genre] ?? const <String>[],
          )
          .map((name) => name.toLowerCase())
          .toSet();
      final artists = result.artists
          .where((artist) => allowed.contains(artist.name.toLowerCase()))
          .toList(growable: false);
      final names = artists.map((artist) => artist.name.toLowerCase()).toSet();
      result = IndieCatalogSnapshot(
        artists: artists,
        tracks: result.tracks
            .where((track) => names.contains(track.artistName.toLowerCase()))
            .toList(growable: false),
      );
    }
    if (!mounted || generation != _catalogRequestGeneration) return;
    setState(() {
      _catalog = result;
      _loadedCatalogQuery = genres == null ? displayQuery : '';
      _catalogLoading = false;
    });
  }

  void _selectGenreSpotlight(String label) {
    final genre = _discoverGenreQueries.firstWhere((item) => item.$1 == label);
    _searchController.value = TextEditingValue(
      text: genre.$3,
      selection: TextSelection.collapsed(offset: genre.$3.length),
    );
    setState(() => _selectedGenres = {genre.$1});
    _loadCatalog(query: genre.$3, genres: {genre.$1}, forceRefresh: true);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.homeBackground,
      body: SafeArea(
        bottom: false,
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(
                20,
                AppSpacing.sm,
                20,
                AppSpacing.xs,
              ),
              child: _DiscoverCategoryTabs(
                selectedIndex: _selectedCategory,
                onSelected: (index) {
                  FocusManager.instance.primaryFocus?.unfocus();
                  setState(() => _selectedCategory = index);
                },
              ),
            ),
            Expanded(
              child: ValueListenableBuilder<TrackItem?>(
                valueListenable:
                    InAppAudioPlayerService.instance.activeTrackNotifier,
                builder: (context, activeTrack, _) {
                  final hasActiveTrack = activeTrack != null;
                  return Stack(
                    fit: StackFit.passthrough,
                    children: [
                      _categoryLayer(
                        0,
                        _MusicDiscoverFeed(
                          controller: _searchController,
                          focusNode: _searchFocusNode,
                          catalog: _catalog,
                          hasActiveTrack: hasActiveTrack,
                          resultQuery: _loadedCatalogQuery,
                          genrePicks: _genrePicks,
                          genreCounts: _genreCounts,
                          loading: _catalogLoading,
                          refreshing: _isRefreshing && _selectedCategory == 0,
                          onRefresh: () => _refreshCategory(0),
                          onChanged: (_) => setState(() {}),
                          onCatalogChanged: (value) {
                            if (_selectedGenres.isNotEmpty) {
                              setState(() => _selectedGenres = <String>{});
                            }
                            _scheduleSearch(value);
                          },
                          onGenreSelected: _selectGenreSpotlight,
                          onSubmitted: _submitSearch,
                          onClear: () {
                            _searchController.clear();
                            setState(() => _selectedGenres = <String>{});
                            _scheduleSearch('');
                          },
                          selectedGenres: _selectedGenres,
                          onGenresChanged: (genres) {
                            setState(() => _selectedGenres = genres);
                            if (genres.isEmpty) {
                              _loadCatalog(
                                query: _searchController.text,
                                forceRefresh: true,
                              );
                            } else {
                              _loadCatalog(genres: genres, forceRefresh: true);
                            }
                          },
                        ),
                      ),
                      _categoryLayer(
                        1,
                        _DiscoverPeopleFeed(
                          hasActiveTrack: hasActiveTrack,
                          refreshVersion: _peopleRefreshVersion,
                          refreshing: _isRefreshing && _selectedCategory == 1,
                          onRefresh: () => _refreshCategory(1),
                          profiles: _peopleProfiles,
                          currentUser: _currentTaste,
                        ),
                      ),
                    ],
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _refreshCategory(int category) async {
    if (_isRefreshing) return;

    setState(() {
      _isRefreshing = true;
      if (category == 1) _peopleRefreshVersion++;
    });

    await LocalProfileStore().refresh();
    await DemoBookingStore().getBookings();
    if (category == 0) {
      await Future.wait([_loadCatalog(forceRefresh: true), _loadGenrePicks()]);
    } else if (category == 1) {
      await _loadPeople();
    }
    await Future<void>.delayed(const Duration(milliseconds: 220));
    if (!mounted) return;
    setState(() => _isRefreshing = false);
  }

  Widget _categoryLayer(int index, Widget child) {
    final isSelected = _selectedCategory == index;
    final reduceMotion = MediaQuery.disableAnimationsOf(context);
    final duration = reduceMotion ? Duration.zero : AppMotion.stateDuration;

    return Positioned.fill(
      child: ExcludeSemantics(
        excluding: !isSelected,
        child: IgnorePointer(
          ignoring: !isSelected,
          child: AnimatedOpacity(
            duration: duration,
            curve: AppMotion.easeInOut,
            opacity: isSelected ? 1 : 0,
            child: AnimatedSlide(
              duration: duration,
              curve: AppMotion.easeOut,
              offset: isSelected ? Offset.zero : const Offset(0, .015),
              child: child,
            ),
          ),
        ),
      ),
    );
  }
}

class _DiscoverRefreshScroll extends StatefulWidget {
  const _DiscoverRefreshScroll({
    required this.categoryIndex,
    required this.child,
    required this.refreshing,
    required this.onRefresh,
  });

  final Widget child;
  final int categoryIndex;
  final bool refreshing;
  final Future<void> Function() onRefresh;

  @override
  State<_DiscoverRefreshScroll> createState() => _DiscoverRefreshScrollState();
}

class _DiscoverRefreshScrollState extends State<_DiscoverRefreshScroll> {
  static const _refreshThreshold = 72.0;
  static const _feedbackDuration = Duration(milliseconds: 900);

  double _topOverscroll = 0;
  bool _trackingDrag = false;
  bool _refreshTriggeredForGesture = false;
  bool _refreshing = false;
  _RefreshEdge? _activeRefreshEdge;
  _RefreshEdge? _visibleFeedbackEdge;
  Timer? _hideFeedbackTimer;

  @override
  void dispose() {
    _hideFeedbackTimer?.cancel();
    super.dispose();
  }

  bool _handleScrollNotification(ScrollNotification notification) {
    if (notification.metrics.axis != Axis.vertical) return false;

    if (notification is ScrollStartNotification) {
      _trackingDrag = notification.dragDetails != null;
      _topOverscroll = 0;
      if (_trackingDrag) _refreshTriggeredForGesture = false;
    } else if (notification is ScrollUpdateNotification &&
        _trackingDrag &&
        notification.dragDetails != null &&
        notification.metrics.axisDirection == AxisDirection.down) {
      final metrics = notification.metrics;
      final dragDelta = notification.dragDetails!.delta.dy;
      if (metrics.extentBefore <= .5 && dragDelta > 0) {
        _topOverscroll += dragDelta;
        if (_topOverscroll >= _refreshThreshold) {
          _triggerRefresh(_RefreshEdge.top);
        }
      }
    } else if (notification is ScrollEndNotification) {
      _trackingDrag = false;
      _topOverscroll = 0;
      _refreshTriggeredForGesture = false;
    }
    return false;
  }

  void _triggerRefresh(_RefreshEdge edge) {
    if (_refreshTriggeredForGesture || _refreshing || widget.refreshing) return;
    _refreshTriggeredForGesture = true;
    unawaited(_refreshAt(edge));
  }

  Future<void> _refreshAt(_RefreshEdge edge) async {
    _hideFeedbackTimer?.cancel();
    setState(() {
      _refreshing = true;
      _activeRefreshEdge = edge;
      _visibleFeedbackEdge = edge;
    });

    try {
      await widget.onRefresh();
    } finally {
      if (mounted) {
        setState(() => _refreshing = false);
        _hideFeedbackTimer = Timer(_feedbackDuration, () {
          if (mounted) {
            setState(() {
              _visibleFeedbackEdge = null;
              _activeRefreshEdge = null;
            });
          }
        });
      }
    }
  }

  Widget _feedback(_RefreshEdge edge, Duration animationDuration) {
    final isCurrentRefresh = _activeRefreshEdge == edge;
    final isVisible = _visibleFeedbackEdge == edge;

    return Positioned(
      left: 0,
      right: 0,
      top: edge == _RefreshEdge.top ? AppSpacing.sm : null,
      bottom: null,
      child: IgnorePointer(
        child: AnimatedSlide(
          duration: animationDuration,
          curve: AppMotion.easeOut,
          offset: isVisible
              ? Offset.zero
              : Offset(0, edge == _RefreshEdge.top ? -.5 : .5),
          child: AnimatedOpacity(
            duration: animationDuration,
            opacity: isVisible ? 1 : 0,
            child: Semantics(
              key: ValueKey(
                'discover-${widget.categoryIndex}-${edge.name}-refresh-feedback',
              ),
              liveRegion: true,
              label: _refreshing && isCurrentRefresh
                  ? 'Menyegarkan Jelajah'
                  : 'Jelajah diperbarui',
              child: Center(
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 14,
                    vertical: 10,
                  ),
                  decoration: BoxDecoration(
                    color: AppColors.homeSurface,
                    borderRadius: BorderRadius.circular(999),
                    border: Border.all(color: AppColors.homeBorder),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      if (_refreshing && isCurrentRefresh)
                        const SizedBox(
                          width: 14,
                          height: 14,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            color: AppColors.homeAccent,
                          ),
                        )
                      else
                        const Icon(
                          Icons.check_rounded,
                          size: 15,
                          color: AppColors.homeAccent,
                        ),
                      const SizedBox(width: 8),
                      Text(
                        _refreshing && isCurrentRefresh
                            ? 'MENYEGARKAN'
                            : 'DIPERBARUI',
                        style: _bodyStyle(
                          fontSize: 10,
                          fontWeight: FontWeight.w700,
                          color: AppColors.homePrimaryText,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final reduceMotion = MediaQuery.disableAnimationsOf(context);
    final animationDuration = reduceMotion
        ? Duration.zero
        : AppMotion.stateDuration;

    return Stack(
      fit: StackFit.passthrough,
      children: [
        EditorialRefreshWrapper(
          onRefresh: widget.onRefresh,
          child: NotificationListener<ScrollNotification>(
            onNotification: _handleScrollNotification,
            child: widget.child,
          ),
        ),
        _feedback(_RefreshEdge.top, animationDuration),
      ],
    );
  }
}

enum _RefreshEdge { top }

class _DiscoverCategoryTabs extends StatelessWidget {
  const _DiscoverCategoryTabs({
    required this.selectedIndex,
    required this.onSelected,
  });

  final int selectedIndex;
  final ValueChanged<int> onSelected;

  static const _labels = ['MUSIK', 'ORANG'];

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        for (var index = 0; index < _labels.length; index++) ...[
          if (index > 0) const SizedBox(width: AppSpacing.xs),
          Expanded(
            child: Semantics(
              button: true,
              selected: selectedIndex == index,
              label: _labels[index],
              child: AppPressScale(
                child: Material(
                  color: Colors.transparent,
                  borderRadius: BorderRadius.circular(999),
                  child: InkWell(
                    key: ValueKey('discover-category-$index'),
                    borderRadius: BorderRadius.circular(999),
                    onTap: () => onSelected(index),
                    child: AnimatedContainer(
                      duration: AppMotion.stateDuration,
                      curve: AppMotion.easeOut,
                      height: 36,
                      alignment: Alignment.center,
                      decoration: selectedIndex == index
                          ? AppDecorations.glossySegmentedPill()
                          : AppDecorations.glossyChipInactive(),
                      child: AnimatedDefaultTextStyle(
                        duration: AppMotion.stateDuration,
                        curve: AppMotion.easeOut,
                        style: _bodyStyle(
                          fontSize: 11,
                          fontWeight: selectedIndex == index
                              ? FontWeight.w700
                              : FontWeight.w500,
                          color: selectedIndex == index
                              ? AppColors.homeBackground
                              : AppColors.homeSecondaryText,
                        ),
                        child: Text(_labels[index]),
                      ),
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

class _MusicDiscoverFeed extends StatelessWidget {
  const _MusicDiscoverFeed({
    required this.controller,
    required this.focusNode,
    required this.catalog,
    required this.hasActiveTrack,
    required this.resultQuery,
    required this.genrePicks,
    required this.genreCounts,
    required this.loading,
    required this.refreshing,
    required this.onRefresh,
    required this.onChanged,
    required this.onCatalogChanged,
    required this.onGenreSelected,
    required this.onSubmitted,
    required this.onClear,
    required this.selectedGenres,
    required this.onGenresChanged,
  });

  final TextEditingController controller;
  final FocusNode focusNode;
  final IndieCatalogSnapshot catalog;
  final bool hasActiveTrack;
  final String resultQuery;
  final Map<String, IndieCatalogTrack?> genrePicks;
  final Map<String, int> genreCounts;
  final bool loading;
  final bool refreshing;
  final Future<void> Function() onRefresh;
  final ValueChanged<String> onChanged;
  final ValueChanged<String> onCatalogChanged;
  final ValueChanged<String> onGenreSelected;
  final ValueChanged<String> onSubmitted;
  final VoidCallback onClear;
  final Set<String> selectedGenres;
  final ValueChanged<Set<String>> onGenresChanged;

  @override
  Widget build(BuildContext context) {
    final bottomScrollClearance =
        MediaQuery.viewPaddingOf(context).bottom +
        82.0 +
        (hasActiveTrack ? 104.0 : 0.0) +
        28.0;
    return _DiscoverRefreshScroll(
      categoryIndex: 0,
      refreshing: refreshing,
      onRefresh: onRefresh,
      child: ListView(
        key: const PageStorageKey<String>('discover-music-scroll'),
        primary: false,
        physics: const AlwaysScrollableScrollPhysics(
          parent: BouncingScrollPhysics(),
        ),
        padding: EdgeInsets.fromLTRB(20, 20, 20, bottomScrollClearance),
        children: [
          _DiscoverMasthead(),
          const SizedBox(height: 14),
          _DiscoverSearchField(
            controller: controller,
            focusNode: focusNode,
            onChanged: (value) {
              onChanged(value);
              onCatalogChanged(value);
            },
            onSubmitted: onSubmitted,
            onClear: onClear,
            onFilter: () async {
              final choice = await showModalBottomSheet<Set<String>>(
                context: context,
                useRootNavigator: true,
                useSafeArea: true,
                isScrollControlled: true,
                backgroundColor: Colors.transparent,
                barrierColor: AppColors.ink950.withValues(alpha: .28),
                builder: (sheetContext) => Padding(
                  padding: const EdgeInsets.fromLTRB(16, 0, 16, 92),
                  child: ConstrainedBox(
                    constraints: BoxConstraints(
                      maxHeight: MediaQuery.sizeOf(sheetContext).height - 112,
                    ),
                    child: SingleChildScrollView(
                      child: _DiscoverFilterSheet(
                        selectedGenres: selectedGenres,
                      ),
                    ),
                  ),
                ),
              );
              if (choice != null) onGenresChanged(choice);
            },
            activeFilterCount: selectedGenres.length,
          ),
          const SizedBox(height: 12),
          _GenreSpotlights(
            picks: genrePicks,
            counts: genreCounts,
            fallbackTracks: catalog.tracks,
            onSelected: onGenreSelected,
          ),
          const SizedBox(height: 18),
          _MusicSearchResults(
            query: selectedGenres.isEmpty ? resultQuery : '',
            selectedGenres: const <String>{},
            artists: catalog.artists,
            tracks: catalog.tracks,
            loading: loading,
          ),
        ],
      ),
    );
  }
}

class _DiscoverPeopleFeed extends StatefulWidget {
  const _DiscoverPeopleFeed({
    required this.hasActiveTrack,
    required this.refreshVersion,
    required this.refreshing,
    required this.onRefresh,
    required this.profiles,
    required this.currentUser,
  });

  final bool hasActiveTrack;
  final int refreshVersion;
  final bool refreshing;
  final Future<void> Function() onRefresh;
  final List<UserTasteProfile> profiles;
  final UserTasteProfile? currentUser;

  @override
  State<_DiscoverPeopleFeed> createState() => _DiscoverPeopleFeedState();
}

class _DiscoverPeopleFeedState extends State<_DiscoverPeopleFeed> {
  final Set<String> _followed = {};
  final Set<String> _dismissed = {};
  final TextEditingController _searchController = TextEditingController();
  final FocusNode _searchFocusNode = FocusNode();
  int _selectedGenre = 0;
  String _query = '';

  @override
  void initState() {
    super.initState();
    _loadFollowedPeople();
  }

  Future<void> _loadFollowedPeople() async {
    final currentId = SupabaseService.currentUser?.id;
    final values = currentId == null
        ? <String>{}
        : await IndieCommunityService.instance.fetchFollowingUserIds(currentId);
    if (mounted) setState(() => _followed.addAll(values));
  }

  Future<void> _toggleSuggestedFollow(DiscoverPerson person) async {
    if (!requireAuthPrompt(context)) return;
    final next = !_followed.contains(person.username);
    final saved = await IndieCommunityService.instance.setFollowingByUsername(
      person.username,
      followed: next,
    );
    if (!mounted) return;
    if (!saved) {
      AppFeedbackPopup.info(
        context,
        title: 'Gagal menyimpan',
        message: 'Perubahan mengikuti tidak dapat disimpan. Coba lagi.',
      );
      return;
    }
    setState(() {
      if (next) {
        _followed.add(person.username.toLowerCase());
      } else {
        _followed.remove(person.username.toLowerCase());
      }
    });
    final username = person.username.startsWith('@')
        ? person.username
        : '@${person.username}';
    AppFeedbackPopup.info(
      context,
      title: next ? 'Mengikuti' : 'Berhenti Mengikuti',
      message: next
          ? 'Sekarang mengikuti $username'
          : 'Berhenti mengikuti $username',
      autoDismissAfter: const Duration(seconds: 2),
    );
  }

  @override
  void dispose() {
    _searchController.dispose();
    _searchFocusNode.dispose();
    super.dispose();
  }

  @override
  void didUpdateWidget(covariant _DiscoverPeopleFeed oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.refreshVersion != oldWidget.refreshVersion) {
      _dismissed.clear();
    }
  }

  void _openPublicProfile(DiscoverPerson person) {
    final location = Uri(
      path: RouteNames.publicUserProfile,
      queryParameters: {'username': person.username},
    );
    context.push(
      location.toString(),
      extra: {
        'person': person,
        'followed': _followed.contains(person.username.toLowerCase()),
        'onFollowChanged': (bool followed) async {
          if (!mounted) return;
          setState(() {
            if (followed) {
              _followed.add(person.username.toLowerCase());
            } else {
              _followed.remove(person.username.toLowerCase());
            }
          });
          final saved = await IndieCommunityService.instance
              .setFollowingByUsername(person.username, followed: followed);
          if (!saved && mounted)
            AppFeedbackPopup.info(
              context,
              title: 'Gagal menyimpan',
              message: 'Perubahan mengikuti tidak dapat disimpan. Coba lagi.',
            );
        },
      },
    );
  }

  List<String> get _genres => [
    'Semua genre',
    ...SupabaseService.normalizeGenres(
      widget.profiles.expand((profile) => profile.preferredGenres),
    ),
  ];

  List<DiscoverPerson> _peopleFor(String group) {
    final current = widget.currentUser;
    if (current == null) return const [];
    final matches = const TasteRecommendationService().rankFriendSuggestions(
      currentUser: current,
      candidates: widget.profiles,
    );
    final query = _query.trim().toLowerCase();
    return matches
        .where((match) {
          final person = DiscoverPerson(profile: match.profile, match: match);
          final matchesQuery =
              query.isEmpty ||
              person.name.toLowerCase().contains(query) ||
              person.username.toLowerCase().contains(query);
          final matchesRecommendation =
              query.isNotEmpty || !_dismissed.contains(person.username);
          final matchesGenre =
              _selectedGenre == 0 ||
              person.genres.contains(_genres[_selectedGenre]);
          return person.group == group &&
              matchesQuery &&
              matchesRecommendation &&
              matchesGenre;
        })
        .map((match) => DiscoverPerson(profile: match.profile, match: match))
        .toList(growable: false);
  }

  @override
  Widget build(BuildContext context) {
    final sharedArtists = _peopleFor('ARTIS YANG SAMA');
    final similarTaste = _peopleFor('SELERA SERUPA');

    return _DiscoverRefreshScroll(
      categoryIndex: 1,
      refreshing: widget.refreshing,
      onRefresh: widget.onRefresh,
      child: ListView(
        key: const PageStorageKey<String>('discover-people-scroll'),
        primary: false,
        physics: const AlwaysScrollableScrollPhysics(
          parent: BouncingScrollPhysics(),
        ),
        padding: EdgeInsets.fromLTRB(
          AppSpacing.md,
          AppSpacing.md,
          AppSpacing.md,
          MediaQuery.paddingOf(context).bottom +
              110 +
              (widget.hasActiveTrack ? 88.0 : 0.0),
        ),
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                'INDIE FREQUENCY',
                style: _bodyStyle(
                  fontSize: 9,
                  color: AppColors.homeSecondaryText,
                ),
              ),
              Text(
                'SEFREKUENSI',
                style: _bodyStyle(fontSize: 9, color: AppColors.homeAccent),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Text(
            'TEMUKAN KAWANMU',
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: GoogleFonts.oswald(
              fontSize: 38,
              height: 1.15,
              fontWeight: FontWeight.w700,
              color: AppColors.homePrimaryText,
            ),
          ),
          const SizedBox(height: 3),
          Text(
            'Musik asyik. Kawan lebih asyik.',
            style: _bodyStyle(fontSize: 13, color: AppColors.homeSecondaryText),
          ),
          const SizedBox(height: 12),
          _PeopleSearchField(
            controller: _searchController,
            focusNode: _searchFocusNode,
            onChanged: (value) => setState(() => _query = value),
            onClear: () {
              _searchController.clear();
              setState(() => _query = '');
            },
          ),
          const SizedBox(height: 10),
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(
              children: [
                for (var index = 0; index < _genres.length; index++) ...[
                  if (index > 0) const SizedBox(width: 6),
                  _PeopleGenreChip(
                    label: _genres[index],
                    selected: _selectedGenre == index,
                    onTap: () => setState(() => _selectedGenre = index),
                  ),
                ],
              ],
            ),
          ),
          const SizedBox(height: 18),
          if (sharedArtists.isNotEmpty) ...[
            _PeopleSectionHeading(title: 'ARTIS YANG SAMA'),
            const SizedBox(height: 8),
            for (final person in sharedArtists) ...[
              _SuggestedPersonCard(
                person: person,
                followed: _followed.contains(person.username),
                onOpenProfile: () => _openPublicProfile(person),
                onFollow: () => _toggleSuggestedFollow(person),
                onDismiss: () =>
                    setState(() => _dismissed.add(person.username)),
              ),
              const SizedBox(height: 8),
            ],
          ],
          if (similarTaste.isNotEmpty) ...[
            const SizedBox(height: 4),
            _PeopleSectionHeading(title: 'SELERA SERUPA'),
            const SizedBox(height: 8),
            for (final person in similarTaste) ...[
              _SuggestedPersonCard(
                person: person,
                followed: _followed.contains(person.username),
                onOpenProfile: () => _openPublicProfile(person),
                onFollow: () => _toggleSuggestedFollow(person),
                onDismiss: () =>
                    setState(() => _dismissed.add(person.username)),
              ),
              const SizedBox(height: 8),
            ],
          ],
          if (sharedArtists.isEmpty && similarTaste.isEmpty)
            const CatalogEmptyState(title: 'Belum Ada Rekomendasi Teman'),
        ],
      ),
    );
  }
}

class _PeopleSearchField extends StatelessWidget {
  const _PeopleSearchField({
    required this.controller,
    required this.focusNode,
    required this.onChanged,
    required this.onClear,
  });
  final TextEditingController controller;
  final FocusNode focusNode;
  final ValueChanged<String> onChanged;
  final VoidCallback onClear;
  @override
  Widget build(BuildContext context) => AppSearchField(
    inputKey: const ValueKey('discover-people-search'),
    controller: controller,
    focusNode: focusNode,
    hintText: 'Cari nama atau @pengguna',
    onChanged: onChanged,
    onClear: onClear,
    clearTooltip: 'Hapus pencarian orang',
  );
}

class _PeopleGenreChip extends StatelessWidget {
  const _PeopleGenreChip({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return AppPressScale(
      child: Material(
        color: Colors.transparent,
        borderRadius: BorderRadius.circular(999),
        child: InkWell(
          borderRadius: BorderRadius.circular(999),
          onTap: onTap,
          child: AnimatedContainer(
            duration: AppMotion.stateDuration,
            height: 30,
            padding: const EdgeInsets.symmetric(horizontal: 12),
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: selected ? AppColors.subtle : AppColors.homeSurface,
              borderRadius: BorderRadius.circular(999),
              border: Border.all(
                color: selected ? AppColors.homeAccent : AppColors.homeBorder,
              ),
            ),
            child: Text(
              label,
              style: _bodyStyle(
                fontSize: 11,
                color: selected
                    ? AppColors.homeAccent
                    : AppColors.homeSecondaryText,
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _PeopleSectionHeading extends StatelessWidget {
  const _PeopleSectionHeading({required this.title});

  final String title;

  @override
  Widget build(BuildContext context) {
    return Text(title, style: _sectionHeadingStyle(fontSize: 24));
  }
}

class _SuggestedPersonCard extends StatelessWidget {
  const _SuggestedPersonCard({
    required this.person,
    required this.followed,
    required this.onOpenProfile,
    required this.onFollow,
    required this.onDismiss,
  });

  final DiscoverPerson person;
  final bool followed;
  final VoidCallback onOpenProfile;
  final VoidCallback onFollow;
  final VoidCallback onDismiss;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: AppColors.homeSurface,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppColors.homeBorder),
      ),
      child: Column(
        children: [
          Row(
            children: [
              InkWell(
                onTap: onOpenProfile,
                borderRadius: BorderRadius.circular(24),
                child: ProfileAvatar(
                  size: 40,
                  displayName: person.name,
                  avatarUrl: person.avatarUrl,
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    InkWell(
                      onTap: onOpenProfile,
                      child: Text(
                        person.name,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: _bodyStyle(
                          fontSize: 15,
                          color: AppColors.homePrimaryText,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                    Text(
                      person.username,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: _bodyStyle(
                        fontSize: 11,
                        color: AppColors.homeSecondaryText,
                      ),
                    ),
                  ],
                ),
              ),
              AppPressScale(
                child: Material(
                  color: followed
                      ? AppColors.homeSurface
                      : AppColors.homeAccent,
                  borderRadius: BorderRadius.circular(999),
                  child: InkWell(
                    onTap: onFollow,
                    borderRadius: BorderRadius.circular(999),
                    child: AnimatedContainer(
                      duration: AppMotion.stateDuration,
                      height: 32,
                      padding: const EdgeInsets.symmetric(horizontal: 13),
                      alignment: Alignment.center,
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(999),
                        border: Border.all(
                          color: followed
                              ? AppColors.homeBorder
                              : AppColors.homeAccent,
                        ),
                      ),
                      child: Text(
                        followed ? 'Mengikuti' : 'Ikuti',
                        style: _bodyStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.w700,
                          color: followed
                              ? AppColors.homeSecondaryText
                              : AppColors.homeBackground,
                        ),
                      ),
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 2),
              IconButton(
                tooltip: 'Sembunyikan saran ${person.name}',
                onPressed: onDismiss,
                visualDensity: VisualDensity.compact,
                constraints: const BoxConstraints.tightFor(
                  width: 28,
                  height: 32,
                ),
                padding: EdgeInsets.zero,
                icon: const Icon(
                  Icons.close_rounded,
                  size: 15,
                  color: AppColors.homeSecondaryText,
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Align(
            alignment: Alignment.centerLeft,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                if (person.match != null)
                  Container(
                    margin: const EdgeInsets.only(bottom: 8),
                    padding: const EdgeInsets.symmetric(
                      horizontal: 9,
                      vertical: 5,
                    ),
                    decoration: BoxDecoration(
                      color: const Color(0xFFF3DDE0),
                      borderRadius: BorderRadius.circular(999),
                    ),
                    child: Text(
                      '${person.score}% KECOCOKAN SELERA',
                      style: _bodyStyle(
                        fontSize: 10,
                        color: AppColors.crimson,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                Text(
                  person.reasonArtist,
                  style: _bodyStyle(fontSize: 11, color: AppColors.homeAccent),
                ),
                const SizedBox(height: 3),
                Text(
                  person.reasonGenre,
                  style: _bodyStyle(
                    fontSize: 11,
                    color: AppColors.homeSecondaryText,
                  ),
                ),
                if (person.match?.sharedTasteBadges.isNotEmpty == true) ...[
                  const SizedBox(height: 8),
                  SharedTasteBadges(labels: person.match!.sharedTasteBadges),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _DiscoverCollectionsFeed extends StatefulWidget {
  const _DiscoverCollectionsFeed({
    required this.refreshing,
    required this.onRefresh,
  });

  final bool refreshing;
  final Future<void> Function() onRefresh;

  @override
  State<_DiscoverCollectionsFeed> createState() =>
      _DiscoverCollectionsFeedState();
}

class _DiscoverCollectionsFeedState extends State<_DiscoverCollectionsFeed> {
  static const _collections = <_DemoCollection>[];
  final TextEditingController _searchController = TextEditingController();
  String _query = '';
  String _genre = 'Semua genre';
  String _type = 'Semua jenis';
  final Set<String> _followed = {};

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final query = _query.trim().toLowerCase();
    final results = _collections
        .where(
          (item) =>
              (query.isEmpty ||
                  item.name.toLowerCase().contains(query) ||
                  item.owner.toLowerCase().contains(query)) &&
              (_genre == 'Semua genre' || item.genre == _genre) &&
              (_type == 'Semua jenis' || item.type == _type),
        )
        .toList();
    return _DiscoverRefreshScroll(
      categoryIndex: 2,
      refreshing: widget.refreshing,
      onRefresh: widget.onRefresh,
      child: ListView(
        key: const PageStorageKey<String>('discover-collections-scroll'),
        primary: false,
        physics: const AlwaysScrollableScrollPhysics(
          parent: BouncingScrollPhysics(),
        ),
        padding: EdgeInsets.fromLTRB(
          AppSpacing.md,
          AppSpacing.md,
          AppSpacing.md,
          MediaQuery.paddingOf(context).bottom + 110,
        ),
        children: [
          Text(
            'INDIE FREQUENCY  /  KOLEKSI',
            style: _bodyStyle(fontSize: 9, color: AppColors.homeAccent),
          ),
          const SizedBox(height: 8),
          Text(
            'JELAJAHI KOLEKSI/',
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: GoogleFonts.oswald(
              fontSize: 38,
              height: 1.15,
              fontWeight: FontWeight.w700,
              color: AppColors.homePrimaryText,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            'Kumpulan musik pilihan dari komunitas.',
            style: _bodyStyle(fontSize: 13, color: AppColors.homeSecondaryText),
          ),
          const SizedBox(height: 14),
          AppSearchField(
            inputKey: const ValueKey('discover-collections-search'),
            controller: _searchController,
            hintText: 'Cari koleksi publik',
            onChanged: (value) => setState(() => _query = value),
            onClear: () {
              _searchController.clear();
              setState(() => _query = '');
            },
            clearTooltip: 'Hapus pencarian koleksi',
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: _CollectionDropdown(
                  value: _genre,
                  values: const [
                    'Semua genre',
                    'Indie',
                    'Indie Rock',
                    'Indie Pop',
                    'Folk',
                    'Alternative',
                    'Electronic',
                    'Lo-Fi',
                    'Shoegaze',
                  ],
                  onChanged: (v) => setState(() => _genre = v),
                ),
              ),
              const SizedBox(width: AppSpacing.xs),
              Expanded(
                child: _CollectionDropdown(
                  value: _type,
                  values: const ['Semua jenis', 'Album', 'Lagu'],
                  onChanged: (v) => setState(() => _type = v),
                ),
              ),
            ],
          ),
          const SizedBox(height: 20),
          Text('KOLEKSI PUBLIK', style: _sectionHeadingStyle(fontSize: 21)),
          const SizedBox(height: 10),
          if (results.isEmpty)
            Padding(
              padding: const EdgeInsets.only(bottom: 16),
              child: const CatalogEmptyState(
                title: 'Belum Ada Rilisan Musik',
                subtitle:
                    'Koleksi musik akan tampil setelah katalog terhubung.',
              ),
            )
          else
            for (final item in results)
              Padding(
                padding: const EdgeInsets.only(bottom: 10),
                child: _CollectionCard(
                  item: item,
                  followed: _followed.contains(item.name),
                  onFollow: () => setState(() {
                    if (!_followed.add(item.name)) _followed.remove(item.name);
                  }),
                  onOpen: () => showDialog<void>(
                    context: context,
                    builder: (context) => AlertDialog(
                      title: Text(item.name),
                      content: Text(
                        'Koleksi publik oleh ${item.owner}\n${item.genre} \u00B7 ${item.type} \u00B7 ${item.count} pilihan',
                      ),
                      actions: [
                        TextButton(
                          onPressed: () => Navigator.pop(context),
                          child: const Text('Tutup'),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
        ],
      ),
    );
  }
}

class _DemoCollection {
  const _DemoCollection(
    this.name,
    this.owner,
    this.genre,
    this.type,
    this.count,
  );
  final String name, owner, genre, type;
  final int count;
}

class _CollectionDropdown extends StatelessWidget {
  const _CollectionDropdown({
    required this.value,
    required this.values,
    required this.onChanged,
  });
  final String value;
  final List<String> values;
  final ValueChanged<String> onChanged;

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 36,
      padding: const EdgeInsets.symmetric(horizontal: 10),
      decoration: BoxDecoration(
        color: AppColors.homeSurface,
        borderRadius: BorderRadius.circular(999),
        border: Border.all(color: AppColors.homeBorder),
      ),
      child: DropdownButtonHideUnderline(
        child: DropdownButton<String>(
          isExpanded: true,
          value: value,
          dropdownColor: AppColors.homeSurface,
          style: _bodyStyle(fontSize: 11, color: AppColors.homePrimaryText),
          items: values
              .map(
                (v) => DropdownMenuItem(
                  value: v,
                  child: Text(v, overflow: TextOverflow.ellipsis),
                ),
              )
              .toList(),
          onChanged: (v) {
            if (v != null) onChanged(v);
          },
        ),
      ),
    );
  }
}

class _CollectionCard extends StatelessWidget {
  const _CollectionCard({
    required this.item,
    required this.followed,
    required this.onFollow,
    required this.onOpen,
  });
  final _DemoCollection item;
  final bool followed;
  final VoidCallback onFollow, onOpen;
  @override
  Widget build(BuildContext context) => Material(
    color: AppColors.homeSurface,
    shape: RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(12),
      side: const BorderSide(color: AppColors.homeBorder),
    ),
    child: InkWell(
      onTap: onOpen,
      borderRadius: BorderRadius.circular(12),
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Row(
          children: [
            const Icon(
              Icons.library_music_outlined,
              color: AppColors.homeAccent,
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    item.name,
                    style: _bodyStyle(
                      fontSize: 14,
                      color: AppColors.homePrimaryText,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  Text(
                    '${item.owner} \u00B7 ${item.genre} \u00B7 ${item.count} pilihan',
                    style: _bodyStyle(
                      fontSize: 11,
                      color: AppColors.homeSecondaryText,
                    ),
                  ),
                ],
              ),
            ),
            TextButton(
              onPressed: onFollow,
              child: Text(followed ? 'Mengikuti koleksi' : 'Ikuti koleksi'),
            ),
          ],
        ),
      ),
    ),
  );
}

class _DiscoverMasthead extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(
              'INDIE FREQUENCY',
              style: _bodyStyle(
                fontSize: 10,
                color: AppColors.homeSecondaryText,
              ),
            ),
            Row(
              children: [
                Container(
                  width: 5,
                  height: 5,
                  decoration: const BoxDecoration(
                    color: AppColors.homeAccent,
                    shape: BoxShape.circle,
                  ),
                ),
                const SizedBox(width: 5),
                Text(
                  'DI LUAR ARUS',
                  style: _bodyStyle(fontSize: 10, color: AppColors.homeAccent),
                ),
              ],
            ),
          ],
        ),
        const SizedBox(height: 4),
        RichText(
          text: TextSpan(
            children: [
              TextSpan(
                text: 'JELAJAH',
                style: GoogleFonts.oswald(
                  fontSize: 52,
                  height: 59 / 52,
                  fontWeight: FontWeight.w700,
                  color: AppColors.homePrimaryText,
                ),
              ),
              TextSpan(
                text: ' /',
                style: GoogleFonts.oswald(
                  fontSize: 52,
                  height: 59 / 52,
                  fontWeight: FontWeight.w700,
                  color: AppColors.homeAccent,
                ),
              ),
            ],
          ),
        ),
        Text(
          'Musik bagus ada di luar algoritma.',
          style: _bodyStyle(fontSize: 13, color: AppColors.homeSecondaryText),
        ),
      ],
    );
  }
}

class _DiscoverSearchField extends StatelessWidget {
  const _DiscoverSearchField({
    required this.controller,
    required this.focusNode,
    required this.onChanged,
    required this.onSubmitted,
    required this.onClear,
    required this.onFilter,
    required this.activeFilterCount,
  });

  final TextEditingController controller;
  final FocusNode focusNode;
  final ValueChanged<String> onChanged;
  final ValueChanged<String> onSubmitted;
  final VoidCallback onClear;
  final VoidCallback onFilter;
  final int activeFilterCount;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Expanded(
          child: AppSearchField(
            inputKey: const ValueKey('discover-search'),
            controller: controller,
            focusNode: focusNode,
            hintText: 'Artis, lagu, atau suasana',
            onChanged: onChanged,
            onSubmitted: onSubmitted,
            onClear: onClear,
          ),
        ),
        const SizedBox(width: 10),
        Semantics(
          button: true,
          label: activeFilterCount == 0
              ? 'Filter'
              : '$activeFilterCount filter aktif',
          child: AppPressScale(
            child: InkWell(
              key: const ValueKey('discover-filter-trigger'),
              customBorder: const CircleBorder(),
              onTap: onFilter,
              child: Container(
                key: const ValueKey('discover-filter-trigger-face'),
                width: 48,
                height: 48,
                decoration: BoxDecoration(
                  color: activeFilterCount > 0
                      ? const Color(0xFFF3DDE0)
                      : AppColors.homeSurface,
                  shape: BoxShape.circle,
                  border: Border.all(
                    color: activeFilterCount > 0
                        ? AppColors.primary
                        : AppColors.homeBorder,
                  ),
                  boxShadow: const [
                    BoxShadow(
                      color: Color(0x1217171D),
                      blurRadius: 12,
                      offset: Offset(0, 3),
                    ),
                  ],
                ),
                child: Stack(
                  alignment: Alignment.center,
                  children: [
                    SvgPicture.asset(
                      'assets/icons/filter.svg',
                      width: 18,
                      height: 18,
                      colorFilter: ColorFilter.mode(
                        activeFilterCount > 0
                            ? AppColors.primary
                            : AppColors.crimson,
                        BlendMode.srcIn,
                      ),
                    ),
                    if (activeFilterCount > 0)
                      Positioned(
                        top: 0,
                        right: 0,
                        child: Container(
                          key: const ValueKey('discover-filter-count-badge'),
                          constraints: const BoxConstraints(
                            minWidth: 16,
                            minHeight: 16,
                          ),
                          padding: const EdgeInsets.symmetric(horizontal: 4),
                          decoration: BoxDecoration(
                            color: AppColors.primary,
                            shape: BoxShape.circle,
                            border: Border.all(
                              color: AppColors.homeSurface,
                              width: 1.5,
                            ),
                          ),
                          alignment: Alignment.center,
                          child: Text(
                            '$activeFilterCount',
                            style: _bodyStyle(
                              fontSize: 9,
                              fontWeight: FontWeight.w700,
                              color: AppColors.homeSurface,
                            ),
                          ),
                        ),
                      ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }
}

class _DiscoverFilterSheet extends StatefulWidget {
  const _DiscoverFilterSheet({required this.selectedGenres});

  final Set<String> selectedGenres;

  @override
  State<_DiscoverFilterSheet> createState() => _DiscoverFilterSheetState();
}

class _DiscoverFilterSheetState extends State<_DiscoverFilterSheet> {
  static const _options = <(String, IconData)>[
    ('Indie', Icons.graphic_eq_rounded),
    ('Indie Rock', Icons.bolt_outlined),
    ('Indie Pop', Icons.music_note_outlined),
    ('Folk', Icons.spa_outlined),
    ('Alternative', Icons.nights_stay_outlined),
    ('Electronic', Icons.album_outlined),
    ('Lo-Fi', Icons.graphic_eq_rounded),
    ('Shoegaze', Icons.blur_on_rounded),
  ];

  late final Set<String> _selectedGenres = {...widget.selectedGenres};

  @override
  Widget build(BuildContext context) => Container(
    key: const ValueKey('discover-filter-sheet'),
    padding: const EdgeInsets.fromLTRB(20, 18, 20, 20),
    decoration: BoxDecoration(
      color: AppColors.homeSurface,
      borderRadius: BorderRadius.circular(24),
      border: Border.all(color: AppColors.homeBorder),
      boxShadow: const [
        BoxShadow(
          color: Color(0x1E17171D),
          blurRadius: 24,
          offset: Offset(0, 8),
        ),
      ],
    ),
    child: Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Expanded(
              child: Text(
                'Filter musik',
                style: GoogleFonts.oswald(
                  fontSize: 23,
                  fontWeight: FontWeight.w600,
                  color: AppColors.homePrimaryText,
                ),
              ),
            ),
            TextButton(
              key: const ValueKey('discover-filter-reset'),
              onPressed: () => setState(_selectedGenres.clear),
              child: const Text('Reset'),
            ),
          ],
        ),
        const Divider(height: 20, color: AppColors.homeBorder),
        Text(
          'PILIH SUASANA',
          style: _bodyStyle(
            fontSize: 10,
            fontWeight: FontWeight.w700,
            color: AppColors.homeSecondaryText,
          ),
        ),
        const SizedBox(height: 12),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            for (final (label, icon) in _options)
              FilterChip(
                key: ValueKey('discover-filter-option-$label'),
                selected: _selectedGenres.contains(label),
                showCheckmark: false,
                avatar: Icon(
                  icon,
                  size: 16,
                  color: _selectedGenres.contains(label)
                      ? AppColors.primary
                      : AppColors.homeSecondaryText,
                ),
                label: Text(label),
                labelStyle: _bodyStyle(
                  fontSize: 12,
                  fontWeight: _selectedGenres.contains(label)
                      ? FontWeight.w700
                      : FontWeight.w500,
                  color: _selectedGenres.contains(label)
                      ? AppColors.primary
                      : AppColors.homePrimaryText,
                ),
                selectedColor: const Color(0xFFE5949E),
                backgroundColor: const Color(0xFFF6EFEA),
                elevation: 2,
                pressElevation: 3,
                side: BorderSide(
                  color: _selectedGenres.contains(label)
                      ? const Color(0x80FFF8F5)
                      : const Color(0xD9FFFFFF),
                ),
                shape: const StadiumBorder(),
                onSelected: (selected) => setState(() {
                  if (selected) {
                    _selectedGenres.add(label);
                  } else {
                    _selectedGenres.remove(label);
                  }
                }),
              ),
          ],
        ),
        const SizedBox(height: 18),
        SizedBox(
          width: double.infinity,
          child: FilledButton(
            key: const ValueKey('discover-filter-apply'),
            onPressed: () => Navigator.pop(context, {..._selectedGenres}),
            style: FilledButton.styleFrom(
              backgroundColor: AppColors.primary,
              foregroundColor: AppColors.homeSurface,
              minimumSize: const Size.fromHeight(48),
              shape: const StadiumBorder(),
            ),
            child: const Text('Terapkan Filter'),
          ),
        ),
      ],
    ),
  );
}

class _MusicSearchResults extends StatefulWidget {
  const _MusicSearchResults({
    required this.query,
    required this.selectedGenres,
    required this.artists,
    required this.tracks,
    required this.loading,
  });

  final String query;
  final Set<String> selectedGenres;
  final List<DemoArtistProfile> artists;
  final List<IndieCatalogTrack> tracks;
  final bool loading;

  @override
  State<_MusicSearchResults> createState() => _MusicSearchResultsState();
}

class _MusicSearchResultsState extends State<_MusicSearchResults> {
  String _resultSignature = '';
  int _additionalPages = 0;

  @override
  Widget build(BuildContext context) {
    final query = widget.query;
    final selectedGenres = widget.selectedGenres;
    final artists = widget.artists;
    final tracks = widget.tracks;
    final loading = widget.loading;
    final key = query.trim().toLowerCase();
    final signature =
        '$key|${selectedGenres.toList()..sort()}|${tracks.map((track) => track.id).join(',')}';
    if (_resultSignature != signature) {
      _resultSignature = signature;
      _additionalPages = 0;
    }
    final genreNames = supportedMusicGenres
        .map((genre) => genre.toLowerCase())
        .toSet();
    final seenArtists = <String>{};
    final artistArtwork = <String, String>{};
    for (final track in tracks) {
      final artwork = track.artistImageUrl ?? track.artworkUrl;
      if (artwork?.trim().isNotEmpty == true) {
        artistArtwork.putIfAbsent(
          track.artistName.trim().replaceAll(RegExp(r'\s+'), ' ').toLowerCase(),
          () => artwork!.trim(),
        );
      }
    }
    final uniqueArtists = artists
        .where((artist) {
          final artistKey = artist.name
              .trim()
              .replaceAll(RegExp(r'\s+'), ' ')
              .toLowerCase();
          return artistKey.isNotEmpty &&
              !genreNames.contains(artistKey) &&
              seenArtists.add(artistKey);
        })
        .toList(growable: false);
    bool matchesGenre(String genre) =>
        selectedGenres.isEmpty ||
        selectedGenres.any(
          (value) => value.toLowerCase() == genre.toLowerCase(),
        );
    final matchingArtists = uniqueArtists
        .where((artist) {
          final matchesQuery =
              key.isEmpty ||
              artist.name.toLowerCase().contains(key) ||
              normalizeCatalogGenre(artist.genre).toLowerCase().contains(key) ||
              (artist.location?.toLowerCase().contains(key) ?? false);
          return matchesQuery &&
              matchesGenre(normalizeCatalogGenre(artist.genre));
        })
        .toList(growable: false);
    const mainstreamArtistNames = <String>{
      'hindia',
      'barasuara',
      'nadhif basalamah',
      'sore',
      'the lantis',
      'feast',
      '.feast',
      'reality club',
      'pamungkas',
      'kunto aji',
      'tulus',
      'sal priadi',
      'nadin amizah',
      'perunggu',
    };
    final emergingArtists = matchingArtists
        .where(
          (artist) =>
              !mainstreamArtistNames.contains(artist.name.trim().toLowerCase()),
        )
        .toList(growable: false);
    final visibleArtists = emergingArtists.length < 3
        ? matchingArtists
        : emergingArtists;
    final matchingTracks = tracks
        .where((track) {
          final matchesQuery =
              key.isEmpty ||
              track.title.toLowerCase().contains(key) ||
              track.artistName.toLowerCase().contains(key) ||
              track.albumName.toLowerCase().contains(key) ||
              track.genre.toLowerCase().contains(key);
          return matchesQuery && matchesGenre(track.genre);
        })
        .toList(growable: false);
    final diversifiedTracks = interleaveTracksByArtist(matchingTracks);
    final initialTracks = initialTrackPage(diversifiedTracks, limit: 6);
    final initialIds = initialTracks.map((track) => track.id).toSet();
    final extraTracks = diversifiedTracks
        .where((track) => !initialIds.contains(track.id))
        .take(_additionalPages * 6);
    final visibleTracks = [...initialTracks, ...extraTracks];

    if (loading) {
      return const _MusicSearchSkeleton();
    }
    if (visibleArtists.isEmpty && visibleTracks.isEmpty) {
      return CatalogEmptyState(
        title: key.isEmpty && selectedGenres.isEmpty
            ? 'Katalog Musisi Belum Tersedia'
            : 'Belum Ada Rilisan Musik',
      );
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (visibleArtists.isNotEmpty) ...[
          Text('ARTIS INDEPENDEN', style: _sectionHeadingStyle(fontSize: 18)),
          const SizedBox(height: 10),
          SizedBox(
            height: 214,
            child: ListView.separated(
              scrollDirection: Axis.horizontal,
              clipBehavior: Clip.none,
              itemCount: visibleArtists.length,
              separatorBuilder: (_, _) => const SizedBox(width: AppSpacing.sm),
              itemBuilder: (context, index) {
                final artist = visibleArtists[index];
                final artistKey = artist.name
                    .trim()
                    .replaceAll(RegExp(r'\s+'), ' ')
                    .toLowerCase();
                final genre = normalizeCatalogGenre(artist.genre);
                return CatalogArtistCard(
                  key: ValueKey('discover-artist-$artistKey'),
                  name: artist.name,
                  genre: genre,
                  origin: artist.origin ?? artist.location,
                  imageUrl: artist.imageUrl ?? artistArtwork[artistKey],
                  textFreeArtworkFallback: true,
                  onTap: () => _openArtistDetail(context, artist.name, genre),
                );
              },
            ),
          ),
          const SizedBox(height: 18),
        ],
        if (visibleTracks.isNotEmpty) ...[
          Text(
            'SOROTAN RILISAN LINTAS GENRE',
            style: _sectionHeadingStyle(fontSize: 18),
          ),
          const SizedBox(height: 10),
          SizedBox(
            height: 220,
            child: ListView.separated(
              scrollDirection: Axis.horizontal,
              clipBehavior: Clip.none,
              itemCount: visibleTracks.take(8).length,
              separatorBuilder: (_, _) => const SizedBox(width: 10),
              itemBuilder: (context, index) {
                final track = visibleTracks[index];
                final genre = normalizeCatalogGenre(track.genre);
                return AppPressScale(
                  key: ValueKey('discover-release-press-${track.id}'),
                  child: SizedBox(
                    width: 164,
                    child: Container(
                      decoration: AppDecorations.glossyCard(radius: 8),
                      child: Material(
                        color: Colors.transparent,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(8),
                          side: const BorderSide(color: Color(0x1A181615)),
                        ),
                        clipBehavior: Clip.antiAlias,
                        child: InkWell(
                          key: ValueKey('discover-release-${track.id}'),
                          onTap: () => _openArtistDetail(
                            context,
                            track.artistName,
                            genre,
                          ),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Expanded(
                                child: SizedBox(
                                  width: double.infinity,
                                  child: CatalogArtwork(
                                    url:
                                        track.artistImageUrl ??
                                        track.artworkUrl,
                                    fallbackUrl: track.artworkUrl,
                                    label: track.title,
                                    textFreeFallback: true,
                                  ),
                                ),
                              ),
                              Padding(
                                padding: const EdgeInsets.fromLTRB(10, 8, 6, 5),
                                child: Row(
                                  children: [
                                    Expanded(
                                      child: Column(
                                        crossAxisAlignment:
                                            CrossAxisAlignment.start,
                                        children: [
                                          Text(
                                            track.title,
                                            maxLines: 1,
                                            overflow: TextOverflow.ellipsis,
                                            style: const TextStyle(
                                              color: Color(0xFF181615),
                                              fontWeight: FontWeight.w700,
                                              fontSize: 12,
                                            ),
                                          ),
                                          Text(
                                            '${track.artistName} • $genre',
                                            maxLines: 1,
                                            overflow: TextOverflow.ellipsis,
                                            style: const TextStyle(
                                              color: Color(0xFF625D58),
                                              fontSize: 10,
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                    IconButton(
                                      tooltip: 'Putar',
                                      visualDensity: VisualDensity.compact,
                                      onPressed:
                                          track.audioUrl?.trim().isNotEmpty ==
                                              true
                                          ? () => InAppAudioPlayerService
                                                .instance
                                                .playTrack(
                                                  TrackItem.fromCatalog(track),
                                                )
                                          : null,
                                      icon: const Icon(
                                        Icons.play_circle_outline_rounded,
                                      ),
                                      color: const Color(0xFFC42537),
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
              },
            ),
          ),
          const SizedBox(height: 20),
          Text('LAGU & RILISAN', style: _sectionHeadingStyle(fontSize: 18)),
          const SizedBox(height: 6),
          ...List.generate(visibleTracks.length, (index) {
            final track = visibleTracks[index];
            return Padding(
              padding: EdgeInsets.only(
                bottom: index < visibleTracks.length - 1 ? 10 : 0,
              ),
              child: _StaggeredEntrance(
                key: ValueKey('discover-stagger-${track.id}'),
                index: index,
                child: AppPressScale(
                  child: CatalogTrackTile(
                    key: ValueKey('discover-track-${track.id}'),
                    title: track.title,
                    artist: track.artistName,
                    album: track.albumName,
                    artworkUrl: track.artworkUrl,
                    artistImageUrl: track.artistImageUrl,
                    audioUrl: track.audioUrl,
                    duration: track.duration,
                    source: track.source,
                    onTap: () => _openArtistDetail(
                      context,
                      track.artistName,
                      normalizeCatalogGenre(track.genre),
                    ),
                    textFreeArtworkFallback: true,
                  ),
                ),
              ),
            );
          }),
          if (visibleTracks.length < matchingTracks.length) ...[
            const SizedBox(height: 14),
            Center(
              child: OutlinedButton(
                key: const ValueKey('discover-load-more-tracks'),
                style: OutlinedButton.styleFrom(
                  foregroundColor: AppColors.homeAccent,
                  side: BorderSide(
                    color: AppColors.homeAccent.withValues(alpha: .45),
                  ),
                  padding: const EdgeInsets.symmetric(
                    horizontal: 22,
                    vertical: 12,
                  ),
                  shape: const StadiumBorder(),
                  backgroundColor: AppColors.homeSurface,
                ),
                onPressed: () => setState(() => _additionalPages++),
                child: const Text('Tampilkan lebih banyak'),
              ),
            ),
          ],
        ],
      ],
    );
  }
}

class _MusicSearchSkeleton extends StatelessWidget {
  const _MusicSearchSkeleton();

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      const AppSkeleton(width: 170, height: 18, borderRadius: 6),
      const SizedBox(height: 14),
      for (var index = 0; index < 4; index++) ...[
        if (index > 0) const SizedBox(height: 14),
        const Row(
          children: [
            AppSkeleton(width: 52, height: 52, borderRadius: 8),
            SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  AppSkeleton(width: 156, height: 13, borderRadius: 5),
                  SizedBox(height: 8),
                  AppSkeleton(width: 108, height: 11, borderRadius: 5),
                ],
              ),
            ),
            AppSkeleton(width: 32, height: 32, borderRadius: 16),
          ],
        ),
      ],
    ],
  );
}

class _StaggeredEntrance extends StatefulWidget {
  const _StaggeredEntrance({
    super.key,
    required this.index,
    required this.child,
  });

  final int index;
  final Widget child;

  @override
  State<_StaggeredEntrance> createState() => _StaggeredEntranceState();
}

class _StaggeredEntranceState extends State<_StaggeredEntrance>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 300),
  );
  late final Animation<double> _entrance = CurvedAnimation(
    parent: _controller,
    curve: Curves.easeOutCubic,
  );
  Timer? _delay;
  bool _started = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_started) return;
    _started = true;
    if (MediaQuery.disableAnimationsOf(context)) {
      _controller.value = 1;
      return;
    }
    _delay = Timer(
      Duration(milliseconds: widget.index.clamp(0, 6).toInt() * 40),
      () {
        if (mounted) _controller.forward();
      },
    );
  }

  @override
  void dispose() {
    _delay?.cancel();
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => AnimatedBuilder(
    animation: _entrance,
    child: widget.child,
    builder: (context, child) => Opacity(
      opacity: _entrance.value,
      child: Transform.translate(
        offset: Offset(0, 8 * (1 - _entrance.value)),
        child: child,
      ),
    ),
  );
}

class _GenreSpotlights extends StatelessWidget {
  const _GenreSpotlights({
    required this.picks,
    required this.counts,
    required this.fallbackTracks,
    required this.onSelected,
  });
  final Map<String, IndieCatalogTrack?> picks;
  final Map<String, int> counts;
  final List<IndieCatalogTrack> fallbackTracks;
  final ValueChanged<String> onSelected;

  @override
  Widget build(BuildContext context) {
    final distinctPicks = selectDistinctGenreSpotlightTracks({
      for (final genre in _discoverGenreQueries) genre.$1: [?picks[genre.$1]],
    }, fallbackTracks: fallbackTracks);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'JELAJAH BERDASARKAN GENRE',
          style: _sectionHeadingStyle(fontSize: 18),
        ),
        const SizedBox(height: 10),
        SizedBox(
          height: 166,
          child: ListView.separated(
            scrollDirection: Axis.horizontal,
            clipBehavior: Clip.none,
            itemCount: _discoverGenreQueries.length,
            separatorBuilder: (_, _) => const SizedBox(width: 10),
            itemBuilder: (context, index) {
              final genre = _discoverGenreQueries[index];
              final track = distinctPicks[genre.$1];
              final imageUrl = track?.artistImageUrl ?? track?.artworkUrl;
              return SizedBox(
                width: 206,
                child: Material(
                  color: const Color(0xFFFFFDF9),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(9),
                    side: const BorderSide(color: Color(0x1A181615)),
                  ),
                  clipBehavior: Clip.antiAlias,
                  child: InkWell(
                    key: ValueKey('genre-spotlight-${genre.$1}'),
                    onTap: () => onSelected(genre.$1),
                    child: Stack(
                      fit: StackFit.passthrough,
                      children: [
                        CatalogArtwork(
                          url: imageUrl,
                          fallbackUrl: track?.artworkUrl,
                          textFreeFallback: true,
                          label: genre.$1,
                        ),
                        const DecoratedBox(
                          decoration: BoxDecoration(
                            gradient: LinearGradient(
                              begin: Alignment.topCenter,
                              end: Alignment.bottomCenter,
                              colors: [Color(0x00000000), Color(0xE6000000)],
                              stops: [0.2, 1],
                            ),
                          ),
                        ),
                        Padding(
                          padding: const EdgeInsets.all(12),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            mainAxisAlignment: MainAxisAlignment.end,
                            children: [
                              Text(
                                genre.$1,
                                maxLines: 2,
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(
                                  color: Colors.white,
                                  fontWeight: FontWeight.w800,
                                  fontSize: 15,
                                ),
                              ),
                              const SizedBox(height: 3),
                              Text(
                                track == null
                                    ? '${genre.$2} • ${counts[genre.$1] ?? 0} rilisan'
                                    : '${track.title} • ${counts[genre.$1] ?? 1} rilisan',
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(
                                  color: Colors.white,
                                  fontSize: 10,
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
      ],
    );
  }
}

void _openArtistDetail(BuildContext context, String name, String genre) {
  final query = Uri(queryParameters: {'name': name, 'genre': genre}).query;
  context.push('${RouteNames.artistDetails}?$query');
}

TextStyle _sectionHeadingStyle({required double fontSize}) {
  return GoogleFonts.oswald(
    fontSize: fontSize,
    height: 26 / fontSize,
    fontWeight: FontWeight.w600,
    color: AppColors.homePrimaryText,
  );
}

TextStyle _bodyStyle({
  required double fontSize,
  required Color color,
  FontWeight fontWeight = FontWeight.w400,
}) {
  return GoogleFonts.spaceGrotesk(
    fontSize: fontSize,
    color: color,
    fontWeight: fontWeight,
  );
}
