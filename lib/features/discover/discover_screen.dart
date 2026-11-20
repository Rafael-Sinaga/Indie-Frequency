import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:go_router/go_router.dart';
import 'package:google_fonts/google_fonts.dart';

import '../../app/router/router_names.dart';
import '../../app/theme/app_colors.dart';
import '../../app/theme/app_spacing.dart';
import '../../app/motion/app_motion.dart';
import '../../shared/widgets/app_loading_image.dart';
import 'data/curated_story_data.dart';

class DiscoverScreen extends StatefulWidget {
  const DiscoverScreen({this.initialQuery = '', super.key});

  final String initialQuery;

  @override
  State<DiscoverScreen> createState() => _DiscoverScreenState();
}

class _DiscoverScreenState extends State<DiscoverScreen> {
  late final TextEditingController _searchController;
  late final FocusNode _searchFocusNode;
  bool _searchFocused = false;
  int _selectedCategory = 0;
  String _musicGenre = 'Untukmu';
  CuratedStoryFilter _curatedStoryFilter = CuratedStoryFilter.editorial;
  bool _isRefreshing = false;
  int _peopleRefreshVersion = 0;

  @override
  void initState() {
    super.initState();
    _searchController = TextEditingController(text: widget.initialQuery);
    _searchFocusNode = FocusNode()
      ..addListener(() {
        if (mounted) setState(() => _searchFocused = _searchFocusNode.hasFocus);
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
    }
  }

  @override
  void dispose() {
    _searchController.dispose();
    _searchFocusNode.dispose();
    super.dispose();
  }

  void _submitSearch(String value) {
    final keyword = value.trim();
    if (keyword.isEmpty) return;

    final location = Uri(
      path: RouteNames.discover,
      queryParameters: {'q': keyword},
    );
    context.go(location.toString());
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
                AppSpacing.md,
                AppSpacing.sm,
                AppSpacing.md,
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
              child: Stack(
                fit: StackFit.expand,
                children: [
                  _categoryLayer(
                    0,
                    _MusicDiscoverFeed(
                      controller: _searchController,
                      focusNode: _searchFocusNode,
                      focused: _searchFocused,
                      refreshing: _isRefreshing && _selectedCategory == 0,
                      onRefresh: () => _refreshCategory(0),
                      onChanged: (_) => setState(() {}),
                      onSubmitted: _submitSearch,
                      onClear: () {
                        _searchController.clear();
                        setState(() {});
                      },
                      genre: _musicGenre,
                      onGenreChanged: (value) =>
                          setState(() => _musicGenre = value),
                      curatedStoryFilter: _curatedStoryFilter,
                      onCuratedStoryFilterChanged: (value) =>
                          setState(() => _curatedStoryFilter = value),
                    ),
                  ),
                  _categoryLayer(
                    1,
                    _DiscoverPeopleFeed(
                      refreshVersion: _peopleRefreshVersion,
                      refreshing: _isRefreshing && _selectedCategory == 1,
                      onRefresh: () => _refreshCategory(1),
                    ),
                  ),
                  _categoryLayer(
                    2,
                    _DiscoverCollectionsFeed(
                      refreshing: _isRefreshing && _selectedCategory == 2,
                      onRefresh: () => _refreshCategory(2),
                    ),
                  ),
                ],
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

    // The feeds use local/demo data. Keep the short state transition visible
    // without simulating a network request or delaying for a backend.
    await Future<void>.delayed(AppMotion.stateDuration);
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
  double _bottomOverscroll = 0;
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
      _bottomOverscroll = 0;
      if (_trackingDrag) _refreshTriggeredForGesture = false;
    } else if (notification is OverscrollNotification &&
        _trackingDrag &&
        notification.dragDetails != null &&
        notification.metrics.axisDirection == AxisDirection.down) {
      if (notification.metrics.extentBefore <= .5 &&
          notification.overscroll < 0) {
        _topOverscroll += -notification.overscroll;
        if (_topOverscroll >= _refreshThreshold) {
          _triggerRefresh(_RefreshEdge.top);
        }
      } else if (notification.metrics.extentAfter <= .5 &&
          notification.metrics.extentBefore > 0 &&
          notification.overscroll > 0) {
        _bottomOverscroll += notification.overscroll;
        if (_bottomOverscroll >= _refreshThreshold) {
          _triggerRefresh(_RefreshEdge.bottom);
        }
      }
    } else if (notification is ScrollEndNotification) {
      _trackingDrag = false;
      _topOverscroll = 0;
      _bottomOverscroll = 0;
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
      bottom: edge == _RefreshEdge.bottom ? AppSpacing.sm : null,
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
                  ? 'Menyegarkan Discover'
                  : 'Discover diperbarui',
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
      fit: StackFit.expand,
      children: [
        NotificationListener<ScrollNotification>(
          onNotification: _handleScrollNotification,
          child: widget.child,
        ),
        _feedback(_RefreshEdge.top, animationDuration),
        _feedback(_RefreshEdge.bottom, animationDuration),
      ],
    );
  }
}

enum _RefreshEdge { top, bottom }

class _DiscoverCategoryTabs extends StatelessWidget {
  const _DiscoverCategoryTabs({
    required this.selectedIndex,
    required this.onSelected,
  });

  final int selectedIndex;
  final ValueChanged<int> onSelected;

  static const _labels = ['MUSIK', 'ORANG', 'KOLEKSI'];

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
                      decoration: BoxDecoration(
                        color: selectedIndex == index
                            ? AppColors.homeAccent.withValues(alpha: .12)
                            : AppColors.homeSurface,
                        borderRadius: BorderRadius.circular(999),
                        border: Border.all(
                          color: selectedIndex == index
                              ? AppColors.homeAccent
                              : AppColors.homeBorder,
                        ),
                      ),
                      child: AnimatedDefaultTextStyle(
                        duration: AppMotion.stateDuration,
                        curve: AppMotion.easeOut,
                        style: _bodyStyle(
                          fontSize: 11,
                          fontWeight: selectedIndex == index
                              ? FontWeight.w700
                              : FontWeight.w500,
                          color: selectedIndex == index
                              ? AppColors.homeAccent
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
    required this.focused,
    required this.refreshing,
    required this.onRefresh,
    required this.onChanged,
    required this.onSubmitted,
    required this.onClear,
    required this.genre,
    required this.onGenreChanged,
    required this.curatedStoryFilter,
    required this.onCuratedStoryFilterChanged,
  });

  final TextEditingController controller;
  final FocusNode focusNode;
  final bool focused;
  final bool refreshing;
  final Future<void> Function() onRefresh;
  final ValueChanged<String> onChanged;
  final ValueChanged<String> onSubmitted;
  final VoidCallback onClear;
  final String genre;
  final ValueChanged<String> onGenreChanged;
  final CuratedStoryFilter curatedStoryFilter;
  final ValueChanged<CuratedStoryFilter> onCuratedStoryFilterChanged;

  @override
  Widget build(BuildContext context) {
    return _DiscoverRefreshScroll(
      categoryIndex: 0,
      refreshing: refreshing,
      onRefresh: onRefresh,
      child: ListView(
        key: const PageStorageKey<String>('discover-music-scroll'),
        primary: false,
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.fromLTRB(
          AppSpacing.md,
          AppSpacing.md,
          AppSpacing.md,
          AppSpacing.lg,
        ),
        children: [
          _DiscoverMasthead(),
          const SizedBox(height: 14),
          _DiscoverSearchField(
            controller: controller,
            focusNode: focusNode,
            focused: focused,
            onChanged: onChanged,
            onSubmitted: onSubmitted,
            onClear: onClear,
            onFilter: () async {
              final choice = await showModalBottomSheet<String>(
                context: context,
                backgroundColor: AppColors.homeSurface,
                builder: (context) => SafeArea(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      for (final option in const [
                        'Untukmu',
                        'Psych rock',
                        'Dream pop',
                        'Post-punk',
                        'Lo-fi',
                      ])
                        ListTile(
                          title: Text(
                            option,
                            style: _bodyStyle(
                              fontSize: 14,
                              color: AppColors.homePrimaryText,
                            ),
                          ),
                          trailing: genre == option
                              ? const Icon(
                                  Icons.check,
                                  color: AppColors.homeAccent,
                                )
                              : null,
                          onTap: () => Navigator.pop(context, option),
                        ),
                    ],
                  ),
                ),
              );
              if (choice != null) onGenreChanged(choice);
            },
          ),
          const SizedBox(height: 12),
          _GenreChips(selected: genre, onSelected: onGenreChanged),
          const SizedBox(height: 12),
          _MusicSearchResults(query: controller.text, genre: genre),
          const SizedBox(height: 20),
          const _ArtistRecommendationCard(),
          const SizedBox(height: 20),
          const _IndependentArtistsSection(),
          const SizedBox(height: 20),
          const _DeepDiveSection(),
          const SizedBox(height: 20),
          const _DiscoverArtistShelf(
            title: 'LAINNYA DARI SKENA',
            actionLabel: 'Lihat semua >',
            artists: [
              _DiscoverArtist(
                imagePath: 'assets/images/velvet-static.png',
                name: 'VELVET STATIC',
                genre: 'Post-punk \u00b7 Melodi ruang gelap',
              ),
              _DiscoverArtist(
                imagePath: 'assets/images/mara-vane.png',
                name: 'MARA VANE',
                genre: 'Dream pop \u00b7 Kabut pesisir',
              ),
            ],
          ),
          const SizedBox(height: 20),
          const _DiscoverArtistShelf(
            title: 'DI LUAR KEBIASAANMU',
            actionLabel: 'JELAJAH GENRE',
            artists: [
              _DiscoverArtist(
                imagePath: 'assets/images/kai-noir.png',
                name: 'KAI NOIR',
                genre: 'Broken beat \u00b7 Jazz larut malam',
              ),
              _DiscoverArtist(
                imagePath: 'assets/images/wild-archive.png',
                name: 'THE WILD ARCHIVE',
                genre: 'Ambient folk \u00b7 Ritual pita',
              ),
            ],
          ),
          const SizedBox(height: 20),
          _CuratedDiscoveriesSection(
            selectedFilter: curatedStoryFilter,
            onFilterChanged: onCuratedStoryFilterChanged,
          ),
        ],
      ),
    );
  }
}

class _DiscoverPeopleFeed extends StatefulWidget {
  const _DiscoverPeopleFeed({
    required this.refreshVersion,
    required this.refreshing,
    required this.onRefresh,
  });

  final int refreshVersion;
  final bool refreshing;
  final Future<void> Function() onRefresh;

  @override
  State<_DiscoverPeopleFeed> createState() => _DiscoverPeopleFeedState();
}

class _DiscoverPeopleFeedState extends State<_DiscoverPeopleFeed> {
  static const _people = [
    _DemoPerson(
      name: 'Jules Park',
      username: '@jules.onrepeat',
      initials: 'JP',
      avatarColor: Color(0xFF465441),
      group: 'ARTIS YANG SAMA',
      reasonArtist: '2 artis sama: LOW HUMS, SOREN',
      reasonGenre: '2 genre sama: Psych Rock, Dream Pop',
      genres: ['Psych Rock', 'Dream Pop'],
    ),
    _DemoPerson(
      name: 'Ari Bell',
      username: '@ari.fuzz',
      initials: 'AB',
      avatarColor: Color(0xFF554B40),
      group: 'ARTIS YANG SAMA',
      reasonArtist: 'Sama-sama mengikuti LOW HUMS',
      reasonGenre: '1 genre sama: Psych Rock',
      genres: ['Psych Rock'],
    ),
    _DemoPerson(
      name: 'Noa Reed',
      username: '@noa.afterhours',
      initials: 'NR',
      avatarColor: Color(0xFF454B55),
      group: 'SELERA SERUPA',
      reasonArtist: 'Belum ada artis yang sama',
      reasonGenre: '2 genre sama: Dream Pop, Alternative Folk',
      genres: ['Dream Pop', 'Alternative Folk'],
    ),
  ];

  static const _genres = ['Semua genre', 'Psych Rock', 'Dream Pop'];
  final Set<String> _followed = {};
  final Set<String> _dismissed = {};
  final TextEditingController _searchController = TextEditingController();
  final FocusNode _searchFocusNode = FocusNode();
  int _selectedGenre = 0;
  String _query = '';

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

  List<_DemoPerson> _peopleFor(String group) => _people.where((person) {
    final query = _query.trim().toLowerCase();
    final matchesQuery =
        query.isEmpty ||
        person.name.toLowerCase().contains(query) ||
        person.username.toLowerCase().contains(query);
    final matchesRecommendation =
        query.isNotEmpty || !_dismissed.contains(person.username);
    final genre = _genres[_selectedGenre];
    final matchesGenre = _selectedGenre == 0 || person.genres.contains(genre);
    return (query.isEmpty
            ? person.group == group
            : group == 'ARTIS YANG SAMA') &&
        matchesRecommendation &&
        matchesQuery &&
        matchesGenre;
  }).toList();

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
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.fromLTRB(
          AppSpacing.md,
          AppSpacing.md,
          AppSpacing.md,
          AppSpacing.lg,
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
            'TEMUKAN KAWANMU/',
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
                onFollow: () => setState(() {
                  if (!_followed.add(person.username)) {
                    _followed.remove(person.username);
                  }
                }),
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
                onFollow: () => setState(() {
                  if (!_followed.add(person.username)) {
                    _followed.remove(person.username);
                  }
                }),
                onDismiss: () =>
                    setState(() => _dismissed.add(person.username)),
              ),
              const SizedBox(height: 8),
            ],
          ],
          if (sharedArtists.isEmpty && similarTaste.isEmpty)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 24),
              child: Text(
                'Tidak ada profil contoh yang cocok dengan pencarian ini.',
                style: _bodyStyle(
                  fontSize: 12,
                  color: AppColors.homeSecondaryText,
                ),
              ),
            ),
          const SizedBox(height: 4),
          Text(
            'Saran ilustratif \u00b7 profil contoh',
            style: _bodyStyle(fontSize: 10, color: AppColors.homeSecondaryText),
          ),
        ],
      ),
    );
  }
}

class _DemoPerson {
  const _DemoPerson({
    required this.name,
    required this.username,
    required this.initials,
    required this.avatarColor,
    required this.group,
    required this.reasonArtist,
    required this.reasonGenre,
    required this.genres,
  });

  final String name;
  final String username;
  final String initials;
  final Color avatarColor;
  final String group;
  final String reasonArtist;
  final String reasonGenre;
  final List<String> genres;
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
  Widget build(BuildContext context) => Container(
    height: 48,
    padding: const EdgeInsets.symmetric(horizontal: 14),
    decoration: BoxDecoration(
      color: AppColors.homeSurface,
      borderRadius: BorderRadius.circular(24),
      border: Border.all(color: AppColors.homeBorder),
    ),
    child: Row(
      children: [
        SvgPicture.asset('assets/icons/search.svg', width: 18, height: 18),
        const SizedBox(width: 10),
        Expanded(
          child: TextField(
            key: const ValueKey('discover-people-search'),
            controller: controller,
            focusNode: focusNode,
            textInputAction: TextInputAction.search,
            onChanged: onChanged,
            style: _bodyStyle(fontSize: 13, color: AppColors.homePrimaryText),
            cursorColor: AppColors.homeAccent,
            decoration: InputDecoration(
              hintText: 'Cari nama tampilan atau nama pengguna',
              hintStyle: _bodyStyle(
                fontSize: 12,
                color: AppColors.homeSecondaryText,
              ),
              border: InputBorder.none,
              isDense: true,
              contentPadding: EdgeInsets.zero,
            ),
          ),
        ),
        if (controller.text.isNotEmpty)
          IconButton(
            tooltip: 'Hapus pencarian orang',
            onPressed: onClear,
            visualDensity: VisualDensity.compact,
            constraints: const BoxConstraints.tightFor(width: 30, height: 30),
            padding: EdgeInsets.zero,
            icon: const Icon(
              Icons.close_rounded,
              size: 17,
              color: AppColors.homeSecondaryText,
            ),
          ),
      ],
    ),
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
              color: selected ? const Color(0xFF263C2B) : AppColors.homeSurface,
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
    required this.onFollow,
    required this.onDismiss,
  });

  final _DemoPerson person;
  final bool followed;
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
                onTap: () => context.go(RouteNames.profile),
                borderRadius: BorderRadius.circular(24),
                child: CircleAvatar(
                  radius: 20,
                  backgroundColor: person.avatarColor,
                  child: Text(
                    person.initials,
                    style: _bodyStyle(
                      fontSize: 12,
                      color: AppColors.homePrimaryText,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    InkWell(
                      onTap: () => context.go(RouteNames.profile),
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
  static const _collections = <_DemoCollection>[
    _DemoCollection(
      'The Midnight Echoes',
      'Mia Laurent',
      'Psych Rock',
      'Album',
      18,
    ),
    _DemoCollection(
      'Gitar Fuzz Larut Malam',
      'Alex Rivera',
      'Psych Rock',
      'Lagu',
      12,
    ),
    _DemoCollection(
      'Dream Pop Tepi Laut',
      'Noa Reed',
      'Dream Pop',
      'Album',
      15,
    ),
    _DemoCollection(
      'Folk untuk Perjalanan',
      'Jules Park',
      'Alternative Folk',
      'Lagu',
      9,
    ),
  ];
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
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.fromLTRB(
          AppSpacing.md,
          AppSpacing.md,
          AppSpacing.md,
          AppSpacing.lg,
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
          Container(
            height: 48,
            padding: const EdgeInsets.symmetric(horizontal: 14),
            decoration: BoxDecoration(
              color: AppColors.homeSurface,
              borderRadius: BorderRadius.circular(24),
              border: Border.all(color: AppColors.homeBorder),
            ),
            child: Row(
              children: [
                const Icon(
                  Icons.search_rounded,
                  size: 19,
                  color: AppColors.homeSecondaryText,
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: TextField(
                    key: const ValueKey('discover-collections-search'),
                    controller: _searchController,
                    onChanged: (value) => setState(() => _query = value),
                    textInputAction: TextInputAction.search,
                    style: _bodyStyle(
                      fontSize: 13,
                      color: AppColors.homePrimaryText,
                    ),
                    cursorColor: AppColors.homeAccent,
                    decoration: InputDecoration(
                      hintText: 'Cari koleksi publik',
                      hintStyle: _bodyStyle(
                        fontSize: 13,
                        color: AppColors.homeSecondaryText,
                      ),
                      border: InputBorder.none,
                      isDense: true,
                      contentPadding: EdgeInsets.zero,
                    ),
                  ),
                ),
                if (_query.isNotEmpty)
                  IconButton(
                    tooltip: 'Hapus pencarian koleksi',
                    onPressed: () {
                      _searchController.clear();
                      setState(() => _query = '');
                    },
                    visualDensity: VisualDensity.compact,
                    constraints: const BoxConstraints.tightFor(
                      width: 30,
                      height: 30,
                    ),
                    padding: EdgeInsets.zero,
                    icon: const Icon(
                      Icons.close_rounded,
                      size: 17,
                      color: AppColors.homeSecondaryText,
                    ),
                  ),
              ],
            ),
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: _CollectionDropdown(
                  value: _genre,
                  values: const [
                    'Semua genre',
                    'Psych Rock',
                    'Dream Pop',
                    'Alternative Folk',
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
              padding: const EdgeInsets.all(20),
              child: Text(
                'Tidak ada koleksi publik yang cocok.',
                style: _bodyStyle(
                  fontSize: 12,
                  color: AppColors.homeSecondaryText,
                ),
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
    required this.focused,
    required this.onChanged,
    required this.onSubmitted,
    required this.onClear,
    required this.onFilter,
  });

  final TextEditingController controller;
  final FocusNode focusNode;
  final bool focused;
  final ValueChanged<String> onChanged;
  final ValueChanged<String> onSubmitted;
  final VoidCallback onClear;
  final VoidCallback onFilter;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Expanded(
          child: AnimatedContainer(
            duration: AppMotion.stateDuration,
            curve: AppMotion.easeOut,
            height: 44,
            padding: const EdgeInsets.symmetric(horizontal: 14),
            decoration: BoxDecoration(
              color: AppColors.homeSurface,
              borderRadius: BorderRadius.circular(999),
              border: Border.all(
                color: focused ? AppColors.homeAccent : AppColors.homeBorder,
              ),
            ),
            child: Row(
              children: [
                SvgPicture.asset(
                  'assets/icons/search.svg',
                  width: 18,
                  height: 18,
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: TextField(
                    key: const ValueKey('discover-search'),
                    controller: controller,
                    focusNode: focusNode,
                    textInputAction: TextInputAction.search,
                    onChanged: onChanged,
                    onSubmitted: onSubmitted,
                    style: _bodyStyle(
                      fontSize: 13,
                      color: AppColors.homePrimaryText,
                    ),
                    cursorColor: AppColors.homeAccent,
                    decoration: InputDecoration(
                      hintText: 'Artis, lagu, atau suasana...',
                      hintStyle: _bodyStyle(
                        fontSize: 13,
                        color: AppColors.homeSecondaryText,
                      ),
                      border: InputBorder.none,
                      isDense: true,
                      contentPadding: EdgeInsets.zero,
                    ),
                  ),
                ),
                if (controller.text.isNotEmpty)
                  AppPressScale(
                    child: IconButton(
                      tooltip: 'Hapus pencarian',
                      onPressed: onClear,
                      visualDensity: VisualDensity.compact,
                      constraints: const BoxConstraints.tightFor(
                        width: 30,
                        height: 30,
                      ),
                      padding: EdgeInsets.zero,
                      icon: const Icon(
                        Icons.close_rounded,
                        size: 17,
                        color: AppColors.homeSecondaryText,
                      ),
                    ),
                  ),
              ],
            ),
          ),
        ),
        const SizedBox(width: 10),
        Semantics(
          button: true,
          label: 'Filter',
          child: AppPressScale(
            child: InkWell(
              customBorder: const CircleBorder(),
              onTap: onFilter,
              child: Container(
                width: 44,
                height: 44,
                decoration: BoxDecoration(
                  color: AppColors.homeSurface,
                  shape: BoxShape.circle,
                  border: Border.all(color: AppColors.homeBorder),
                ),
                alignment: Alignment.center,
                child: SvgPicture.asset(
                  'assets/icons/filter.svg',
                  width: 18,
                  height: 18,
                  colorFilter: const ColorFilter.mode(
                    AppColors.homeAccent,
                    BlendMode.srcIn,
                  ),
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }
}

class _MusicSearchResults extends StatelessWidget {
  const _MusicSearchResults({required this.query, required this.genre});
  final String query;
  final String genre;

  static const _items = <_MusicItem>[
    _MusicItem('Low Hums', 'Artis', 'Psych rock'),
    _MusicItem('Soren', 'Artis', 'Indie pop'),
    _MusicItem('Ellis Wren', 'Artis', 'Alternative folk'),
    _MusicItem('The Midnight Echoes', 'Album', 'Psych rock'),
    _MusicItem('Gitar Fuzz Larut Malam', 'Lagu', 'Psych rock'),
    _MusicItem('Velvet Static', 'Artis', 'Post-punk'),
    _MusicItem('Mara Vane', 'Artis', 'Dream pop'),
    _MusicItem('Kai Noir', 'Artis', 'Lo-fi'),
  ];

  @override
  Widget build(BuildContext context) {
    if (query.trim().isEmpty && genre == 'Untukmu') {
      return const SizedBox.shrink();
    }
    final key = query.trim().toLowerCase();
    final results = _items
        .where(
          (item) =>
              (genre == 'Untukmu' ||
                  item.genre.toLowerCase() == genre.toLowerCase()) &&
              (key.isEmpty ||
                  item.name.toLowerCase().contains(key) ||
                  item.genre.toLowerCase().contains(key) ||
                  item.type.toLowerCase().contains(key)),
        )
        .toList();
    if (results.isEmpty) {
      return Padding(
        padding: const EdgeInsets.only(bottom: 14),
        child: Text(
          'Tidak ada hasil musik lokal yang cocok.',
          style: _bodyStyle(fontSize: 12, color: AppColors.homeSecondaryText),
        ),
      );
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          key.isEmpty && genre == 'Untukmu' ? 'JELAJAHI MUSIK' : 'HASIL MUSIK',
          style: _sectionHeadingStyle(fontSize: 16),
        ),
        const SizedBox(height: 6),
        for (final item in results)
          ListTile(
            dense: true,
            contentPadding: EdgeInsets.zero,
            leading: const Icon(
              Icons.graphic_eq_rounded,
              color: AppColors.homeAccent,
            ),
            title: Text(
              item.name,
              style: _bodyStyle(
                fontSize: 13,
                color: AppColors.homePrimaryText,
                fontWeight: FontWeight.w600,
              ),
            ),
            subtitle: Text(
              '${item.type} \u00B7 ${item.genre}',
              style: _bodyStyle(
                fontSize: 11,
                color: AppColors.homeSecondaryText,
              ),
            ),
            onTap: () {
              if (item.type == 'Artis') {
                _openArtistDetail(context, item.name, item.genre);
              } else {
                showDialog<void>(
                  context: context,
                  builder: (context) => AlertDialog(
                    title: Text(item.name),
                    content: Text('${item.type} lokal \u00B7 ${item.genre}'),
                    actions: [
                      TextButton(
                        onPressed: () => Navigator.pop(context),
                        child: const Text('Tutup'),
                      ),
                    ],
                  ),
                );
              }
            },
          ),
        const SizedBox(height: 8),
      ],
    );
  }
}

class _MusicItem {
  const _MusicItem(this.name, this.type, this.genre);
  final String name, type, genre;
}

class _GenreChips extends StatelessWidget {
  const _GenreChips({required this.selected, required this.onSelected});
  final String selected;
  final ValueChanged<String> onSelected;

  @override
  Widget build(BuildContext context) {
    const genres = ['Untukmu', 'Psych rock', 'Dream pop', 'Post-punk', 'Lo-fi'];

    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      child: Row(
        children: [
          for (var index = 0; index < genres.length; index++) ...[
            if (index > 0) const SizedBox(width: 8),
            Semantics(
              button: true,
              selected: selected == genres[index],
              label: genres[index],
              child: AppPressScale(
                child: Material(
                  color: Colors.transparent,
                  borderRadius: BorderRadius.circular(999),
                  child: InkWell(
                    borderRadius: BorderRadius.circular(999),
                    onTap: () => onSelected(genres[index]),
                    child: AnimatedContainer(
                      duration: AppMotion.stateDuration,
                      curve: AppMotion.easeOut,
                      height: 32,
                      padding: const EdgeInsets.symmetric(horizontal: 14),
                      alignment: Alignment.center,
                      decoration: BoxDecoration(
                        color: selected == genres[index]
                            ? AppColors.homeAccent
                            : AppColors.homeSurface,
                        borderRadius: BorderRadius.circular(999),
                        border: Border.all(
                          color: selected == genres[index]
                              ? AppColors.homeAccent
                              : AppColors.homeBorder,
                        ),
                      ),
                      child: AnimatedDefaultTextStyle(
                        duration: AppMotion.stateDuration,
                        curve: AppMotion.easeOut,
                        style: _bodyStyle(
                          fontSize: 12,
                          fontWeight: selected == genres[index]
                              ? FontWeight.w700
                              : FontWeight.w400,
                          color: selected == genres[index]
                              ? AppColors.homeBackground
                              : AppColors.homePrimaryText,
                        ),
                        child: Text(genres[index]),
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _ArtistRecommendationCard extends StatelessWidget {
  const _ArtistRecommendationCard();

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.transparent,
      child: InkWell(
        borderRadius: BorderRadius.circular(14),
        onTap: () => _openArtistDetail(context, 'LOW HUMS', 'Psych Rock'),
        child: Container(
          height: 270,
          decoration: BoxDecoration(
            color: AppColors.homeSurface,
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: AppColors.homeBorder),
          ),
          clipBehavior: Clip.antiAlias,
          child: Column(
            children: [
              SizedBox(
                height: 174,
                width: double.infinity,
                child: Stack(
                  fit: StackFit.expand,
                  children: [
                    AppLoadingImage(
                      path: 'assets/images/radar-hero.png',
                      fit: BoxFit.cover,
                    ),
                    const DecoratedBox(
                      decoration: BoxDecoration(
                        gradient: LinearGradient(
                          begin: Alignment.topCenter,
                          end: Alignment.bottomCenter,
                          stops: [0, 0.4, 1],
                          colors: [
                            Color(0x00080A08),
                            Color(0x00080A08),
                            Color(0xED121412),
                          ],
                        ),
                      ),
                    ),
                    Positioned(
                      top: 12,
                      left: 12,
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 5,
                        ),
                        decoration: BoxDecoration(
                          color: AppColors.homeAccent,
                          borderRadius: BorderRadius.circular(999),
                        ),
                        child: Text(
                          'SESUAI SELERAMU',
                          style: _bodyStyle(
                            fontSize: 10,
                            fontWeight: FontWeight.w700,
                            color: AppColors.homeBackground,
                          ),
                        ),
                      ),
                    ),
                    Positioned(
                      left: 14,
                      bottom: 8,
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'LOW HUMS',
                            style: GoogleFonts.oswald(
                              fontSize: 33,
                              height: 38 / 33,
                              fontWeight: FontWeight.w600,
                              color: AppColors.homePrimaryText,
                            ),
                          ),
                          Text(
                            'SEATTLE, WA  /  PSYCH ROCK',
                            style: _bodyStyle(
                              fontSize: 11,
                              color: AppColors.homePrimaryText,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
              Expanded(
                child: Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 14,
                    vertical: 12,
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Text(
                        'Karena kamu suka gitar fuzz dan psychedelia larut malam.',
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: _bodyStyle(
                          fontSize: 12,
                          color: AppColors.homeSecondaryText,
                        ),
                      ),
                      const SizedBox(height: 7),
                      Row(
                        mainAxisSize: MainAxisSize.min,
                        crossAxisAlignment: CrossAxisAlignment.center,
                        children: [
                          Text(
                            'Kenali calon favoritmu',
                            style: _bodyStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w700,
                              color: AppColors.homeAccent,
                            ),
                          ),
                          const SizedBox(width: 6),
                          SvgPicture.asset(
                            'assets/icons/arrow-right.svg',
                            width: 14,
                            height: 14,
                            colorFilter: const ColorFilter.mode(
                              AppColors.homeAccent,
                              BlendMode.srcIn,
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

void _openArtistDetail(BuildContext context, String name, String genre) {
  final query = Uri(queryParameters: {'name': name, 'genre': genre}).query;
  context.push('${RouteNames.artistDetails}?$query');
}

class _IndependentArtistsSection extends StatelessWidget {
  const _IndependentArtistsSection();

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Expanded(
              child: Text(
                'KENALI ARTIS INDEPENDEN',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: GoogleFonts.oswald(
                  fontSize: 21,
                  height: 26 / 21,
                  fontWeight: FontWeight.w600,
                  color: AppColors.homePrimaryText,
                ),
              ),
            ),
            const SizedBox(width: AppSpacing.xs),
            InkWell(
              onTap: () => context.go(RouteNames.discover),
              child: Text(
                'Lihat semua >',
                style: _bodyStyle(
                  fontSize: 11,
                  fontWeight: FontWeight.w700,
                  color: AppColors.homeAccent,
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 3),
        Text(
          'Panggung kecil. Dunia luas. Mulai di sini.',
          style: _bodyStyle(fontSize: 12, color: AppColors.homeSecondaryText),
        ),
        const SizedBox(height: 12),
        Row(
          children: const [
            Expanded(
              child: _DiscoverArtistCard(
                imagePath: 'assets/images/artist-soren.png',
                name: 'SOREN',
                genre: 'Indie pop \u00B7 Soul larut malam',
              ),
            ),
            SizedBox(width: AppSpacing.sm),
            Expanded(
              child: _DiscoverArtistCard(
                imagePath: 'assets/images/artist-ellis-wren.png',
                name: 'ELLIS WREN',
                genre: 'Alt-folk \u00B7 Kisah enam senar',
              ),
            ),
          ],
        ),
      ],
    );
  }
}

class _DiscoverArtistCard extends StatelessWidget {
  const _DiscoverArtistCard({
    required this.imagePath,
    required this.name,
    required this.genre,
  });

  final String imagePath;
  final String name;
  final String genre;

  @override
  Widget build(BuildContext context) {
    return AppPressScale(
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: () => _openArtistDetail(
            context,
            name,
            genre.split('\u00B7').first.trim(),
          ),
          borderRadius: BorderRadius.circular(8),
          child: ClipRRect(
            borderRadius: BorderRadius.circular(8),
            child: SizedBox(
              width: double.infinity,
              height: 96,
              child: Stack(
                fit: StackFit.expand,
                children: [
                  AppLoadingImage(path: imagePath, fit: BoxFit.cover),
                  const DecoratedBox(
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        begin: Alignment.topCenter,
                        end: Alignment.bottomCenter,
                        colors: [Color(0x00080A08), Color(0xD9080A08)],
                      ),
                    ),
                  ),
                  Positioned(
                    left: 8,
                    right: 6,
                    bottom: 7,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          name,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: _bodyStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w700,
                            color: AppColors.homePrimaryText,
                          ),
                        ),
                        Text(
                          genre,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: _bodyStyle(
                            fontSize: 10,
                            color: AppColors.homePrimaryText,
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
}

class _DeepDiveSection extends StatelessWidget {
  const _DeepDiveSection();

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Expanded(
              child: Text(
                'GALI LEBIH DALAM',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: _sectionHeadingStyle(fontSize: 21),
              ),
            ),
            const SizedBox(width: AppSpacing.xs),
            Text(
              'CATATAN LAPANGAN',
              style: _bodyStyle(fontSize: 10, color: AppColors.homeAccent),
            ),
          ],
        ),
        const SizedBox(height: 10),
        Container(
          height: 94,
          clipBehavior: Clip.antiAlias,
          decoration: BoxDecoration(
            color: AppColors.homeSurface,
            borderRadius: BorderRadius.circular(8),
          ),
          child: Row(
            children: [
              AppLoadingImage(
                path: 'assets/images/radar-hero.png',
                width: 96,
                height: 94,
                fit: BoxFit.cover,
              ),
              Expanded(
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(12, 10, 12, 8),
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'LIPUTAN SKENA / SEATTLE',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: _bodyStyle(
                          fontSize: 9,
                          color: AppColors.homeAccent,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        'LOUD ROOMS, NEW VOICES',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: GoogleFonts.oswald(
                          fontSize: 20,
                          height: 25 / 20,
                          fontWeight: FontWeight.w500,
                          color: AppColors.homePrimaryText,
                        ),
                      ),
                      Text(
                        'Panduan skena underground DIY \u00b7 4 mnt',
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
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _DiscoverArtistShelf extends StatelessWidget {
  const _DiscoverArtistShelf({
    required this.title,
    required this.actionLabel,
    required this.artists,
  });

  final String title;
  final String actionLabel;
  final List<_DiscoverArtist> artists;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Expanded(
              child: Text(title, style: _sectionHeadingStyle(fontSize: 21)),
            ),
            const SizedBox(width: AppSpacing.xs),
            InkWell(
              onTap: () => context.go(RouteNames.discover),
              child: Text(
                actionLabel,
                style: _bodyStyle(
                  fontSize: 11,
                  fontWeight: FontWeight.w700,
                  color: AppColors.homeAccent,
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 12),
        Row(
          children: [
            Expanded(
              child: _DiscoverArtistCard(
                imagePath: artists[0].imagePath,
                name: artists[0].name,
                genre: artists[0].genre,
              ),
            ),
            const SizedBox(width: AppSpacing.sm),
            Expanded(
              child: _DiscoverArtistCard(
                imagePath: artists[1].imagePath,
                name: artists[1].name,
                genre: artists[1].genre,
              ),
            ),
          ],
        ),
      ],
    );
  }
}

class _DiscoverArtist {
  const _DiscoverArtist({
    required this.imagePath,
    required this.name,
    required this.genre,
  });

  final String imagePath;
  final String name;
  final String genre;
}

class _CuratedDiscoveriesSection extends StatelessWidget {
  const _CuratedDiscoveriesSection({
    required this.selectedFilter,
    required this.onFilterChanged,
  });

  final CuratedStoryFilter selectedFilter;
  final ValueChanged<CuratedStoryFilter> onFilterChanged;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Expanded(
              child: Text(
                'TEMUAN TERKURASI',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: _sectionHeadingStyle(fontSize: 21),
              ),
            ),
            const SizedBox(width: AppSpacing.xs),
            PopupMenuButton<CuratedStoryFilter>(
              tooltip: 'Urutkan temuan',
              initialValue: selectedFilter,
              onSelected: onFilterChanged,
              color: AppColors.homeSurface,
              itemBuilder: (context) => [
                for (final filter in CuratedStoryFilter.values)
                  PopupMenuItem<CuratedStoryFilter>(
                    value: filter,
                    enabled: filter.isAvailable,
                    child: Row(
                      children: [
                        Expanded(
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                filter.label,
                                style: _bodyStyle(
                                  fontSize: 12,
                                  color: filter.isAvailable
                                      ? AppColors.homePrimaryText
                                      : AppColors.homeSecondaryText,
                                ),
                              ),
                              if (!filter.isAvailable)
                                Text(
                                  'belum tersedia',
                                  style: _bodyStyle(
                                    fontSize: 9,
                                    color: AppColors.homeSecondaryText,
                                  ),
                                ),
                            ],
                          ),
                        ),
                        if (filter == selectedFilter)
                          const Icon(
                            Icons.check_rounded,
                            size: 16,
                            color: AppColors.homeAccent,
                          ),
                      ],
                    ),
                  ),
              ],
              child: Padding(
                padding: const EdgeInsets.symmetric(vertical: 4),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      selectedFilter.label.toUpperCase(),
                      style: _bodyStyle(
                        fontSize: 10,
                        fontWeight: FontWeight.w700,
                        color: AppColors.homeAccent,
                      ),
                    ),
                    const SizedBox(width: 2),
                    const Icon(
                      Icons.arrow_drop_down_rounded,
                      size: 18,
                      color: AppColors.homeAccent,
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 10),
        for (var index = 0; index < curatedStories.length; index++) ...[
          if (index > 0) const SizedBox(height: 12),
          _CuratedStoryCard(story: curatedStories[index]),
        ],
      ],
    );
  }
}

class _CuratedStoryCard extends StatelessWidget {
  const _CuratedStoryCard({required this.story});

  final CuratedStory story;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: AppColors.homeSurface,
      borderRadius: BorderRadius.circular(8),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        key: ValueKey('curated-story-${story.id}'),
        onTap: () => context.push(RouteNames.curatedStoryDetailsPath(story.id)),
        child: SizedBox(
          height: 124,
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              AspectRatio(
                aspectRatio: 1,
                child: AppLoadingImage(
                  path: story.imagePath,
                  fit: BoxFit.cover,
                ),
              ),
              Expanded(
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(12, 12, 12, 8),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        story.eyebrow,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: _bodyStyle(
                          fontSize: 9,
                          color: AppColors.homeAccent,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        story.title,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: GoogleFonts.oswald(
                          fontSize: 20,
                          height: 25 / 20,
                          fontWeight: FontWeight.w500,
                          color: AppColors.homePrimaryText,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Expanded(
                        child: Text(
                          story.description,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: _bodyStyle(
                            fontSize: 11,
                            color: AppColors.homeSecondaryText,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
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
