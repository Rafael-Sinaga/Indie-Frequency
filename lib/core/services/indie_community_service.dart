import 'package:flutter/foundation.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../features/community/data/community_feed_data.dart';
import '../supabase/supabase_service.dart';
import 'taste_recommendation_service.dart';

/// Reads and publishes community content through the signed-in Supabase client.
/// Reads return empty lists on missing tables, RLS denial, or offline errors.
/// Publishing deliberately requires an authenticated Supabase user.
class IndieCommunityService {
  IndieCommunityService({SupabaseClient? client}) : _clientOverride = client;

  static IndieCommunityService instance = IndieCommunityService();
  final SupabaseClient? _clientOverride;
  SupabaseClient? get _client => _clientOverride ?? SupabaseService.client;

  Future<List<UserTasteProfile>> fetchProfiles() async {
    final client = _client;
    if (client == null) return const [];
    try {
      final rows = await client.from('profiles').select('*').limit(100);
      return List.unmodifiable(rows.whereType<Map>()
          .map((row) => _profile(Map<String, dynamic>.from(row)))
          .where((profile) => profile.id.isNotEmpty));
    } catch (error) {
      debugPrint('Community profiles unavailable: $error');
      return const [];
    }
  }

  Future<List<CommunityPost>> fetchPosts() async {
    final client = _client;
    if (client == null) return const [];
    try {
      final rows = await client.from('community_posts').select('*')
          .order('created_at', ascending: false).limit(100);
      final maps = rows.whereType<Map>().map((row) => Map<String, dynamic>.from(row)).toList();
      final authorIds = maps.map(_authorId).where((id) => id.isNotEmpty).toSet().toList();
      final profiles = <String, Map<String, dynamic>>{};
      if (authorIds.isNotEmpty) {
        try {
          final profileRows = await client.from('profiles').select('*').inFilter('id', authorIds);
          for (final row in profileRows.whereType<Map>()) {
            final map = Map<String, dynamic>.from(row);
            profiles[_string(map['id'])] = map;
          }
        } catch (error) {
          debugPrint('Community author profiles unavailable: $error');
        }
      }
      final posts = maps.map((row) => _post(row, profiles[_authorId(row)])).toList()
        ..sort((a, b) => b.sortDate.compareTo(a.sortDate));
      return List.unmodifiable(posts.map((post) => post.value));
    } catch (error) {
      debugPrint('Community posts unavailable: $error');
      return const [];
    }
  }

  Future<bool> createPost(String content, {String? trackTitle, String? artistName}) async {
    final client = _client;
    final user = client?.auth.currentUser;
    final text = content.trim();
    if (client == null || user == null || text.isEmpty) return false;
    try {
      await client.from('community_posts').insert({
        'user_id': user.id,
        'content': trackTitle?.trim().isNotEmpty == true
            ? '$text\n\n♫ ${trackTitle!.trim()}${artistName?.trim().isNotEmpty == true ? ' · ${artistName!.trim()}' : ''}'
            : text,
      });
      return true;
    } catch (error) {
      debugPrint('Community post could not be published: $error');
      return false;
    }
  }

  static UserTasteProfile _profile(Map<String, dynamic> row) {
    final genres = _strings(row['favorite_genres'] ?? row['preferred_genres'] ?? row['genres']);
    final followed = _strings(row['followed_artists'] ?? row['favorite_artists']);
    final savedTracks = _strings(row['saved_track_ids'] ?? row['saved_tracks']);
    final id = _string(row['id'] ?? row['user_id']);
    final username = _string(row['username'], fallback: id);
    return UserTasteProfile(
      id: id,
      displayName: _string(row['display_name'] ?? row['full_name'] ?? row['name'], fallback: username),
      username: username.startsWith('@') ? username : '@$username',
      avatarUrl: _remoteUrl(row['avatar_url'] ?? row['avatarUrl'] ?? row['profile_image_url'] ?? row['image_url']),
      bio: _nullable(row['bio']),
      preferredGenres: genres,
      followedArtists: followed,
      savedTrackIds: savedTracks,
    );
  }

  static _MappedCommunityPost _post(Map<String, dynamic> row, Map<String, dynamic>? profile) {
    final embedded = row['author'] ?? row['profile'] ?? row['profiles'];
    final authorData = profile ?? (embedded is Map ? Map<String, dynamic>.from(embedded) : const <String, dynamic>{});
    final name = _string(row['author_name'] ?? authorData['display_name'] ?? authorData['name'] ?? row['username'], fallback: 'Pendengar Indie');
    final timestampRaw = _string(row['created_at'] ?? row['timestamp']);
    final timestamp = DateTime.tryParse(timestampRaw)?.toLocal();
    final caption = _string(row['content'] ?? row['caption'] ?? row['body'] ?? row['text']);
    final kind = switch (_string(row['kind'] ?? row['type'] ?? row['category']).toLowerCase()) {
      'album' || 'temuan album' => CommunityPostKind.album,
      'concert' || 'gig' => CommunityPostKind.concert,
      'collection' => CommunityPostKind.collection,
      _ => CommunityPostKind.thought,
    };
    final trackTitle = _nullable(row['track_title'] ?? row['media_title']);
    final artistName = _nullable(row['artist_name']);
    final image = _remoteUrl(row['image_url'] ?? row['media_url'] ?? row['poster_url']);
    final cover = _remoteUrl(row['cover_url'] ?? row['artwork_url'] ?? image);
    final hasAttachment = trackTitle != null || row['collection_name'] != null;
    final attachment = hasAttachment
        ? CommunityPostAttachment(
            kind: row['collection_name'] != null ? CommunityAttachmentKind.collection : CommunityAttachmentKind.musicTrack,
            title: _string(trackTitle ?? row['collection_name']),
            subtitle: _string(artistName ?? row['subtitle']),
            meta: _string(row['meta']),
            coverAsset: cover,
            trackId: _nullable(row['track_id']),
          )
        : null;
    final post = CommunityPost(
      id: _string(row['id'] ?? row['post_id'], fallback: timestampRaw),
      kind: kind,
      author: name,
      authorHandle: _nullable(authorData['username'] ?? row['author_username']),
      avatarAsset: _remoteUrl(authorData['avatar_url'] ?? authorData['avatarUrl'] ?? authorData['profile_image_url']),
      timestamp: timestamp == null ? 'Waktu tidak tersedia' : _relativeTime(timestamp),
      caption: caption,
      mediaAsset: image,
      mediaTitle: _nullable(row['media_title'] ?? row['title']),
      isFollowed: false,
      likes: _int(row['likes_count'] ?? row['likes']),
      comments: _int(row['comments_count'] ?? row['comments']),
      attachment: attachment,
      trackId: _nullable(row['track_id']),
    );
    return _MappedCommunityPost(post, timestamp ?? DateTime.fromMillisecondsSinceEpoch(0));
  }

  static String _authorId(Map<String, dynamic> row) => _string(row['user_id'] ?? row['author_id'] ?? row['profile_id']);
  static String _string(Object? value, {String fallback = ''}) => value?.toString().trim().isNotEmpty == true ? value.toString().trim() : fallback;
  static String? _nullable(Object? value) => _string(value).isEmpty ? null : _string(value);
  static String? _remoteUrl(Object? value) {
    final raw = _string(value);
    final uri = Uri.tryParse(raw);
    return uri != null && (uri.scheme == 'https' || uri.scheme == 'http') ? raw : null;
  }
  static int _int(Object? value) => value is num ? value.round() : int.tryParse(_string(value)) ?? 0;
  static List<String> _strings(Object? value) => value is List ? value.whereType<String>().map((item) => item.trim()).where((item) => item.isNotEmpty).toList(growable: false) : const [];
  static String _relativeTime(DateTime date) {
    final elapsed = DateTime.now().difference(date);
    if (elapsed.inMinutes < 1) return 'Baru saja';
    if (elapsed.inHours < 1) return '${elapsed.inMinutes} menit lalu';
    if (elapsed.inDays < 1) return '${elapsed.inHours} jam lalu';
    return '${elapsed.inDays} hari lalu';
  }
}

class _MappedCommunityPost {
  const _MappedCommunityPost(this.value, this.sortDate);
  final CommunityPost value;
  final DateTime sortDate;
}
