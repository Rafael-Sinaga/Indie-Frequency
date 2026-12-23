import 'package:flutter/foundation.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'indie_catalog_api_service.dart';
import '../../features/community/data/community_feed_data.dart';
import '../supabase/supabase_service.dart';
import 'taste_recommendation_service.dart';

class IndieCommunityService {
  IndieCommunityService({SupabaseClient? client}) : _clientOverride = client;

  static IndieCommunityService instance = IndieCommunityService();
  final SupabaseClient? _clientOverride;
  SupabaseClient? get _client => _clientOverride ?? SupabaseService.client;
  String? get currentUserId => _client?.auth.currentUser?.id;

  Future<UserFollowCounts> fetchFollowCounts(String profileId) async {
    final client = _client;
    if (client == null || profileId.trim().isEmpty) {
      return const UserFollowCounts(followers: 0, following: 0);
    }
    try {
      final rows = await client
          .from('profiles')
          .select('id, following_user_ids');
      var followers = 0;
      var following = 0;
      for (final row in rows.whereType<Map>()) {
        final id = _string(row['id']);
        final ids = _strings(row['following_user_ids']);
        if (id == profileId) following = ids.toSet().length;
        if (ids.contains(profileId)) followers++;
      }
      return UserFollowCounts(followers: followers, following: following);
    } catch (error) {
      debugPrint('Community follow counts unavailable: $error');
      return const UserFollowCounts(followers: 0, following: 0);
    }
  }

  Future<Set<String>> fetchFollowingUserIds(String profileId) async {
    final client = _client;
    if (client == null || profileId.trim().isEmpty) return <String>{};
    try {
      final row = await client
          .from('profiles')
          .select('following_user_ids')
          .eq('id', profileId)
          .maybeSingle();
      return _strings(row?['following_user_ids']).toSet();
    } catch (error) {
      debugPrint('Community follows unavailable: $error');
      return <String>{};
    }
  }

  Future<Map<String, String>?> fetchCurrentReplyAuthor() async {
    final client = _client;
    final user = client?.auth.currentUser;
    if (client == null || user == null) return null;
    try {
      final row = await client
          .from('profiles')
          .select('display_name, username, avatar_url')
          .eq('id', user.id)
          .maybeSingle();
      final metadata = user.userMetadata ?? const <String, dynamic>{};
      final name = _string(
        row?['display_name'],
        fallback: _string(
          metadata['display_name'],
          fallback: user.email?.split('@').first ?? 'Pendengar Indie',
        ),
      );
      final rawUsername = _string(
        row?['username'],
        fallback: _string(
          metadata['username'],
          fallback: user.email?.split('@').first ?? user.id,
        ),
      );
      final username = rawUsername.startsWith('@')
          ? rawUsername
          : '@$rawUsername';
      return {
        'user_id': user.id,
        'display_name': name,
        'username': username,
        'avatar_url':
            SupabaseService.normalizeAvatarUrl(row?['avatar_url']) ?? '',
      };
    } catch (error) {
      debugPrint('Reply author profile unavailable: $error');
      return null;
    }
  }

  Future<bool> setFollowingByUsername(
    String username, {
    required bool followed,
  }) async {
    final client = _client;
    final user = client?.auth.currentUser;
    final targetUsername = username.trim().replaceFirst(RegExp(r'^@'), '');
    if (client == null || user == null || targetUsername.isEmpty) return false;
    try {
      final target = await client
          .from('profiles')
          .select('id')
          .eq('username', targetUsername)
          .maybeSingle();
      final targetId = _string(target?['id']);
      if (targetId.isEmpty || targetId == user.id) return false;
      final own = await client
          .from('profiles')
          .select('following_user_ids')
          .eq('id', user.id)
          .maybeSingle();
      if (own == null) return false;
      final ids = _strings(own['following_user_ids']).toSet();
      if (followed) {
        ids.add(targetId);
      } else {
        ids.remove(targetId);
      }
      await client
          .from('profiles')
          .update({'following_user_ids': ids.toList(growable: false)})
          .eq('id', user.id);
      return true;
    } catch (error) {
      debugPrint('Community follow could not be saved: $error');
      return false;
    }
  }

  Future<List<UserTasteProfile>> fetchProfiles() async {
    final client = _client;
    if (client == null) return const [];
    try {
      final rows = await SupabaseService.fetchDiscoverableProfiles(
        client: client,
      );
      return List.unmodifiable(
        rows
            .whereType<Map>()
            .map((row) => _profile(Map<String, dynamic>.from(row)))
            .where((profile) => profile.id.isNotEmpty),
      );
    } catch (error) {
      debugPrint('Community profiles unavailable: $error');
      return const [];
    }
  }

  Future<List<CommunityPost>> fetchPosts({String? ownerId}) async {
    final client = _client;
    if (client == null) return const [];
    try {
      final rows = ownerId == null
          ? await client
                .from('community_posts')
                .select('*')
                .order('created_at', ascending: false)
                .limit(100)
          : await client
                .from('community_posts')
                .select('*')
                .eq('user_id', ownerId)
                .order('created_at', ascending: false);
      final maps = rows
          .whereType<Map>()
          .map((row) => Map<String, dynamic>.from(row))
          .toList();
      final authorIds = maps
          .map(_authorId)
          .where((id) => id.isNotEmpty)
          .toSet()
          .toList();
      final profiles = <String, Map<String, dynamic>>{};
      if (authorIds.isNotEmpty) {
        try {
          final profileRows = await client
              .from('profiles')
              .select('*')
              .inFilter('id', authorIds);
          for (final row in profileRows.whereType<Map>()) {
            final map = Map<String, dynamic>.from(row);
            profiles[_string(map['id'])] = map;
          }
        } catch (error) {
          debugPrint('Community author profiles unavailable: $error');
        }
      }
      final postsById = <String, _MappedCommunityPost>{};
      for (final row in maps) {
        final mapped = _post(row, profiles[_authorId(row)]);
        final id = mapped.value.id.trim();
        if (id.isEmpty) continue;
        final previous = postsById[id];
        if (previous == null || mapped.sortDate.isAfter(previous.sortDate)) {
          postsById[id] = mapped;
        }
      }
      final posts = postsById.values.toList()
        ..sort((a, b) => b.sortDate.compareTo(a.sortDate));
      return List.unmodifiable(posts.map((post) => post.value));
    } catch (error) {
      debugPrint('Community posts unavailable: $error');
      return const [];
    }
  }

  Future<UserTasteProfile?> fetchProfile(String profileId) async {
    final client = _client;
    if (client == null || profileId.isEmpty) return null;
    try {
      final row = await client
          .from('profiles')
          .select('*')
          .eq('id', profileId)
          .maybeSingle();
      return row == null ? null : _profile(Map<String, dynamic>.from(row));
    } catch (error) {
      debugPrint('Community profile unavailable: $error');
      return null;
    }
  }

  Future<bool> createPost(
    String content, {
    String? trackTitle,
    String? artistName,
    IndieCatalogTrack? track,
  }) async {
    final client = _client;
    final user = client?.auth.currentUser;
    final text = content.trim();
    if (client == null || user == null || text.isEmpty) return false;
    try {
      final attachment = track;
      final postContent = attachment != null
          ? '$text\n\n♫ ${attachment.title} · ${attachment.artistName}'
          : trackTitle?.trim().isNotEmpty == true
          ? '$text\n\n♫ ${trackTitle!.trim()}${artistName?.trim().isNotEmpty == true ? ' · ${artistName!.trim()}' : ''}'
          : text;
      final row = <String, dynamic>{'user_id': user.id, 'content': postContent};
      if (attachment != null) {
        row.addAll({
          'track_id': attachment.id,
          'track_title': attachment.title,
          'artist_name': attachment.artistName,
          'cover_url': attachment.artworkUrl,
          'audio_url': attachment.audioUrl,
        });
      }
      await client.from('community_posts').insert(row);
      return true;
    } catch (error) {
      debugPrint('Community post could not be published: $error');
      return false;
    }
  }

  static UserTasteProfile _profile(Map<String, dynamic> row) {
    final genres = SupabaseService.normalizeGenres(
      row['favorite_genres'] ?? row['preferred_genres'] ?? row['genres'],
    );
    final followed = SupabaseService.normalizeArtistNames(
      row['followed_artists'] ?? row['favorite_artists'],
    );
    final savedTracks = _strings(row['saved_track_ids'] ?? row['saved_tracks']);
    final id = _string(row['id'] ?? row['user_id']);
    final username = _string(row['username'], fallback: id);
    return UserTasteProfile(
      id: id,
      displayName: _string(
        row['display_name'] ?? row['full_name'] ?? row['name'],
        fallback: username,
      ),
      username: username.startsWith('@') ? username : '@$username',
      avatarUrl: SupabaseService.normalizeAvatarUrl(
        row['avatar_url'] ??
            row['avatarUrl'] ??
            row['profile_image_url'] ??
            row['image_url'],
      ),
      bio: _nullable(row['bio']),
      preferredGenres: genres,
      followedArtists: followed,
      savedTrackIds: savedTracks,
    );
  }

  static _MappedCommunityPost _post(
    Map<String, dynamic> row,
    Map<String, dynamic>? profile,
  ) {
    final embedded = row['author'] ?? row['profile'] ?? row['profiles'];
    final authorData =
        profile ??
        (embedded is Map
            ? Map<String, dynamic>.from(embedded)
            : const <String, dynamic>{});
    final name = _string(
      row['author_name'] ??
          authorData['display_name'] ??
          authorData['name'] ??
          row['username'],
      fallback: 'Pendengar Indie',
    );
    final timestampRaw = _string(row['created_at'] ?? row['timestamp']);
    final timestamp = DateTime.tryParse(timestampRaw)?.toLocal();
    final caption = _string(
      row['content'] ?? row['caption'] ?? row['body'] ?? row['text'],
    );
    final kind = switch (_string(
      row['kind'] ?? row['type'] ?? row['category'],
    ).toLowerCase()) {
      'album' || 'temuan album' => CommunityPostKind.album,
      'concert' || 'gig' => CommunityPostKind.concert,
      'collection' => CommunityPostKind.collection,
      _ => CommunityPostKind.thought,
    };
    final trackTitle = _nullable(
      row['track_title'] ?? row['trackTitle'] ?? row['media_title'],
    );
    final artistName = _nullable(row['artist_name'] ?? row['artistName']);
    final image = _remoteUrl(
      row['image_url'] ?? row['media_url'] ?? row['poster_url'],
    );
    final cover = _remoteUrl(
      row['cover_url'] ??
          row['coverUrl'] ??
          row['artwork_url'] ??
          row['artworkUrl'] ??
          image,
    );
    final hasAttachment = trackTitle != null || row['collection_name'] != null;
    final attachment = hasAttachment
        ? CommunityPostAttachment(
            kind: row['collection_name'] != null
                ? CommunityAttachmentKind.collection
                : CommunityAttachmentKind.musicTrack,
            title: _string(trackTitle ?? row['collection_name']),
            subtitle: _string(artistName ?? row['subtitle']),
            meta: _string(row['meta']),
            coverAsset: cover,
            trackId: _nullable(row['track_id'] ?? row['trackId']),
            audioUrl: _nullable(
              row['audio_url'] ??
                  row['audioUrl'] ??
                  row['preview_url'] ??
                  row['previewUrl'],
            ),
          )
        : null;
    final post = CommunityPost(
      id: _string(row['id'] ?? row['post_id'], fallback: timestampRaw),
      kind: kind,
      author: name,
      authorHandle: _nullable(authorData['username'] ?? row['author_username']),
      avatarAsset: SupabaseService.normalizeAvatarUrl(
        authorData['avatar_url'] ??
            authorData['avatarUrl'] ??
            authorData['profile_image_url'],
      ),
      timestamp: timestamp == null
          ? 'Waktu tidak tersedia'
          : _relativeTime(timestamp),
      caption: caption,
      mediaAsset: image,
      mediaTitle: _nullable(row['media_title'] ?? row['title']),
      isFollowed: false,
      likes: _int(row['likes_count'] ?? row['likes']),
      comments: _int(row['comments_count'] ?? row['comments']),
      attachment: attachment,
      trackId: _nullable(row['track_id'] ?? row['trackId']),
      audioUrl: _nullable(
        row['audio_url'] ??
            row['audioUrl'] ??
            row['preview_url'] ??
            row['previewUrl'],
      ),
      ownerId: _nullable(
        row['user_id'] ?? row['author_id'] ?? row['profile_id'],
      ),
    );
    return _MappedCommunityPost(
      post,
      timestamp ?? DateTime.fromMillisecondsSinceEpoch(0),
    );
  }

  static String _authorId(Map<String, dynamic> row) =>
      _string(row['user_id'] ?? row['author_id'] ?? row['profile_id']);
  static String _string(Object? value, {String fallback = ''}) =>
      value?.toString().trim().isNotEmpty == true
      ? value.toString().trim()
      : fallback;
  static String? _nullable(Object? value) =>
      _string(value).isEmpty ? null : _string(value);
  static String? _remoteUrl(Object? value) {
    final raw = _string(value);
    final uri = Uri.tryParse(raw);
    return uri != null && (uri.scheme == 'https' || uri.scheme == 'http')
        ? raw
        : null;
  }

  static int _int(Object? value) =>
      value is num ? value.round() : int.tryParse(_string(value)) ?? 0;
  static List<String> _strings(Object? value) =>
      SupabaseService.parsePostgresTextArray(value);
  static String _relativeTime(DateTime date) {
    final elapsed = DateTime.now().difference(date);
    if (elapsed.inMinutes < 1) return 'Baru saja';
    if (elapsed.inHours < 1) return '${elapsed.inMinutes} menit lalu';
    if (elapsed.inDays < 1) return '${elapsed.inHours} jam lalu';
    return '${elapsed.inDays} hari lalu';
  }
}

class UserFollowCounts {
  const UserFollowCounts({required this.followers, required this.following});
  final int followers;
  final int following;
}

class _MappedCommunityPost {
  const _MappedCommunityPost(this.value, this.sortDate);
  final CommunityPost value;
  final DateTime sortDate;
}
