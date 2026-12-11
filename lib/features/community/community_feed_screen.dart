import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter/foundation.dart';
import 'package:go_router/go_router.dart';
import 'package:image_picker/image_picker.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:google_fonts/google_fonts.dart';

import '../../app/router/router_names.dart';
import '../../app/theme/app_colors.dart';
import '../../app/theme/app_radii.dart';
import '../../app/theme/app_spacing.dart';
import '../../core/auth/auth_gate.dart';
import '../../core/services/indie_community_service.dart';
import '../../core/services/indie_catalog_api_service.dart';
import '../../core/services/taste_recommendation_service.dart';
import '../../core/supabase/supabase_service.dart';
import '../../shared/widgets/app_components.dart';
import '../../shared/widgets/app_search_field.dart';
import '../../shared/widgets/editorial_refresh_wrapper.dart';
import '../../shared/widgets/spinning_vinyl_loader.dart';
import '../../shared/widgets/catalog_empty_state.dart';
import '../../shared/widgets/catalog_music_widgets.dart';
import '../../shared/widgets/profile_avatar.dart';
import '../profile/data/local_profile_store.dart';
import 'data/community_feed_data.dart';
import '../discover/data/discover_people_data.dart';
import '../discover/widgets/shared_taste_badges.dart';
import 'story_viewer_screen.dart';
import 'widgets/community_reply_avatar.dart';

enum _FeedTab { forYou, following }
enum _CommunitySearchScope { all, posts, people }

class CommunityFeedScreen extends StatefulWidget {
  const CommunityFeedScreen({super.key});

  @override
  State<CommunityFeedScreen> createState() => _CommunityFeedScreenState();
}

class _CommunityFeedScreenState extends State<CommunityFeedScreen> {
  _FeedTab _tab = _FeedTab.forYou;
  final _searchController = TextEditingController();
  final _searchFocusNode = FocusNode();
  final _quickPostController = TextEditingController();
  final _quickTrackController = TextEditingController();
  bool _showTrackTagInput = false;
  CommunityAttachmentKind _quickAttachmentKind =
      CommunityAttachmentKind.musicTrack;
  final Set<String> _liked = {};
  final Map<String, List<_CommunityReply>> _sessionComments = {};
  String _query = '';
  bool _searching = false;
  _CommunitySearchScope _searchScope = _CommunitySearchScope.all;
  String _currentUserName = 'Kamu';
  String _currentUserHandle = '@listener';
  List<String> _favoriteGenres = const [];
  List<String> _followedArtists = const [];
  Uint8List? _currentUserAvatarBytes;
  String? _currentUserAvatarUrl;
  List<CommunityPost> _posts = const [];
  List<CommunityStory> _stories = const [];
  List<UserTasteProfile> _profiles = const [];
  List<IndieCatalogTrack> _catalogTracks = const [];
  bool _communityLoading = true;

  @override
  void initState() {
    super.initState();
    _loadCurrentUser();
    _loadCommunity();
    _loadMusicSuggestions();
  }

  Future<void> _loadCommunity() async {
    final values = await Future.wait([
      IndieCommunityService.instance.fetchPosts(),
      IndieCommunityService.instance.fetchProfiles(),
    ]);
    if (!mounted) return;
    final currentId = SupabaseService.currentUser?.id;
    setState(() {
      _posts = values[0] as List<CommunityPost>;
      _profiles = (values[1] as List<UserTasteProfile>).where((profile) => profile.id != currentId).toList(growable: false);
      _communityLoading = false;
    });
  }

  Future<void> _loadMusicSuggestions() async {
    final catalog = await IndieCatalogApiService.instance.fetchCatalog();
    if (!mounted) return;
    setState(() => _catalogTracks = catalog.tracks);
  }

  Future<void> _loadCurrentUser() async {
    final profile = await LocalProfileStore().load();
    final avatarBytes = await LocalProfileStore().loadAvatarBytes();
    final avatarUrl = await LocalProfileStore().loadAvatarUrl();
    final followedArtists = await LocalProfileStore().loadFollowedArtistNames();
    await LocalProfileStore().loadSavedCommunityMusicPosts();
    await LocalProfileStore().loadFollowedCommunityPeople();
    if (!mounted) return;
    setState(() {
      _currentUserName = (profile['name'] as String?)?.trim().isNotEmpty == true
          ? (profile['name'] as String).trim()
          : 'Kamu';
      _currentUserHandle = (profile['username'] as String?)?.trim().isNotEmpty ==
              true
          ? (profile['username'] as String).trim()
          : '@listener';
      _favoriteGenres = (profile['genres'] as List?)
              ?.whereType<String>()
              .toList(growable: false) ??
          const [];
      _followedArtists = followedArtists;
      _currentUserAvatarBytes = avatarBytes;
      _currentUserAvatarUrl = avatarUrl ?? profile['avatarUrl'] as String?;
    });
  }

  Future<void> _handleRefresh() async {
    await Future.wait([
      LocalProfileStore().refresh(),
      _loadCurrentUser(),
      _loadCommunity(),
      _loadMusicSuggestions(),
    ]);
    if (!mounted) return;
  }

  List<CommunityPost> get _visiblePosts => _posts.where((post) {
    final matchesTab = _query.trim().isNotEmpty ||
        _tab == _FeedTab.forYou ||
        post.isFollowed;
    final normalizedQuery = _query.trim().toLowerCase();
    final matchesQuery =
        normalizedQuery.isEmpty ||
        post.author.toLowerCase().contains(normalizedQuery) ||
        post.caption.toLowerCase().contains(normalizedQuery) ||
        post.category.toLowerCase().contains(normalizedQuery) ||
        post.timestamp.toLowerCase().contains(normalizedQuery) ||
        (post.mediaTitle?.toLowerCase().contains(normalizedQuery) ?? false);
    return matchesTab && matchesQuery;
  }).toList();

  @override
  void dispose() {
    _searchController.dispose();
    _searchFocusNode.dispose();
    _quickPostController.dispose();
    _quickTrackController.dispose();
    super.dispose();
  }

  Future<void> _publishQuickPost() async {
    if (!requireAuthPrompt(context)) return;
    final text = _quickPostController.text.trim();
    if (text.isEmpty) return;
    final trackTag = _quickTrackController.text.trim();
    final published = await IndieCommunityService.instance.createPost(
      text,
      trackTitle: trackTag.isEmpty ? null : trackTag,
    );
    if (!mounted) return;
    if (!published) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Postingan belum dapat dikirim. Periksa koneksi atau akses akun.')),
      );
      return;
    }
    setState(() {
      _quickPostController.clear();
      _quickTrackController.clear();
      _showTrackTagInput = false;
      _quickAttachmentKind = CommunityAttachmentKind.musicTrack;
    });
    FocusScope.of(context).unfocus();
    await _loadCommunity();
  }
  @override
  Widget build(BuildContext context) => Scaffold(
    backgroundColor: AppColors.homeBackground,
    body: SafeArea(
      bottom: false,
      child: Column(
        children: [
          _buildHeader(),
          if (_searching) _inlineSearch(),
          Expanded(
            child: EditorialRefreshWrapper(
              onRefresh: _handleRefresh,
              child: ListView(
                key: ValueKey(
                  _searching ? 'community-search-results' : 'community-feed-scroll',
                ),
                physics: const AlwaysScrollableScrollPhysics(
                  parent: BouncingScrollPhysics(),
                ),
                padding: EdgeInsets.fromLTRB(
                  20,
                  12,
                  20,
                  MediaQuery.of(context).padding.bottom + 96,
                ),
                children: _searching ? _searchChildren() : _feedChildren(),
              ),
            ),
          ),
        ],
      ),
    ),
  );

  Widget _buildHeader() => Padding(
    padding: const EdgeInsets.fromLTRB(20, 8, 12, 12),
    child: Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Expanded(
              child: Text(
                'INDIE FREQUENCY  /  CATATAN SKENA',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: _text(
                  9,
                  AppColors.red500,
                  weight: FontWeight.w700,
                  letterSpacing: 1.1,
                ),
              ),
            ),
            IconButton(
              key: const ValueKey('community-search'),
              tooltip: 'Cari komunitas',
              onPressed: _openSearch,
              icon: const Icon(Icons.search_rounded),
            ),
          ],
        ),
        Text(
          'KOMUNITAS',
          style: _editorial(36, AppColors.homePrimaryText),
        ),
        Text(
          'Tempat berbagi temuan, gig, dan obrolan musik.',
          style: _text(13, AppColors.homeSecondaryText),
        ),
      ],
    ),
  );

  Widget _buildCircle() => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Row(
        children: [
          Expanded(
            child: Text(
              'LINGKARANMU',
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: _editorial(18, AppColors.homePrimaryText),
            ),
          ),
          const SizedBox(width: 8),
          Flexible(
            child: Text(
              'TEMAN MUSIK',
              style: _text(
                10,
                AppColors.homeSecondaryText,
                weight: FontWeight.w700,
                letterSpacing: .8,
              ),
            ),
          ),
        ],
      ),
      const SizedBox(height: AppSpacing.sm),
      SizedBox(
        height: 66,
        child: ListView(
          key: const ValueKey('community-circle-scroll'),
          scrollDirection: Axis.horizontal,
          children: [
            _CircleItem(label: 'Bagikan', create: true, onTap: _showComposer),
            for (final member in _stories)
              _CircleItem(
                label: member.userName,
                avatar: member.avatar,
                viewed: member.isViewed,
                onTap: () => _openStory(member),
              ),
          ],
        ),
      ),
    ],
  );

  Widget _buildTabs() => Row(
    children: [
      Expanded(
        child: _FeedTabButton(
          key: const ValueKey('community-tab-for-you'),
          label: 'Untukmu',
          selected: _tab == _FeedTab.forYou,
          onTap: () => setState(() => _tab = _FeedTab.forYou),
        ),
      ),
      const SizedBox(width: AppSpacing.sm),
      Expanded(
        child: _FeedTabButton(
          key: const ValueKey('community-tab-following'),
          label: 'Mengikuti',
          selected: _tab == _FeedTab.following,
          onTap: () => setState(() => _tab = _FeedTab.following),
        ),
      ),
    ],
  );

  Widget _buildComposer() => Container(
    key: const ValueKey('community-composer'),
    padding: const EdgeInsets.all(16),
    decoration: BoxDecoration(
      color: AppColors.homeSurface,
      borderRadius: BorderRadius.circular(20),
      border: Border.all(color: AppColors.homeBorder),
    ),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            ProfileAvatar(
              size: 40,
              displayName: _currentUserName,
              avatarBytes: _currentUserAvatarBytes,
              avatarUrl: _currentUserAvatarUrl,
            ),
            const SizedBox(width: 12),
            Expanded(
              child: TextField(
                key: const ValueKey('community-quick-post-input'),
                controller: _quickPostController,
                minLines: 1,
                maxLines: 4,
                onTap: () {
                  if (!requireAuthPrompt(context)) {
                    FocusScope.of(context).unfocus();
                  }
                },
                onChanged: (_) => setState(() {}),
                style: _text(14, AppColors.homePrimaryText),
                decoration: InputDecoration(
                  hintText: 'Bagikan pemikiran atau temuan musikmu...',
                  hintStyle: _text(13, AppColors.homeSecondaryText),
                  filled: false,
                  border: InputBorder.none,
                  enabledBorder: InputBorder.none,
                  focusedBorder: InputBorder.none,
                  isDense: true,
                  contentPadding: const EdgeInsets.symmetric(vertical: 6),
                ),
              ),
            ),
          ],
        ),
        if (_showTrackTagInput) ...[
          const SizedBox(height: 8),
          Wrap(
            spacing: 8,
            children: [
              ChoiceChip(
                key: const ValueKey('community-attach-track'),
                selected: _quickAttachmentKind ==
                    CommunityAttachmentKind.musicTrack,
                label: const Text('Lagu'),
                avatar: const Icon(Icons.music_note_rounded, size: 16),
                onSelected: (_) => setState(() => _quickAttachmentKind =
                    CommunityAttachmentKind.musicTrack),
              ),
              ChoiceChip(
                key: const ValueKey('community-attach-collection'),
                selected: _quickAttachmentKind ==
                    CommunityAttachmentKind.collection,
                label: const Text('Koleksi'),
                avatar: const Icon(Icons.album_outlined, size: 16),
                onSelected: (_) => setState(() => _quickAttachmentKind =
                    CommunityAttachmentKind.collection),
              ),
            ],
          ),
          const SizedBox(height: 6),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
            decoration: BoxDecoration(
              color: AppColors.elevated,
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: AppColors.homeBorder),
            ),
            child: TextField(
              key: const ValueKey('community-quick-track-input'),
              controller: _quickTrackController,
              style: _text(12.5, AppColors.homePrimaryText),
              decoration: InputDecoration(
                hintText: _quickAttachmentKind ==
                        CommunityAttachmentKind.musicTrack
                    ? 'Judul lagu (opsional)'
                    : 'Nama koleksi (opsional)',
                hintStyle: _text(12, AppColors.homeSecondaryText),
                prefixIcon: const Icon(
                  Icons.music_note_outlined,
                  size: 16,
                  color: AppColors.primary,
                ),
                prefixIconConstraints: const BoxConstraints(minWidth: 28),
                filled: false,
                border: InputBorder.none,
                enabledBorder: InputBorder.none,
                focusedBorder: InputBorder.none,
                isDense: true,
                contentPadding: const EdgeInsets.symmetric(vertical: 4),
              ),
            ),
          ),
        ],
        const SizedBox(height: 10),
        const Divider(height: 1, thickness: 1, color: AppColors.border),
        const SizedBox(height: 10),
        Row(
          children: [
            Expanded(
              child: TextButton.icon(
                onPressed: () =>
                    setState(() => _showTrackTagInput = !_showTrackTagInput),
                style: TextButton.styleFrom(
                  minimumSize: const Size(0, 34),
                  padding: const EdgeInsets.symmetric(horizontal: 10),
                ),
                icon: const Icon(Icons.music_note_outlined, size: 16),
                label: Text(
                  _showTrackTagInput ? 'Tutup tag' : 'Tag Lagu',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: _text(12, AppColors.primary, weight: FontWeight.w600),
                ),
              ),
            ),
            Expanded(
              child: TextButton.icon(
                onPressed: _showComposer,
                style: TextButton.styleFrom(
                  minimumSize: const Size(0, 34),
                  padding: const EdgeInsets.symmetric(horizontal: 10),
                ),
                icon: const Icon(Icons.photo_camera_outlined, size: 16),
                label: Text(
                  'Cerita',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: _text(
                    12,
                    AppColors.homeSecondaryText,
                    weight: FontWeight.w600,
                  ),
                ),
              ),
            ),
            FilledButton(
              key: const ValueKey('community-quick-post-submit'),
              onPressed: _quickPostController.text.trim().isEmpty
                  ? null
                  : _publishQuickPost,
              style: FilledButton.styleFrom(
                minimumSize: const Size(76, 36),
                padding: const EdgeInsets.symmetric(horizontal: 18),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(999),
                ),
              ),
              child: const Text('Kirim'),
            ),
          ],
        ),
      ],
    ),
  );

  List<FriendMatchResult> get _friendMatches {
    final current = UserTasteProfile(
      id: SupabaseService.currentUser?.id ?? 'local-current-session',
      displayName: _currentUserName,
      username: _currentUserHandle,
      preferredGenres: _favoriteGenres,
      followedArtists: _followedArtists,
      savedTrackIds: const [],
    );
    return const TasteRecommendationService().rankFriendSuggestions(
      currentUser: current,
      candidates: _profiles,
    );
  }

  Map<String, double> get _communityTrackWeights {
    final weights = <String, double>{};
    for (final post in _posts) {
      final id = post.trackId ?? post.attachment?.trackId;
      if (id != null && id.trim().isNotEmpty) {
        weights[id] = ((weights[id] ?? 0) + post.likes / 10).clamp(0, 3);
      }
    }
    return weights;
  }

  List<SuggestedTrackResult> get _suggestedTracks => const TasteRecommendationService().rankSuggestedTracks(
    candidates: _catalogTracks,
    followedArtists: _followedArtists,
    preferredGenres: _favoriteGenres,
    savedTrackIds: const [],
    communityInteractionWeights: _communityTrackWeights,
  );

  Widget _buildFriendSuggestions() => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Row(children: [
        Expanded(child: Text('SARAN TEMAN SEFREKUENSI', style: _editorial(18, AppColors.homePrimaryText))),
        Text('EQUALS · JACCARD', style: _text(9, AppColors.primary, weight: FontWeight.w700, letterSpacing: .4)),
      ]),
      const SizedBox(height: 10),
      if (_communityLoading)
        const CatalogLoadingState()
      else if (_friendMatches.isEmpty)
        const CatalogEmptyState(title: 'Belum Ada Rekomendasi Teman')
      else
        SizedBox(
          key: const ValueKey('community-affinity-section'),
          height: 216,
          child: ListView.separated(
            scrollDirection: Axis.horizontal,
            key: const ValueKey('community-affinity-carousel'),
            itemCount: _friendMatches.length,
            separatorBuilder: (_, _) => const SizedBox(width: 10),
            itemBuilder: (context, index) {
              final match = _friendMatches[index];
              final person = DiscoverPerson(profile: match.profile, match: match);
              return _CommunityAffinityCard(
                match: match,
                onFollow: (followed) => _setSuggestedFollow(match.profile.username, followed),
                onOpen: () => _openSuggestedProfile(person),
              );
            },
          ),
        ),
    ],
  );

  Widget _buildTrackSuggestions() {
    final suggestions = _suggestedTracks.take(4).toList(growable: false);
    if (suggestions.isEmpty) return const SizedBox.shrink();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text('PILIHAN MUSIK UNTUKMU', style: _editorial(18, AppColors.homePrimaryText)),
        const SizedBox(height: 5),
        Text('Hybrid: selera musik dan sinyal komunitas', style: _text(11, AppColors.homeSecondaryText)),
        const SizedBox(height: 8),
        for (final suggestion in suggestions) ...[
          CatalogTrackTile(
            title: suggestion.track.title,
            artist: suggestion.track.artistName,
            album: suggestion.track.albumName,
            artworkUrl: suggestion.track.artworkUrl,
            artistImageUrl: suggestion.track.artistImageUrl,
            audioUrl: suggestion.track.audioUrl,
            duration: suggestion.track.duration,
            source: suggestion.reasons.join(' · '),
          ),
        ],
      ],
    );
  }
  Future<void> _setSuggestedFollow(String username, bool followed) async {
    if (!requireAuthPrompt(context)) return;
    if (!mounted) return;
    final handle = username.startsWith('@') ? username : '@$username';
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(
        behavior: SnackBarBehavior.floating,
        backgroundColor: AppColors.homeSurface,
        content: Text(followed ? 'Sekarang mengikuti $handle' : 'Berhenti mengikuti $handle'),
      ));
    await LocalProfileStore().setCommunityPersonFollowed(
      username,
      followed: followed,
    );
  }

  Future<void> _persistSuggestedFollow(String username, bool followed) async {
    if (!requireAuthPrompt(context)) return;
    await LocalProfileStore().setCommunityPersonFollowed(
      username,
      followed: followed,
    );
  }

  void _openSuggestedProfile(DiscoverPerson person) {
    final followed = LocalProfileStore.followedCommunityPeople.value.contains(
      person.username.toLowerCase(),
    );
    final location = Uri(
      path: RouteNames.publicUserProfile,
      queryParameters: {'username': person.username},
    );
    context.push(
      location.toString(),
      extra: {
        'person': person,
        'followed': followed,
        'onFollowChanged': (bool value) =>
            _persistSuggestedFollow(person.username, value),
      },
    );
  }

  Future<void> _toggleSavedMusicPost(CommunityPost post) async {
    if (!requireAuthPrompt(context)) return;
    final record = post.toSavedMusicRecord();
    if (record == null) return;
    final current = await LocalProfileStore().loadSavedCommunityMusicPosts();
    final isSaved = current.any((item) => item['postId'] == post.id);
    final saved = await LocalProfileStore().setCommunityMusicPostSaved(
      record,
      saved: !isSaved,
    );
    if (!mounted) return;
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          behavior: SnackBarBehavior.floating,
          content: Text(saved ? 'Disimpan ke Profil' : 'Dihapus dari Simpanan'),
        ),
      );
  }

  Widget _buildEmptyState() => const CatalogEmptyState(
    title: 'Belum Ada Diskusi Komunitas',
    subtitle: 'Bagikan catatan musik pertama setelah masuk ke akunmu.',
  );

  void _openSearch() {
    setState(() => _searching = true);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) _searchFocusNode.requestFocus();
    });
  }

  void _closeSearch() {
    _searchController.clear();
    _searchFocusNode.unfocus();
    setState(() {
      _searching = false;
      _query = '';
      _searchScope = _CommunitySearchScope.all;
    });
  }

  List<Widget> _feedChildren() {
    final posts = _visiblePosts;
    return [
      _buildCircle(),
      const SizedBox(height: AppSpacing.xl),
      _buildTabs(),
      const SizedBox(height: AppSpacing.md),
      _buildComposer(),
      const SizedBox(height: AppSpacing.md),
      if (_communityLoading)
        const CatalogLoadingState()
      else if (posts.isEmpty) ...[
        _buildEmptyState(),
        _buildFriendSuggestions(),
      ] else
        for (var i = 0; i < posts.length; i++) ...[
          _postCard(posts[i]),
          const SizedBox(height: AppSpacing.md),
          if (i == 0) ...[
            _buildFriendSuggestions(),
            const SizedBox(height: AppSpacing.md),
          ],
        ],
      const SizedBox(height: AppSpacing.md),
      _buildTrackSuggestions(),
    ];
  }

  List<Widget> _searchChildren() {
    final query = _query.trim().toLowerCase();
    final posts = _visiblePosts;
    final profiles = _profiles.where((profile) =>
      profile.displayName.toLowerCase().contains(query) ||
      profile.username.toLowerCase().contains(query),
    ).toList(growable: false);
    final showPosts = _searchScope != _CommunitySearchScope.people;
    final showPeople = _searchScope != _CommunitySearchScope.posts;
    final visiblePostCount = showPosts ? posts.length : 0;
    final visiblePeopleCount = showPeople ? profiles.length : 0;
    return [
      _searchScopeSelector(),
      const SizedBox(height: 16),
      if (query.isEmpty)
        Padding(
          padding: const EdgeInsets.symmetric(vertical: 28, horizontal: 8),
          child: Text('Cari nama, @pengguna, cerita, artis, atau jenis postingan.', style: _text(14, AppColors.homeSecondaryText)),
        )
      else if (visiblePostCount == 0 && visiblePeopleCount == 0)
        _searchEmptyState()
      else ...[
        if (visiblePeopleCount > 0) ...[
          _searchSectionTitle('ORANG', visiblePeopleCount),
          for (final profile in profiles)
            _discoverPersonResult(DiscoverPerson(profile: profile)),
          const SizedBox(height: AppSpacing.lg),
        ],
        if (visiblePostCount > 0) ...[
          _searchSectionTitle('POSTINGAN', visiblePostCount),
          for (final post in posts) ...[
            _postCard(post),
            const SizedBox(height: AppSpacing.md),
          ],
        ],
      ],
    ];
  }
  Widget _searchSectionTitle(String title, int count) => Padding(
    padding: const EdgeInsets.only(bottom: 8),
    child: Row(
      children: [
        Expanded(child: Text(title, style: _editorial(20, AppColors.homePrimaryText))),
        Text('$count hasil', style: _text(11, AppColors.homeSecondaryText)),
      ],
    ),
  );

  Widget _searchScopeSelector() => Wrap(
    spacing: 8,
    children: [
      for (final scope in _CommunitySearchScope.values)
        ChoiceChip(
          label: Text(switch (scope) {
            _CommunitySearchScope.all => 'Semua',
            _CommunitySearchScope.posts => 'Postingan',
            _CommunitySearchScope.people => 'Orang',
          }),
          selected: _searchScope == scope,
          onSelected: (_) => setState(() => _searchScope = scope),
          showCheckmark: false,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(999)),
          side: BorderSide(
            color: _searchScope == scope ? AppColors.red500 : AppColors.border,
          ),
        ),
    ],
  );

  Widget _discoverPersonResult(DiscoverPerson person) => ListTile(
    key: ValueKey('community-person-${person.username}'),
    contentPadding: EdgeInsets.zero,
    leading: _remoteCommunityAvatar(person.avatarUrl, person.name, 44),
    title: Text(person.name, style: _text(14, AppColors.homePrimaryText, weight: FontWeight.w700)),
    subtitle: Text('${person.username}  ·  ${person.genres.join(', ')}', style: _text(11, AppColors.homeSecondaryText)),
    onTap: () => _openSuggestedProfile(person),
  );
  Widget _searchEmptyState() => Padding(
    padding: const EdgeInsets.symmetric(vertical: 36, horizontal: 12),
    child: Column(
      children: [
        const Icon(Icons.graphic_eq_rounded, size: 34, color: AppColors.red500),
        const SizedBox(height: 12),
        Text('Belum ada yang cocok.', style: _editorial(22, AppColors.homePrimaryText)),
        const SizedBox(height: 6),
        Text('Coba nama, artis, genre, atau kata lain.', textAlign: TextAlign.center, style: _text(13, AppColors.homeSecondaryText)),
        TextButton(onPressed: () { _searchController.clear(); setState(() => _query = ''); }, child: const Text('HAPUS PENCARIAN')),
      ],
    ),
  );

  Widget _postCard(CommunityPost post) => _CommunityPostCard(
    key: ValueKey('community-post-${post.id}'),
    post: post,
    liked: _liked.contains(post.id),
    commentCount: post.comments + (_sessionComments[post.id]?.length ?? 0),
    onLike: () => setState(() { if (!_liked.add(post.id)) _liked.remove(post.id); }),
    onComment: () => _showComments(post),
    onShare: () => _share(post),
    onSave: () => _toggleSavedMusicPost(post),
  );

  Widget _inlineSearch() => Padding(
    padding: const EdgeInsets.fromLTRB(20, 0, 12, 10),
    child: Row(
      children: [
        Expanded(
          child: AppSearchField(
            inputKey: const ValueKey('community-search-field'),
            controller: _searchController,
            focusNode: _searchFocusNode,
            autofocus: true,
            hintText: 'Nama, @pengguna, artis, atau postingan',
            onChanged: (value) => setState(() => _query = value),
            onClear: () { _searchController.clear(); setState(() => _query = ''); },
            clearTooltip: 'Hapus pencarian komunitas',
          ),
        ),
        IconButton(tooltip: 'Tutup pencarian', onPressed: _closeSearch, icon: const Icon(Icons.close_rounded)),
      ],
    ),
  );

  Future<void> _openStory(CommunityStory story) async {
    final idx = _stories.indexWhere((s) => s.id == story.id);
    await Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => StoryViewerScreen(
          stories: _stories,
          initialIndex: idx,
          onViewed: (id) {
            if (mounted) {
              setState(() {
                _stories = _stories
                    .map((s) => s.id == id ? s.copyWith(isViewed: true) : s)
                    .toList();
              });
            }
          },
        ),
      ),
    );
  }

  Future<void> _showComposer() async {
    if (!requireAuthPrompt(context)) return;
    final story = await showModalBottomSheet<CommunityStory>(
      context: context,
      useRootNavigator: true,
      isScrollControlled: true,
      backgroundColor: AppColors.homeSurface,
      builder: (_) => const CreateStorySheet(),
    );
    if (story != null && mounted) {
      setState(() => _stories.insert(0, story));
      LocalProfileStore.notifyChanged();
    }
  }

  void _showComments(CommunityPost post) => showModalBottomSheet<void>(
    context: context,
    backgroundColor: AppColors.homeSurface,
    showDragHandle: true,
    isScrollControlled: true,
    builder: (context) => SafeArea(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(20, 8, 20, 28),
        child: _CommunityCommentsSheet(
          caption: post.caption,
          comments: _sessionComments[post.id] ?? const [],
          onSubmit: (comment) async {
            if (!requireAuthPrompt(context)) return null;
            final author = await IndieCommunityService.instance.fetchCurrentReplyAuthor();
            if (author == null || !mounted) return null;
            final reply = _CommunityReply(
              userId: author['user_id']!,
              displayName: author['display_name']!,
              username: author['username']!,
              avatarUrl: author['avatar_url']!,
              avatarBytes: _currentUserAvatarBytes,
              timestamp: DateTime.now(),
              text: comment,
            );
            setState(() => (_sessionComments[post.id] ??= []).add(reply));
            return reply;
          },
        ),
      ),
    ),
  );

  Future<void> _share(CommunityPost post) async {
    await showDialog<void>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        backgroundColor: AppColors.homeSurface,
        title: Text(
          'BAGIKAN CAPTION',
          style: _editorial(20, AppColors.homePrimaryText),
        ),
        content: SelectableText(
          post.caption,
          style: _text(13, AppColors.homePrimaryText),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext),
            child: const Text('TUTUP'),
          ),
          TextButton(
            onPressed: () async {
              try {
                await Clipboard.setData(ClipboardData(text: post.caption));
                if (!mounted || !dialogContext.mounted) return;
                Navigator.pop(dialogContext);
                ScaffoldMessenger.of(context)
                  ..hideCurrentSnackBar()
                  ..showSnackBar(
                    SnackBar(
                      behavior: SnackBarBehavior.floating,
                      backgroundColor: AppColors.homeSurface,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(16),
                      ),
                      content: const Text('Caption disalin untuk dibagikan.'),
                    ),
                  );
              } catch (_) {
                if (dialogContext.mounted) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(
                      content: Text(
                        'Caption tidak dapat disalin pada perangkat ini.',
                      ),
                    ),
                  );
                }
              }
            },
            child: const Text('SALIN TEKS'),
          ),
        ],
      ),
    );
  }
}

class _CommunityCommentsSheet extends StatefulWidget {
  const _CommunityCommentsSheet({
    required this.caption,
    required this.comments,
    required this.onSubmit,
  });
  final String caption;
  final List<_CommunityReply> comments;
  final Future<_CommunityReply?> Function(String) onSubmit;

  @override
  State<_CommunityCommentsSheet> createState() =>
      _CommunityCommentsSheetState();
}

class _CommunityCommentsSheetState extends State<_CommunityCommentsSheet> {
  late final _controller = TextEditingController();
  late final List<_CommunityReply> _comments = List.of(widget.comments);

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    final value = _controller.text.trim();
    if (value.isEmpty) return;
    final reply = await widget.onSubmit(value);
    if (reply == null || !mounted) return;
    setState(() => _comments.add(reply));
    _controller.clear();
  }

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.fromLTRB(20, 8, 20, 24),
    child: Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text('DISKUSI', style: _editorial(20, AppColors.homePrimaryText)),
        const SizedBox(height: 8),
        Text(widget.caption, style: _text(13, AppColors.homeSecondaryText)),
        const SizedBox(height: 10),
        if (_comments.isEmpty)
          Text(
            'Belum ada balasan di sesi ini.',
            style: _text(12, AppColors.homeSecondaryText),
          )
        else
          for (final comment in _comments)
            Padding(
              padding: const EdgeInsets.only(bottom: 10),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  CommunityReplyAvatar(
                    userId: comment.userId,
                    displayName: comment.displayName,
                    avatarUrl: comment.avatarUrl,
                    avatarBytes: comment.avatarBytes,
                  ),
                  const SizedBox(width: 9),
                  Expanded(child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(children: [
                        Flexible(child: Text(comment.displayName, maxLines: 1, overflow: TextOverflow.ellipsis, style: _text(12, AppColors.homePrimaryText, weight: FontWeight.w700))),
                        const SizedBox(width: 6),
                        Flexible(child: Text(comment.username, maxLines: 1, overflow: TextOverflow.ellipsis, style: _text(10, AppColors.homeSecondaryText))),
                        const SizedBox(width: 6),
                        Text('${comment.timestamp.hour.toString().padLeft(2, '0')}:${comment.timestamp.minute.toString().padLeft(2, '0')}', style: _text(9, AppColors.homeSecondaryText)),
                      ]),
                      const SizedBox(height: 3),
                      Text(comment.text, style: _text(13, AppColors.homePrimaryText)),
                    ],
                  )),
                ],
              ),
            ),
        const SizedBox(height: 10),
        Row(
          children: [
            Expanded(
              child: TextField(
                key: const ValueKey('community-comment-field'),
                controller: _controller,
                maxLength: 240,
                decoration: const InputDecoration(
                  hintText: 'Tulis balasan di sesi ini',
                ),
              ),
            ),
            IconButton(
              key: const ValueKey('community-comment-send'),
              tooltip: 'Kirim balasan',
              onPressed: _submit,
              icon: const Icon(Icons.send_rounded, color: AppColors.homeAccent),
            ),
          ],
        ),
        Text(
          'Balasan hanya tersimpan selama layar ini terbuka.',
          style: _text(10, AppColors.homeSecondaryText),
        ),
      ],
    ),
  );
}

class _CommunityReply {
  const _CommunityReply({
    required this.userId,
    required this.displayName,
    required this.username,
    required this.avatarUrl,
    required this.avatarBytes,
    required this.timestamp,
    required this.text,
  });

  final String userId;
  final String displayName;
  final String username;
  final String avatarUrl;
  final Uint8List? avatarBytes;
  final DateTime timestamp;
  final String text;
}

class CreateStorySheet extends StatefulWidget {
  const CreateStorySheet({super.key});
  @override
  State<CreateStorySheet> createState() => _CreateStorySheetState();
}

class _CreateStorySheetState extends State<CreateStorySheet> {
  final _title = TextEditingController(),
      _artist = TextEditingController(),
      _caption = TextEditingController();
  Uint8List? _imageBytes;
  Future<void> _pick(ImageSource source) async {
    try {
      if (source == ImageSource.camera && !kIsWeb) {
        final status = await Permission.camera.request();
        if (status.isPermanentlyDenied) {
          if (mounted) {
            _message(
              'Izin kamera ditolak. Buka pengaturan aplikasi untuk mengaktifkannya.',
              settings: true,
            );
          }
          return;
        }
        if (!status.isGranted) {
          if (mounted) _message('Izin kamera diperlukan untuk mengambil foto.');
          return;
        }
      }
      final file = await ImagePicker().pickImage(
        source: kIsWeb && source == ImageSource.camera
            ? ImageSource.gallery
            : source,
      );
      if (file != null && mounted) {
        final bytes = await file.readAsBytes();
        if (mounted) {
          setState(() {
            _imageBytes = bytes;
          });
        }
      }
    } catch (_) {
      if (mounted) {
        _message('Kamera tidak tersedia. Silakan pilih foto dari galeri.');
      }
    }
  }

  void _message(String text, {bool settings = false}) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(text),
        action: settings
            ? SnackBarAction(label: 'PENGATURAN', onPressed: openAppSettings)
            : null,
      ),
    );
  }

  @override
  void dispose() {
    _title.dispose();
    _artist.dispose();
    _caption.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Padding(
    padding: EdgeInsets.fromLTRB(
      20,
      20,
      20,
      MediaQuery.viewInsetsOf(context).bottom + 24,
    ),
    child: SingleChildScrollView(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            'Bagikan ke Lingkaranmu',
            style: Theme.of(context).textTheme.titleLarge,
          ),
          const SizedBox(height: 12),
          OutlinedButton.icon(
            onPressed: () => _pick(ImageSource.camera),
            icon: const Icon(Icons.camera_alt_outlined),
            label: const Text('Ambil Foto dengan Kamera'),
          ),
          OutlinedButton.icon(
            onPressed: () => _pick(ImageSource.gallery),
            icon: const Icon(Icons.photo_library_outlined),
            label: const Text('Pilih dari Galeri'),
          ),
          if (_imageBytes != null)
            Padding(
              padding: const EdgeInsets.only(bottom: 12),
              child: ClipRRect(
                borderRadius: BorderRadius.circular(12),
                child: SizedBox(
                  height: 150,
                  child: Image.memory(_imageBytes!, fit: BoxFit.cover),
                ),
              ),
            ),
          TextField(
            controller: _title,
            decoration: const InputDecoration(labelText: 'Judul Lagu'),
          ),
          TextField(
            controller: _artist,
            decoration: const InputDecoration(labelText: 'Nama Artis'),
          ),
          TextField(
            controller: _caption,
            maxLength: 120,
            decoration: const InputDecoration(labelText: 'Caption singkat'),
          ),
          const SizedBox(height: 10),
          FilledButton(
            onPressed: () {
              if (_title.text.trim().isEmpty || _artist.text.trim().isEmpty) {
                _message('Isi judul lagu dan nama artis dulu.');
                return;
              }
              Navigator.pop(
                context,
                CommunityStory(
                  id: 'story-${DateTime.now().microsecondsSinceEpoch}',
                  ownerId: 'current-user',
                  userName: 'Kamu',
                  avatar: null,
                  timestamp: 'Baru saja',
                  imageUrl: null,
                  trackTitle: _title.text.trim(),
                  artistName: _artist.text.trim(),
                  caption: _caption.text.trim(),
                  isViewed: false,
                  imageBytes: _imageBytes,
                ),
              );
            },
            child: const Text('Bagikan ke Lingkaranmu'),
          ),
        ],
      ),
    ),
  );
}

class _CircleItem extends StatelessWidget {
  const _CircleItem({
    required this.label,
    required this.onTap,
    this.avatar,
    this.create = false,
    this.viewed = false,
  });
  final String label;
  final String? avatar;
  final bool create;
  final bool viewed;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => SizedBox(
    width: 64,
    height: 66,
    child: InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(12),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          if (create)
            Container(
              width: 42,
              height: 42,
              decoration: BoxDecoration(
                color: AppColors.homeSurface,
                borderRadius: BorderRadius.circular(15),
                border: Border.all(color: AppColors.homeBorder),
              ),
              child: const Icon(
                Icons.add,
                color: AppColors.homeAccent,
                size: 22,
              ),
            )
          else
            Container(
              padding: const EdgeInsets.all(2),
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                border: Border.all(
                  color: viewed ? AppColors.homeBorder : AppColors.homeAccent,
                  width: 2,
                ),
              ),
              child: _remoteCommunityAvatar(avatar, label, 38),
            ),
          Text(
            label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: _text(10, AppColors.homeSecondaryText),
          ),
        ],
      ),
    ),
  );
}

class _FeedTabButton extends StatelessWidget {
  const _FeedTabButton({
    super.key,
    required this.label,
    required this.selected,
    required this.onTap,
  });
  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => Semantics(
    button: true,
    selected: selected,
    child: Material(
      color: selected ? AppColors.subtle : AppColors.surface,
      borderRadius: BorderRadius.circular(AppRadii.medium),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(AppRadii.medium),
        child: SizedBox(
          height: 48,
          child: Center(
            child: Text(
              label,
              style: _text(
                14,
                selected ? AppColors.primaryText : AppColors.secondaryText,
                weight: selected ? FontWeight.w700 : FontWeight.w500,
              ),
            ),
          ),
        ),
      ),
    ),
  );
}

class _CommunityPostCard extends StatefulWidget {
  const _CommunityPostCard({
    super.key,
    required this.post,
    required this.liked,
    required this.commentCount,
    required this.onLike,
    required this.onComment,
    required this.onShare,
    required this.onSave,
  });
  final CommunityPost post;
  final bool liked;
  final int commentCount;
  final VoidCallback onLike;
  final VoidCallback onComment;
  final VoidCallback onShare;
  final Future<void> Function() onSave;

  @override
  State<_CommunityPostCard> createState() => _CommunityPostCardState();
}

class _CommunityPostCardState extends State<_CommunityPostCard> {
  bool _previewing = false;

  @override
  Widget build(BuildContext context) {
    final post = widget.post;
    return AppSurfaceCard(
    padding: EdgeInsets.zero,
    radius: AppRadii.extraLarge,
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 14, 14, 12),
          child: Row(
            children: [
              _remoteCommunityAvatar(post.avatarAsset, post.author, 42),
              const SizedBox(width: AppSpacing.sm),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      post.author,
                      style: _text(
                        14,
                        AppColors.homePrimaryText,
                        weight: FontWeight.w700,
                      ),
                    ),
                    Text(
                      post.timestamp,
                      style: _text(12, AppColors.homeSecondaryText),
                    ),
                  ],
                ),
              ),
              Flexible(
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 6,
                  ),
                  decoration: BoxDecoration(
                    color: AppColors.subtle,
                    borderRadius: BorderRadius.circular(AppRadii.full),
                  ),
                  child: Text(
                    post.category,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: _text(
                      9,
                      AppColors.primaryText,
                      weight: FontWeight.w700,
                      letterSpacing: .5,
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
        if (post.attachment != null)
          _CommunityVinylCard(
            postId: post.id,
            attachment: post.attachment!,
            spinning: _previewing,
            onToggle: () => setState(() => _previewing = !_previewing),
            onToggleSave: widget.onSave,
          )
        else if (post.mediaAsset != null)
          ClipRRect(
            child: AspectRatio(
              aspectRatio: switch (post.kind) {
                CommunityPostKind.album => 1.65,
                CommunityPostKind.concert => 1.78,
                CommunityPostKind.collection => 2.35,
                CommunityPostKind.thought => 2.0,
              },
              child: Stack(
                fit: StackFit.expand,
                children: [
                  Image.network(post.mediaAsset!, fit: BoxFit.cover,
                    errorBuilder: (_, _, _) => const ColoredBox(color: Color(0xFFF1EEE8)),
                  ),
                  if (post.mediaTitle != null)
                    Align(
                      alignment: Alignment.bottomLeft,
                      child: Container(
                        width: double.infinity,
                        padding: const EdgeInsets.fromLTRB(12, 25, 12, 10),
                        decoration: const BoxDecoration(
                          gradient: LinearGradient(
                            begin: Alignment.topCenter,
                            end: Alignment.bottomCenter,
                            colors: [Colors.transparent, Color(0xD1000000)],
                          ),
                        ),
                        child: Text(
                          post.mediaTitle!,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: _editorial(19, const Color(0xFFFFFAF6)),
                        ),
                      ),
                    ),
                ],
              ),
            ),
          ),
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 14, 16, 4),
          child: Text(
            post.caption,
            style: _text(14, AppColors.homePrimaryText).copyWith(height: 1.5),
          ),
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(8, 0, 8, 8),
          child: Row(
            children: [
              TextButton.icon(
                key: ValueKey('community-like-${post.id}'),
                onPressed: widget.onLike,
                icon: Icon(
                  widget.liked ? Icons.favorite : Icons.favorite_border,
                  size: 18,
                  color: widget.liked
                      ? AppColors.primary
                      : AppColors.homeSecondaryText,
                ),
                label: Text(
                  '${post.likes + (widget.liked ? 1 : 0)}',
                  style: _text(
                    11,
                    widget.liked
                        ? AppColors.homePrimaryText
                        : AppColors.homeSecondaryText,
                  ),
                ),
              ),
              TextButton.icon(
                key: ValueKey('community-comment-${post.id}'),
                onPressed: widget.onComment,
                icon: const Icon(Icons.chat_bubble_outline, size: 17),
                label: Text('${widget.commentCount}'),
              ),
              const Spacer(),
              IconButton(
                key: ValueKey('community-share-${post.id}'),
                tooltip: 'Salin untuk dibagikan',
                onPressed: widget.onShare,
                icon: const Icon(Icons.ios_share_outlined, size: 18),
              ),
            ],
          ),
        ),
      ],
    ),
    );
  }
}

class _CommunityVinylCard extends StatelessWidget {
  const _CommunityVinylCard({
    required this.postId,
    required this.attachment,
    required this.spinning,
    required this.onToggle,
    required this.onToggleSave,
  });

  final String postId;
  final CommunityPostAttachment attachment;
  final bool spinning;
  final VoidCallback onToggle;
  final Future<void> Function() onToggleSave;

  @override
  Widget build(BuildContext context) {
    final meta = attachment.meta.split('•').map((part) => part.trim()).toList();
    final category = meta.length > 1 ? meta.last : '';
    final detail = meta.isNotEmpty ? meta.first : attachment.meta;
    final badge = '$category • $detail';

    return Container(
    key: ValueKey('community-vinyl-card-$postId'),
    decoration: BoxDecoration(
      color: AppColors.homeSurface,
      borderRadius: BorderRadius.circular(22),
      border: Border.all(color: AppColors.homeBorder),
    ),
    child: ClipRRect(
      borderRadius: BorderRadius.circular(22),
      child: AspectRatio(
        aspectRatio: 1.08,
        child: Stack(
          fit: StackFit.expand,
          children: [
            if (attachment.coverAsset?.trim().isNotEmpty == true)
              Image.network(attachment.coverAsset!, fit: BoxFit.cover,
                errorBuilder: (_, _, _) => _CommunityCoverFallback(title: attachment.title),
              )
            else
              _CommunityCoverFallback(title: attachment.title),
            const DecoratedBox(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  stops: [0, .46, .7, 1],
                  colors: [
                    Colors.transparent,
                    Colors.transparent,
                    Color(0xE617171D),
                    Color(0xE617171D),
                  ],
                ),
              ),
            ),
            Column(
              children: [
                Expanded(
                  flex: 7,
                  child: Row(
                    children: [
                      Expanded(
                        flex: 7,
                        child: ClipRRect(
                          borderRadius: const BorderRadius.only(
                            topLeft: Radius.circular(22),
                          ),
                          child: attachment.coverAsset?.trim().isNotEmpty == true
                              ? Image.network(attachment.coverAsset!, fit: BoxFit.cover, width: double.infinity, height: double.infinity, errorBuilder: (_, _, _) => _CommunityCoverFallback(title: attachment.title))
                              : _CommunityCoverFallback(title: attachment.title),
                        ),
                      ),
                      Expanded(
                        flex: 4,
                        child: ColoredBox(
                          color: AppColors.ink950,
                          child: Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              SpinningVinylLoader(
                                key: ValueKey('community-vinyl-loader-$postId'),
                                size: 88,
                                isSpinning: spinning,
                              ),
                              const SizedBox(height: 3),
                              ValueListenableBuilder<List<Map<String, dynamic>>>(
                                valueListenable:
                                    LocalProfileStore.savedCommunityMusicPosts,
                                builder: (context, savedPosts, _) {
                                  final saved = savedPosts.any(
                                    (item) => item['postId'] == postId,
                                  );
                                  return IconButton(
                                    key: ValueKey(
                                      'community-save-post-$postId',
                                    ),
                                    tooltip: saved
                                        ? 'Hapus dari Profil'
                                        : 'Simpan ke Profil',
                                    onPressed: onToggleSave,
                                    visualDensity: VisualDensity.compact,
                                    style: IconButton.styleFrom(
                                      minimumSize: const Size(44, 40),
                                      foregroundColor: saved
                                          ? AppColors.crimson
                                          : AppColors.homeSurface,
                                      backgroundColor: saved
                                          ? AppColors.subtle
                                          : const Color(0x3317171D),
                                    ),
                                    icon: Icon(
                                      saved
                                          ? Icons.bookmark_rounded
                                          : Icons.bookmark_border_rounded,
                                      size: 22,
                                    ),
                                  );
                                },
                              ),
                            ],
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                Expanded(
                  flex: 4,
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(12, 7, 12, 8),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          attachment.title,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: _editorial(21, AppColors.homeSurface),
                        ),
                        Text(
                          attachment.subtitle,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: _text(12, AppColors.homeBorder),
                        ),
                        const Spacer(),
                        Row(
                          children: [
                            Flexible(
                              child: Container(
                                constraints: const BoxConstraints(
                                  maxWidth: 132,
                                ),
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 9,
                                  vertical: 7,
                                ),
                                decoration: BoxDecoration(
                                  color: AppColors.red800,
                                  borderRadius: BorderRadius.circular(30),
                                ),
                                child: Text(
                                  badge,
                                  key: ValueKey(
                                    'community-vinyl-meta-$postId',
                                  ),
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: _text(
                                    9,
                                    AppColors.homeSurface,
                                    weight: FontWeight.w700,
                                  ),
                                ),
                              ),
                            ),
                            const SizedBox(width: 8),
                            Expanded(
                              child: _FrequencyVisualizer(
                                key: ValueKey('community-frequency-$postId'),
                                postId: postId,
                                isActive: spinning,
                              ),
                            ),
                            const SizedBox(width: 8),
                            FilledButton.icon(
                              key: ValueKey(
                                'community-vinyl-preview-$postId',
                              ),
                              onPressed: onToggle,
                              icon: Icon(
                                spinning
                                    ? Icons.pause_rounded
                                    : Icons.play_arrow_rounded,
                                size: 18,
                              ),
                              label: Text(
                                spinning ? 'JEDA' : 'PREVIEW',
                                style: _text(
                                  9,
                                  AppColors.homeSurface,
                                  weight: FontWeight.w700,
                                ),
                              ),
                              style: FilledButton.styleFrom(
                                backgroundColor: AppColors.crimson,
                                foregroundColor: AppColors.homeSurface,
                                minimumSize: const Size(0, 44),
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 9,
                                ),
                                shape: const StadiumBorder(),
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
          ],
        ),
      ),
    ),
  );
  }
}

class _FrequencyVisualizer extends StatefulWidget {
  const _FrequencyVisualizer({
    super.key,
    required this.postId,
    required this.isActive,
  });

  final String postId;
  final bool isActive;

  @override
  State<_FrequencyVisualizer> createState() => _FrequencyVisualizerState();
}

class _FrequencyVisualizerState extends State<_FrequencyVisualizer>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 900),
  );

  @override
  void initState() {
    super.initState();
    if (widget.isActive) _controller.repeat();
  }

  @override
  void didUpdateWidget(covariant _FrequencyVisualizer oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.isActive == oldWidget.isActive) return;
    if (widget.isActive) {
      _controller.repeat();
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
  Widget build(BuildContext context) => Semantics(
    key: ValueKey('community-frequency-visualizer-${widget.postId}'),
    label: widget.isActive ? 'Visualizer frekuensi aktif' : 'Visualizer diam',
    child: SizedBox(
      height: 36,
      child: AnimatedBuilder(
        animation: _controller,
        builder: (context, child) => CustomPaint(
          painter: _FrequencyPainter(
            progress: _controller.value,
            isActive: widget.isActive,
          ),
          child: const SizedBox.expand(),
        ),
      ),
    ),
  );
}

class _FrequencyPainter extends CustomPainter {
  const _FrequencyPainter({required this.progress, required this.isActive});

  final double progress;
  final bool isActive;

  @override
  void paint(Canvas canvas, Size size) {
    const gap = 2.0;
    final count = math.max(5, (size.width / 4).floor()).toInt();
    final barWidth = (size.width - gap * (count - 1)) / count;
    for (var index = 0; index < count; index++) {
      final phase = progress * math.pi * 2 + index * .72;
      final motion = isActive
          ? (math.sin(phase) + 1) / 2
          : .16 + (index % 3) * .04;
      final height = 4 + motion * (size.height - 5);
      final rect = RRect.fromRectAndRadius(
        Rect.fromLTWH(
          index.toDouble() * (barWidth + gap),
          (size.height - height) / 2,
          barWidth,
          height,
        ),
        const Radius.circular(2),
      );
      final color = index % 4 == 0 ? AppColors.crimson : AppColors.homeSurface;
      canvas.drawRRect(rect, Paint()..color = color.withValues(alpha: .92));
    }
  }

  @override
  bool shouldRepaint(covariant _FrequencyPainter oldDelegate) =>
      progress != oldDelegate.progress || isActive != oldDelegate.isActive;
}

class _CommunityAffinityCard extends StatelessWidget {
  const _CommunityAffinityCard({
    required this.match,
    required this.onFollow,
    required this.onOpen,
  });

  final FriendMatchResult match;
  final Future<void> Function(bool followed) onFollow;
  final VoidCallback onOpen;

  @override
  Widget build(BuildContext context) => SizedBox(
    width: 244,
    child: Container(
      key: ValueKey('community-affinity-card-${match.profile.username}'),
      decoration: BoxDecoration(
        color: AppColors.homeSurface,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: AppColors.homeBorder),
      ),
      child: Column(
        children: [
          Expanded(
            child: InkWell(
              key: ValueKey('community-suggestion-profile-${match.profile.username}'),
              onTap: onOpen,
              borderRadius: const BorderRadius.vertical(
                top: Radius.circular(20),
              ),
              child: Padding(
                padding: const EdgeInsets.fromLTRB(12, 12, 12, 7),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        _remoteCommunityAvatar(match.profile.avatarUrl, match.profile.displayName, 38),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                match.profile.displayName,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: _text(
                                  13,
                                  AppColors.homePrimaryText,
                                  weight: FontWeight.w700,
                                ),
                              ),
                              Text(
                                match.profile.username,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: _text(10, AppColors.homeSecondaryText),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 7),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 8,
                        vertical: 4,
                      ),
                      decoration: BoxDecoration(
                        color: AppColors.subtle,
                        borderRadius: BorderRadius.circular(999),
                      ),
                      child: Text(
                        '${match.matchPercentage}% KECOCOKAN',
                        key: ValueKey(
                          'community-affinity-score-${match.profile.username}',
                        ),
                        style: _text(
                          9,
                          AppColors.crimson,
                          weight: FontWeight.w700,
                        ),
                      ),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      match.explanation,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: _text(
                        10,
                        AppColors.homeSecondaryText,
                        weight: FontWeight.w600,
                      ),
                    ),
                    const Spacer(),
                    SharedTasteBadges(
                      labels: _tags,
                      horizontalScroll: true,
                    ),
                  ],
                ),
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(12, 0, 12, 10),
            child: ValueListenableBuilder<List<String>>(
              valueListenable: LocalProfileStore.followedCommunityPeople,
              builder: (context, followedPeople, _) {
                final isFollowed = followedPeople.contains(
                  match.profile.username.toLowerCase(),
                );
                return SizedBox(
                  width: double.infinity,
                  height: 36,
                  child: isFollowed
                      ? OutlinedButton(
                          key: ValueKey(
                            'community-suggestion-follow-${match.profile.username}',
                          ),
                          onPressed: () => onFollow(false),
                          style: OutlinedButton.styleFrom(
                            foregroundColor: AppColors.homePrimaryText,
                            side: const BorderSide(color: AppColors.homeBorder),
                            padding: EdgeInsets.zero,
                            shape: const StadiumBorder(),
                          ),
                          child: const Text('Mengikuti'),
                        )
                      : FilledButton(
                          key: ValueKey(
                            'community-suggestion-follow-${match.profile.username}',
                          ),
                          onPressed: () => onFollow(true),
                          style: FilledButton.styleFrom(
                            backgroundColor: AppColors.crimson,
                            foregroundColor: AppColors.homeSurface,
                            padding: EdgeInsets.zero,
                            shape: const StadiumBorder(),
                          ),
                          child: const Text('Ikuti'),
                        ),
                );
              },
            ),
          ),
        ],
      ),
    ),
  );

  List<String> get _tags {
    return match.sharedTasteBadges;
  }
}

Widget _remoteCommunityAvatar(String? url, String name, double size) =>
    ProfileAvatar(size: size, displayName: name, avatarUrl: url);

class _CommunityCoverFallback extends StatelessWidget {
  const _CommunityCoverFallback({required this.title});
  final String title;
  @override
  Widget build(BuildContext context) => ColoredBox(
    color: const Color(0xFFF1EEE8),
    child: Center(child: Column(mainAxisSize: MainAxisSize.min, children: [
      const Icon(Icons.album_outlined, color: Color(0xFF8B8580), size: 30),
      const SizedBox(height: 5),
      Padding(padding: const EdgeInsets.symmetric(horizontal: 12), child: Text(title, textAlign: TextAlign.center, maxLines: 2, overflow: TextOverflow.ellipsis, style: const TextStyle(color: Color(0xFF181615), fontWeight: FontWeight.w700))),
    ])),
  );
}

TextStyle _text(
  double size,
  Color color, {
  FontWeight weight = FontWeight.w400,
  double letterSpacing = 0,
}) => GoogleFonts.spaceGrotesk(
  fontSize: size,
  letterSpacing: letterSpacing,
  fontWeight: weight,
  color: color,
);

TextStyle _editorial(double size, Color color) => GoogleFonts.oswald(
  fontSize: size,
  fontWeight: FontWeight.w600,
  color: color,
  height: 1.1,
);
