import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../features/community/data/community_feed_data.dart';
import '../supabase/supabase_service.dart';

class LocalStoryStore {
  static const _storiesKey = 'community_stories_v1';
  static const _viewsKey = 'community_story_views_v1';

  Future<List<CommunityStory>> loadActiveStories({DateTime? now}) async {
    final prefs = await SharedPreferences.getInstance();
    final values = prefs.getStringList(_storiesKey) ?? const <String>[];
    final time = now ?? DateTime.now();
    final active = <CommunityStory>[];
    final retained = <String>[];
    for (final value in values) {
      try {
        final story = IndieStoryService.parseStory(
          jsonDecode(value) as Map<String, dynamic>,
          now: time,
        );
        if (story != null && story.isActive) {
          active.add(story);
          retained.add(jsonEncode(IndieStoryService.storyToJson(story)));
        }
      } catch (_) {}
    }
    if (retained.length != values.length)
      await prefs.setStringList(_storiesKey, retained);
    return active;
  }

  Future<void> save(CommunityStory story) async {
    final prefs = await SharedPreferences.getInstance();
    final current = await loadActiveStories();
    final byId = <String, CommunityStory>{
      for (final item in current) item.id: item,
    };
    byId[story.id] = story;
    await prefs.setStringList(
      _storiesKey,
      byId.values
          .map((item) => jsonEncode(IndieStoryService.storyToJson(item)))
          .toList(),
    );
  }

  Future<void> delete(String storyId) async {
    final prefs = await SharedPreferences.getInstance();
    final stories = await loadActiveStories();
    await prefs.setStringList(
      _storiesKey,
      stories
          .where((item) => item.id != storyId)
          .map((item) => jsonEncode(IndieStoryService.storyToJson(item)))
          .toList(),
    );
  }

  Future<Set<String>> viewedStoryIds(String viewerId) async {
    final prefs = await SharedPreferences.getInstance();
    try {
      final decoded =
          jsonDecode(prefs.getString(_viewsKey) ?? '{}')
              as Map<String, dynamic>;
      return (decoded[viewerId] as List? ?? const [])
          .whereType<String>()
          .toSet();
    } catch (_) {
      return <String>{};
    }
  }

  Future<bool> recordViewLocally(
    String storyId,
    String viewerId,
    String viewerName,
  ) async {
    final prefs = await SharedPreferences.getInstance();
    try {
      final decoded =
          jsonDecode(prefs.getString(_viewsKey) ?? '{}')
              as Map<String, dynamic>;
      final records = (decoded[storyId] as List? ?? const [])
          .whereType<Map>()
          .map((row) => Map<String, dynamic>.from(row))
          .toList();
      if (records.any((row) => row['viewer_id'] == viewerId)) return false;
      records.add({
        'viewer_id': viewerId,
        'viewer_name': viewerName,
        'viewed_at': DateTime.now().toUtc().toIso8601String(),
      });
      final viewedIds =
          (decoded[viewerId] as List? ?? const []).whereType<String>().toSet()
            ..add(storyId);
      await prefs.setString(
        _viewsKey,
        jsonEncode({
          ...decoded,
          storyId: records,
          viewerId: viewedIds.toList(),
        }),
      );
      return true;
    } catch (_) {
      await prefs.setString(
        _viewsKey,
        jsonEncode({
          storyId: [
            {
              'viewer_id': viewerId,
              'viewer_name': viewerName,
              'viewed_at': DateTime.now().toUtc().toIso8601String(),
            },
          ],
        }),
      );
      return true;
    }
  }

  Future<List<CommunityStoryView>> localViewers(String storyId) async {
    final prefs = await SharedPreferences.getInstance();
    try {
      final decoded =
          jsonDecode(prefs.getString(_viewsKey) ?? '{}')
              as Map<String, dynamic>;
      return (decoded[storyId] as List? ?? const [])
          .whereType<Map>()
          .map((row) {
            final map = Map<String, dynamic>.from(row);
            return CommunityStoryView(
              viewerId: map['viewer_id']?.toString() ?? '',
              viewerName: map['viewer_name']?.toString() ?? 'Pendengar Indie',
              viewedAt:
                  DateTime.tryParse(map['viewed_at']?.toString() ?? '') ??
                  DateTime.now(),
            );
          })
          .where((view) => view.viewerId.isNotEmpty)
          .toList();
    } catch (_) {
      return const [];
    }
  }
}

class IndieStoryService {
  IndieStoryService({SupabaseClient? client, LocalStoryStore? localStore})
    : _clientOverride = client,
      localStore = localStore ?? LocalStoryStore();

  static IndieStoryService instance = IndieStoryService();
  final SupabaseClient? _clientOverride;
  final LocalStoryStore localStore;
  SupabaseClient? get _client => _clientOverride ?? SupabaseService.client;

  Future<bool> deleteStory(String storyId) async {
    final user = _client?.auth.currentUser;
    if (storyId.trim().isEmpty) return false;
    final isUuid = RegExp(
      r'^[0-9a-fA-F]{8}-[0-9a-fA-F]{4}-[0-9a-fA-F]{4}-[0-9a-fA-F]{4}-[0-9a-fA-F]{12}$',
    ).hasMatch(storyId.trim());
    if (!isUuid) {
      await localStore.delete(storyId);
      return true;
    }
    if (user == null) return false;
    try {
      final deleted = await _client!
          .from('stories')
          .delete()
          .eq('id', storyId)
          .eq('user_id', user.id)
          .select('id');
      if (deleted.isEmpty) {
        const error = 'RLS/permission denied or story not found.';
        debugPrint('Story delete failed: $error');
        throw StateError(error);
      }
      await localStore.delete(storyId);
      return true;
    } catch (error) {
      debugPrint('Story could not be deleted: $error');
      rethrow;
    }
  }

  Future<List<CommunityStory>> fetchActiveStories({String? viewerId}) async {
    final now = DateTime.now();
    final local = await localStore.loadActiveStories(now: now);
    final viewedIds = viewerId == null
        ? <String>{}
        : await localStore.viewedStoryIds(viewerId);
    final client = _client;
    List<CommunityStory> remote = const [];
    if (client != null) {
      try {
        final rows = await client
            .from('stories')
            .select('*')
            .gt('expires_at', now.toUtc().toIso8601String())
            .order('created_at', ascending: false)
            .limit(200);
        remote = rows
            .whereType<Map>()
            .map((row) => parseStory(Map<String, dynamic>.from(row), now: now))
            .whereType<CommunityStory>()
            .toList();
      } catch (error) {
        debugPrint(
          'Stories Supabase tidak tersedia; memakai penyimpanan lokal: $error',
        );
      }
    }
    final localViews = <String, int>{};
    for (final story in local) {
      localViews[story.id] = (await localStore.localViewers(story.id)).length;
    }
    final remoteViews = <String, int>{};
    if (client != null && remote.isNotEmpty) {
      try {
        final ids = remote.map((story) => story.id).toList();
        final rows = await client
            .from('story_views')
            .select('story_id, viewer_id')
            .inFilter('story_id', ids);
        for (final row in rows.whereType<Map>()) {
          final id = _string(row['story_id']);
          remoteViews[id] = (remoteViews[id] ?? 0) + 1;
          if (viewerId != null && row['viewer_id'] == viewerId)
            viewedIds.add(id);
        }
      } catch (error) {
        debugPrint('Jumlah penonton story tidak tersedia: $error');
      }
    }
    final merged = <String, CommunityStory>{};
    for (final story in [...remote, ...local]) {
      if (!story.isActive) continue;
      merged.putIfAbsent(
        story.id,
        () => story.copyWith(
          isOwnStory: viewerId != null && story.ownerId == viewerId,
          isViewed: viewedIds.contains(story.id),
          viewCount:
              remoteViews[story.id] ?? localViews[story.id] ?? story.viewCount,
        ),
      );
    }
    return merged.values.toList(growable: false);
  }

  Future<CommunityStory> createStory({
    required String authorId,
    required String authorName,
    required String? authorAvatar,
    required String authorRole,
    String? mediaUrl,
    String? caption,
    Uint8List? imageBytes,
    String? trackTitle,
    String? artistName,
    Map<String, dynamic>? trackAttachment,
  }) async {
    final createdAt = DateTime.now().toUtc();
    final story = CommunityStory(
      id: 'story-${createdAt.microsecondsSinceEpoch}',
      ownerId: authorId,
      userName: authorName,
      avatar: authorAvatar,
      timestamp: 'Baru saja',
      imageUrl: mediaUrl,
      trackTitle: trackTitle?.trim() ?? '',
      artistName: artistName?.trim() ?? '',
      caption: caption?.trim() ?? '',
      imageBytes: imageBytes,
      createdAt: createdAt,
      expiresAt: createdAt.add(const Duration(hours: 24)),
      authorRole: authorRole,
      trackAttachment:
          trackAttachment ??
          (trackTitle?.trim().isNotEmpty == true
              ? {
                  'title': trackTitle!.trim(),
                  'artist': artistName?.trim() ?? '',
                }
              : null),
      isOwnStory: true,
      isSessionOnly: true,
    );
    final client = _client;
    final user = client?.auth.currentUser;
    if (client == null || user == null) {
      await localStore.save(story);
      return story;
    }
    try {
      final row = await client
          .from('stories')
          .insert({
            'user_id': user.id,
            'author_name': story.userName,
            'author_avatar': story.avatar,
            'author_role': story.authorRole,
            'media_url': story.imageUrl,
            'caption': story.caption,
            'track_attachment': story.trackAttachment,
            'created_at': story.createdAt!.toIso8601String(),
            'expires_at': story.expiresAt!.toIso8601String(),
          })
          .select()
          .single();
      final parsed = parseStory(
        Map<String, dynamic>.from(row),
        now: DateTime.now(),
      );
      if (parsed != null) {
        await localStore.save(
          parsed.copyWith(isSessionOnly: false, isOwnStory: true),
        );
        return parsed.copyWith(isSessionOnly: false, isOwnStory: true);
      }
      throw StateError('Supabase did not return the created story UUID.');
    } catch (error) {
      debugPrint('Story tersimpan lokal; Supabase menolak publikasi: $error');
    }
    await localStore.save(story);
    return story;
  }

  Future<bool> recordView(
    CommunityStory story, {
    required String viewerId,
    required String viewerName,
  }) async {
    if (story.ownerId == viewerId || viewerId.trim().isEmpty) return false;
    final addedLocally = await localStore.recordViewLocally(
      story.id,
      viewerId,
      viewerName,
    );
    if (!addedLocally) return false;
    final client = _client;
    if (client != null && client.auth.currentUser?.id == viewerId) {
      try {
        await client.from('story_views').insert({
          'story_id': story.id,
          'viewer_id': viewerId,
          'viewer_name': viewerName,
          'viewed_at': DateTime.now().toUtc().toIso8601String(),
        });
      } catch (error) {
        debugPrint('Story view dicatat lokal; Supabase tidak tersedia: $error');
      }
    }
    return true;
  }

  Future<List<CommunityStoryView>> fetchViewers(CommunityStory story) async {
    final local = await localStore.localViewers(story.id);
    final client = _client;
    if (client == null) return local;
    try {
      final rows = await client
          .from('story_views')
          .select('*')
          .eq('story_id', story.id)
          .order('viewed_at', ascending: false);
      final viewerRows = rows
          .whereType<Map>()
          .map((row) => Map<String, dynamic>.from(row))
          .toList();
      final ids = viewerRows
          .map((row) => _string(row['viewer_id']))
          .where((id) => id.isNotEmpty)
          .toSet()
          .toList();
      final profiles = <String, Map<String, dynamic>>{};
      if (ids.isNotEmpty) {
        try {
          final profilesRows = await client
              .from('profiles')
              .select('id, display_name, username, avatar_url')
              .inFilter('id', ids);
          for (final row in profilesRows.whereType<Map>()) {
            final profile = Map<String, dynamic>.from(row);
            profiles[_string(profile['id'])] = profile;
          }
        } catch (error) {
          debugPrint('Profil penonton story tidak tersedia: $error');
        }
      }
      final remote = viewerRows
          .map((row) {
            final id = _string(row['viewer_id']);
            final profile = profiles[id] ?? const <String, dynamic>{};
            return CommunityStoryView(
              viewerId: id,
              viewerName: _string(
                profile['display_name'] ??
                    row['viewer_name'] ??
                    profile['username'],
                fallback: 'Pendengar Indie',
              ),
              avatarUrl: SupabaseService.normalizeAvatarUrl(
                profile['avatar_url'],
              ),
              viewedAt:
                  DateTime.tryParse(_string(row['viewed_at']))?.toLocal() ??
                  DateTime.now(),
            );
          })
          .where((view) => view.viewerId.isNotEmpty);
      final merged = <String, CommunityStoryView>{
        for (final view in local) view.viewerId: view,
      };
      for (final view in remote) {
        merged.putIfAbsent(view.viewerId, () => view);
      }
      return merged.values.toList(growable: false);
    } catch (error) {
      debugPrint('Daftar penonton story tidak tersedia: $error');
      return local;
    }
  }

  static CommunityStory? parseStory(Map<String, dynamic> row, {DateTime? now}) {
    final id = _string(row['id'] ?? row['story_id']);
    final authorId = _string(
      row['author_id'] ?? row['owner_id'] ?? row['user_id'],
    );
    final createdAt = DateTime.tryParse(_string(row['created_at']))?.toLocal();
    if (id.isEmpty || authorId.isEmpty || createdAt == null) return null;
    final expiresAt =
        DateTime.tryParse(_string(row['expires_at']))?.toLocal() ??
        createdAt.add(const Duration(hours: 24));
    if (!expiresAt.isAfter(now ?? DateTime.now())) return null;
    final attachment = row['track_attachment'] is Map
        ? Map<String, dynamic>.from(row['track_attachment'] as Map)
        : null;
    final views = row['view_count'] is num
        ? (row['view_count'] as num).toInt()
        : 0;
    final rawBytes = _string(row['image_bytes']);
    Uint8List? imageBytes;
    if (rawBytes.isNotEmpty) {
      try {
        imageBytes = base64Decode(rawBytes);
      } catch (_) {
        imageBytes = null;
      }
    }
    return CommunityStory(
      id: id,
      ownerId: authorId,
      userName: _string(
        row['author_name'] ?? row['user_name'],
        fallback: 'Pendengar Indie',
      ),
      avatar: _nullable(row['author_avatar'] ?? row['avatar_url']),
      timestamp: _relativeTime(createdAt),
      imageUrl: _nullable(row['media_url'] ?? row['image_url']),
      trackTitle: _string(attachment?['title'] ?? row['track_title']),
      artistName: _string(attachment?['artist'] ?? row['artist_name']),
      caption: _string(row['caption']),
      createdAt: createdAt,
      expiresAt: expiresAt,
      authorRole: _string(row['author_role'], fallback: 'user'),
      trackAttachment: attachment,
      viewCount: views,
      imageBytes: imageBytes,
      isOwnStory: row['is_own_story'] == true,
      isSessionOnly: row['is_session_only'] == true,
    );
  }

  static Map<String, dynamic> storyToJson(CommunityStory story) => {
    'id': story.id,
    'author_id': story.ownerId,
    'author_name': story.userName,
    'author_avatar': story.avatar,
    'author_role': story.authorRole,
    'media_url': story.imageUrl,
    'image_bytes': story.imageBytes == null
        ? null
        : base64Encode(story.imageBytes!),
    'track_title': story.trackTitle,
    'artist_name': story.artistName,
    'track_attachment': story.trackAttachment,
    'caption': story.caption,
    'created_at': (story.createdAt ?? DateTime.now()).toUtc().toIso8601String(),
    'expires_at':
        (story.expiresAt ??
                (story.createdAt ?? DateTime.now()).add(
                  const Duration(hours: 24),
                ))
            .toUtc()
            .toIso8601String(),
    'view_count': story.viewCount,
    'is_own_story': story.isOwnStory,
    'is_session_only': story.isSessionOnly,
  };

  static String _string(Object? value, {String fallback = ''}) =>
      value?.toString().trim().isNotEmpty == true
      ? value.toString().trim()
      : fallback;
  static String? _nullable(Object? value) =>
      _string(value).isEmpty ? null : _string(value);
  static String _relativeTime(DateTime date) {
    final duration = DateTime.now().difference(date);
    if (duration.inMinutes < 1) return 'Baru saja';
    if (duration.inHours < 1) return '${duration.inMinutes} menit lalu';
    return '${duration.inHours} jam lalu';
  }
}
