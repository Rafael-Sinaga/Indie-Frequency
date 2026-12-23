import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter/foundation.dart';
import 'package:go_router/go_router.dart';
import 'package:image_picker/image_picker.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:google_fonts/google_fonts.dart';

import '../../app/router/router_names.dart';
import '../../app/motion/app_motion.dart';
import '../../app/theme/app_colors.dart';
import '../../app/theme/app_decorations.dart';
import '../../app/theme/app_radii.dart';
import '../../app/theme/app_spacing.dart';
import '../../core/auth/auth_gate.dart';
import '../../core/services/indie_community_service.dart';
import '../../core/services/in_app_audio_player_service.dart';
import '../../core/services/indie_story_service.dart';
import '../../core/services/indie_catalog_api_service.dart';
import '../../core/services/taste_recommendation_service.dart';
import '../../core/supabase/supabase_service.dart';
import '../../shared/widgets/app_components.dart';
import '../../shared/widgets/app_feedback_popup.dart';
import '../../shared/widgets/app_search_field.dart';
import '../../shared/widgets/editorial_refresh_wrapper.dart';
import '../../shared/widgets/catalog_empty_state.dart';
import '../../shared/widgets/catalog_music_widgets.dart';
import '../../shared/widgets/profile_avatar.dart';
import '../../shared/widgets/vinyl_music_card.dart';
import '../profile/data/local_profile_store.dart';
import 'data/community_feed_data.dart';
import '../discover/data/discover_people_data.dart';
import '../discover/widgets/shared_taste_badges.dart';
import 'story_viewer_screen.dart';
import 'widgets/community_reply_avatar.dart';
import 'widgets/community_stories_bar.dart';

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
  bool _showTrackTagInput = false;
  IndieCatalogTrack? _quickTrack;
  final Set<String> _liked = {};
  final Map<String, List<_CommunityReply>> _sessionComments = {};
  String _query = '';
  bool _searching = false;
  _CommunitySearchScope _searchScope = _CommunitySearchScope.all;
  String _currentUserName = 'Kamu';
  String _currentUserId = 'guest-session';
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
      IndieStoryService.instance.fetchActiveStories(
        viewerId: SupabaseService.currentUser?.id,
      ),
    ]);
    if (!mounted) return;
    final currentId = SupabaseService.currentUser?.id;
    setState(() {
      _posts = values[0] as List<CommunityPost>;
      _profiles = (values[1] as List<UserTasteProfile>)
          .where((profile) => profile.id != currentId)
          .toList(growable: false);
      _stories = values[2] as List<CommunityStory>;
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
    final remoteProfile =
        avatarBytes == null && (avatarUrl?.trim().isNotEmpty != true)
        ? await SupabaseService.fetchProfile().catchError((_) => null)
        : null;
    final resolvedAvatarUrl = avatarUrl?.trim().isNotEmpty == true
        ? avatarUrl
        : SupabaseService.normalizeAvatarUrl(remoteProfile?['avatar_url']);
    final followedArtists = await LocalProfileStore().loadFollowedArtistNames();
    await LocalProfileStore().loadSavedCommunityMusicPosts();
    await LocalProfileStore().loadFollowedCommunityPeople();
    final userId = SupabaseService.currentUser?.id;
    if (userId != null) {
      final followedIds = await IndieCommunityService.instance
          .fetchFollowingUserIds(userId);
      final profiles = await IndieCommunityService.instance.fetchProfiles();
      final followedNames = profiles
          .where((item) => followedIds.contains(item.id))
          .map((item) => item.username.toLowerCase())
          .toList(growable: false);
      LocalProfileStore.followedCommunityPeople.value = List.unmodifiable(
        followedNames,
      );
    }
    if (!mounted) return;
    setState(() {
      _currentUserId = SupabaseService.currentUser?.id ?? 'guest-session';
      _currentUserName = (profile['name'] as String?)?.trim().isNotEmpty == true
          ? (profile['name'] as String).trim()
          : 'Kamu';
      _currentUserHandle =
          (profile['username'] as String?)?.trim().isNotEmpty == true
          ? (profile['username'] as String).trim()
          : '@listener';
      _favoriteGenres =
          (profile['genres'] as List?)?.whereType<String>().toList(
            growable: false,
          ) ??
          const [];
      _followedArtists = followedArtists;
      _currentUserAvatarBytes = avatarBytes;
      _currentUserAvatarUrl =
          resolvedAvatarUrl ?? profile['avatarUrl'] as String?;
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
    final matchesTab =
        _query.trim().isNotEmpty || _tab == _FeedTab.forYou || post.isFollowed;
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

  List<CommunityStory> get _visibleStories {
    final followedPeople = LocalProfileStore.followedCommunityPeople.value
        .toSet();
    final followedArtists = _followedArtists
        .map((name) => name.trim().toLowerCase())
        .toSet();
    return _stories
        .where(
          (story) =>
              story.ownerId == _currentUserId ||
              (story.authorRole == 'artist' &&
                  followedArtists.contains(
                    story.userName.trim().toLowerCase(),
                  )) ||
              followedPeople.contains(story.ownerId),
        )
        .toList(growable: false);
  }

  @override
  void dispose() {
    _searchController.dispose();
    _searchFocusNode.dispose();
    _quickPostController.dispose();
    super.dispose();
  }

  Future<void> _publishQuickPost() async {
    if (!requireAuthPrompt(context)) return;
    final text = _quickPostController.text.trim();
    if (text.isEmpty) return;
    final published = await IndieCommunityService.instance.createPost(
      text,
      track: _quickTrack,
    );
    if (!mounted) return;
    if (!published) {
      AppFeedbackPopup.error(
        context,
        title: 'Gagal Mengirim',
        message:
            'Postingan belum dapat dikirim. Periksa koneksi atau akses akun.',
      );
      return;
    }
    setState(() {
      final track = _quickTrack;
      final now = DateTime.now();
      _posts = [
        CommunityPost(
          id: 'session-post-${now.microsecondsSinceEpoch}',
          kind: CommunityPostKind.thought,
          author: _currentUserName,
          authorHandle: _currentUserHandle,
          timestamp: 'Baru saja',
          caption: text,
          isFollowed: false,
          likes: 0,
          comments: 0,
          trackId: track?.id,
          audioUrl: track?.audioUrl,
          attachment: track == null
              ? null
              : CommunityPostAttachment(
                  kind: CommunityAttachmentKind.musicTrack,
                  title: track.title,
                  subtitle: track.artistName,
                  meta: track.albumName,
                  coverAsset: track.artworkUrl,
                  trackId: track.id,
                  audioUrl: track.audioUrl,
                ),
        ),
        ..._posts,
      ];
      _quickPostController.clear();
      _quickTrack = null;
      _showTrackTagInput = false;
    });
    FocusScope.of(context).unfocus();
  }

  Future<void> _selectQuickTrack() async {
    if (!requireAuthPrompt(context)) return;
    final selected = await showDialog<IndieCatalogTrack>(
      context: context,
      builder: (dialogContext) => CommunityTrackPicker(tracks: _catalogTracks),
    );
    if (mounted && selected != null) setState(() => _quickTrack = selected);
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    backgroundColor: AppColors.homeBackground,
    body: DecoratedBox(
      decoration: const BoxDecoration(gradient: AppDecorations.warmCanvas),
      child: SafeArea(
        bottom: false,
        child: Column(
          children: [
            _buildHeader(),
            if (_searching) _inlineSearch(),
            Expanded(
              child: EditorialRefreshWrapper(
                onRefresh: _handleRefresh,
                child: ValueListenableBuilder<TrackItem?>(
                  valueListenable:
                      InAppAudioPlayerService.instance.activeTrackNotifier,
                  builder: (context, activeTrack, _) => ListView(
                    key: ValueKey(
                      _searching
                          ? 'community-search-results'
                          : 'community-feed-scroll',
                    ),
                    physics: const AlwaysScrollableScrollPhysics(
                      parent: BouncingScrollPhysics(),
                    ),
                    padding: EdgeInsets.fromLTRB(
                      20,
                      12,
                      20,
                      MediaQuery.of(context).padding.bottom +
                          96 +
                          (activeTrack == null ? 0 : 96),
                    ),
                    children: _searching ? _searchChildren() : _feedChildren(),
                  ),
                ),
              ),
            ),
          ],
        ),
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
        Text('KOMUNITAS', style: _editorial(36, AppColors.homePrimaryText)),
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
      CommunityStoriesBar(
        stories: _visibleStories,
        currentUserId: _currentUserId,
        currentUserName: 'Cerita Anda',
        currentUserAvatar: _currentUserAvatarUrl,
        currentUserAvatarBytes: _currentUserAvatarBytes,
        onAdd: _showComposer,
        onOpen: _openStory,
      ),
    ],
  );

  Widget _buildTabs() => LayoutBuilder(
    builder: (context, constraints) {
      final gap = AppSpacing.sm;
      final itemWidth = (constraints.maxWidth - gap) / 2;
      final reducedMotion = MediaQuery.disableAnimationsOf(context);
      return Container(
        height: 48,
        decoration: BoxDecoration(
          color: AppColors.surface,
          borderRadius: BorderRadius.circular(AppRadii.medium),
        ),
        child: Stack(
          children: [
            AnimatedPositioned(
              duration: reducedMotion ? Duration.zero : AppMotion.stateDuration,
              curve: AppMotion.easeOut,
              left: _tab == _FeedTab.following ? itemWidth + gap : 0,
              top: 0,
              bottom: 0,
              width: itemWidth,
              child: DecoratedBox(
                decoration: BoxDecoration(
                  color: AppColors.subtle,
                  borderRadius: BorderRadius.circular(AppRadii.medium),
                ),
              ),
            ),
            Row(
              children: [
                Expanded(
                  child: _FeedTabButton(
                    key: const ValueKey('community-tab-for-you'),
                    label: 'Untukmu',
                    selected: _tab == _FeedTab.forYou,
                    onTap: () => setState(() => _tab = _FeedTab.forYou),
                  ),
                ),
                SizedBox(width: gap),
                Expanded(
                  child: _FeedTabButton(
                    key: const ValueKey('community-tab-following'),
                    label: 'Mengikuti',
                    selected: _tab == _FeedTab.following,
                    onTap: () => setState(() => _tab = _FeedTab.following),
                  ),
                ),
              ],
            ),
          ],
        ),
      );
    },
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
          if (_quickTrack case final track?)
            VinylMusicCard(track: TrackItem.fromCatalog(track), compact: true)
          else
            OutlinedButton.icon(
              key: const ValueKey('community-pick-music-card'),
              onPressed: _selectQuickTrack,
              icon: const Icon(Icons.library_music_outlined),
              label: const Text('Pilih kartu lagu dari katalog'),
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
                  _showTrackTagInput ? 'Tutup musik' : 'Lampirkan Kartu Lagu',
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

  List<SuggestedTrackResult> get _suggestedTracks =>
      const TasteRecommendationService().rankSuggestedTracks(
        candidates: _catalogTracks,
        followedArtists: _followedArtists,
        preferredGenres: _favoriteGenres,
        savedTrackIds: const [],
        communityInteractionWeights: _communityTrackWeights,
      );

  Widget _buildFriendSuggestions() => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Row(
        children: [
          Expanded(
            child: Text(
              'SARAN TEMAN SEFREKUENSI',
              style: _editorial(18, AppColors.homePrimaryText),
            ),
          ),
          Text(
            'EQUALS · JACCARD',
            style: _text(
              9,
              AppColors.primary,
              weight: FontWeight.w700,
              letterSpacing: .4,
            ),
          ),
        ],
      ),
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
              final person = DiscoverPerson(
                profile: match.profile,
                match: match,
              );
              return _CommunityAffinityCard(
                match: match,
                onFollow: (followed) =>
                    _setSuggestedFollow(match.profile.username, followed),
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
        Text(
          'PILIHAN MUSIK UNTUKMU',
          style: _editorial(18, AppColors.homePrimaryText),
        ),
        const SizedBox(height: 5),
        Text(
          'Hybrid: selera musik dan sinyal komunitas',
          style: _text(11, AppColors.homeSecondaryText),
        ),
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
    final saved = await IndieCommunityService.instance.setFollowingByUsername(
      username,
      followed: followed,
    );
    if (!saved) {
      if (mounted)
        AppFeedbackPopup.error(
          context,
          title: 'Gagal menyimpan',
          message: 'Status mengikuti tidak dapat diperbarui.',
        );
      return;
    }
    if (!mounted) return;
    final handle = username.startsWith('@') ? username : '@$username';
    AppFeedbackPopup.info(
      context,
      title: followed ? 'Mengikuti' : 'Berhenti Mengikuti',
      message: followed
          ? 'Sekarang mengikuti $handle'
          : 'Berhenti mengikuti $handle',
      autoDismissAfter: const Duration(seconds: 2),
    );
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
    AppFeedbackPopup.success(
      context,
      title: saved ? 'Disimpan' : 'Dihapus',
      message: saved ? 'Disimpan ke Profil' : 'Dihapus dari Simpanan',
      autoDismissAfter: const Duration(seconds: 2),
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
    final profiles = _profiles
        .where(
          (profile) =>
              profile.displayName.toLowerCase().contains(query) ||
              profile.username.toLowerCase().contains(query),
        )
        .toList(growable: false);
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
          child: Text(
            'Cari nama, @pengguna, cerita, artis, atau jenis postingan.',
            style: _text(14, AppColors.homeSecondaryText),
          ),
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
        Expanded(
          child: Text(title, style: _editorial(20, AppColors.homePrimaryText)),
        ),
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
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(999),
          ),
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
    title: Text(
      person.name,
      style: _text(14, AppColors.homePrimaryText, weight: FontWeight.w700),
    ),
    subtitle: Text(
      '${person.username}  ·  ${person.genres.join(', ')}',
      style: _text(11, AppColors.homeSecondaryText),
    ),
    onTap: () => _openSuggestedProfile(person),
  );
  Widget _searchEmptyState() => Padding(
    padding: const EdgeInsets.symmetric(vertical: 36, horizontal: 12),
    child: Column(
      children: [
        const Icon(Icons.graphic_eq_rounded, size: 34, color: AppColors.red500),
        const SizedBox(height: 12),
        Text(
          'Belum ada yang cocok.',
          style: _editorial(22, AppColors.homePrimaryText),
        ),
        const SizedBox(height: 6),
        Text(
          'Coba nama, artis, genre, atau kata lain.',
          textAlign: TextAlign.center,
          style: _text(13, AppColors.homeSecondaryText),
        ),
        TextButton(
          onPressed: () {
            _searchController.clear();
            setState(() => _query = '');
          },
          child: const Text('HAPUS PENCARIAN'),
        ),
      ],
    ),
  );

  Widget _postCard(CommunityPost post) => _CommunityPostCard(
    key: ValueKey('community-post-${post.id}'),
    post: post,
    liked: _liked.contains(post.id),
    commentCount: post.comments + (_sessionComments[post.id]?.length ?? 0),
    onLike: () => setState(() {
      if (!_liked.add(post.id)) _liked.remove(post.id);
    }),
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
            onClear: () {
              _searchController.clear();
              setState(() => _query = '');
            },
            clearTooltip: 'Hapus pencarian komunitas',
          ),
        ),
        IconButton(
          tooltip: 'Tutup pencarian',
          onPressed: _closeSearch,
          icon: const Icon(Icons.close_rounded),
        ),
      ],
    ),
  );

  Future<void> _openStory(CommunityStory story) async {
    final stories = _visibleStories;
    final idx = stories.indexWhere((s) => s.id == story.id);
    final deleted = await openStoryViewer(
      context,
      stories: stories,
      initialIndex: idx,
      onViewed: (id) async {
        final viewedStory = stories.firstWhere((item) => item.id == id);
        final recorded = await IndieStoryService.instance.recordView(
          viewedStory,
          viewerId: _currentUserId,
          viewerName: _currentUserName,
        );
        if (mounted && recorded) {
          setState(() {
            _stories = _stories
                .map((s) => s.id == id ? s.copyWith(isViewed: true) : s)
                .toList();
          });
        }
      },
    );
    if (deleted == true) await _loadCommunity();
  }

  Future<void> _showComposer() async {
    if (!requireAuthPrompt(context)) return;
    final story = await Navigator.of(context, rootNavigator: true)
        .push<CommunityStory>(
          MaterialPageRoute(
            fullscreenDialog: true,
            builder: (_) => const CreateStorySheet(),
          ),
        );
    if (story != null && mounted) {
      final saved = await IndieStoryService.instance.createStory(
        authorId: _currentUserId,
        authorName: _currentUserName,
        authorAvatar: _currentUserAvatarUrl,
        authorRole: 'user',
        mediaUrl: story.imageUrl,
        imageBytes: story.imageBytes,
        caption: story.caption,
        trackTitle: story.trackTitle,
        artistName: story.artistName,
        trackAttachment: story.trackAttachment,
      );
      if (!mounted) return;
      setState(() => _stories.insert(0, saved));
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
            final author = await IndieCommunityService.instance
                .fetchCurrentReplyAuthor();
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
                AppFeedbackPopup.success(
                  context,
                  title: 'Teks Disalin',
                  message: 'Caption disalin untuk dibagikan.',
                  autoDismissAfter: const Duration(seconds: 2),
                );
              } catch (_) {
                if (dialogContext.mounted) {
                  AppFeedbackPopup.error(
                    context,
                    title: 'Gagal Menyalin',
                    message: 'Caption tidak dapat disalin pada perangkat ini.',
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
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Flexible(
                              child: Text(
                                comment.displayName,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: _text(
                                  12,
                                  AppColors.homePrimaryText,
                                  weight: FontWeight.w700,
                                ),
                              ),
                            ),
                            const SizedBox(width: 6),
                            Flexible(
                              child: Text(
                                comment.username,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: _text(10, AppColors.homeSecondaryText),
                              ),
                            ),
                            const SizedBox(width: 6),
                            Text(
                              '${comment.timestamp.hour.toString().padLeft(2, '0')}:${comment.timestamp.minute.toString().padLeft(2, '0')}',
                              style: _text(9, AppColors.homeSecondaryText),
                            ),
                          ],
                        ),
                        const SizedBox(height: 3),
                        Text(
                          comment.text,
                          style: _text(13, AppColors.homePrimaryText),
                        ),
                      ],
                    ),
                  ),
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

class CommunityTrackPicker extends StatefulWidget {
  const CommunityTrackPicker({super.key, required this.tracks});
  final List<IndieCatalogTrack> tracks;
  @override
  State<CommunityTrackPicker> createState() => _CommunityTrackPickerState();
}

class _CommunityTrackPickerState extends State<CommunityTrackPicker> {
  final _query = TextEditingController();
  List<IndieCatalogTrack>? _remoteResults;
  bool _searching = false;
  @override
  void dispose() {
    _query.dispose();
    super.dispose();
  }

  Future<void> _search(String value) async {
    setState(() {
      _searching = value.trim().isNotEmpty;
      _remoteResults = null;
    });
    if (value.trim().isEmpty) return;
    final snapshot = await IndieCatalogApiService.instance.searchCatalog(
      value,
      limit: 30,
    );
    if (!mounted) return;
    setState(() {
      _remoteResults = snapshot.tracks;
      _searching = false;
    });
  }

  @override
  Widget build(BuildContext context) {
    final query = _query.text.trim().toLowerCase();
    final source = query.isEmpty
        ? widget.tracks
        : (_remoteResults ?? widget.tracks);
    final results = source
        .where(
          (track) =>
              query.isEmpty ||
              '${track.title} ${track.artistName}'.toLowerCase().contains(
                query,
              ),
        )
        .take(30)
        .toList();
    return AlertDialog(
      key: const ValueKey('community-track-picker'),
      title: const Text('Pilih kartu lagu'),
      content: SizedBox(
        width: 420,
        height: 420,
        child: Column(
          children: [
            TextField(
              key: const ValueKey('community-track-search'),
              controller: _query,
              onChanged: _search,
              decoration: const InputDecoration(
                prefixIcon: Icon(Icons.search),
                hintText: 'Cari judul atau musisi',
              ),
            ),
            const SizedBox(height: 8),
            Expanded(
              child: _searching
                  ? const Center(child: CircularProgressIndicator())
                  : results.isEmpty
                  ? const Center(child: Text('Lagu belum tersedia di katalog.'))
                  : ListView.builder(
                      itemCount: results.length,
                      itemBuilder: (context, index) {
                        final track = results[index];
                        return ListTile(
                          key: ValueKey('community-track-result-${track.id}'),
                          leading: track.artworkUrl == null
                              ? const Icon(Icons.album)
                              : Image.network(
                                  track.artworkUrl!,
                                  width: 46,
                                  height: 46,
                                  fit: BoxFit.cover,
                                  errorBuilder: (_, _, _) =>
                                      const Icon(Icons.album),
                                ),
                          title: Text(
                            track.title,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                          subtitle: Text(
                            track.artistName,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                          onTap: () => Navigator.pop(context, track),
                        );
                      },
                    ),
            ),
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('BATAL'),
        ),
      ],
    );
  }
}

class CreateStorySheet extends StatefulWidget {
  const CreateStorySheet({super.key});
  @override
  State<CreateStorySheet> createState() => _CreateStorySheetState();
}

class _CreateStorySheetState extends State<CreateStorySheet> {
  Uint8List? _imageBytes;
  IndieCatalogTrack? _track;
  final _tracks = IndieCatalogApiService.instance.fetchCatalog().then(
    (catalog) => catalog.tracks,
  );

  Future<void> _pick(ImageSource source) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        backgroundColor: AppColors.homeSurface,
        title: const Text('Akses untuk Cerita'),
        content: Text(
          source == ImageSource.camera
              ? 'Buat Cerita memerlukan akses ke Kamera untuk mengambil foto.'
              : 'Buat Cerita memerlukan akses ke Galeri Foto untuk memilih gambar.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: const Text('Batal'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(dialogContext, true),
            child: const Text('Lanjutkan'),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;
    try {
      if (source == ImageSource.camera && !kIsWeb) {
        final status = await Permission.camera.request();
        if (!status.isGranted) {
          _message(
            status.isPermanentlyDenied
                ? 'Izin kamera ditolak. Aktifkan dari pengaturan aplikasi.'
                : 'Izin kamera diperlukan untuk mengambil foto.',
            settings: status.isPermanentlyDenied,
          );
          return;
        }
      }
      final file = await ImagePicker().pickImage(source: source);
      if (file == null || !mounted) return;
      final bytes = await file.readAsBytes();
      if (!mounted) return;
      _imageBytes = bytes;
      await _openCanvas();
    } catch (_) {
      if (mounted) _message('Kamera atau galeri tidak dapat dibuka.');
    }
  }

  Future<void> _pickMusic() async {
    final tracks = await _tracks;
    if (!mounted) return;
    final selected = await showDialog<IndieCatalogTrack>(
      context: context,
      builder: (_) => CommunityTrackPicker(tracks: tracks),
    );
    if (!mounted || selected == null) return;
    _track = selected;
    await _openCanvas();
  }

  Future<void> _openCanvas() async {
    final result = await Navigator.of(context, rootNavigator: true)
        .push<CommunityStory>(
          MaterialPageRoute(
            fullscreenDialog: true,
            builder: (_) => StoryCanvasPreview(
              imageBytes: _imageBytes,
              initialTrack: _track,
              tracks: _tracks,
            ),
          ),
        );
    if (!mounted || result == null) return;
    Navigator.of(context, rootNavigator: true).pop(result);
  }

  void _message(String text, {bool settings = false}) {
    if (settings) {
      AppFeedbackPopup.error(
        context,
        title: 'Izin Diperlukan',
        message: text,
        secondaryActionLabel: 'PENGATURAN',
        onSecondaryAction: openAppSettings,
      );
    } else {
      AppFeedbackPopup.warning(
        context,
        title: 'Sumber visual tidak tersedia',
        message: text,
      );
    }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    key: const ValueKey('story-source-picker'),
    backgroundColor: AppColors.homeBackground,
    appBar: AppBar(
      title: const Text('Buat Cerita'),
      backgroundColor: AppColors.homeBackground,
    ),
    body: SafeArea(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              'Bagikan momen musikmu',
              style: Theme.of(context).textTheme.headlineSmall,
            ),
            const SizedBox(height: 20),
            OutlinedButton.icon(
              key: const ValueKey('story-gallery-source'),
              onPressed: () => _pick(ImageSource.gallery),
              icon: const Icon(Icons.photo_library_outlined),
              label: const Text('Pilih dari Galeri'),
            ),
            OutlinedButton.icon(
              key: const ValueKey('story-camera-source'),
              onPressed: () => _pick(ImageSource.camera),
              icon: const Icon(Icons.camera_alt_outlined),
              label: const Text('Ambil Foto Kamera'),
            ),
            OutlinedButton.icon(
              key: const ValueKey('story-music-source'),
              onPressed: _pickMusic,
              icon: const Icon(Icons.library_music_outlined),
              label: const Text('Bagikan Kartu Lagu'),
            ),
          ],
        ),
      ),
    ),
  );
}

class StoryCanvasPreview extends StatefulWidget {
  const StoryCanvasPreview({
    super.key,
    required this.imageBytes,
    required this.initialTrack,
    required this.tracks,
  });
  final Uint8List? imageBytes;
  final IndieCatalogTrack? initialTrack;
  final Future<List<IndieCatalogTrack>> tracks;
  @override
  State<StoryCanvasPreview> createState() => _StoryCanvasPreviewState();
}

class _StoryCanvasPreviewState extends State<StoryCanvasPreview> {
  IndieCatalogTrack? _track;
  String _overlayText = '';
  @override
  void initState() {
    super.initState();
    _track = widget.initialTrack;
  }

  Future<void> _editText() async {
    var input = _overlayText;
    final value = await showDialog<String>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Teks cerita'),
        content: TextFormField(
          autofocus: true,
          initialValue: input,
          maxLength: 100,
          onChanged: (value) => input = value,
          decoration: const InputDecoration(
            hintText: 'Tulis sesuatu di ceritamu',
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('BATAL'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, input.trim()),
            child: const Text('SELESAI'),
          ),
        ],
      ),
    );
    if (mounted && value != null) setState(() => _overlayText = value);
  }

  Future<void> _attachMusic() async {
    final tracks = await widget.tracks;
    if (!mounted) return;
    final selected = await showDialog<IndieCatalogTrack>(
      context: context,
      builder: (_) => CommunityTrackPicker(tracks: tracks),
    );
    if (mounted && selected != null) setState(() => _track = selected);
  }

  @override
  Widget build(BuildContext context) => PopScope<CommunityStory>(
    canPop: true,
    child: Scaffold(
      key: const ValueKey('story-canvas-preview'),
      backgroundColor: Colors.black,
      body: ColoredBox(
        color: Colors.black,
        child: Center(
          child: AspectRatio(
            aspectRatio: 9 / 16,
            child: Stack(
              fit: StackFit.expand,
              children: [
                if (widget.imageBytes != null)
                  GestureDetector(
                    onTap: _editText,
                    child: Image.memory(widget.imageBytes!, fit: BoxFit.cover),
                  )
                else if (_track?.artworkUrl?.isNotEmpty == true)
                  GestureDetector(
                    onTap: _editText,
                    child: Image.network(
                      _track!.artworkUrl!,
                      fit: BoxFit.cover,
                      errorBuilder: (_, _, _) => _gradient(),
                    ),
                  )
                else
                  GestureDetector(onTap: _editText, child: _gradient()),
                const DecoratedBox(
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment.topCenter,
                      end: Alignment.bottomCenter,
                      colors: [
                        Color(0x77000000),
                        Colors.transparent,
                        Color(0x99000000),
                      ],
                    ),
                  ),
                ),
                SafeArea(
                  child: Padding(
                    padding: const EdgeInsets.all(18),
                    child: Column(
                      children: [
                        Row(
                          children: [
                            IconButton(
                              key: const ValueKey('story-canvas-close'),
                              onPressed: () => Navigator.pop(context),
                              icon: const Icon(
                                Icons.close,
                                color: Colors.white,
                              ),
                            ),
                            const Spacer(),
                            IconButton(
                              key: const ValueKey('story-add-text'),
                              tooltip: 'Tambah teks',
                              onPressed: _editText,
                              icon: const Icon(
                                Icons.text_fields,
                                color: Colors.white,
                              ),
                            ),
                            IconButton(
                              key: const ValueKey('story-add-music'),
                              tooltip: 'Tambahkan stiker musik',
                              onPressed: _attachMusic,
                              icon: const Icon(
                                Icons.music_note,
                                color: Colors.white,
                              ),
                            ),
                          ],
                        ),
                        const Spacer(),
                        if (_overlayText.isNotEmpty)
                          Center(
                            child: Text(
                              _overlayText,
                              key: const ValueKey('story-floating-text'),
                              textAlign: TextAlign.center,
                              style: const TextStyle(
                                color: Colors.white,
                                fontSize: 28,
                                fontWeight: FontWeight.w700,
                                shadows: [
                                  Shadow(color: Colors.black54, blurRadius: 8),
                                ],
                              ),
                            ),
                          ),
                        if (_track != null)
                          Padding(
                            padding: const EdgeInsets.only(top: 18),
                            child: VinylMusicCard(
                              track: TrackItem.fromCatalog(_track!),
                              compact: true,
                            ),
                          ),
                        const Spacer(),
                        Align(
                          alignment: Alignment.bottomRight,
                          child: FilledButton.icon(
                            key: const ValueKey('story-share-submit'),
                            onPressed: () => Navigator.pop(
                              context,
                              CommunityStory(
                                id: 'draft-${DateTime.now().microsecondsSinceEpoch}',
                                ownerId: 'current-user',
                                userName: 'Kamu',
                                avatar: null,
                                timestamp: 'Baru saja',
                                imageUrl: null,
                                trackTitle: _track?.title ?? 'Cerita',
                                artistName: _track?.artistName ?? '',
                                caption: _overlayText,
                                isViewed: false,
                                imageBytes: widget.imageBytes,
                                trackAttachment: _track == null
                                    ? null
                                    : {
                                        'id': _track!.id,
                                        'title': _track!.title,
                                        'artist': _track!.artistName,
                                        'artworkUrl': _track!.artworkUrl,
                                        'audioUrl': _track!.audioUrl,
                                      },
                              ),
                            ),
                            icon: const Icon(Icons.send_rounded),
                            label: const Text('Bagikan ke Cerita'),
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
      ),
    ),
  );

  Widget _gradient() => const DecoratedBox(
    decoration: BoxDecoration(
      gradient: LinearGradient(
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
        colors: [Color(0xff8c3542), Color(0xff281f32), Color(0xff121218)],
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
  Widget build(BuildContext context) {
    final duration = MediaQuery.disableAnimationsOf(context)
        ? Duration.zero
        : AppMotion.stateDuration;
    return Semantics(
      button: true,
      selected: selected,
      child: Material(
        color: Colors.transparent,
        borderRadius: BorderRadius.circular(AppRadii.medium),
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(AppRadii.medium),
          child: SizedBox(
            height: 48,
            child: Center(
              child: AnimatedDefaultTextStyle(
                duration: duration,
                curve: AppMotion.easeOut,
                style: _text(
                  14,
                  selected ? AppColors.primaryText : AppColors.secondaryText,
                  weight: selected ? FontWeight.w700 : FontWeight.w500,
                ),
                child: Text(label),
              ),
            ),
          ),
        ),
      ),
    );
  }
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

class _CommunityPostCardState extends State<_CommunityPostCard>
    with SingleTickerProviderStateMixin {
  late final AnimationController _likeController = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 250),
  );
  late final Animation<double> _likeScale = TweenSequence<double>([
    TweenSequenceItem(
      tween: Tween(
        begin: 1.0,
        end: 1.2,
      ).chain(CurveTween(curve: Curves.easeOut)),
      weight: 42,
    ),
    TweenSequenceItem(
      tween: Tween(
        begin: 1.2,
        end: 1.0,
      ).chain(CurveTween(curve: Curves.easeOutBack)),
      weight: 58,
    ),
  ]).animate(_likeController);

  void _handleLike() {
    widget.onLike();
    if (!MediaQuery.disableAnimationsOf(context)) {
      _likeController.forward(from: 0);
    }
  }

  @override
  void dispose() {
    _likeController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final post = widget.post;
    return AppSurfaceCard(
      padding: EdgeInsets.zero,
      radius: AppRadii.extraLarge,
      elevated: true,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 14, 14, 12),
            child: Row(
              children: [
                Expanded(
                  child: InkWell(
                    onTap: post.ownerId == null
                        ? null
                        : () {
                            final currentId = SupabaseService.currentUser?.id;
                            if (post.ownerId == currentId) {
                              context.go(RouteNames.profile);
                              return;
                            }
                            context.push(
                              '${RouteNames.publicUserProfile}?userId=${Uri.encodeQueryComponent(post.ownerId!)}',
                            );
                          },
                    borderRadius: BorderRadius.circular(12),
                    child: Padding(
                      padding: const EdgeInsets.symmetric(vertical: 4),
                      child: Row(
                        children: [
                          _remoteCommunityAvatar(
                            post.avatarAsset,
                            post.author,
                            42,
                          ),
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
                                  post.handle,
                                  style: _text(11, AppColors.homeSecondaryText),
                                ),
                                Text(
                                  post.timestamp,
                                  style: _text(12, AppColors.homeSecondaryText),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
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
            CommunityVinylMusicPostCard(
              postId: post.id,
              attachment: post.attachment!,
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
                    Image.network(
                      post.mediaAsset!,
                      fit: BoxFit.cover,
                      errorBuilder: (_, _, _) =>
                          const ColoredBox(color: Color(0xFFF1EEE8)),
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
                  onPressed: _handleLike,
                  icon: ScaleTransition(
                    scale: _likeScale,
                    child: TweenAnimationBuilder<Color?>(
                      tween: ColorTween(
                        end: widget.liked
                            ? AppColors.primary
                            : AppColors.homeSecondaryText,
                      ),
                      duration: MediaQuery.disableAnimationsOf(context)
                          ? Duration.zero
                          : AppMotion.stateDuration,
                      builder: (context, color, _) => Icon(
                        widget.liked ? Icons.favorite : Icons.favorite_border,
                        size: 18,
                        color: color,
                      ),
                    ),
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

class CommunityVinylMusicPostCard extends StatelessWidget {
  const CommunityVinylMusicPostCard({
    super.key,
    required this.postId,
    required this.attachment,
    required this.onToggleSave,
  });

  final String postId;
  final CommunityPostAttachment attachment;
  final Future<void> Function() onToggleSave;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.symmetric(horizontal: 14),
    child: VinylMusicCard(
      compact: true,
      track: TrackItem(
        id: attachment.trackId ?? postId,
        title: attachment.title,
        artist: attachment.subtitle,
        album: attachment.meta,
        artworkUrl: attachment.coverAsset,
        audioUrl: attachment.audioUrl?.trim().isNotEmpty == true
            ? attachment.audioUrl!.trim()
            : '',
      ),
      trailing: ValueListenableBuilder<List<Map<String, dynamic>>>(
        valueListenable: LocalProfileStore.savedCommunityMusicPosts,
        builder: (context, savedPosts, _) {
          final saved = savedPosts.any((item) => item['postId'] == postId);
          return IconButton(
            key: ValueKey('community-save-post-$postId'),
            tooltip: saved ? 'Hapus dari Profil' : 'Simpan ke Profil',
            constraints: const BoxConstraints.tightFor(width: 40, height: 40),
            padding: EdgeInsets.zero,
            onPressed: onToggleSave,
            icon: Icon(
              saved ? Icons.bookmark_rounded : Icons.bookmark_border_rounded,
              color: saved ? AppColors.crimson : AppColors.homePrimaryText,
            ),
          );
        },
      ),
    ),
  );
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
              key: ValueKey(
                'community-suggestion-profile-${match.profile.username}',
              ),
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
                        _remoteCommunityAvatar(
                          match.profile.avatarUrl,
                          match.profile.displayName,
                          38,
                        ),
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
                    SharedTasteBadges(labels: _tags, horizontalScroll: true),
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
