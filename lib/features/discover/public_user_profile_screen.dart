import 'dart:async';

import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:go_router/go_router.dart';

import '../../app/router/router_names.dart';
import '../../app/theme/app_colors.dart';
import '../../app/theme/app_decorations.dart';
import '../../core/auth/auth_gate.dart';
import '../../core/services/indie_community_service.dart';
import '../../core/services/in_app_audio_player_service.dart';
import '../../core/services/taste_recommendation_service.dart';
import '../chat/services/chat_service.dart';
import '../community/data/community_feed_data.dart';
import '../profile/widgets/followed_artist_cards.dart';
import '../../shared/widgets/app_feedback_popup.dart';
import '../../shared/widgets/animated_follow_button.dart';
import '../../shared/widgets/catalog_empty_state.dart';
import '../../shared/widgets/profile_avatar.dart';
import 'data/discover_people_data.dart';
import 'widgets/shared_taste_badges.dart';

class PublicUserProfileScreen extends StatefulWidget {
  const PublicUserProfileScreen({
    required this.person,
    this.initialFollowed = false,
    this.onFollowChanged,
    super.key,
  });

  final DiscoverPerson person;
  final bool initialFollowed;
  final FutureOr<void> Function(bool)? onFollowChanged;

  @override
  State<PublicUserProfileScreen> createState() =>
      _PublicUserProfileScreenState();
}

class _PublicUserProfileScreenState extends State<PublicUserProfileScreen> {
  late DiscoverPerson _person = widget.person;
  late bool _followed = widget.initialFollowed;
  late Future<UserFollowCounts> _followCounts = _loadFollowCounts();
  late Future<List<CommunityPost>> _userPosts = IndieCommunityService.instance
      .fetchPosts(ownerId: widget.person.id);
  bool _followLoading = false;
  bool _followStatusLoading = true;
  bool _openingChat = false;

  @override
  void initState() {
    super.initState();
    _hydrateProfile();
    _hydrateFollowing();
  }

  Future<void> _hydrateProfile() async {
    final service = IndieCommunityService.instance;
    final profile = await service.fetchProfile(widget.person.id);
    final currentId = service.currentUserId;
    final currentProfile = currentId == null
        ? null
        : await service.fetchProfile(currentId);
    if (profile != null && mounted) {
      final match = currentProfile == null
          ? null
          : const TasteRecommendationService()
                .rankFriendSuggestions(
                  currentUser: currentProfile,
                  candidates: [profile],
                )
                .firstOrNull;
      // Keep the already loaded match score while the current user's profile
      // is unavailable or the refreshed profiles produce no match yet.
      setState(
        () => _person = DiscoverPerson(
          profile: profile,
          match: match ?? _person.match,
        ),
      );
    }
  }

  Future<void> _hydrateFollowing() async {
    final userId = IndieCommunityService.instance.currentUserId;
    if (userId == null) {
      if (mounted) setState(() => _followStatusLoading = false);
      return;
    }
    final ids = await IndieCommunityService.instance.fetchFollowingUserIds(
      userId,
    );
    if (mounted)
      setState(() {
        _followed = ids.contains(widget.person.id);
        _followStatusLoading = false;
      });
  }

  Future<UserFollowCounts> _loadFollowCounts() =>
      IndieCommunityService.instance.fetchFollowCounts(widget.person.id);

  Future<void> _toggleFollow() async {
    if (!requireAuthPrompt(context)) return;
    if (_followLoading) return;
    final next = !_followed;
    setState(() => _followLoading = true);
    final saved = await IndieCommunityService.instance.setFollowingByUsername(
      widget.person.username,
      followed: next,
    );
    if (!mounted) return;
    setState(() => _followLoading = false);
    if (!saved) {
      AppFeedbackPopup.info(
        context,
        title: 'Gagal menyimpan',
        message: 'Perubahan mengikuti tidak dapat disimpan. Coba lagi.',
      );
      return;
    }
    setState(() {
      _followed = next;
      _followCounts = _loadFollowCounts();
    });
    final username = widget.person.username.startsWith('@')
        ? widget.person.username
        : '@${widget.person.username}';
    AppFeedbackPopup.info(
      context,
      title: next ? 'Mengikuti' : 'Berhenti Mengikuti',
      message: next
          ? 'Sekarang mengikuti $username'
          : 'Berhenti mengikuti $username',
      autoDismissAfter: const Duration(seconds: 2),
    );
    await widget.onFollowChanged?.call(next);
    if (mounted) setState(() => _followCounts = _loadFollowCounts());
  }

  Future<void> _openChat(DiscoverPerson person) async {
    if (_openingChat) return;
    setState(() => _openingChat = true);
    try {
      final conversationId = await ChatService.instance.getOrCreateDm(
        person.id,
      );
      if (!mounted) return;
      await context.push<void>(
        RouteNames.chatRoomPath(conversationId),
        extra: {
          'peerName': person.name,
          'peerUsername': person.username,
          'peerAvatarUrl': person.avatarUrl,
        },
      );
    } catch (error) {
      if (mounted) {
        AppFeedbackPopup.info(
          context,
          title: 'Chat belum tersedia',
          message: 'Percakapan tidak dapat dibuka: $error',
        );
      }
    } finally {
      if (mounted) setState(() => _openingChat = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final person = _person;
    return Scaffold(
      backgroundColor: AppColors.homeBackground,
      appBar: AppBar(
        backgroundColor: AppColors.homeBackground,
        foregroundColor: AppColors.homePrimaryText,
        title: Text(
          'PROFIL PENGGUNA',
          style: GoogleFonts.oswald(fontSize: 18, fontWeight: FontWeight.w700),
        ),
      ),
      body: ValueListenableBuilder<TrackItem?>(
        valueListenable: InAppAudioPlayerService.instance.activeTrackNotifier,
        builder: (context, activeTrack, _) => ListView(
          padding: EdgeInsets.fromLTRB(
            20,
            20,
            20,
            MediaQuery.of(context).padding.bottom +
                100 +
                (activeTrack == null ? 0 : 96),
          ),
          children: [
            Container(
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(
                color: AppColors.homeSurface,
                borderRadius: BorderRadius.circular(20),
                boxShadow: [
                  BoxShadow(
                    color: AppColors.homePrimaryText.withValues(alpha: .045),
                    blurRadius: 18,
                    offset: const Offset(0, 6),
                  ),
                ],
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      _ProfileAvatar(url: person.avatarUrl, name: person.name),
                      const SizedBox(width: 14),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              person.name,
                              style: GoogleFonts.oswald(
                                fontSize: 24,
                                height: 1.1,
                                fontWeight: FontWeight.w700,
                                color: AppColors.homePrimaryText,
                              ),
                            ),
                            const SizedBox(height: 2),
                            Text(
                              person.username,
                              style: GoogleFonts.spaceGrotesk(
                                fontSize: 13,
                                color: AppColors.homeSecondaryText,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 14),
                  Text(
                    person.bio?.trim().isNotEmpty == true
                        ? person.bio!
                        : 'Bio belum ditambahkan.',
                    style: GoogleFonts.spaceGrotesk(
                      fontSize: 13.5,
                      height: 1.55,
                      color: AppColors.homePrimaryText,
                    ),
                  ),
                  const SizedBox(height: 16),
                  FutureBuilder<UserFollowCounts>(
                    future: _followCounts,
                    builder: (context, snapshot) => Row(
                      children: [
                        Text(
                          'Pengikut  ${snapshot.data?.followers ?? 0}',
                          style: GoogleFonts.spaceGrotesk(
                            fontSize: 12,
                            color: AppColors.homePrimaryText,
                          ),
                        ),
                        const SizedBox(width: 18),
                        Text(
                          'Mengikuti  ${snapshot.data?.following ?? 0}',
                          style: GoogleFonts.spaceGrotesk(
                            fontSize: 12,
                            color: AppColors.homePrimaryText,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 12),
                  Row(
                    children: [
                      Expanded(
                        child: AnimatedFollowButton(
                          isFollowing: _followed,
                          matchScore: person.score,
                          onPressed: _followLoading || _followStatusLoading
                              ? null
                              : _toggleFollow,
                          isLoading: _followLoading || _followStatusLoading,
                          height: 48,
                          fontSize: 14,
                        ),
                      ),
                      const SizedBox(width: 10),
                      SizedBox.square(
                        dimension: 48,
                        child: DecoratedBox(
                          decoration: AppDecorations.glossySecondaryButton(
                            radius: 999,
                          ),
                          child: Material(
                            type: MaterialType.transparency,
                            child: InkWell(
                              onTap: _openingChat
                                  ? null
                                  : () => _openChat(person),
                              customBorder: const CircleBorder(),
                              child: Center(
                                child: _openingChat
                                    ? const SizedBox.square(
                                        dimension: 18,
                                        child: CircularProgressIndicator(
                                          strokeWidth: 2,
                                          color: AppColors.crimson,
                                        ),
                                      )
                                    : const Icon(
                                        Icons.chat_bubble_outline_rounded,
                                        color: AppColors.crimson,
                                        size: 20,
                                      ),
                              ),
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
            const SizedBox(height: 20),
            if (person.match != null)
              Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: const Color(0xFFFFFDF9),
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: AppColors.homeBorder),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      '${person.score}% KECOCOKAN SELERA',
                      style: GoogleFonts.oswald(
                        fontSize: 17,
                        fontWeight: FontWeight.w700,
                        color: AppColors.crimson,
                      ),
                    ),
                    const SizedBox(height: 8),
                    if (person.match?.sharedTasteBadges.isNotEmpty != true)
                      const Text('Belum ada artis atau genre yang sama.')
                    else
                      SharedTasteBadges(
                        labels: person.match!.sharedTasteBadges,
                      ),
                  ],
                ),
              )
            else
              CatalogEmptyState(title: 'Kecocokan selera belum tersedia'),
            const SizedBox(height: 20),
            _ProfileSection(
              title: 'GENRE FAVORIT',
              child: person.genres.isEmpty
                  ? const CatalogEmptyState(title: 'Belum ada genre favorit')
                  : Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: [
                        for (final genre in person.genres)
                          Chip(label: Text(genre)),
                      ],
                    ),
            ),
            const SizedBox(height: 14),
            _ProfilePostsSection(future: _userPosts),
            const SizedBox(height: 18),
            _FollowedArtistsSection(userId: widget.person.id),
          ],
        ),
      ),
    );
  }
}

class _FollowedArtistsSection extends StatelessWidget {
  const _FollowedArtistsSection({required this.userId});
  final String userId;

  @override
  Widget build(BuildContext context) => _ProfileSection(
    title: 'BAND/MUSISI YANG DIIKUTI',
    child: FutureBuilder(
      future: IndieCommunityService.instance.fetchProfile(userId),
      builder: (context, snapshot) {
        final seen = <String>{};
        final artists = (snapshot.data?.followedArtists ?? const <String>[])
            .map((name) => name.trim())
            .where((name) => name.isNotEmpty && seen.add(name.toLowerCase()))
            .toList(growable: false);
        if (snapshot.connectionState != ConnectionState.done) {
          return const SizedBox(height: 100);
        }
        if (artists.isEmpty) {
          return const CatalogEmptyState(
            title: 'Belum ada band/musisi yang diikuti.',
          );
        }
        return FollowedArtistCards(artists: artists);
      },
    ),
  );
}

class _ProfilePostsSection extends StatelessWidget {
  const _ProfilePostsSection({required this.future});
  final Future<List<CommunityPost>> future;
  @override
  Widget build(BuildContext context) => _ProfileSection(
    title: 'POSTINGAN / AKTIVITAS MUSIK',
    child: FutureBuilder<List<CommunityPost>>(
      future: future,
      builder: (context, snapshot) {
        final posts = snapshot.data ?? const <CommunityPost>[];
        if (snapshot.connectionState != ConnectionState.done)
          return const SizedBox(height: 12);
        if (posts.isEmpty)
          return const CatalogEmptyState(title: 'Belum ada aktivitas musik.');
        return Column(
          children: [
            for (final post in posts)
              Container(
                width: double.infinity,
                margin: const EdgeInsets.only(bottom: 8),
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: AppColors.homeBackground,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      post.caption,
                      style: GoogleFonts.spaceGrotesk(
                        fontSize: 13,
                        height: 1.4,
                        color: AppColors.homePrimaryText,
                      ),
                    ),
                    const SizedBox(height: 5),
                    Text(
                      post.timestamp,
                      style: GoogleFonts.spaceGrotesk(
                        fontSize: 10,
                        color: AppColors.homeSecondaryText,
                      ),
                    ),
                  ],
                ),
              ),
          ],
        );
      },
    ),
  );
}

class _ProfileSection extends StatelessWidget {
  const _ProfileSection({required this.title, required this.child});
  final String title;
  final Widget child;
  @override
  Widget build(BuildContext context) => Container(
    width: double.infinity,
    padding: const EdgeInsets.all(16),
    decoration: AppDecorations.glossyCard(radius: 16),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          title,
          style: GoogleFonts.oswald(
            fontSize: 16,
            fontWeight: FontWeight.w700,
            color: AppColors.homePrimaryText,
          ),
        ),
        const SizedBox(height: 10),
        child,
      ],
    ),
  );
}

class _ProfileAvatar extends StatelessWidget {
  const _ProfileAvatar({required this.url, required this.name});
  final String? url;
  final String name;
  @override
  Widget build(BuildContext context) =>
      ProfileAvatar(size: 60, displayName: name, avatarUrl: url);
}
