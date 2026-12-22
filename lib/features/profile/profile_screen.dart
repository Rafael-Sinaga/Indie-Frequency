import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:image_picker/image_picker.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../app/motion/app_motion.dart';
import '../../app/router/router_names.dart';
import '../../app/theme/app_colors.dart';
import '../../core/auth/auth_gate.dart';
import '../../core/services/indie_catalog_api_service.dart';
import '../../core/services/indie_community_service.dart';
import '../../core/services/in_app_audio_player_service.dart';
import '../../core/supabase/supabase_service.dart';
import '../community/data/community_feed_data.dart';
import '../onboarding/onboarding_preferences.dart';
import '../discover/data/demo_artist_data.dart';
import '../concerts/data/concert_demo_data.dart';
import '../concerts/data/demo_booking_store.dart';
import '../onboarding/local_auth_store.dart';
import 'data/local_profile_store.dart';
import 'data/local_collection_data.dart';
import '../../shared/widgets/app_feedback_popup.dart';
import '../../shared/widgets/editorial_refresh_wrapper.dart';
import '../../shared/widgets/catalog_music_widgets.dart';
import '../../shared/widgets/profile_avatar.dart';
import '../../shared/widgets/app_skeleton.dart';
import '../../shared/widgets/vinyl_music_card.dart';

class ProfileScreen extends StatefulWidget {
  const ProfileScreen({super.key});
  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen> {
  final _store = LocalProfileStore();
  late Future<Map<String, dynamic>> _profile;
  Uint8List? _avatarBytes;
  String? _avatarUrl;
  late Future<UserFollowCounts> _followCounts;
  late Future<List<CommunityPost>> _userPosts;
  int _selectedContentTab = 0;

  @override
  void initState() {
    super.initState();
    _profile = _store.load();
    _followCounts = _loadFollowCounts();
    _userPosts = _loadUserPosts();
    _loadAvatar();
    _store.loadSavedCommunityMusicPosts();
  }

  Future<UserFollowCounts> _loadFollowCounts() {
    final id = SupabaseService.currentUser?.id;
    if (id == null)
      return Future.value(const UserFollowCounts(followers: 0, following: 0));
    return IndieCommunityService.instance.fetchFollowCounts(id);
  }

  Future<List<CommunityPost>> _loadUserPosts() async {
    final userId = SupabaseService.currentUser?.id;
    if (userId == null) return const [];
    final posts = await IndieCommunityService.instance.fetchPosts(
      ownerId: userId,
    );
    return posts
        .where((post) => post.ownerId == userId)
        .toList(growable: false);
  }

  Future<void> _loadAvatar() async {
    final bytes = await _store.loadAvatarBytes();
    final avatarUrl = await _store.loadAvatarUrl();
    if (!mounted) return;
    setState(() {
      _avatarBytes = bytes;
      _avatarUrl = avatarUrl;
    });
  }

  Future<void> _handleRefresh() async {
    if (SupabaseService.isAvailable && SupabaseService.currentUser != null) {
      await _store.syncFromRemote();
    }
    await _store.refresh();
    final nextProfile = await _store.load();
    final bytes = await _store.loadAvatarBytes();
    final avatarUrl = await _store.loadAvatarUrl();
    await DemoBookingStore().getBookings();
    if (!mounted) return;
    setState(() {
      _profile = Future.value(nextProfile);
      _avatarBytes = bytes;
      _avatarUrl = avatarUrl;
      _followCounts = _loadFollowCounts();
      _userPosts = _loadUserPosts();
    });
  }

  Future<void> _open(String path) async {
    await context.push(path);
    if (mounted) {
      await _handleRefresh();
    }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    backgroundColor: AppColors.homeBackground,
    body: SafeArea(
      bottom: false,
      child: FutureBuilder<Map<String, dynamic>>(
        future: _profile,
        builder: (context, snapshot) {
          final isGuest =
              SupabaseService.currentUser == null &&
              LocalProfileStore.isGuestSessionActive;
          final profile =
              snapshot.data ??
              (isGuest
                  ? LocalProfileStore.guestDefaults
                  : LocalProfileStore.defaults);
          final name =
              profile['name'] as String? ??
              (isGuest ? 'Tamu Indie' : 'Indie Listener');
          final username =
              profile['username'] as String? ??
              (isGuest ? '@guest' : '@listener');
          final bio = isGuest ? '' : profile['bio'] as String? ?? '';
          final genres = SupabaseService.normalizeGenres(profile['genres']);
          return EditorialRefreshWrapper(
            onRefresh: _handleRefresh,
            child: AnimatedBuilder(
              animation: InAppAudioPlayerService.instance,
              builder: (context, _) => ListView(
                physics: const AlwaysScrollableScrollPhysics(
                  parent: BouncingScrollPhysics(),
                ),
                padding: EdgeInsets.fromLTRB(
                  20,
                  22,
                  20,
                  MediaQuery.of(context).padding.bottom +
                      96 +
                      (InAppAudioPlayerService.instance.currentTrack == null
                          ? 0
                          : 96),
                ),
                children: [
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      Expanded(child: Text('PROFIL', style: _display(38))),
                      IconButton(
                        tooltip: 'Edit profil',
                        onPressed: () {
                          if (!requireAuthPrompt(
                            context,
                            redirectTo: RouteNames.profileEdit,
                          )) {
                            return;
                          }
                          _open(RouteNames.profileEdit);
                        },
                        icon: const Icon(
                          Icons.edit_outlined,
                          color: AppColors.homeAccent,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 6),
                  Container(
                    padding: const EdgeInsets.all(18),
                    decoration: BoxDecoration(
                      color: AppColors.homeSurface,
                      borderRadius: BorderRadius.circular(20),
                      border: Border.all(color: AppColors.homeBorder),
                      gradient: LinearGradient(
                        begin: Alignment.topLeft,
                        end: Alignment.bottomRight,
                        colors: [
                          AppColors.homeAccent.withValues(alpha: .09),
                          AppColors.homeSurface,
                          AppColors.homeSurface,
                        ],
                      ),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            ProfileAvatar(
                              key: isGuest || _avatarBytes == null
                                  ? const ValueKey('profile-guest-avatar')
                                  : null,
                              size: 76,
                              displayName: name,
                              avatarBytes: isGuest ? null : _avatarBytes,
                              avatarUrl: isGuest ? null : _avatarUrl,
                              fallback: Icon(
                                Icons.person_outline_rounded,
                                size: 34,
                                color: AppColors.warm900,
                              ),
                            ),
                            const SizedBox(width: 16),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(name, style: _display(25)),
                                  Text(
                                    username,
                                    style: _body(
                                      13,
                                      AppColors.homeSecondaryText,
                                    ),
                                  ),
                                  const SizedBox(height: 7),
                                  Text(
                                    SupabaseService.currentUser != null
                                        ? 'Profil tersinkron dengan akunmu.'
                                        : LocalProfileStore.isGuestSessionActive
                                        ? 'Mode tamu · tersimpan di perangkat ini.'
                                        : 'Profil lokal di perangkat ini.',
                                    style: _eyebrow(),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 14),
                        if (bio.trim().isNotEmpty) ...[
                          Text(
                            bio,
                            style: _body(13, AppColors.homeSecondaryText),
                          ),
                          const SizedBox(height: 9),
                        ],
                        FutureBuilder<List<CommunityPost>>(
                          future: _userPosts,
                          builder: (context, postsSnapshot) =>
                              FutureBuilder<UserFollowCounts>(
                                future: _followCounts,
                                builder: (context, countsSnapshot) {
                                  final counts = countsSnapshot.data;
                                  return Padding(
                                    padding: const EdgeInsets.symmetric(
                                      vertical: 14,
                                    ),
                                    child: Row(
                                      children: [
                                        Expanded(
                                          child: _ProfileStat(
                                            value:
                                                '${postsSnapshot.data?.length ?? 0}',
                                            label: 'Postingan',
                                          ),
                                        ),
                                        Expanded(
                                          child: _ProfileStat(
                                            value: '${counts?.followers ?? 0}',
                                            label: 'Pengikut',
                                          ),
                                        ),
                                        Expanded(
                                          child: _ProfileStat(
                                            value: '${counts?.following ?? 0}',
                                            label: 'Mengikuti',
                                          ),
                                        ),
                                      ],
                                    ),
                                  );
                                },
                              ),
                        ),
                        if (genres.isEmpty)
                          Align(
                            alignment: Alignment.centerLeft,
                            child: ActionChip(
                              label: const Text('Tambah genre'),
                              avatar: const Icon(Icons.add_rounded, size: 16),
                              onPressed: () {
                                if (!requireAuthPrompt(
                                  context,
                                  redirectTo: RouteNames.musicPreferences,
                                ))
                                  return;
                                _open(RouteNames.musicPreferences);
                              },
                            ),
                          )
                        else
                          SizedBox(
                            height: 34,
                            width: double.infinity,
                            child: SingleChildScrollView(
                              key: const ValueKey('profile-genre-scroll'),
                              scrollDirection: Axis.horizontal,
                              child: Row(
                                children: [
                                  for (
                                    var index = 0;
                                    index < genres.length.clamp(0, 4);
                                    index++
                                  ) ...[
                                    if (index > 0) const SizedBox(width: 8),
                                    _GenreBadge(label: genres[index]),
                                  ],
                                ],
                              ),
                            ),
                          ),
                        if (SupabaseService.currentUser != null)
                          TextButton.icon(
                            onPressed: () async {
                              await SupabaseService.client!.auth.signOut();
                              await LocalAuthStore().signOut();
                              await _store.clearGuestMode();
                              OnboardingPreferences.resetForNewSession();
                              if (context.mounted) {
                                context.go(RouteNames.welcome);
                              }
                            },
                            icon: const Icon(Icons.logout),
                            label: const Text('Keluar dari akun'),
                          )
                        else
                          TextButton.icon(
                            onPressed: () async {
                              await _store.clearGuestMode();
                              await LocalAuthStore().signOut();
                              OnboardingPreferences.resetForNewSession();
                              if (context.mounted) {
                                context.go(
                                  RouteNames.loginPath(RouteNames.home),
                                );
                              }
                            },
                            icon: const Icon(Icons.login),
                            label: const Text('Login / Daftar'),
                          ),
                      ],
                    ),
                  ),
                  ValueListenableBuilder<int>(
                    valueListenable: LocalProfileStore.revision,
                    builder: (context, _, _) => FutureBuilder<List<String>>(
                      future: _store.loadFollowedArtistNames(),
                      builder: (context, state) {
                        final seen = <String>{};
                        final artists = (state.data ?? const <String>[])
                            .where((name) {
                              final normalized = name.trim().toLowerCase();
                              return normalized.isNotEmpty &&
                                  seen.add(normalized);
                            })
                            .toList(growable: false);
                        return Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const SizedBox(height: 18),
                            _sectionTitle('ARTIS DIIKUTI'),
                            const SizedBox(height: 8),
                            if (artists.isEmpty)
                              Text(
                                'Artis yang diikuti akan muncul di sini.',
                                style: _body(12, AppColors.homeSecondaryText),
                              )
                            else
                              Wrap(
                                spacing: 8,
                                runSpacing: 8,
                                children: artists
                                    .map((name) {
                                      final artist =
                                          demoArtistProfiles[name
                                              .trim()
                                              .toLowerCase()];
                                      final displayName =
                                          artist?.name ??
                                          _formatArtistName(name);
                                      final genre =
                                          artist?.genre ?? 'Artis indie';
                                      return InkWell(
                                        key: ValueKey(
                                          'profile-followed-artist-${name.trim().toLowerCase()}',
                                        ),
                                        borderRadius: BorderRadius.circular(
                                          999,
                                        ),
                                        onTap: () => context.push(
                                          '${RouteNames.artistDetails}?name=${Uri.encodeQueryComponent(displayName)}&genre=${Uri.encodeQueryComponent(genre)}',
                                        ),
                                        child: Container(
                                          padding: const EdgeInsets.fromLTRB(
                                            7,
                                            6,
                                            12,
                                            6,
                                          ),
                                          decoration: BoxDecoration(
                                            color: AppColors.homeSurface,
                                            borderRadius: BorderRadius.circular(
                                              999,
                                            ),
                                            border: Border.all(
                                              color: AppColors.homeBorder,
                                            ),
                                          ),
                                          child: Row(
                                            mainAxisSize: MainAxisSize.min,
                                            children: [
                                              CircleAvatar(
                                                radius: 14,
                                                backgroundColor:
                                                    AppColors.brandSubtleLight,
                                                backgroundImage:
                                                    artist?.imageUrl
                                                            ?.trim()
                                                            .isNotEmpty ??
                                                        false
                                                    ? NetworkImage(
                                                        artist!.imageUrl!,
                                                      )
                                                    : null,
                                                child:
                                                    artist?.imageUrl
                                                            ?.trim()
                                                            .isNotEmpty ??
                                                        false
                                                    ? null
                                                    : Text(
                                                        _artistInitials(
                                                          displayName,
                                                        ),
                                                        style: _body(
                                                          9,
                                                          AppColors.primary,
                                                          weight:
                                                              FontWeight.w700,
                                                        ),
                                                      ),
                                              ),
                                              const SizedBox(width: 8),
                                              ConstrainedBox(
                                                constraints:
                                                    const BoxConstraints(
                                                      maxWidth: 180,
                                                    ),
                                                child: Text(
                                                  displayName,
                                                  maxLines: 1,
                                                  overflow:
                                                      TextOverflow.ellipsis,
                                                  style: _body(
                                                    12,
                                                    AppColors.homePrimaryText,
                                                    weight: FontWeight.w700,
                                                  ),
                                                ),
                                              ),
                                              const SizedBox(width: 4),
                                              const Icon(
                                                Icons.chevron_right_rounded,
                                                size: 16,
                                                color: AppColors.homeAccent,
                                              ),
                                            ],
                                          ),
                                        ),
                                      );
                                    })
                                    .toList(growable: false),
                              ),
                          ],
                        );
                      },
                    ),
                  ),
                  FutureBuilder<List<CommunityPost>>(
                    future: _userPosts,
                    builder: (context, postSnapshot) {
                      final posts =
                          postSnapshot.data ?? const <CommunityPost>[];
                      final anthem = posts
                          .where(
                            (post) =>
                                post.attachment?.kind ==
                                CommunityAttachmentKind.musicTrack,
                          )
                          .firstOrNull;
                      return Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const SizedBox(height: 20),
                          _sectionTitle('LAGU ANDALAN'),
                          const SizedBox(height: 8),
                          if (anthem?.attachment case final attachment?)
                            AppPressScale(
                              child: VinylMusicCard(
                                track: TrackItem(
                                  id: attachment.trackId ?? anthem!.id,
                                  title: attachment.title,
                                  artist: attachment.subtitle,
                                  album: attachment.meta,
                                  artworkUrl: attachment.coverAsset,
                                  audioUrl: attachment.audioUrl ?? '',
                                ),
                              ),
                            )
                          else
                            ValueListenableBuilder<List<Map<String, dynamic>>>(
                              valueListenable:
                                  LocalProfileStore.savedCommunityMusicPosts,
                              builder: (context, savedPosts, _) =>
                                  savedPosts.isNotEmpty
                                  ? AppPressScale(
                                      child: VinylMusicCard(
                                        track: TrackItem(
                                          id:
                                              savedPosts.first['trackId']
                                                  ?.toString() ??
                                              savedPosts.first['postId']
                                                  ?.toString() ??
                                              'saved-anthem',
                                          title:
                                              savedPosts.first['title']
                                                  ?.toString() ??
                                              'Lagu tersimpan',
                                          artist:
                                              savedPosts.first['subtitle']
                                                  ?.toString() ??
                                              '',
                                          album: savedPosts.first['meta']
                                              ?.toString(),
                                          artworkUrl: savedPosts
                                              .first['coverAsset']
                                              ?.toString(),
                                          audioUrl:
                                              savedPosts.first['audioUrl']
                                                  ?.toString() ??
                                              '',
                                        ),
                                      ),
                                    )
                                  : _profileEmpty(
                                      'Belum ada lagu andalan. Simpan kartu lagu dari Komunitas untuk menampilkannya di sini.',
                                      Icons.music_note_rounded,
                                    ),
                            ),
                        ],
                      );
                    },
                  ),
                  const SizedBox(height: 22),
                  _ProfileContentTabs(
                    selectedIndex: _selectedContentTab,
                    onSelected: (index) =>
                        setState(() => _selectedContentTab = index),
                  ),
                  const SizedBox(height: 14),
                  if (_selectedContentTab == 0)
                    FutureBuilder<List<CommunityPost>>(
                      future: _userPosts,
                      builder: (context, snapshot) {
                        if (snapshot.connectionState == ConnectionState.waiting)
                          return const _ProfilePostSkeleton();
                        final posts = snapshot.data ?? const <CommunityPost>[];
                        if (posts.isEmpty)
                          return _profileEmpty(
                            'Postingan musikmu akan muncul di sini.',
                            Icons.forum_outlined,
                          );
                        return Column(
                          children: [
                            for (var i = 0; i < posts.length; i++)
                              _ProfilePostEntrance(
                                key: ValueKey('profile-post-${posts[i].id}'),
                                index: i,
                                child: _ProfilePostTile(post: posts[i]),
                              ),
                          ],
                        );
                      },
                    )
                  else if (_selectedContentTab == 1)
                    ValueListenableBuilder<List<Map<String, dynamic>>>(
                      valueListenable:
                          LocalProfileStore.savedCommunityMusicPosts,
                      builder: (context, savedPosts, _) => savedPosts.isEmpty
                          ? _profileEmpty(
                              'Musik yang kamu simpan akan tampil di sini.',
                              Icons.bookmark_border_rounded,
                            )
                          : Column(
                              children: [
                                for (final post in savedPosts)
                                  Padding(
                                    padding: const EdgeInsets.only(bottom: 8),
                                    child: _SavedCommunityPostTile(
                                      post: post,
                                      onRemove: () async {
                                        if (!requireAuthPrompt(context)) return;
                                        await _store.setCommunityMusicPostSaved(
                                          post,
                                          saved: false,
                                        );
                                        if (!context.mounted) return;
                                        AppFeedbackPopup.info(
                                          context,
                                          title: 'Simpanan Diperbarui',
                                          message: 'Dihapus dari Simpanan.',
                                          autoDismissAfter: const Duration(
                                            seconds: 2,
                                          ),
                                        );
                                      },
                                    ),
                                  ),
                              ],
                            ),
                    )
                  else
                    _ProfileConcertsTab(
                      onExploreConcerts: () => context.go(RouteNames.concerts),
                    ),
                ],
              ),
            ),
          );
        },
      ),
    ),
  );
}

Widget _profileEmpty(String message, IconData icon) => Container(
  width: double.infinity,
  padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 20),
  decoration: BoxDecoration(
    color: AppColors.homeSurface,
    borderRadius: BorderRadius.circular(16),
    border: Border.all(color: AppColors.homeBorder),
  ),
  child: Column(
    children: [
      Icon(icon, color: AppColors.homeAccent, size: 23),
      const SizedBox(height: 8),
      Text(
        message,
        textAlign: TextAlign.center,
        style: _body(12, AppColors.homeSecondaryText),
      ),
    ],
  ),
);

class _ProfileStat extends StatelessWidget {
  const _ProfileStat({required this.value, required this.label});
  final String value;
  final String label;

  @override
  Widget build(BuildContext context) => Column(
    children: [
      Text(value, style: _display(18)),
      const SizedBox(height: 2),
      Text(
        label,
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
        style: _body(10, AppColors.homeSecondaryText),
      ),
    ],
  );
}

class _ProfileContentTabs extends StatelessWidget {
  const _ProfileContentTabs({
    required this.selectedIndex,
    required this.onSelected,
  });
  final int selectedIndex;
  final ValueChanged<int> onSelected;

  @override
  Widget build(BuildContext context) => SizedBox(
    height: 48,
    child: LayoutBuilder(
      builder: (context, constraints) => Stack(
        children: [
          Align(
            alignment: Alignment.bottomCenter,
            child: Container(height: 1, color: AppColors.homeBorder),
          ),
          AnimatedAlign(
            duration: MediaQuery.disableAnimationsOf(context)
                ? Duration.zero
                : AppMotion.stateDuration,
            curve: AppMotion.easeOut,
            alignment: Alignment(-1.0 + selectedIndex.toDouble(), 1.0),
            child: SizedBox(
              width: constraints.maxWidth / 3,
              child: Align(
                alignment: Alignment.bottomCenter,
                child: Container(height: 2, color: AppColors.homeAccent),
              ),
            ),
          ),
          Row(
            children: [
              _tabButton(context, 0, 'Postingan'),
              _tabButton(context, 1, 'Disukai / Tersimpan'),
              _tabButton(context, 2, 'Konser'),
            ],
          ),
        ],
      ),
    ),
  );

  Widget _tabButton(BuildContext context, int index, String label) => Expanded(
    child: Semantics(
      button: true,
      selected: selectedIndex == index,
      child: InkWell(
        onTap: () => onSelected(index),
        child: Center(
          child: AnimatedDefaultTextStyle(
            duration: MediaQuery.disableAnimationsOf(context)
                ? Duration.zero
                : AppMotion.stateDuration,
            style: _body(
              11,
              selectedIndex == index
                  ? AppColors.homePrimaryText
                  : AppColors.homeSecondaryText,
              weight: selectedIndex == index
                  ? FontWeight.w700
                  : FontWeight.w500,
            ),
            child: Text(label, maxLines: 1, overflow: TextOverflow.ellipsis),
          ),
        ),
      ),
    ),
  );
}

class _ProfilePostSkeleton extends StatelessWidget {
  const _ProfilePostSkeleton();
  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.all(14),
    decoration: _panel(),
    child: const Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            AppSkeleton(width: 38, height: 38, borderRadius: 19),
            SizedBox(width: 10),
            AppSkeleton(width: 120, height: 12, borderRadius: 6),
          ],
        ),
        SizedBox(height: 14),
        AppSkeleton(height: 68, borderRadius: 12),
        SizedBox(height: 12),
        AppSkeleton(width: 210, height: 12, borderRadius: 6),
      ],
    ),
  );
}

class _ProfilePostEntrance extends StatefulWidget {
  const _ProfilePostEntrance({
    required this.index,
    required this.child,
    super.key,
  });
  final int index;
  final Widget child;

  @override
  State<_ProfilePostEntrance> createState() => _ProfilePostEntranceState();
}

class _ProfilePostEntranceState extends State<_ProfilePostEntrance>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 300),
  );
  late final Animation<double> _opacity = CurvedAnimation(
    parent: _controller,
    curve: Curves.easeOutCubic,
  );
  late final Animation<Offset> _offset = Tween(
    begin: const Offset(0, .06),
    end: Offset.zero,
  ).animate(_opacity);
  Future<void> _enter() async {
    if (MediaQuery.disableAnimationsOf(context)) {
      _controller.value = 1;
      return;
    }
    await Future<void>.delayed(
      Duration(milliseconds: (widget.index * 40).clamp(0, 360)),
    );
    if (mounted) _controller.forward();
  }

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) _enter();
    });
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => FadeTransition(
    opacity: _opacity,
    child: SlideTransition(position: _offset, child: widget.child),
  );
}

class _ProfilePostTile extends StatelessWidget {
  const _ProfilePostTile({required this.post});
  final CommunityPost post;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(bottom: 12),
    child: Container(
      padding: const EdgeInsets.all(14),
      decoration: _panel(),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              CircleAvatar(
                radius: 17,
                backgroundColor: AppColors.brandSubtleLight,
                child: Text(
                  post.author.isEmpty ? 'I' : post.author[0].toUpperCase(),
                  style: _body(12, AppColors.primary),
                ),
              ),
              const SizedBox(width: 9),
              Expanded(
                child: Text(
                  post.authorHandle ?? post.author,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: _body(
                    12,
                    AppColors.homePrimaryText,
                    weight: FontWeight.w700,
                  ),
                ),
              ),
              Text(
                post.timestamp,
                style: _body(10, AppColors.homeSecondaryText),
              ),
            ],
          ),
          if (post.attachment case final attachment?) ...[
            const SizedBox(height: 12),
            AppPressScale(
              child: VinylMusicCard(
                track: TrackItem(
                  id: attachment.trackId ?? post.id,
                  title: attachment.title,
                  artist: attachment.subtitle,
                  album: attachment.meta,
                  artworkUrl: attachment.coverAsset,
                  audioUrl: attachment.audioUrl ?? '',
                ),
              ),
            ),
          ],
          if (post.caption.trim().isNotEmpty) ...[
            const SizedBox(height: 10),
            Text(
              post.caption,
              style: _body(
                13,
                AppColors.homePrimaryText,
              ).copyWith(height: 1.45),
            ),
          ],
        ],
      ),
    ),
  );
}

class _ProfileConcertsTab extends StatelessWidget {
  const _ProfileConcertsTab({required this.onExploreConcerts});
  final VoidCallback onExploreConcerts;

  @override
  Widget build(BuildContext context) => ValueListenableBuilder<int>(
    valueListenable: LocalProfileStore.revision,
    builder: (context, _, _) => FutureBuilder<List<ConcertBooking>>(
      future: DemoBookingStore().getBookings(),
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const _ProfilePostSkeleton();
        }
        final bookings = snapshot.data ?? const <ConcertBooking>[];
        if (bookings.isEmpty) {
          return _ProfileConcertEmpty(onTap: onExploreConcerts);
        }
        return Column(
          children: [
            for (final booking in bookings)
              Padding(
                padding: const EdgeInsets.only(bottom: 10),
                child: _ProfileBookedConcertCard(booking: booking),
              ),
          ],
        );
      },
    ),
  );
}

class _ProfileBookedConcertCard extends StatelessWidget {
  const _ProfileBookedConcertCard({required this.booking});
  final ConcertBooking booking;

  static const _months = [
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
  ];

  String _formatDateTime(DateTime? dt) {
    if (dt == null) return '';
    final day = dt.day.toString().padLeft(2, '0');
    final month = _months[dt.month - 1];
    final hour = dt.hour.toString().padLeft(2, '0');
    final minute = dt.minute.toString().padLeft(2, '0');
    return '$day $month ${dt.year} · $hour.$minute';
  }

  @override
  Widget build(BuildContext context) {
    final event = concertById(booking.concertId);
    final rawTitle = (event?.title ?? booking.concertTitle).trim();
    final title = rawTitle.isEmpty ? 'Konser ${booking.concertId}' : rawTitle;
    final artist = (event?.artist ?? booking.artistName).trim();
    final dateText = (event?.dateLabel.trim().isNotEmpty ?? false)
        ? event!.dateLabel.trim()
        : _formatDateTime(booking.concertDateTime);
    final venue = (event?.venue ?? booking.venue).trim();
    final ticketLabel = '${booking.quantity} tiket';

    return Material(
      color: AppColors.homeSurface,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: const BorderSide(color: AppColors.homeBorder),
      ),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        key: ValueKey('profile-concert-booking-${booking.id}'),
        onTap: () => context.push(RouteNames.ticketDetailPath(booking.id)),
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                width: 44,
                height: 44,
                decoration: BoxDecoration(
                  color: AppColors.brandSubtleLight,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: const Icon(
                  Icons.confirmation_number_outlined,
                  color: AppColors.homeAccent,
                  size: 22,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: _body(
                        14,
                        AppColors.homePrimaryText,
                        weight: FontWeight.w700,
                      ),
                    ),
                    if (artist.isNotEmpty) ...[
                      const SizedBox(height: 2),
                      Text(
                        artist,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: _body(
                          12,
                          AppColors.homeAccent,
                          weight: FontWeight.w600,
                        ),
                      ),
                    ],
                    if (dateText.isNotEmpty) ...[
                      const SizedBox(height: 4),
                      Text(
                        dateText,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: _body(11, AppColors.homeSecondaryText),
                      ),
                    ],
                    if (venue.isNotEmpty) ...[
                      const SizedBox(height: 2),
                      Text(
                        venue,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: _body(11, AppColors.homeSecondaryText),
                      ),
                    ],
                    const SizedBox(height: 6),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 8,
                        vertical: 3,
                      ),
                      decoration: BoxDecoration(
                        color: AppColors.brandSubtleLight,
                        borderRadius: BorderRadius.circular(999),
                      ),
                      child: Text(
                        ticketLabel,
                        style: _body(
                          10,
                          AppColors.primary,
                          weight: FontWeight.w700,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              const Icon(
                Icons.qr_code_2_rounded,
                color: AppColors.homeSecondaryText,
                size: 20,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _ProfileConcertEmpty extends StatelessWidget {
  const _ProfileConcertEmpty({required this.onTap});
  final VoidCallback onTap;
  @override
  Widget build(BuildContext context) => Column(
    children: [
      _profileEmpty(
        'Belum ada tiket konser yang dipesan. Lihat jadwal konser untuk memesan tiket.',
        Icons.event_outlined,
      ),
      const SizedBox(height: 10),
      TextButton.icon(
        onPressed: onTap,
        icon: const Icon(Icons.arrow_forward_rounded, size: 17),
        label: const Text('Lihat jadwal konser'),
      ),
    ],
  );
}

class _SavedCommunityPostTile extends StatelessWidget {
  const _SavedCommunityPostTile({required this.post, required this.onRemove});

  final Map<String, dynamic> post;
  final VoidCallback onRemove;

  String _textValue(String key) => post[key]?.toString() ?? '';

  @override
  Widget build(BuildContext context) => Container(
    decoration: BoxDecoration(
      color: AppColors.homeSurface,
      borderRadius: BorderRadius.circular(16),
      border: Border.all(color: AppColors.homeBorder),
    ),
    child: ListTile(
      key: ValueKey('profile-saved-music-${_textValue('postId')}'),
      contentPadding: const EdgeInsets.symmetric(horizontal: 10, vertical: 3),
      leading: ClipRRect(
        borderRadius: BorderRadius.circular(10),
        child: SizedBox(
          width: 54,
          height: 54,
          child: post['isCatalogTrack'] == true
              ? CatalogArtwork(
                  url: _textValue('coverAsset'),
                  label: _textValue('title'),
                  fit: BoxFit.cover,
                )
              : Image.asset(
                  _textValue('coverAsset'),
                  width: 54,
                  height: 54,
                  fit: BoxFit.cover,
                ),
        ),
      ),
      title: Text(
        _textValue('title'),
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
        style: _body(13, AppColors.homePrimaryText, weight: FontWeight.w700),
      ),
      subtitle: Builder(
        builder: (_) {
          final artistOrSubtitle = _textValue('subtitle').trim();
          final sharedByHandle = _textValue('sharedByHandle').trim();
          final meta = _textValue('meta').trim();
          final topLine = [
            if (artistOrSubtitle.isNotEmpty) artistOrSubtitle,
            if (sharedByHandle.isNotEmpty) sharedByHandle,
          ].join(' • ');
          final subtitleText = [
            if (topLine.isNotEmpty) topLine,
            if (meta.isNotEmpty) meta,
          ].join('\n');
          return Text(
            subtitleText,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: _body(10, AppColors.homeSecondaryText),
          );
        },
      ),
      trailing: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (post['isLiked'] == true && post['isSaved'] == true)
            const Padding(
              padding: EdgeInsets.only(right: 2),
              child: Icon(
                Icons.favorite_rounded,
                size: 16,
                color: AppColors.crimson,
              ),
            ),
          IconButton(
            key: ValueKey('profile-unsave-music-${_textValue('postId')}'),
            tooltip: post['isLiked'] == true && post['isSaved'] != true
                ? 'Batalkan suka'
                : 'Hapus dari simpanan',
            onPressed: onRemove,
            icon: Icon(
              post['isLiked'] == true && post['isSaved'] != true
                  ? Icons.favorite_rounded
                  : Icons.bookmark_rounded,
              color: AppColors.crimson,
            ),
          ),
        ],
      ),
      onTap: () => showModalBottomSheet<void>(
        context: context,
        useRootNavigator: true,
        isScrollControlled: true,
        constraints: BoxConstraints(minWidth: MediaQuery.sizeOf(context).width),
        backgroundColor: AppColors.homeSurface,
        showDragHandle: true,
        builder: (context) => SafeArea(
          bottom: false,
          child: SingleChildScrollView(
            child: SizedBox(
              key: const ValueKey('profile-saved-track-detail-sheet'),
              width: double.infinity,
              child: Padding(
                padding: EdgeInsets.fromLTRB(
                  20,
                  8,
                  20,
                  MediaQuery.viewInsetsOf(context).bottom +
                      MediaQuery.paddingOf(context).bottom +
                      24,
                ),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(_textValue('title'), style: _display(24)),
                    const SizedBox(height: 4),
                    Text(
                      '${_textValue('subtitle')} • ${_textValue('sharedByHandle')}',
                      style: _body(12, AppColors.homeSecondaryText),
                    ),
                    const SizedBox(height: 10),
                    Text(
                      _textValue('caption'),
                      style: _body(13, AppColors.homePrimaryText),
                    ),
                    const SizedBox(height: 8),
                    Text(_textValue('meta'), style: _eyebrow()),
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

class EditProfileScreen extends StatefulWidget {
  const EditProfileScreen({super.key});
  @override
  State<EditProfileScreen> createState() => _EditProfileScreenState();
}

class _EditProfileScreenState extends State<EditProfileScreen> {
  static const _genreOptions = SupabaseService.supportedGenres;
  static const _maxFavoriteArtists = 6;

  final _formKey = GlobalKey<FormState>();
  final _store = LocalProfileStore();
  final _name = TextEditingController();
  final _username = TextEditingController();
  final _bio = TextEditingController();
  final _location = TextEditingController();
  final _artistSearch = TextEditingController();
  Timer? _artistSearchDebounce;
  Map<String, dynamic> _profile = {};
  final Set<String> _selectedGenres = {};
  final Set<String> _selectedArtists = {};
  List<DemoArtistProfile> _artistResults = const [];
  String _genreFilter = '';
  bool _artistSearchLoading = false;
  int _artistSearchRequest = 0;
  Uint8List? _avatarBytes;
  String? _avatarUrl;
  String? _avatarMimeType;
  bool _loading = true;
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    if (SupabaseService.currentUser == null) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted) return;
        requireAuthPrompt(context, redirectTo: RouteNames.profileEdit);
        context.go(RouteNames.profile);
      });
    } else {
      _load();
    }
  }

  Future<void> _load() async {
    final value = await _store.load();
    final avatarBytes = await _store.loadAvatarBytes();
    final avatarUrl = await _store.loadAvatarUrl();
    if (!mounted) return;
    _applyProfile(value);
    setState(() {
      _avatarBytes = avatarBytes;
      _avatarUrl = avatarUrl;
      _loading = false;
    });
    _refreshProfileInBackground();
  }

  void _applyProfile(Map<String, dynamic> value) {
    _profile = value;
    _name.text = value['name'] as String;
    _username.text = value['username'] as String;
    _bio.text = value['bio'] as String;
    _location.text = value['location'] as String? ?? '';
    _selectedGenres
      ..clear()
      ..addAll(SupabaseService.normalizeGenres(value['genres']));
    final rawArtists = value['followedArtists'] ?? value['favoriteArtists'];
    _selectedArtists
      ..clear()
      ..addAll(
        rawArtists is List ? rawArtists.whereType<String>() : const <String>[],
      );
  }

  void _onArtistSearchChanged(String value) {
    _artistSearchDebounce?.cancel();
    final request = ++_artistSearchRequest;
    final query = value.trim();
    if (query.length < 2) {
      setState(() {
        _artistSearchLoading = false;
        _artistResults = const [];
      });
      return;
    }
    setState(() => _artistSearchLoading = true);
    _artistSearchDebounce = Timer(const Duration(milliseconds: 350), () async {
      try {
        final snapshot = await IndieCatalogApiService.instance.searchCatalog(
          query,
          limit: 20,
        );
        if (!mounted || request != _artistSearchRequest) return;
        setState(() {
          _artistResults = snapshot.artists;
          _artistSearchLoading = false;
        });
      } catch (_) {
        if (!mounted || request != _artistSearchRequest) return;
        setState(() {
          _artistResults = const [];
          _artistSearchLoading = false;
        });
      }
    });
  }

  void _toggleFavoriteArtist(DemoArtistProfile artist) {
    final existing = _selectedArtists
        .where((name) => name.toLowerCase() == artist.name.toLowerCase())
        .firstOrNull;
    setState(() {
      if (existing != null) {
        _selectedArtists.remove(existing);
      } else if (_selectedArtists.length < _maxFavoriteArtists) {
        _selectedArtists.add(artist.name);
      }
    });
  }

  Future<void> _refreshProfileInBackground() async {
    if (!SupabaseService.isAvailable || SupabaseService.currentUser == null) {
      return;
    }
    try {
      final value = await _store.syncFromRemote().timeout(
        const Duration(seconds: 5),
      );
      final avatarUrl = await _store.loadAvatarUrl();
      if (!mounted || _saving) return;
      setState(() {
        _applyProfile(value);
        _avatarUrl = avatarUrl;
      });
    } catch (_) {}
  }

  Future<void> _pickAvatar(ImageSource source) async {
    try {
      final file = await ImagePicker().pickImage(
        source: kIsWeb && source == ImageSource.camera
            ? ImageSource.gallery
            : source,
        maxWidth: 720,
        imageQuality: 85,
      );
      if (file == null) return;
      final bytes = await file.readAsBytes();
      if (!mounted) return;
      setState(() {
        _avatarBytes = bytes;
        _avatarMimeType = file.mimeType?.startsWith('image/') == true
            ? file.mimeType
            : 'image/jpeg';
      });
    } catch (_) {
      if (mounted) {
        _showProfileToast(
          context,
          'Tidak dapat membuka pemilih foto pada perangkat ini.',
          isError: true,
        );
      }
    }
  }

  void _showAvatarPicker() {
    showModalBottomSheet<void>(
      context: context,
      backgroundColor: AppColors.homeSurface,
      showDragHandle: true,
      builder: (sheetContext) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 4, 20, 20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              _sectionTitle('UBAH FOTO PROFIL'),
              Text(
                'Indie Frequency memerlukan akses ke Galeri Foto atau Kamera agar kamu dapat memilih foto profil.',
                style: _body(12, AppColors.homeSecondaryText),
              ),
              const SizedBox(height: 12),
              OutlinedButton.icon(
                onPressed: () {
                  Navigator.pop(sheetContext);
                  _confirmPhotoAccess(ImageSource.gallery);
                },
                icon: const Icon(Icons.photo_library_outlined),
                label: const Text('Pilih dari Galeri'),
              ),
              const SizedBox(height: 8),
              OutlinedButton.icon(
                onPressed: () {
                  Navigator.pop(sheetContext);
                  _confirmPhotoAccess(ImageSource.camera);
                },
                icon: const Icon(Icons.camera_alt_outlined),
                label: const Text('Ambil Foto dengan Kamera'),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Future<void> _confirmPhotoAccess(ImageSource source) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        backgroundColor: AppColors.homeSurface,
        title: const Text('Akses Foto Profil'),
        content: Text(
          source == ImageSource.camera
              ? 'Aplikasi memerlukan akses ke Kamera untuk mengambil foto profil.'
              : 'Aplikasi memerlukan akses ke Galeri Foto untuk memilih foto profil.',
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
    if (confirmed == true && mounted) await _pickAvatar(source);
  }

  @override
  void dispose() {
    _name.dispose();
    _username.dispose();
    _bio.dispose();
    _location.dispose();
    _artistSearchDebounce?.cancel();
    _artistSearch.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (!requireAuthPrompt(context, redirectTo: RouteNames.profileEdit)) return;
    if (!_formKey.currentState!.validate()) {
      final nameMissing = _name.text.trim().isEmpty;
      await AppFeedbackPopup.warning(
        context,
        title: 'Periksa Profil',
        message: nameMissing
            ? 'Nama tampilan wajib diisi sebelum profil dapat disimpan.'
            : 'Nama pengguna wajib diisi sebelum profil dapat disimpan.',
      );
      return;
    }
    if (_selectedGenres.isEmpty) {
      await AppFeedbackPopup.warning(
        context,
        title: 'Pilih Genre Favorit',
        message: 'Pilih minimal satu genre sebelum menyimpan profil.',
      );
      return;
    }
    setState(() => _saving = true);
    _profile['name'] = _name.text.trim();
    _profile['username'] = _username.text.trim().startsWith('@')
        ? _username.text.trim()
        : '@${_username.text.trim()}';
    _profile['bio'] = _bio.text.trim();
    _profile['location'] = _location.text.trim();
    _profile['genres'] = _selectedGenres.toList();
    _profile['favoriteArtists'] = _selectedArtists.toList();
    _profile['followedArtists'] = _selectedArtists.toList();
    var localSaved = false;
    var cloudSyncFailed = false;
    try {
      await _store.save(_profile);
      localSaved = true;
      if (_avatarBytes != null) {
        try {
          await _store.saveAvatarBytes(
            _avatarBytes!,
            mimeType: _avatarMimeType ?? 'image/jpeg',
          );
          _avatarUrl = await _store.loadAvatarUrl();
        } catch (_) {
          cloudSyncFailed = true;
        }
      }
      if (SupabaseService.isAvailable && SupabaseService.currentUser != null) {
        try {
          await SupabaseService.saveProfile(
            _profile,
          ).timeout(const Duration(seconds: 6));
          if (_avatarUrl != null) {
            await SupabaseService.saveAvatarUrl(
              _avatarUrl!,
            ).timeout(const Duration(seconds: 6));
          }
        } catch (_) {
          cloudSyncFailed = true;
        }
      }
    } catch (_) {
      if (mounted) {
        await _showProfileToast(
          context,
          'Profil belum berhasil disimpan. Coba lagi.',
          isError: true,
        );
      }
    } finally {
      if (mounted) setState(() => _saving = false);
    }
    if (!mounted || !localSaved) return;
    if (cloudSyncFailed) {
      await _showProfileToast(
        context,
        'Profil tersimpan di perangkat, tetapi sinkronisasi cloud gagal.',
        isError: true,
      );
      if (mounted) context.pop();
      return;
    }
    await _showProfileToast(
      context,
      SupabaseService.currentUser == null
          ? 'Profil berhasil disimpan di perangkat ini.'
          : 'Profil berhasil disimpan dan disinkronkan.',
      title: 'Profil berhasil disimpan',
    );
    if (mounted) context.pop();
  }

  @override
  Widget build(BuildContext context) => _ProfileFormScaffold(
    title: 'EDIT PROFIL',
    loading: _loading,
    saving: _saving,
    stickySave: true,
    onSave: _saving ? null : _save,
    children: [
      Form(
        key: _formKey,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Container(
              padding: const EdgeInsets.all(20),
              decoration: _panel(),
              child: Column(
                children: [
                  Stack(
                    alignment: Alignment.bottomRight,
                    children: [
                      ProfileAvatar(
                        size: 92,
                        displayName: _name.text,
                        avatarBytes: _avatarBytes,
                        avatarUrl: _avatarUrl,
                        fallback: const Icon(
                          Icons.person_outline_rounded,
                          color: AppColors.homeSecondaryText,
                          size: 38,
                        ),
                      ),
                      AppPressScale(
                        child: Material(
                          color: AppColors.primary,
                          shape: const CircleBorder(),
                          child: InkWell(
                            key: const ValueKey('edit-profile-avatar-button'),
                            customBorder: const CircleBorder(),
                            onTap: _showAvatarPicker,
                            child: const Padding(
                              padding: EdgeInsets.all(8),
                              child: Icon(
                                Icons.camera_alt_outlined,
                                size: 16,
                                color: Color(0xFFFFFAF6),
                              ),
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  TextButton(
                    onPressed: _showAvatarPicker,
                    child: const Text('Ganti foto profil'),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 14),
            Container(
              padding: const EdgeInsets.all(18),
              decoration: _profileSectionPanel(),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _sectionTitle('IDENTITAS'),
                  const SizedBox(height: 4),
                  Text(
                    'Bagikan sedikit tentang dirimu.',
                    style: _body(12, AppColors.homeSecondaryText),
                  ),
                  const SizedBox(height: 14),
                  _FormField(
                    controller: _name,
                    label: 'Nama tampilan',
                    validator: (value) => value == null || value.trim().isEmpty
                        ? 'Nama wajib diisi.'
                        : null,
                  ),
                  const SizedBox(height: 12),
                  _FormField(
                    controller: _username,
                    label: 'Nama pengguna',
                    validator: (value) =>
                        value == null ||
                            value.trim().isEmpty ||
                            value.trim() == '@'
                        ? 'Nama pengguna wajib diisi.'
                        : null,
                  ),
                  const SizedBox(height: 12),
                  _FormField(controller: _location, label: 'Lokasi'),
                  const SizedBox(height: 12),
                  TextFormField(
                    controller: _bio,
                    maxLines: 3,
                    maxLength: 160,
                    style: _body(14, AppColors.homePrimaryText),
                    decoration: InputDecoration(
                      labelText: 'Bio singkat',
                      filled: true,
                      fillColor: AppColors.homeBackground,
                      counterStyle: _body(10, AppColors.homeSecondaryText),
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(14),
                        borderSide: BorderSide.none,
                      ),
                      enabledBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(14),
                        borderSide: BorderSide.none,
                      ),
                      focusedBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(14),
                        borderSide: BorderSide(
                          color: AppColors.homeAccent.withValues(alpha: .8),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 14),
            Container(
              padding: const EdgeInsets.all(18),
              decoration: _profileSectionPanel(),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _sectionTitle('SELERA MUSIK'),
                  const SizedBox(height: 4),
                  Text(
                    'Pilih vibe dan artis yang sering kamu dengarkan.',
                    style: _body(12, AppColors.homeSecondaryText),
                  ),
                  const SizedBox(height: 10),
                  TextField(
                    onChanged: (value) => setState(
                      () => _genreFilter = value.trim().toLowerCase(),
                    ),
                    decoration: _profileSearchDecoration(
                      'Cari genre atau vibe',
                      Icons.tune_rounded,
                    ),
                  ),
                  const SizedBox(height: 12),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: [
                      for (final genre in _genreOptions.where(
                        (genre) => genre.toLowerCase().contains(_genreFilter),
                      ))
                        _ProfileGenreChip(
                          label: genre,
                          selected: _selectedGenres.contains(genre),
                          onTap: () => setState(() {
                            if (!_selectedGenres.add(genre))
                              _selectedGenres.remove(genre);
                          }),
                        ),
                    ],
                  ),
                  if (_genreOptions
                      .where(
                        (genre) => genre.toLowerCase().contains(_genreFilter),
                      )
                      .isEmpty)
                    Padding(
                      padding: const EdgeInsets.only(top: 8),
                      child: Text(
                        'Genre tidak ditemukan.',
                        style: _body(11, AppColors.homeSecondaryText),
                      ),
                    ),
                  const SizedBox(height: 18),
                  _sectionTitle('ARTIS FAVORIT'),
                  const SizedBox(height: 4),
                  Text(
                    'Cari artis dari katalog musik.',
                    style: _body(12, AppColors.homeSecondaryText),
                  ),
                  const SizedBox(height: 10),
                  AnimatedSize(
                    duration: AppMotion.stateDuration,
                    curve: AppMotion.easeOut,
                    child: Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: [
                        for (final artist in _selectedArtists.toList())
                          InputChip(
                            key: ValueKey(
                              'selected-favorite-artist-${artist.toLowerCase()}',
                            ),
                            avatar: _artistAvatar(
                              DemoArtistData.find(artist)?.imageUrl,
                              artist,
                              22,
                            ),
                            label: Text(_formatArtistName(artist)),
                            onDeleted: () =>
                                setState(() => _selectedArtists.remove(artist)),
                            deleteIconColor: AppColors.homeSecondaryText,
                            backgroundColor: AppColors.homeAccent.withValues(
                              alpha: .1,
                            ),
                          ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 12),
                  TextField(
                    controller: _artistSearch,
                    onChanged: _onArtistSearchChanged,
                    textInputAction: TextInputAction.search,
                    decoration:
                        _profileSearchDecoration(
                          'Cari nama artis',
                          Icons.search_rounded,
                        ).copyWith(
                          suffixIcon: _artistSearch.text.isEmpty
                              ? null
                              : IconButton(
                                  tooltip: 'Hapus pencarian',
                                  onPressed: () {
                                    _artistSearch.clear();
                                    _onArtistSearchChanged('');
                                  },
                                  icon: const Icon(Icons.close_rounded),
                                ),
                        ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    '${_selectedArtists.length}/$_maxFavoriteArtists artis dipilih',
                    style: _body(10, AppColors.homeSecondaryText),
                  ),
                  const SizedBox(height: 6),
                  AnimatedSwitcher(
                    duration: AppMotion.stateDuration,
                    switchInCurve: AppMotion.easeOut,
                    child: _artistSearchLoading
                        ? const _ArtistSearchSkeleton(
                            key: ValueKey('artist-search-loading'),
                          )
                        : _artistSearch.text.trim().length < 2
                        ? const SizedBox.shrink(
                            key: ValueKey('artist-search-idle'),
                          )
                        : _artistResults.isEmpty
                        ? Padding(
                            key: const ValueKey('artist-search-empty'),
                            padding: const EdgeInsets.symmetric(vertical: 12),
                            child: Text(
                              'Artis belum ditemukan. Coba kata kunci lain.',
                              style: _body(12, AppColors.homeSecondaryText),
                            ),
                          )
                        : Column(
                            key: const ValueKey('artist-search-results'),
                            children: [
                              for (final artist in _artistResults.take(8))
                                _ArtistSearchResultTile(
                                  artist: artist,
                                  selected: _selectedArtists.any(
                                    (name) =>
                                        name.toLowerCase() ==
                                        artist.name.toLowerCase(),
                                  ),
                                  disabled:
                                      _selectedArtists.length >=
                                          _maxFavoriteArtists &&
                                      !_selectedArtists.any(
                                        (name) =>
                                            name.toLowerCase() ==
                                            artist.name.toLowerCase(),
                                      ),
                                  onTap: () => _toggleFavoriteArtist(artist),
                                ),
                            ],
                          ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 14),
            Text(
              'Perubahan profil disimpan ke akunmu.',
              textAlign: TextAlign.center,
              style: _body(12, AppColors.homeSecondaryText),
            ),
          ],
        ),
      ),
    ],
  );
}

class EditMusicPreferencesScreen extends StatefulWidget {
  const EditMusicPreferencesScreen({super.key});
  @override
  State<EditMusicPreferencesScreen> createState() =>
      _EditMusicPreferencesScreenState();
}

class _EditMusicPreferencesScreenState
    extends State<EditMusicPreferencesScreen> {
  static const _allGenres = SupabaseService.supportedGenres;
  final _store = LocalProfileStore();
  Map<String, dynamic> _profile = {};
  final Set<String> _selected = {};
  bool _loading = true;
  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final value = await _store.load();
    if (!mounted) return;
    _profile = value;
    _selected.addAll(SupabaseService.normalizeGenres(value['genres']));
    setState(() => _loading = false);
  }

  Future<void> _save() async {
    if (_selected.isEmpty) {
      await AppFeedbackPopup.warning(
        context,
        title: 'Pilih Genre Favorit',
        message: 'Pilih minimal satu genre sebelum menyimpan preferensi.',
      );
      return;
    }
    _profile['genres'] = _selected.toList();
    try {
      await _store.save(_profile);
      var remoteFailed = false;
      if (SupabaseService.currentUser != null) {
        try {
          await SupabaseService.saveProfile(_profile);
        } catch (_) {
          remoteFailed = true;
        }
      }
      if (!mounted) return;
      await _showProfileToast(
        context,
        remoteFailed
            ? 'Preferensi tersimpan di perangkat; sinkron akun tertunda.'
            : 'Preferensi tersimpan.',
      );
      if (!mounted) return;
      context.pop();
    } catch (_) {
      if (mounted) {
        await _showProfileToast(
          context,
          'Preferensi belum berhasil disimpan. Coba lagi.',
          isError: true,
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) => _ProfileFormScaffold(
    title: 'PREFERENSI MUSIK',
    loading: _loading,
    onSave: _save,
    children: [
      Text(
        'Genre yang ingin kamu temukan',
        style: _body(16, AppColors.homePrimaryText, weight: FontWeight.w700),
      ),
      const SizedBox(height: 5),
      Text(
        'Pilih genre yang ingin tersimpan di profilmu.',
        style: _body(12, AppColors.homeSecondaryText),
      ),
      const SizedBox(height: 16),
      Wrap(
        spacing: 8,
        runSpacing: 8,
        children: _allGenres
            .map(
              (genre) => FilterChip(
                label: Text(genre),
                selected: _selected.contains(genre),
                onSelected: (value) => setState(() {
                  if (value) {
                    _selected.add(genre);
                  } else {
                    _selected.remove(genre);
                  }
                }),
                selectedColor: AppColors.homeAccent.withValues(alpha: .18),
                checkmarkColor: AppColors.homeAccent,
                backgroundColor: AppColors.homeSurface,
                side: BorderSide(
                  color: _selected.contains(genre)
                      ? AppColors.homeAccent
                      : AppColors.homeBorder,
                ),
                labelStyle: _body(
                  12,
                  _selected.contains(genre)
                      ? AppColors.homeAccent
                      : AppColors.homePrimaryText,
                ),
              ),
            )
            .toList(),
      ),
    ],
  );
}

class MyTicketsScreen extends StatefulWidget {
  const MyTicketsScreen({super.key});
  @override
  State<MyTicketsScreen> createState() => _MyTicketsScreenState();
}

class _MyTicketsScreenState extends State<MyTicketsScreen> {
  late Future<List<ConcertBooking>> _bookings;

  @override
  void initState() {
    super.initState();
    if (SupabaseService.currentUser == null) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted) return;
        requireAuthPrompt(context, redirectTo: RouteNames.myTickets);
        context.go(RouteNames.home);
      });
      _bookings = Future.value(const <ConcertBooking>[]);
    } else {
      _bookings = DemoBookingStore().getBookings(
        userId: SupabaseService.currentUser!.id,
      );
    }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    backgroundColor: AppColors.homeBackground,
    appBar: _profileAppBar(context, 'TIKET SAYA'),
    body: SafeArea(
      child: FutureBuilder<List<ConcertBooking>>(
        future: _bookings,
        builder: (context, snapshot) {
          if (snapshot.connectionState != ConnectionState.done) {
            return const Center(
              child: CircularProgressIndicator(color: AppColors.homeAccent),
            );
          }
          final bookings = snapshot.data ?? const <ConcertBooking>[];
          if (bookings.isEmpty) {
            return Center(
              child: Padding(
                padding: const EdgeInsets.all(28),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Icon(
                      Icons.confirmation_number_outlined,
                      size: 52,
                      color: AppColors.homeAccent,
                    ),
                    const SizedBox(height: 14),
                    Text(
                      'Belum ada pesanan.',
                      style: _body(
                        16,
                        AppColors.homePrimaryText,
                        weight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      'Pesanan yang tersimpan akan muncul di sini.',
                      textAlign: TextAlign.center,
                      style: _body(12, AppColors.homeSecondaryText),
                    ),
                    const SizedBox(height: 14),
                    TextButton(
                      onPressed: () => context.go(RouteNames.concerts),
                      child: const Text('JELAJAHI KONSER'),
                    ),
                  ],
                ),
              ),
            );
          }
          return ListView(
            padding: const EdgeInsets.all(20),
            children: [
              for (final booking in bookings)
                Builder(
                  builder: (context) {
                    final event = concertById(booking.concertId);
                    final title = event?.title ?? booking.concertTitle;
                    final eventTitle = title.isEmpty
                        ? 'Konser ${booking.concertId}'
                        : title;
                    return Card(
                      color: AppColors.homeSurface,
                      child: ListTile(
                        key: ValueKey('booking-${booking.id}'),
                        onTap: () => context.push(
                          RouteNames.ticketDetailPath(booking.id),
                        ),
                        leading: const Icon(
                          Icons.confirmation_number_outlined,
                          color: AppColors.homeAccent,
                        ),
                        title: Text(
                          eventTitle,
                          style: _body(
                            14,
                            AppColors.homePrimaryText,
                            weight: FontWeight.w700,
                          ),
                        ),
                        subtitle: Text(
                          '${booking.bookingMode} · ${booking.quantity} tiket\nKursi: ${booking.seatCodes.join(', ')}\nQR Bundle tidak dapat dipisah · ${formatRupiah(booking.total)} · Belum terverifikasi',
                          style: _body(11, AppColors.homeSecondaryText),
                        ),
                        isThreeLine: true,
                        trailing: const Icon(
                          Icons.chevron_right,
                          color: AppColors.homeSecondaryText,
                        ),
                      ),
                    );
                  },
                ),
            ],
          );
        },
      ),
    ),
  );
}

class SavedCollectionsScreen extends StatefulWidget {
  const SavedCollectionsScreen({super.key});
  @override
  State<SavedCollectionsScreen> createState() => _SavedCollectionsScreenState();
}

class _SavedCollectionsScreenState extends State<SavedCollectionsScreen> {
  Set<String> _saved = {};
  bool _loading = true;
  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final prefs = await SharedPreferences.getInstance();
    if (!mounted) return;
    setState(() {
      _saved =
          (prefs.getStringList(LocalProfileStore.savedCollectionsKey) ?? [])
              .toSet();
      _loading = false;
    });
  }

  Future<void> _toggle(String name) async {
    if (!requireAuthPrompt(context)) return;
    final next = {..._saved};
    if (!next.add(name)) next.remove(name);
    final prefs = await SharedPreferences.getInstance();
    await prefs.setStringList(
      LocalProfileStore.savedCollectionsKey,
      next.toList(),
    );
    if (mounted) setState(() => _saved = next);
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    backgroundColor: AppColors.homeBackground,
    appBar: _profileAppBar(context, 'KOLEKSI TERSIMPAN'),
    body: _loading
        ? const Center(
            child: CircularProgressIndicator(color: AppColors.homeAccent),
          )
        : ListView(
            padding: const EdgeInsets.all(20),
            children: [
              Text('KOLEKSI PUBLIK', style: _eyebrow()),
              const SizedBox(height: 6),
              Text(
                'Simpan koleksi yang ingin kamu kunjungi kembali.',
                style: _body(12, AppColors.homeSecondaryText),
              ),
              const SizedBox(height: 14),
              if (_saved.isEmpty ||
                  !localMusicCollections.any(
                    (item) => _saved.contains(item.name),
                  ))
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 24),
                  child: Text(
                    'Belum ada koleksi tersimpan. Jelajahi koleksi untuk menyimpannya di sini.',
                    style: _body(12, AppColors.homeSecondaryText),
                  ),
                ),
              for (final collection in localMusicCollections.where(
                (item) => _saved.contains(item.name),
              ))
                Padding(
                  padding: const EdgeInsets.only(bottom: 9),
                  child: Container(
                    decoration: _panel(),
                    child: ListTile(
                      onTap: () => context.push(
                        RouteNames.collectionDetailPath(collection.id),
                      ),
                      leading: const Icon(
                        Icons.library_music_outlined,
                        color: AppColors.homeAccent,
                      ),
                      title: Text(
                        collection.name,
                        style: _body(
                          14,
                          AppColors.homePrimaryText,
                          weight: FontWeight.w700,
                        ),
                      ),
                      subtitle: Text(
                        '${collection.owner} · ${collection.genre} · ${collection.itemCount} pilihan',
                        style: _body(11, AppColors.homeSecondaryText),
                      ),
                      trailing: IconButton(
                        tooltip: _saved.contains(collection.name)
                            ? 'Hapus dari tersimpan'
                            : 'Simpan koleksi',
                        onPressed: () => _toggle(collection.name),
                        icon: Icon(
                          _saved.contains(collection.name)
                              ? Icons.bookmark
                              : Icons.bookmark_add_outlined,
                          color: AppColors.homeAccent,
                        ),
                      ),
                    ),
                  ),
                ),
            ],
          ),
  );
}

class _GenreBadge extends StatelessWidget {
  const _GenreBadge({required this.label});
  final String label;

  @override
  Widget build(BuildContext context) => Container(
    key: ValueKey('profile-genre-$label'),
    padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 6),
    decoration: BoxDecoration(
      color: AppColors.homeSurface,
      borderRadius: BorderRadius.circular(999),
      border: Border.all(color: AppColors.homeAccent.withValues(alpha: .72)),
    ),
    child: Text(
      label,
      maxLines: 1,
      style: _body(11, AppColors.homePrimaryText, weight: FontWeight.w600),
    ),
  );
}

Future<void> _showProfileToast(
  BuildContext context,
  String message, {
  bool isError = false,
  String? title,
}) {
  if (isError) {
    return AppFeedbackPopup.error(
      context,
      title: title ?? 'Gagal Memperbarui',
      message: message,
    );
  } else {
    return AppFeedbackPopup.success(
      context,
      title: title ?? 'Berhasil',
      message: message,
      autoDismissAfter: const Duration(seconds: 2),
    );
  }
}

class _ProfileFormScaffold extends StatelessWidget {
  const _ProfileFormScaffold({
    required this.title,
    required this.loading,
    required this.onSave,
    required this.children,
    this.saving = false,
    this.stickySave = false,
  });
  final String title;
  final bool loading;
  final bool saving;
  final bool stickySave;
  final VoidCallback? onSave;
  final List<Widget> children;
  @override
  Widget build(BuildContext context) => Scaffold(
    backgroundColor: AppColors.homeBackground,
    appBar: _profileAppBar(
      context,
      title,
      action: stickySave
          ? null
          : TextButton(
              onPressed: loading ? null : onSave,
              child: const Text('SIMPAN'),
            ),
    ),
    bottomNavigationBar: stickySave && !loading
        ? SafeArea(
            top: false,
            child: Padding(
              padding: const EdgeInsets.fromLTRB(20, 10, 20, 14),
              child: AnimatedAppButton(
                onPressed: saving ? null : onSave,
                isLoading: saving,
                backgroundColor: AppColors.homeAccent,
                foregroundColor: const Color(0xFFFFFAF6),
                borderRadius: 16,
                height: 52,
                child: const Text(
                  'SIMPAN PERUBAHAN',
                  style: TextStyle(fontWeight: FontWeight.w700),
                ),
              ),
            ),
          )
        : null,
    body: SafeArea(
      child: loading
          ? const Center(
              child: CircularProgressIndicator(color: AppColors.homeAccent),
            )
          : ListView(padding: const EdgeInsets.all(20), children: children),
    ),
  );
}

class _FormField extends StatelessWidget {
  const _FormField({
    required this.controller,
    required this.label,
    this.validator,
  });
  final TextEditingController controller;
  final String label;
  final String? Function(String?)? validator;
  @override
  Widget build(BuildContext context) => TextFormField(
    key: ValueKey('profile-field-$label'),
    controller: controller,
    validator: validator,
    style: _body(14, AppColors.homePrimaryText),
    decoration: InputDecoration(
      labelText: label,
      labelStyle: _body(12, AppColors.homeSecondaryText),
      filled: true,
      fillColor: AppColors.homeBackground,
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: BorderSide.none,
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: BorderSide.none,
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: BorderSide(
          color: AppColors.homeAccent.withValues(alpha: .8),
        ),
      ),
    ),
  );
}

AppBar _profileAppBar(BuildContext context, String title, {Widget? action}) =>
    AppBar(
      backgroundColor: AppColors.homeBackground,
      foregroundColor: AppColors.homePrimaryText,
      title: Text(
        title,
        style: _body(13, AppColors.homePrimaryText, weight: FontWeight.w700),
      ),
      actions: action == null ? null : [action],
      leading: AppPressScale(
        child: IconButton(
          onPressed: () => context.pop(),
          icon: const Icon(Icons.arrow_back_rounded),
          tooltip: 'Kembali',
        ),
      ),
    );
BoxDecoration _panel() => BoxDecoration(
  color: AppColors.homeSurface,
  borderRadius: BorderRadius.circular(20),
  border: Border.all(color: AppColors.homeBorder),
);
BoxDecoration _profileSectionPanel() => BoxDecoration(
  color: AppColors.homeSurface,
  borderRadius: BorderRadius.circular(20),
  border: Border.all(color: AppColors.homeBorder.withValues(alpha: .7)),
);

InputDecoration _profileSearchDecoration(String hint, IconData icon) =>
    InputDecoration(
      hintText: hint,
      prefixIcon: Icon(icon, size: 19, color: AppColors.homeSecondaryText),
      filled: true,
      fillColor: AppColors.homeBackground,
      contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 13),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: BorderSide.none,
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: BorderSide.none,
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: BorderSide(
          color: AppColors.homeAccent.withValues(alpha: .8),
        ),
      ),
    );

Widget _artistAvatar(String? url, String name, double size) {
  final imageUrl = url?.trim() ?? '';
  if (imageUrl.startsWith('http')) {
    return ClipOval(
      child: Image.network(
        imageUrl,
        width: size,
        height: size,
        fit: BoxFit.cover,
        errorBuilder: (_, _, _) => _artistAvatarFallback(name, size),
      ),
    );
  }
  return _artistAvatarFallback(name, size);
}

Widget _artistAvatarFallback(String name, double size) => CircleAvatar(
  radius: size / 2,
  backgroundColor: AppColors.brandSubtleLight,
  child: Text(
    _artistInitials(name),
    style: _body(size * .34, AppColors.primary, weight: FontWeight.w700),
  ),
);

class _ProfileGenreChip extends StatelessWidget {
  const _ProfileGenreChip({
    required this.label,
    required this.selected,
    required this.onTap,
  });
  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => AppPressScale(
    child: AnimatedContainer(
      duration: AppMotion.stateDuration,
      curve: AppMotion.easeOut,
      decoration: BoxDecoration(
        color: selected
            ? AppColors.homeAccent.withValues(alpha: .14)
            : AppColors.homeBackground,
        borderRadius: BorderRadius.circular(999),
        border: Border.all(
          color: selected
              ? AppColors.homeAccent.withValues(alpha: .65)
              : AppColors.homeBorder,
        ),
      ),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(999),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (selected) ...[
                const Icon(
                  Icons.check_rounded,
                  size: 14,
                  color: AppColors.homeAccent,
                ),
                const SizedBox(width: 4),
              ],
              Text(
                label,
                style: _body(
                  11,
                  selected ? AppColors.homeAccent : AppColors.homePrimaryText,
                  weight: selected ? FontWeight.w700 : FontWeight.w500,
                ),
              ),
            ],
          ),
        ),
      ),
    ),
  );
}

class _ArtistSearchSkeleton extends StatelessWidget {
  const _ArtistSearchSkeleton({super.key});
  @override
  Widget build(BuildContext context) => const Padding(
    padding: EdgeInsets.symmetric(vertical: 8),
    child: Column(
      children: [
        _ArtistSkeletonRow(),
        SizedBox(height: 8),
        _ArtistSkeletonRow(),
      ],
    ),
  );
}

class _ArtistSkeletonRow extends StatelessWidget {
  const _ArtistSkeletonRow();
  @override
  Widget build(BuildContext context) => const Row(
    children: [
      AppSkeleton(width: 40, height: 40, borderRadius: 20),
      SizedBox(width: 10),
      Expanded(child: AppSkeleton(height: 14, borderRadius: 6)),
      SizedBox(width: 32),
      AppSkeleton(width: 28, height: 28, borderRadius: 14),
    ],
  );
}

class _ArtistSearchResultTile extends StatelessWidget {
  const _ArtistSearchResultTile({
    required this.artist,
    required this.selected,
    required this.disabled,
    required this.onTap,
  });
  final DemoArtistProfile artist;
  final bool selected;
  final bool disabled;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => Opacity(
    opacity: disabled ? .48 : 1,
    child: ListTile(
      contentPadding: const EdgeInsets.symmetric(horizontal: 4, vertical: 1),
      leading: _artistAvatar(artist.imageUrl, artist.name, 40),
      title: Text(
        artist.name,
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
        style: _body(13, AppColors.homePrimaryText, weight: FontWeight.w700),
      ),
      subtitle: Text(
        [
          artist.genre,
          artist.location,
        ].where((part) => part?.trim().isNotEmpty ?? false).join(' · '),
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
        style: _body(10, AppColors.homeSecondaryText),
      ),
      trailing: Icon(
        selected
            ? Icons.check_circle_rounded
            : Icons.add_circle_outline_rounded,
        color: selected ? AppColors.homeAccent : AppColors.homeSecondaryText,
      ),
      onTap: disabled ? null : onTap,
    ),
  );
}

Text _sectionTitle(String value) => Text(
  value,
  style: GoogleFonts.oswald(
    fontSize: 19,
    fontWeight: FontWeight.w600,
    color: AppColors.homePrimaryText,
  ),
);
TextStyle _display(double size) => GoogleFonts.oswald(
  fontSize: size,
  height: 1.08,
  fontWeight: FontWeight.w600,
  color: AppColors.homePrimaryText,
);
TextStyle _body(
  double size,
  Color color, {
  FontWeight weight = FontWeight.w400,
}) =>
    GoogleFonts.spaceGrotesk(fontSize: size, color: color, fontWeight: weight);
String _formatArtistName(String name) => name
    .trim()
    .split(RegExp(r'\s+'))
    .map(
      (part) =>
          part.isEmpty ? part : '${part[0].toUpperCase()}${part.substring(1)}',
    )
    .join(' ');

String _artistInitials(String name) => name
    .trim()
    .split(RegExp(r'\s+'))
    .where((part) => part.isNotEmpty)
    .take(2)
    .map((part) => part[0].toUpperCase())
    .join();

TextStyle _eyebrow() =>
    _body(10, AppColors.homeAccent, weight: FontWeight.w700);
