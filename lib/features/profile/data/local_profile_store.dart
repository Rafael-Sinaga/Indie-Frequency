import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../../core/services/in_app_audio_player_service.dart';
import '../../../core/supabase/supabase_service.dart';

class LocalProfileStore {
  static const _key = 'demo_profile';
  static const _avatarKey = 'demo_profile_avatar_b64';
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
  static const defaults = <String, Object>{
    'name': 'Indie Listener',
    'username': '@listener',
    'bio': 'Menemukan frekuensi baru setiap hari.',
    'location': '',
    'genres': ['Psych Rock', 'Dream Pop'],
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
    notifyChanged();
  }

  static void resetSessionForTesting() => _guestSessionActive = false;

  static void notifyChanged() => revision.value++;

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
      if (remote['favorite_genres'] is List)
        'genres': (remote['favorite_genres'] as List).whereType<String>().toList(),
    };
    await save(merged);
    return merged;
  }

  Future<void> save(Map<String, dynamic> profile) async {
    final preferences = await SharedPreferences.getInstance();
    final current = await load();
    await preferences.setString(_key, jsonEncode({...current, ...profile}));
    notifyChanged();
  }

  Future<Uint8List?> loadAvatarBytes() async {
    final preferences = await SharedPreferences.getInstance();
    final raw = preferences.getString(_avatarKey);
    if (raw == null || raw.isEmpty) return null;
    try {
      return base64Decode(raw);
    } on FormatException {
      return null;
    }
  }

  Future<void> saveAvatarBytes(Uint8List bytes) async {
    final preferences = await SharedPreferences.getInstance();
    await preferences.setString(_avatarKey, base64Encode(bytes));
    notifyChanged();
  }

  Future<List<String>> loadFollowedArtistNames() async {
    final preferences = await SharedPreferences.getInstance();
    final current = preferences.getStringList(followedArtistsKey) ?? const [];
    final names = <String>{};
    for (final name in current) {
      final normalized = name.trim().toLowerCase();
      if (normalized.isNotEmpty) names.add(normalized);
    }
    final result = names.toList(growable: false);
    if (!listEquals(current, result)) {
      await preferences.setStringList(followedArtistsKey, result);
      notifyChanged();
    }
    return result;
  }

  Future<bool> setArtistFollowed(String name, {required bool followed}) async {
    final normalized = name.trim().toLowerCase();
    if (normalized.isEmpty) return false;

    final preferences = await SharedPreferences.getInstance();
    final current = preferences.getStringList(followedArtistsKey) ?? const [];
    final names = <String>{
      for (final value in current)
        if (value.trim().isNotEmpty) value.trim().toLowerCase(),
    };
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
