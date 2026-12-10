import 'dart:async';
import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;

import '../../features/discover/data/demo_artist_data.dart';

class IndieCatalogTrack {
  const IndieCatalogTrack({
    required this.id,
    required this.title,
    required this.artistName,
    required this.albumName,
    required this.genre,
    required this.artworkUrl,
    required this.audioUrl,
    required this.duration,
    required this.source,
    this.artistId,
  });

  final String id;
  final String title;
  final String artistName;
  final String albumName;
  final String genre;
  final String? artworkUrl;
  final String? audioUrl;
  final Duration? duration;
  final String source;
  final String? artistId;
}

class IndieCatalogSnapshot {
  const IndieCatalogSnapshot({
    this.artists = const [],
    this.tracks = const [],
  });

  final List<DemoArtistProfile> artists;
  final List<IndieCatalogTrack> tracks;

  bool get isEmpty => artists.isEmpty && tracks.isEmpty;
}

/// Fetches and merges public music metadata from Jamendo, iTunes, MusicBrainz,
/// and TheAudioDB. Errors from each source are isolated from the others.
class IndieCatalogApiService {
  IndieCatalogApiService({
    http.Client? client,
    String? jamendoClientId,
    String? jamendoBaseUrl,
    String? itunesBaseUrl,
    String? musicBrainzBaseUrl,
    String? theAudioDbBaseUrl,
    String? userAgent,
    this.requestTimeout = const Duration(seconds: 8),
  }) : _client = client ?? http.Client(),
       _ownsClient = client == null,
       _jamendoClientId = jamendoClientId ?? defaultJamendoClientId,
       _jamendoBaseUrl = jamendoBaseUrl ?? defaultJamendoBaseUrl,
       _itunesBaseUrl = itunesBaseUrl ?? defaultItunesBaseUrl,
       _musicBrainzBaseUrl = musicBrainzBaseUrl ?? defaultMusicBrainzBaseUrl,
       _theAudioDbBaseUrl = theAudioDbBaseUrl ?? defaultTheAudioDbBaseUrl,
       _userAgent = userAgent ?? defaultUserAgent;

  static IndieCatalogApiService instance = IndieCatalogApiService();

  static const defaultJamendoClientId = String.fromEnvironment(
    'JAMENDO_CLIENT_ID',
    defaultValue: '',
  );
  static const defaultJamendoBaseUrl = String.fromEnvironment(
    'JAMENDO_BASE_URL',
    defaultValue: 'https://api.jamendo.com/v3.0',
  );
  static const defaultItunesBaseUrl = String.fromEnvironment(
    'ITUNES_BASE_URL',
    defaultValue: 'https://itunes.apple.com',
  );
  static const defaultMusicBrainzBaseUrl = String.fromEnvironment(
    'MUSICBRAINZ_BASE_URL',
    defaultValue: 'https://musicbrainz.org/ws/2',
  );
  static const defaultTheAudioDbBaseUrl = String.fromEnvironment(
    'THEAUDIODB_BASE_URL',
    defaultValue: 'https://www.theaudiodb.com/api/v1/json/2',
  );
  static const defaultUserAgent = String.fromEnvironment(
    'MUSIC_API_USER_AGENT',
    defaultValue: 'IndieFrequency/1.0.0 (thesis@indiefrequency.app)',
  );

  final http.Client _client;
  final bool _ownsClient;
  final Duration requestTimeout;
  final String _jamendoClientId;
  final String _jamendoBaseUrl;
  final String _itunesBaseUrl;
  final String _musicBrainzBaseUrl;
  final String _theAudioDbBaseUrl;
  final String _userAgent;
  final Map<String, Future<IndieCatalogSnapshot>> _sessionCache = {};
  Future<List<_MusicBrainzArtist>>? _musicBrainzCache;
  DateTime? _lastMusicBrainzRequest;

  Future<IndieCatalogSnapshot> fetchCatalog({
    String query = 'indie indonesia',
    int limit = 20,
    bool forceRefresh = false,
  }) {
    final normalizedQuery = query.trim().isEmpty ? 'indie indonesia' : query.trim();
    final boundedLimit = limit.clamp(1, 50).toInt();
    final cacheKey = '${normalizedQuery.toLowerCase()}|$boundedLimit';
    if (forceRefresh) _musicBrainzCache = null;
    final cached = _sessionCache[cacheKey];
    if (!forceRefresh && cached != null) return cached;

    final request = _fetchCatalog(
      query: normalizedQuery,
      limit: boundedLimit,
    );
    _sessionCache[cacheKey] = request;
    if (_sessionCache.length > 32) {
      _sessionCache.remove(_sessionCache.keys.first);
    }
    return request;
  }

  Future<IndieCatalogSnapshot> _fetchCatalog({
    required String query,
    required int limit,
  }) async {
    final sourceData = await Future.wait<Object>([
      _safeSource(
        () => _fetchJamendoTracks(query: query, limit: limit),
        const <IndieCatalogTrack>[],
      ),
      _safeSource(
        () => _fetchItunesTracks(query: query, limit: limit),
        const <IndieCatalogTrack>[],
      ),
      _safeSource(
        _fetchMusicBrainzArtistsCached,
        const <_MusicBrainzArtist>[],
      ),
    ]);
    final tracks = <IndieCatalogTrack>[
      ...(sourceData[0] as List<IndieCatalogTrack>),
      ...(sourceData[1] as List<IndieCatalogTrack>),
    ];
    final uniqueTracks = _mergeTracks(tracks);
    final artists = _mergeArtists(
      uniqueTracks,
      sourceData[2] as List<_MusicBrainzArtist>,
    );
    await _enrichArtists(artists);

    final profiles = artists.map((artist) => artist.toProfile()).toList();
    DemoArtistData.registerProfiles(profiles);
    return IndieCatalogSnapshot(
      artists: List.unmodifiable(profiles),
      tracks: List.unmodifiable(uniqueTracks),
    );
  }

  Future<List<IndieCatalogTrack>> _fetchJamendoTracks({
    required String query,
    required int limit,
  }) async {
    if (_jamendoClientId.trim().isEmpty) return const [];
    final params = <String, String>{
      'client_id': _jamendoClientId,
      'format': 'json',
      'limit': '$limit',
      'tags': 'indie',
      'imagesize': '400',
      'audioformat': 'mp32',
      'include': 'musicinfo',
    };
    if (query.toLowerCase() != 'indie indonesia') {
      params['namesearch'] = query;
    }
    final json = await _getJson(
      _uri(_jamendoBaseUrl, 'tracks/', params),
    );
    final results = json?['results'];
    if (results is! List) return const [];
    return results.whereType<Map>().map((row) {
      final item = Map<String, dynamic>.from(row);
      final musicInfo = _map(item['musicinfo']);
      final tags = _map(musicInfo['tags']);
      return IndieCatalogTrack(
        id: 'jamendo:${_string(item['id'])}',
        title: _string(item['name'], fallback: 'Tanpa judul'),
        artistName: _string(item['artist_name'], fallback: 'Artis independen'),
        albumName: _string(item['album_name']),
        genre: _firstTag(tags['genres']) ?? _firstTag(tags['instruments']) ?? 'Indie',
        artworkUrl: _nonEmpty(item['image']),
        audioUrl: _nonEmpty(item['audio']),
        duration: _seconds(item['duration']),
        artistId: _nonEmpty(item['artist_id']),
        source: 'Jamendo',
      );
    }).toList(growable: false);
  }

  Future<List<IndieCatalogTrack>> _fetchItunesTracks({
    required String query,
    required int limit,
  }) async {
    final json = await _getJson(
      _uri(_itunesBaseUrl, 'search', {
        'term': query,
        'media': 'music',
        'entity': 'song',
        'country': 'ID',
        'limit': '$limit',
      }),
    );
    final results = json?['results'];
    if (results is! List) return const [];
    return results.whereType<Map>().map((row) {
      final item = Map<String, dynamic>.from(row);
      final trackId = _string(item['trackId']);
      return IndieCatalogTrack(
        id: 'itunes:$trackId',
        title: _string(item['trackName'], fallback: 'Tanpa judul'),
        artistName: _string(item['artistName'], fallback: 'Artis independen'),
        albumName: _string(item['collectionName']),
        genre: _string(item['primaryGenreName'], fallback: 'Indie'),
        artworkUrl: _upscaleArtwork(_nonEmpty(item['artworkUrl100'])),
        audioUrl: _nonEmpty(item['previewUrl']),
        duration: _milliseconds(item['trackTimeMillis']),
        artistId: _nonEmpty(item['artistId']),
        source: 'iTunes',
      );
    }).toList(growable: false);
  }

  Future<List<_MusicBrainzArtist>> _fetchMusicBrainzArtists() async {
    final lastRequest = _lastMusicBrainzRequest;
    if (lastRequest != null) {
      final wait = const Duration(seconds: 1) - DateTime.now().difference(lastRequest);
      if (wait > Duration.zero) await Future<void>.delayed(wait);
    }
    _lastMusicBrainzRequest = DateTime.now();
    final json = await _getJson(
      _uri(_musicBrainzBaseUrl, 'artist/', {
        'query': 'tag:indie AND area:Indonesia',
        'fmt': 'json',
        'limit': '15',
      }),
      headers: {'User-Agent': _userAgent},
    );
    final results = json?['artists'];
    if (results is! List) return const [];
    return results.whereType<Map>().map((row) {
      final item = Map<String, dynamic>.from(row);
      final area = _map(item['area']);
      final beginArea = _map(item['begin-area']);
      final tags = item['tags'];
      final tagNames = tags is List
          ? tags
              .whereType<Map>()
              .map((tag) => _string(tag['name']))
              .where((tag) => tag.isNotEmpty)
              .toList()
          : const <String>[];
      return _MusicBrainzArtist(
        id: _string(item['id']),
        name: _string(item['name']),
        origin: _nonEmpty(beginArea['name']) ?? _nonEmpty(area['name']),
        country: _nonEmpty(item['country']),
        genre: tagNames.isEmpty ? null : tagNames.first,
      );
    }).where((artist) => artist.name.isNotEmpty).toList(growable: false);
  }

  Future<List<_MusicBrainzArtist>> _fetchMusicBrainzArtistsCached() =>
      _musicBrainzCache ??= _fetchMusicBrainzArtists();

  Future<void> _enrichArtists(List<_ArtistAccumulator> artists) async {
    final candidates = artists
        .where((artist) => artist.bio == null || !artist.hasDedicatedImage)
        .take(6)
        .toList();
    await Future.wait(candidates.map((artist) async {
      await _safeSource(() async {
        final json = await _getJson(
          _uri(_theAudioDbBaseUrl, 'search.php', {'s': artist.name}),
        );
        final rows = json?['artists'];
        if (rows is! List || rows.isEmpty || rows.first is! Map) return;
        final data = Map<String, dynamic>.from(rows.first as Map);
        final artistThumb = _nonEmpty(data['strArtistThumb']);
        artist.imageUrl = artistThumb ?? artist.imageUrl;
        artist.hasDedicatedImage = artistThumb != null;
        artist.bio = _nonEmpty(data['strBiographyEN']) ?? artist.bio;
        artist.origin ??= _nonEmpty(data['strCountry']);
        artist.genre ??= _nonEmpty(data['strGenre']);
      }, false);
    }));
  }

  Future<Map<String, dynamic>?> _getJson(
    Uri uri, {
    Map<String, String>? headers,
  }) async {
    try {
      final response = await _client
          .get(uri, headers: headers)
          .timeout(requestTimeout);
      if (response.statusCode < 200 || response.statusCode >= 300) return null;
      final decoded = jsonDecode(utf8.decode(response.bodyBytes));
      return decoded is Map ? Map<String, dynamic>.from(decoded) : null;
    } on Object catch (error) {
      if (kDebugMode) debugPrint('Music catalog request failed: $error');
      return null;
    }
  }

  Future<T> _safeSource<T>(Future<T> Function() fetch, T fallback) async {
    try {
      return await fetch();
    } on Object catch (error) {
      if (kDebugMode) debugPrint('Music catalog source failed: $error');
      return fallback;
    }
  }

  Future<void> close() async {
    if (_ownsClient) _client.close();
  }

  List<IndieCatalogTrack> _mergeTracks(List<IndieCatalogTrack> tracks) {
    final merged = <String, IndieCatalogTrack>{};
    for (final track in tracks) {
      final key = '${_key(track.artistName)}|${_key(track.title)}|${_key(track.albumName)}';
      final current = merged[key];
      if (current == null) {
        merged[key] = track;
      } else {
        merged[key] = IndieCatalogTrack(
          id: current.id,
          title: current.title,
          artistName: current.artistName,
          albumName: current.albumName,
          genre: current.genre == 'Indie' ? track.genre : current.genre,
          artworkUrl: current.artworkUrl ?? track.artworkUrl,
          audioUrl: current.audioUrl ?? track.audioUrl,
          duration: current.duration ?? track.duration,
          artistId: current.artistId ?? track.artistId,
          source: current.source,
        );
      }
    }
    return merged.values.toList(growable: false);
  }

  List<_ArtistAccumulator> _mergeArtists(
    List<IndieCatalogTrack> tracks,
    List<_MusicBrainzArtist> musicBrainzArtists,
  ) {
    final artists = <String, _ArtistAccumulator>{};
    for (final track in tracks) {
      final key = _key(track.artistName);
      final artist = artists.putIfAbsent(
        key,
        () => _ArtistAccumulator(name: track.artistName),
      );
      artist.artistId ??= track.artistId;
      if (artist.genre == null || artist.genre == 'Indie') {
        artist.genre = track.genre;
      }
      artist.imageUrl ??= track.artworkUrl;
      artist.releases.add(DemoArtistRelease(
        track.title,
        [track.albumName, track.genre].where((value) => value.isNotEmpty).join(' · '),
        track.artworkUrl,
        audioUrl: track.audioUrl,
        duration: track.duration,
      ));
    }
    for (final result in musicBrainzArtists) {
      final key = _key(result.name);
      final artist = artists.putIfAbsent(
        key,
        () => _ArtistAccumulator(name: result.name),
      );
      artist.artistId ??= result.id;
      artist.genre ??= result.genre;
      artist.origin ??= result.origin ?? result.country;
    }
    return artists.values.toList(growable: false);
  }

  Uri _uri(String base, String path, Map<String, String> query) {
    final normalizedBase = base.endsWith('/') ? base : '$base/';
    return Uri.parse(normalizedBase).resolve(path).replace(queryParameters: query);
  }

  static String _key(String value) =>
      value.trim().toLowerCase().replaceAll(RegExp(r'\s+'), ' ');

  static String _string(Object? value, {String fallback = ''}) =>
      value?.toString().trim().isNotEmpty == true ? value.toString().trim() : fallback;

  static String? _nonEmpty(Object? value) {
    final result = value?.toString().trim();
    return result == null || result.isEmpty ? null : result;
  }

  static Map<String, dynamic> _map(Object? value) =>
      value is Map ? Map<String, dynamic>.from(value) : const {};

  static String? _firstTag(Object? value) {
    if (value is! List) return null;
    for (final item in value) {
      final tag = _nonEmpty(item);
      if (tag != null) return tag;
    }
    return null;
  }

  static Duration? _seconds(Object? value) {
    final seconds = int.tryParse(value?.toString() ?? '');
    return seconds == null || seconds <= 0 ? null : Duration(seconds: seconds);
  }

  static Duration? _milliseconds(Object? value) {
    final milliseconds = int.tryParse(value?.toString() ?? '');
    return milliseconds == null || milliseconds <= 0
        ? null
        : Duration(milliseconds: milliseconds);
  }

  static String? _upscaleArtwork(String? value) =>
      value?.replaceAll('100x100bb', '600x600bb');
}

class _MusicBrainzArtist {
  const _MusicBrainzArtist({
    required this.id,
    required this.name,
    this.origin,
    this.country,
    this.genre,
  });

  final String id;
  final String name;
  final String? origin;
  final String? country;
  final String? genre;
}

class _ArtistAccumulator {
  _ArtistAccumulator({required this.name});

  final String name;
  String? artistId;
  String? imageUrl;
  String? genre;
  String? origin;
  String? bio;
  bool hasDedicatedImage = false;
  final List<DemoArtistRelease> releases = [];

  DemoArtistProfile toProfile() => DemoArtistProfile(
    name: name,
    image: imageUrl,
    genre: genre ?? 'Indie',
    location: origin,
    origin: origin,
    bio: bio,
    artistId: artistId,
    releases: List.unmodifiable(releases),
    gallery: const [],
    similar: const [],
  );
}
