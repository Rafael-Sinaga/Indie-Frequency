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
import '../../shared/widgets/app_components.dart';
import '../../shared/widgets/app_search_field.dart';
import '../profile/data/local_profile_store.dart';
import 'data/community_feed_data.dart';
import '../discover/data/discover_people_data.dart';
import 'story_viewer_screen.dart';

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
  final Set<String> _liked = {};
  final Set<String> _followedPeople = {};
  final Map<String, List<String>> _sessionComments = {};
  String _query = '';
  bool _searching = false;
  _CommunitySearchScope _searchScope = _CommunitySearchScope.all;
  String _currentUserName = 'Kamu';
  Uint8List? _currentUserAvatarBytes;
  late List<CommunityPost> _posts = List.of(communityPosts);
  late List<CommunityStory> _stories = communityMembers
      .map(
        (m) => CommunityStory(
          id: 'story-${m.id}',
          ownerId: m.id,
          userName: m.name,
          avatar: m.avatarAsset,
          timestamp: 'Baru saja',
          imageUrl: m.avatarAsset.startsWith('assets/images/artist-')
              ? m.avatarAsset
              : 'assets/images/wild-archive.png',
          trackTitle: 'Blue Hour',
          artistName: m.name,
          caption: 'Lagu ini pas untuk malam yang tenang.',
        ),
      )
      .toList();

  @override
  void initState() {
    super.initState();
    _loadCurrentUser();
  }

  Future<void> _loadCurrentUser() async {
    final profile = await LocalProfileStore().load();
    final avatarBytes = await LocalProfileStore().loadAvatarBytes();
    if (!mounted) return;
    setState(() {
      _currentUserName = (profile['name'] as String?)?.trim().isNotEmpty == true
          ? (profile['name'] as String).trim()
          : 'Kamu';
      _currentUserAvatarBytes = avatarBytes;
    });
  }

  Future<void> _handleRefresh() async {
    await _loadCurrentUser();
    if (!mounted) return;
    setState(() {
      _posts = List.of(_posts);
    });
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

  void _publishQuickPost() {
    final text = _quickPostController.text.trim();
    if (text.isEmpty) return;
    final trackTag = _quickTrackController.text.trim();
    setState(() {
      _posts.insert(
        0,
        CommunityPost(
          id: 'post-${DateTime.now().microsecondsSinceEpoch}',
          author: _currentUserName,
          avatarAsset: 'assets/images/profile-avatar.png',
          timestamp: 'Baru saja',
          kind: CommunityPostKind.thought,
          caption: text,
          mediaAsset: null,
          mediaTitle: trackTag.isEmpty ? null : trackTag,
          likes: 0,
          comments: 0,
          isFollowed: true,
        ),
      );
      _quickPostController.clear();
      _quickTrackController.clear();
      _showTrackTagInput = false;
    });
    FocusScope.of(context).unfocus();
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
            child: RefreshIndicator(
              color: AppColors.primary,
              backgroundColor: AppColors.surface,
              onRefresh: _handleRefresh,
              child: ListView(
                key: ValueKey(
                  _searching ? 'community-search-results' : 'community-feed-scroll',
                ),
                physics: const AlwaysScrollableScrollPhysics(),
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
            _currentUserAvatarBytes != null
                ? CircleAvatar(
                    radius: 20,
                    backgroundImage: MemoryImage(_currentUserAvatarBytes!),
                  )
                : const AppAvatar(
                    assetPath: 'assets/images/profile-avatar.png',
                    size: 40,
                  ),
            const SizedBox(width: 12),
            Expanded(
              child: TextField(
                key: const ValueKey('community-quick-post-input'),
                controller: _quickPostController,
                minLines: 1,
                maxLines: 4,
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
                hintText: 'Tag lagu atau artis (opsional)',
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
            'SELERA SERUPA',
            style: _text(
              10,
              AppColors.primary,
              weight: FontWeight.w700,
              letterSpacing: .8,
            ),
          ),
        ],
      ),
      const SizedBox(height: 10),
      SizedBox(
        height: 164,
        child: ListView.separated(
          scrollDirection: Axis.horizontal,
          itemCount: discoverPeople.length,
          separatorBuilder: (_, _) => const SizedBox(width: 10),
          itemBuilder: (context, index) {
            final person = discoverPeople[index];
            final followed = _followedPeople.contains(person.username);
            return InkWell(
              borderRadius: BorderRadius.circular(20),
              onTap: () {
                final location = Uri(
                  path: RouteNames.publicUserProfile,
                  queryParameters: {'username': person.username},
                );
                context.push(
                  location.toString(),
                  extra: {
                    'followed': followed,
                    'onFollowChanged': (bool value) {
                      if (!mounted) return;
                      setState(() {
                        if (value) {
                          _followedPeople.add(person.username);
                        } else {
                          _followedPeople.remove(person.username);
                        }
                      });
                    },
                  },
                );
              },
              child: Container(
                width: 168,
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: AppColors.homeSurface,
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(color: AppColors.homeBorder),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        CircleAvatar(
                          radius: 18,
                          backgroundColor: person.avatarColor,
                          child: Text(
                            person.initials,
                            style: _text(
                              11,
                              AppColors.ink950,
                              weight: FontWeight.w700,
                            ),
                          ),
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                person.name,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: _text(
                                  13,
                                  AppColors.homePrimaryText,
                                  weight: FontWeight.w700,
                                ),
                              ),
                              Text(
                                person.username,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: _text(10.5, AppColors.homeSecondaryText),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 8,
                        vertical: 3,
                      ),
                      decoration: BoxDecoration(
                        color: AppColors.subtle,
                        borderRadius: BorderRadius.circular(999),
                      ),
                      child: Text(
                        person.genres.first,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: _text(
                          10,
                          AppColors.primary,
                          weight: FontWeight.w700,
                        ),
                      ),
                    ),
                    const Spacer(),
                    SizedBox(
                      width: double.infinity,
                      height: 32,
                      child: OutlinedButton(
                        onPressed: () => setState(() {
                          if (!_followedPeople.add(person.username)) {
                            _followedPeople.remove(person.username);
                          }
                        }),
                        style: OutlinedButton.styleFrom(
                          backgroundColor: followed
                              ? AppColors.homeSurface
                              : AppColors.primary,
                          foregroundColor: followed
                              ? AppColors.homePrimaryText
                              : const Color(0xFFFFFAF6),
                          side: BorderSide(
                            color: followed
                                ? AppColors.homeBorder
                                : AppColors.primary,
                          ),
                          padding: EdgeInsets.zero,
                          minimumSize: const Size(0, 32),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(999),
                          ),
                        ),
                        child: Text(
                          followed ? 'Mengikuti' : 'Ikuti',
                          style: const TextStyle(
                            fontSize: 11.5,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            );
          },
        ),
      ),
    ],
  );

  Widget _buildEmptyState() => Padding(
    padding: const EdgeInsets.symmetric(vertical: 40, horizontal: 20),
    child: Column(
      children: [
        const Icon(Icons.forum_outlined, color: AppColors.homeAccent, size: 32),
        const SizedBox(height: AppSpacing.md),
        Text(
          _query.isNotEmpty
              ? 'Tidak ada post yang cocok.'
              : 'Belum ada post dari lingkaranmu.',
          textAlign: TextAlign.center,
          style: _text(14, AppColors.homePrimaryText, weight: FontWeight.w600),
        ),
      ],
    ),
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
      if (posts.isEmpty) ...[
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
    ];
  }

  List<Widget> _searchChildren() {
    final query = _query.trim().toLowerCase();
    final posts = _visiblePosts;
    final members = communityMembers
        .where((member) => member.name.toLowerCase().contains(query))
        .toList();
    final people = discoverPeople
        .where(
          (person) =>
              person.name.toLowerCase().contains(query) ||
              person.username.toLowerCase().contains(query),
        )
        .toList();
    final showPosts = _searchScope != _CommunitySearchScope.people;
    final showPeople = _searchScope != _CommunitySearchScope.posts;
    final visiblePostCount = showPosts ? posts.length : 0;
    final visiblePeopleCount = showPeople ? members.length + people.length : 0;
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
          for (final member in members)
            _communityMemberResult(member),
          for (final person in people)
            _discoverPersonResult(person),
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

  Widget _communityMemberResult(CommunityMember member) => ListTile(
    key: ValueKey('community-person-${member.id}'),
    contentPadding: EdgeInsets.zero,
    leading: AppAvatar(assetPath: member.avatarAsset, size: 44),
    title: Text(member.name, style: _text(14, AppColors.homePrimaryText, weight: FontWeight.w700)),
    subtitle: Text('Anggota komunitas', style: _text(12, AppColors.homeSecondaryText)),
  );

  Widget _discoverPersonResult(DiscoverPerson person) => ListTile(
    key: ValueKey('community-person-${person.username}'),
    contentPadding: EdgeInsets.zero,
    leading: CircleAvatar(
      backgroundColor: person.avatarColor,
      child: Text(person.initials, style: _text(12, AppColors.ink950, weight: FontWeight.w700)),
    ),
    title: Text(person.name, style: _text(14, AppColors.homePrimaryText, weight: FontWeight.w700)),
    subtitle: Text('${person.username}  ·  ${person.genres.join(', ')}', style: _text(11, AppColors.homeSecondaryText)),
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
    final story = await showModalBottomSheet<CommunityStory>(
      context: context,
      isScrollControlled: true,
      backgroundColor: AppColors.homeSurface,
      builder: (_) => const CreateStorySheet(),
    );
    if (story != null && mounted) setState(() => _stories.insert(0, story));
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
          onSubmit: (comment) => setState(() {
            (_sessionComments[post.id] ??= []).add(comment);
          }),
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
  final List<String> comments;
  final ValueChanged<String> onSubmit;

  @override
  State<_CommunityCommentsSheet> createState() =>
      _CommunityCommentsSheetState();
}

class _CommunityCommentsSheetState extends State<_CommunityCommentsSheet> {
  late final _controller = TextEditingController();
  late final List<String> _comments = List.of(widget.comments);

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _submit() {
    final value = _controller.text.trim();
    if (value.isEmpty) return;
    widget.onSubmit(value);
    setState(() => _comments.add(value));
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
              padding: const EdgeInsets.only(bottom: 7),
              child: Text(comment, style: _text(13, AppColors.homePrimaryText)),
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

class CreateStorySheet extends StatefulWidget {
  const CreateStorySheet({super.key});
  @override
  State<CreateStorySheet> createState() => _CreateStorySheetState();
}

class _CreateStorySheetState extends State<CreateStorySheet> {
  final _title = TextEditingController(),
      _artist = TextEditingController(),
      _caption = TextEditingController();
  String? _path;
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
            _path = file.path;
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
                  avatar: 'assets/images/profile-avatar.png',
                  timestamp: 'Baru saja',
                  imageUrl: _path ?? 'assets/images/wild-archive.png',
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
              child: AppAvatar(assetPath: avatar, size: 38),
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

class _CommunityPostCard extends StatelessWidget {
  const _CommunityPostCard({
    super.key,
    required this.post,
    required this.liked,
    required this.commentCount,
    required this.onLike,
    required this.onComment,
    required this.onShare,
  });
  final CommunityPost post;
  final bool liked;
  final int commentCount;
  final VoidCallback onLike;
  final VoidCallback onComment;
  final VoidCallback onShare;

  @override
  Widget build(BuildContext context) => AppSurfaceCard(
    padding: EdgeInsets.zero,
    radius: AppRadii.extraLarge,
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 14, 14, 12),
          child: Row(
            children: [
              AppAvatar(assetPath: post.avatarAsset, size: 42),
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
        if (post.mediaAsset != null)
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
                  Image.asset(post.mediaAsset!, fit: BoxFit.cover),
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
                onPressed: onLike,
                icon: Icon(
                  liked ? Icons.favorite : Icons.favorite_border,
                  size: 18,
                  color: liked
                      ? AppColors.primary
                      : AppColors.homeSecondaryText,
                ),
                label: Text(
                  '${post.likes + (liked ? 1 : 0)}',
                  style: _text(
                    11,
                    liked
                        ? AppColors.homePrimaryText
                        : AppColors.homeSecondaryText,
                  ),
                ),
              ),
              TextButton.icon(
                key: ValueKey('community-comment-${post.id}'),
                onPressed: onComment,
                icon: const Icon(Icons.chat_bubble_outline, size: 17),
                label: Text('$commentCount'),
              ),
              const Spacer(),
              IconButton(
                key: ValueKey('community-share-${post.id}'),
                tooltip: 'Salin untuk dibagikan',
                onPressed: onShare,
                icon: const Icon(Icons.ios_share_outlined, size: 18),
              ),
            ],
          ),
        ),
      ],
    ),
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
