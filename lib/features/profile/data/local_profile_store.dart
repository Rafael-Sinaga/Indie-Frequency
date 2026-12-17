import 'dart:async';
import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../../core/services/in_app_audio_player_service.dart';
import '../../../core/services/indie_community_service.dart';
import '../../../core/supabase/supabase_service.dart';

class LocalProfileStore {
  static const _key = 'demo_profile';
  static const _avatarKey = 'demo_profile_avatar_b64';
  static const _avatarUrlKey = 'demo_profile_avatar_url';
  static const followedArtistsKey = 'followed_demo_artists';
  static const savedCollectionsKey = 'saved_demo_collections';
  static const savedCommunityMusicPostsKey = 'saved_community_music_posts';
  static const followedCommunityPeopleKey = 'followed_community_people';
  static const journalKey = 'demo_music_journal';
  static bool _guestSessionActive = false;
  static bool get isGuestSessionActive => _guestSessionActive;
  static final ValueNotifier<int> revision = ValueNotifier<int>(0);
  static final ValueNotifier<List<Map<String, dynamic>>>
  savedCommunityMusicPosts = ValueNotifier(const []);
  static final ValueNotifier<List<String>> followedCommunityPeople =
      ValueNotifier(const []);
  static final ValueNotifier<CommunityFollowEvent?> followNotification =
      ValueNotifier(null);
  static const defaults = <String, Object>{
    'name': 'Indie Listener',
    'username': '@listener',
    'bio': 'Menemukan frekuensi baru setiap hari.',
    'location': '',
    'genres': ['Indie Rock', 'Indie Pop'],
    'favoriteArtists': ['Low Hums', 'Soren'],
  };
  static const guestDefaults = <String, Object>{
    'name': 'Tamu Indie',
    'displayName': 'Tamu Indie',
    'username': '@guest',
    'bio': '',
    'avatarUrl': '',
    'location': '',
    'genres': <String>[],
    'favoriteGenres': <String>[],
    'favoriteArtists': <String>[],
  };

  Future<void> enterGuestMode() async {
    if (SupabaseService.currentUser != null) return;
    _guestSessionActive = true;
    await _resetToGuestIdentity();
  }

  Future<void> clearGuestMode() async {
    _guestSessionActive = false;
    await _resetToGuestIdentity();
  }

  Future<void> _resetToGuestIdentity() async {
    final preferences = await SharedPreferences.getInstance();
    await preferences.setString(_key, jsonEncode(guestDefaults));
    for (final key in const [
      _avatarKey,
      _avatarUrlKey,
      followedArtistsKey,
      savedCollectionsKey,
      savedCommunityMusicPostsKey,
      followedCommunityPeopleKey,
      journalKey,
    ]) {
      await preferences.remove(key);
    }
    savedCommunityMusicPosts.value = const [];
    followedCommunityPeople.value = const [];
    followNotification.value = null;
    notifyChanged();
  }

  Future<void> initializeAccountProfile({
    required String displayName,
    required String username,
  }) async {
    final preferences = await SharedPreferences.getInstance();
    final profile = <String, Object>{
      ...guestDefaults,
      'name': displayName,
      'displayName': displayName,
      'username': username.startsWith('@') ? username : '@$username',
    };
    await preferences.setString(_key, jsonEncode(profile));
    for (final key in const [
      _avatarKey,
      _avatarUrlKey,
      followedArtistsKey,
      savedCollectionsKey,
      savedCommunityMusicPostsKey,
      followedCommunityPeopleKey,
      journalKey,
    ]) {
      await preferences.remove(key);
    }
    savedCommunityMusicPosts.value = const [];
    followedCommunityPeople.value = const [];
    followNotification.value = null;
    notifyChanged();
  }

  static void resetSessionForTesting() => _guestSessionActive = false;

  static void notifyChanged() => revision.value++;

  void _syncFollowedArtistsInBackground(List<String> artists) {
    unawaited(() async {
      try {
        await SupabaseService.syncFollowedArtists(artists);
      } catch (_) {
        // Local interactions remain usable when remote sync is unavailable.
      }
    }());
  }

  Future<void> refresh() async {
    await load();
    await loadAvatarBytes();
    await loadFollowedArtistNames();
    await loadSavedCollectionNames();
    await loadSavedCommunityMusicPosts();
    await loadFollowedCommunityPeople();
    await loadJournalEntries();
    notifyChanged();
  }

  Future<Map<String, dynamic>> load() async {
    final preferences = await SharedPreferences.getInstance();
    final raw = preferences.getString(_key);
    if (raw == null) return Map<String, dynamic>.from(defaults);
    try {
      return {...defaults, ...jsonDecode(raw) as Map<String, dynamic>};
    } on FormatException {
      return Map<String, dynamic>.from(defaults);
    }
  }

  Future<Map<String, dynamic>> syncFromRemote() async {
    if (!SupabaseService.isAvailable || SupabaseService.currentUser == null) {
      return load();
    }
    Map<String, dynamic>? remote;
    try {
      remote = await SupabaseService.fetchProfile().timeout(
        const Duration(seconds: 5),
      );
    } catch (_) {
      return load();
    }
    if (remote == null) return load();
    final current = await load();
    final username = remote['username'] as String?;
    final merged = <String, dynamic>{
      ...current,
      if ((remote['display_name'] as String?)?.isNotEmpty == true)
        'name': remote['display_name'],
      if (username != null && username.isNotEmpty)
        'username': username.startsWith('@') ? username : '@$username',
      if (remote['bio'] != null) 'bio': remote['bio'],
      if (remote.containsKey('favorite_genres'))
        'genres': SupabaseService.normalizeGenres(remote['favorite_genres']),
      if (remote.containsKey('followed_artists'))
        'followedArtists': SupabaseService.normalizeArtistNames(
          remote['followed_artists'],
        ),
    };
    final remoteAvatarUrl = SupabaseService.normalizeAvatarUrl(
      remote['avatar_url'],
    );
    if (remoteAvatarUrl != null) {
      final localAvatarUrl = await loadAvatarUrl();
      if (localAvatarUrl != null && localAvatarUrl != remoteAvatarUrl) {
        await clearAvatarBytes();
      }
      await saveAvatarUrl(remoteAvatarUrl);
    }
    await save(merged);
    final remoteArtists = merged['followedArtists'];
    if (remoteArtists is List<String>) {
      final preferences = await SharedPreferences.getInstance();
      await preferences.setStringList(followedArtistsKey, remoteArtists);
    }
    return merged;
  }

  Future<void> save(Map<String, dynamic> profile) async {
    final preferences = await SharedPreferences.getInstance();
    final current = await load();
    final next = {...current, ...profile};
    if (next['genres'] is Iterable) {
      next['genres'] = SupabaseService.normalizeGenres(next['genres']);
    }
    if (next['favoriteArtists'] is Iterable) {
      next['favoriteArtists'] = SupabaseService.normalizeArtistNames(
        next['favoriteArtists'],
      );
    }
    final hasFollowedArtists = profile.containsKey('followedArtists');
    if (hasFollowedArtists) {
      next['followedArtists'] = SupabaseService.normalizeArtistNames(
        profile['followedArtists'],
      );
      await preferences.setStringList(
        followedArtistsKey,
        next['followedArtists'] as List<String>,
      );
    }
    await preferences.setString(_key, jsonEncode(next));
    if (hasFollowedArtists) {
      _syncFollowedArtistsInBackground(next['followedArtists'] as List<String>);
    }
    notifyChanged();
  }

  static String _accountAvatarKey(String base, String? userId) {
    final id = userId ?? SupabaseService.currentUser?.id;
    if (id == null || id.trim().isEmpty) return base;
    return '${base}_${base64Url.encode(utf8.encode(id.trim()))}';
  }

  static String avatarDataUri(Uint8List bytes, {String mimeType = 'image/jpeg'}) =>
      'data:$mimeType;base64,${base64Encode(bytes)}';

  Future<Uint8List?> loadAvatarBytes({String? userId}) async {
    final preferences = await SharedPreferences.getInstance();
    final raw = preferences.getString(_accountAvatarKey(_avatarKey, userId));
    if (raw == null || raw.isEmpty) return null;
    try {
      return base64Decode(raw);
    } on FormatException {
      return null;
    }
  }

  Future<void> saveAvatarBytes(
    Uint8List bytes, {
    String? userId,
    String mimeType = 'image/jpeg',
  }) async {
    final preferences = await SharedPreferences.getInstance();
    await preferences.setString(
      _accountAvatarKey(_avatarKey, userId),
      base64Encode(bytes),
    );
    await saveAvatarUrl(avatarDataUri(bytes, mimeType: mimeType), userId: userId);
    notifyChanged();
  }

  Future<String?> loadAvatarUrl({String? userId}) async {
    final preferences = await SharedPreferences.getInstance();
    final value = preferences.getString(_accountAvatarKey(_avatarUrlKey, userId));
    return SupabaseService.normalizeAvatarUrl(value);
  }

  Future<void> saveAvatarUrl(String? value, {String? userId}) async {
    final preferences = await SharedPreferences.getInstance();
    final key = _accountAvatarKey(_avatarUrlKey, userId);
    final normalized = SupabaseService.normalizeAvatarUrl(value);
    if (normalized == null) {
      await preferences.remove(key);
    } else {
      await preferences.setString(key, normalized);
    }
    notifyChanged();
  }

  Future<void> clearAvatarBytes({String? userId}) async {
    final preferences = await SharedPreferences.getInstance();
    await preferences.remove(_accountAvatarKey(_avatarKey, userId));
  }

  Future<List<String>> loadFollowedArtistNames() async {
    final preferences = await SharedPreferences.getInstance();
    final current = preferences.getStringList(followedArtistsKey) ?? const [];
    final result = SupabaseService.normalizeArtistNames(current);
    if (!listEquals(current, result)) {
      await preferences.setStringList(followedArtistsKey, result);
      notifyChanged();
    }
    return result;
  }

  Future<bool> setArtistFollowed(String name, {required bool followed}) async {
    final normalized = SupabaseService.normalizeArtistNames([name]).firstOrNull;
    if (normalized == null || normalized.isEmpty) return false;

    final preferences = await SharedPreferences.getInstance();
    final current = preferences.getStringList(followedArtistsKey) ?? const [];
    final names = SupabaseService.normalizeArtistNames(current).toSet();
    final wasFollowed = names.contains(normalized);
    if (followed) {
      names.add(normalized);
    } else {
      names.remove(normalized);
    }
    final result = names.toList(growable: false);
    if (wasFollowed != followed || !listEquals(current, result)) {
      await preferences.setStringList(followedArtistsKey, result);
      notifyChanged();
      _syncFollowedArtistsInBackground(result);
    }
    return followed;
  }

  Future<List<String>> loadSavedCollectionNames() async {
    final preferences = await SharedPreferences.getInstance();
    return preferences.getStringList(savedCollectionsKey) ?? const [];
  }

  Future<List<Map<String, dynamic>>> loadSavedCommunityMusicPosts() async {
    final preferences = await SharedPreferences.getInstance();
    final raw = preferences.getString(savedCommunityMusicPostsKey);
    if (raw == null || raw.isEmpty) {
      savedCommunityMusicPosts.value = const [];
      return const [];
    }

    try {
      final seen = <String>{};
      final items = (jsonDecode(raw) as List)
          .whereType<Map>()
          .map((entry) => Map<String, dynamic>.from(entry))
          .where((entry) {
            final id = (entry['postId'] as String? ?? '').trim();
            return id.isNotEmpty && seen.add(id);
          })
          .toList(growable: false);
      savedCommunityMusicPosts.value = List.unmodifiable(items);
      if (items.length != (jsonDecode(raw) as List).length) {
        await preferences.setString(savedCommunityMusicPostsKey, jsonEncode(items));
      }
      return items;
    } on FormatException {
      savedCommunityMusicPosts.value = const [];
      return const [];
    } on TypeError {
      savedCommunityMusicPosts.value = const [];
      return const [];
    }
  }

  Future<bool> setCommunityMusicPostSaved(
    Map<String, dynamic> post, {
    required bool saved,
  }) async {
    final id = (post['postId'] as String? ?? '').trim();
    if (id.isEmpty) return false;

    final preferences = await SharedPreferences.getInstance();
    final current = await loadSavedCommunityMusicPosts();
    final next = current.where((item) => item['postId'] != id).toList();
    if (saved) next.insert(0, Map<String, dynamic>.from(post));
    await preferences.setString(savedCommunityMusicPostsKey, jsonEncode(next));
    savedCommunityMusicPosts.value = List.unmodifiable(next);
    notifyChanged();
    return saved;
  }

  /// Stores mini-player likes and collection saves in the same profile-backed
  /// saved-music list rendered by Profile.
  Future<void> setCatalogTrackPreference(
    TrackItem track, {
    bool? liked,
    bool? saved,
  }) async {
    final postId = 'catalog:${track.id.trim()}';
    if (track.id.trim().isEmpty) return;
    final preferences = await SharedPreferences.getInstance();
    final current = await loadSavedCommunityMusicPosts();
    final existing = current.where((item) => item['postId'] == postId).firstOrNull;
    final nextRecord = <String, dynamic>{
      if (existing != null) ...existing,
      'postId': postId,
      'trackId': track.id,
      'title': track.title,
      'subtitle': track.artist,
      'meta': track.album ?? '',
      'coverAsset': track.artworkUrl,
      'audioUrl': track.audioUrl,
      'attachmentKind': 'musicTrack',
      'sharedBy': 'Kamu',
      'isCatalogTrack': true,
      'isLiked': liked ?? (existing?['isLiked'] == true),
      'isSaved': saved ?? (existing?['isSaved'] == true),
    };
    final shouldKeep = nextRecord['isLiked'] == true || nextRecord['isSaved'] == true;
    final next = current.where((item) => item['postId'] != postId).toList();
    if (shouldKeep) next.insert(0, nextRecord);
    await preferences.setString(savedCommunityMusicPostsKey, jsonEncode(next));
    savedCommunityMusicPosts.value = List.unmodifiable(next);
    notifyChanged();
    _syncFollowedArtistsInBackground(await loadFollowedArtistNames());
  }

  Future<List<String>> loadFollowedCommunityPeople() async {
    final preferences = await SharedPreferences.getInstance();
    final current = preferences.getStringList(followedCommunityPeopleKey) ??
        const <String>[];
    final seen = <String>{};
    final people = current
        .map((username) => username.trim().toLowerCase())
        .where((username) => username.isNotEmpty && seen.add(username))
        .toList(growable: false);
    followedCommunityPeople.value = List.unmodifiable(people);
    if (!listEquals(current, people)) {
      await preferences.setStringList(followedCommunityPeopleKey, people);
    }
    return people;
  }

  Future<bool> setCommunityPersonFollowed(
    String username, {
    required bool followed,
  }) async {
    final normalized = username.trim().toLowerCase();
    if (normalized.isEmpty) return false;
    final preferences = await SharedPreferences.getInstance();
    final current = await loadFollowedCommunityPeople();
    final people = current.toSet();
    if (followed) {
      people.add(normalized);
    } else {
      people.remove(normalized);
    }
    final next = people.toList(growable: false);
    await preferences.setStringList(followedCommunityPeopleKey, next);
    followedCommunityPeople.value = List.unmodifiable(next);
    notifyChanged();
    followNotification.value = CommunityFollowEvent(
      username: username.startsWith('@') ? username : '@$username',
      followed: followed,
      occurredAt: DateTime.now(),
    );
    await IndieCommunityService.instance.setFollowingByUsername(
      username,
      followed: followed,
    );
    return followed;
  }

  Future<List<Map<String, dynamic>>> loadJournalEntries() async {
    final preferences = await SharedPreferences.getInstance();
    final raw = preferences.getString(journalKey);
    if (raw == null) return const [];
    try {
      return (jsonDecode(raw) as List)
          .whereType<Map>()
          .map((entry) => Map<String, dynamic>.from(entry))
          .toList();
    } on FormatException {
      return const [];
    } on TypeError {
      return const [];
    }
  }
}

class CommunityFollowEvent {
  const CommunityFollowEvent({
    required this.username,
    required this.followed,
    required this.occurredAt,
  });

  final String username;
  final bool followed;
  final DateTime occurredAt;
}
