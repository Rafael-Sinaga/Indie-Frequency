import 'dart:async';
import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;

import 'music_genres.dart';
import 'web_jsonp_stub.dart'
    if (dart.library.html) 'web_jsonp_web.dart'
    as jsonp;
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
    this.artistImageUrl,
    this.releaseDate,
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
  final String? artistImageUrl;
  final DateTime? releaseDate;

  IndieCatalogTrack copyWith({String? artistImageUrl, String? genre}) =>
      IndieCatalogTrack(
        id: id,
        title: title,
        artistName: artistName,
        albumName: albumName,
        genre: genre ?? this.genre,
        artworkUrl: artworkUrl,
        audioUrl: audioUrl,
        duration: duration,
        source: source,
        artistId: artistId,
        artistImageUrl: artistImageUrl ?? this.artistImageUrl,
        releaseDate: releaseDate,
      );
}

class IndieCatalogSnapshot {
  const IndieCatalogSnapshot({this.artists = const [], this.tracks = const []});

  final List<DemoArtistProfile> artists;
  final List<IndieCatalogTrack> tracks;

  bool get isEmpty => artists.isEmpty && tracks.isEmpty;
}

class IndieCatalogApiService {
  IndieCatalogApiService({
    http.Client? client,
    String? jamendoClientId,
    String? jamendoBaseUrl,
    String? itunesBaseUrl,
    String? deezerBaseUrl,
    String? musicBrainzBaseUrl,
    String? theAudioDbBaseUrl,
    String? userAgent,
    this.requestTimeout = const Duration(seconds: 8),
  }) : _client = client ?? http.Client(),
       _ownsClient = client == null,
       _jamendoClientId = jamendoClientId ?? defaultJamendoClientId,
       _jamendoBaseUrl = jamendoBaseUrl ?? defaultJamendoBaseUrl,
       _itunesBaseUrl = itunesBaseUrl ?? defaultItunesBaseUrl,
       _deezerBaseUrl = deezerBaseUrl ?? defaultDeezerBaseUrl,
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
  static const defaultDeezerBaseUrl = String.fromEnvironment(
    'DEEZER_BASE_URL',
    defaultValue: 'https://api.deezer.com',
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
  final String _deezerBaseUrl;
  final String _musicBrainzBaseUrl;
  final String _theAudioDbBaseUrl;
  final String _userAgent;
  final Map<String, Future<IndieCatalogSnapshot>> _sessionCache = {};
  final Map<String, Future<IndieCatalogSnapshot>> _searchCache = {};
  final Map<String, Future<String?>> _artworkLookupCache = {};
  Future<List<_MusicBrainzArtist>>? _musicBrainzCache;
  DateTime? _lastMusicBrainzRequest;

  Future<IndieCatalogSnapshot> fetchCatalog({
    String query = 'indie indonesia',
    int limit = 20,
    bool forceRefresh = false,
  }) {
    final normalizedQuery = query.trim().isEmpty
        ? 'indie indonesia'
        : query.trim();
    final boundedLimit = limit.clamp(1, 50).toInt();
    final cacheKey = '${normalizedQuery.toLowerCase()}|$boundedLimit';
    if (forceRefresh) _musicBrainzCache = null;
    final cached = _sessionCache[cacheKey];
    if (!forceRefresh && cached != null) return cached;

    final request = _fetchCatalog(query: normalizedQuery, limit: boundedLimit);
    _sessionCache[cacheKey] = request;
    if (_sessionCache.length > 32) {
      _sessionCache.remove(_sessionCache.keys.first);
    }
    return request;
  }

  Future<IndieCatalogSnapshot> searchCatalog(
    String query, {
    int limit = 20,
    bool forceRefresh = false,
  }) {
    final normalized = query.trim().replaceAll(RegExp(r'\s+'), ' ');
    final term = normalized.isEmpty ? 'indie indonesia' : normalized;
    final boundedLimit = limit.clamp(1, 50).toInt();
    final key = '${_key(term)}|$boundedLimit';
    if (forceRefresh) _searchCache.remove(key);
    final cached = _searchCache[key];
    if (cached != null) return cached;
    final request = _searchCatalog(term, boundedLimit);
    _searchCache[key] = request;
    if (_searchCache.length > 32) _searchCache.remove(_searchCache.keys.first);
    return request;
  }

  Future<String?> resolveFreshAudioUrl({
    required String title,
    required String artist,
    String? currentUrl,
    String? failedUrl,
  }) async {
    final failed = failedUrl?.trim() ?? '';
    final current = currentUrl?.trim() ?? '';
    final currentUri = Uri.tryParse(current);
    if (current.isNotEmpty &&
        current != failed &&
        currentUri != null &&
        (currentUri.scheme == 'https' || currentUri.scheme == 'http') &&
        !_isExpiredDeezerPreview(current)) {
      return current;
    }
    final query = '$title $artist'.trim();
    final normalizedTitle = _key(title);
    final normalizedArtist = _key(artist);

    if (failed.isNotEmpty && _isDeezerPreview(failed)) {
      final itunesTracks = await _safeSource(
        () => _fetchItunesTracks(query: query, limit: 5),
        const <IndieCatalogTrack>[],
      );
      final itunesPlayable = itunesTracks
          .where((track) {
            final url = track.audioUrl?.trim() ?? '';
            return url.isNotEmpty && url != failed;
          })
          .toList(growable: false);
      final itunesExact = itunesPlayable.where(
        (track) =>
            _key(track.title) == normalizedTitle &&
            _key(track.artistName) == normalizedArtist,
      );
      final itunesUrl =
          itunesExact.map((track) => track.audioUrl!.trim()).firstOrNull ??
          itunesPlayable.map((track) => track.audioUrl!.trim()).firstOrNull;
      if (itunesUrl != null) return itunesUrl;
    }

    final snapshot = await searchCatalog(query, limit: 5, forceRefresh: true);
    final playable = snapshot.tracks.where((track) {
      final url = track.audioUrl?.trim() ?? '';
      if (url.isEmpty || url == failed) return false;
      if (failed.isNotEmpty &&
          _isDeezerPreview(failed) &&
          _isDeezerPreview(url)) {
        return false;
      }
      return true;
    }).toList();
    final exact = playable.where(
      (track) =>
          _key(track.title) == normalizedTitle &&
          _key(track.artistName) == normalizedArtist,
    );
    return exact.map((track) => track.audioUrl!.trim()).firstOrNull ??
        playable.map((track) => track.audioUrl!.trim()).firstOrNull;
  }

  static bool _isDeezerPreview(String rawUrl) {
    final uri = Uri.tryParse(rawUrl);
    return uri != null && uri.host.toLowerCase().contains('dzcdn.net');
  }

  static bool _isExpiredDeezerPreview(String rawUrl) {
    if (!_isDeezerPreview(rawUrl)) return false;
    final uri = Uri.tryParse(rawUrl)!;
    final expiry = int.tryParse(uri.queryParameters['exp'] ?? '');
    return expiry != null &&
        expiry <= DateTime.now().millisecondsSinceEpoch ~/ 1000;
  }

  Future<IndieCatalogSnapshot> searchCatalogByGenres(
    Iterable<String> genres, {
    int limit = 20,
    bool forceRefresh = false,
  }) {
    final normalizedGenres =
        genres
            .map((genre) => genre.trim().replaceAll(RegExp(r'\s+'), ' '))
            .where((genre) => genre.isNotEmpty)
            .toSet()
            .toList()
          ..sort((a, b) => _key(a).compareTo(_key(b)));
    if (normalizedGenres.isEmpty)
      return searchCatalog(
        'indie indonesia',
        limit: limit,
        forceRefresh: forceRefresh,
      );
    final boundedLimit = limit.clamp(1, 50).toInt();
    final key = 'genres:${normalizedGenres.map(_key).join('|')}|$boundedLimit';
    if (forceRefresh) _searchCache.remove(key);
    final cached = _searchCache[key];
    if (cached != null) return cached;
    final request = _searchCatalogByGenres(
      normalizedGenres,
      boundedLimit,
      forceRefresh,
    );
    _searchCache[key] = request;
    if (_searchCache.length > 32) _searchCache.remove(_searchCache.keys.first);
    return request;
  }

  Future<IndieCatalogSnapshot> _searchCatalogByGenres(
    List<String> genres,
    int limit,
    bool forceRefresh,
  ) async {
    final snapshots = await Future.wait(
      genres.map(
        (genre) =>
            searchCatalog(genre, limit: limit, forceRefresh: forceRefresh),
      ),
    );
    final tracks = _mergeTracks(
      snapshots.expand((snapshot) => snapshot.tracks).toList(),
    );
    final artistsByName = <String, DemoArtistProfile>{};
    for (final artist in snapshots.expand((snapshot) => snapshot.artists)) {
      artistsByName.putIfAbsent(_key(artist.name), () => artist);
    }
    final artists = artistsByName.values.toList()
      ..sort((a, b) => _key(a.name).compareTo(_key(b.name)));
    DemoArtistData.registerProfiles(artists);
    return IndieCatalogSnapshot(
      artists: List.unmodifiable(artists),
      tracks: List.unmodifiable(tracks),
    );
  }

  Future<IndieCatalogSnapshot> _searchCatalog(String query, int limit) async {
    final sources = await Future.wait<Object>([
      _safeSource(
        () => _fetchJamendoTracks(query: query, limit: limit),
        const <IndieCatalogTrack>[],
      ),
      _safeSource(
        () => _fetchItunesTracks(query: query, limit: limit),
        const <IndieCatalogTrack>[],
      ),
      _safeSource(
        () => _fetchJamendoArtists(query: query, limit: limit),
        const <_SearchArtist>[],
      ),
      _safeSource(
        () => _fetchItunesArtists(query: query, limit: limit),
        const <_SearchArtist>[],
      ),
      _safeSource(
        () => _fetchDeezerTracks(query: query, limit: limit),
        const <IndieCatalogTrack>[],
      ),
      _safeSource(
        () => _fetchDeezerArtists(query: query, limit: limit),
        const <_SearchArtist>[],
      ),
    ]);
    final tracks =
        _mergeTracks([
          ...(sources[0] as List<IndieCatalogTrack>),
          ...(sources[1] as List<IndieCatalogTrack>),
          ...(sources[4] as List<IndieCatalogTrack>),
        ])..sort(
          (a, b) => _compareSearch(
            query,
            a.title,
            a.artistName,
            b.title,
            b.artistName,
            a.id,
            b.id,
          ),
        );
    final artists = _mergeSearchArtists(tracks, [
      ...sources[2] as List<_SearchArtist>,
      ...sources[3] as List<_SearchArtist>,
      ...sources[5] as List<_SearchArtist>,
    ]);
    artists.removeWhere((artist) => _isGenericGenreName(artist.name));
    artists.sort((a, b) => _compareArtistSearch(query, a.name, b.name));
    await _enrichArtists(artists);
    final profiles = artists
        .where((artist) => !_isGenericGenreName(artist.name))
        .where(
          (artist) =>
              artist.releases.isNotEmpty ||
              artist.imageUrl != null ||
              artist.bio != null,
        )
        .map((artist) => artist.toProfile())
        .toList(growable: false);
    final imageByArtist = {
      for (final profile in profiles) _key(profile.name): profile.imageUrl,
    };
    final tracksWithArtistImages = tracks
        .map(
          (track) => track.copyWith(
            artistImageUrl: imageByArtist[_key(track.artistName)],
          ),
        )
        .toList(growable: false);
    DemoArtistData.registerProfiles(profiles);
    return IndieCatalogSnapshot(
      artists: List.unmodifiable(profiles),
      tracks: List.unmodifiable(tracksWithArtistImages),
    );
  }

  Future<DemoArtistProfile> fetchEnrichedArtistProfile(
    String artistName, {
    String fallbackGenre = 'Indie',
  }) async {
    final name = artistName.trim();
    final snapshot = await searchCatalog(name, limit: 25);
    final exact = snapshot.artists.where(
      (artist) => _key(artist.name) == _key(name),
    );
    if (exact.any((artist) => artist.imageUrl?.trim().isNotEmpty == true)) {
      return exact.firstWhere(
        (artist) => artist.imageUrl?.trim().isNotEmpty == true,
      );
    }

    final existing = exact.firstOrNull ?? DemoArtistData.find(name);
    final accumulator = _ArtistAccumulator(name: existing?.name ?? name)
      ..genre = existing?.genre ?? normalizeCatalogGenre(fallbackGenre)
      ..origin = existing?.origin ?? existing?.location
      ..bio = existing?.bio
      ..imageUrl = existing?.imageUrl
      ..hasDedicatedImage = existing?.imageUrl != null
      ..releases.addAll(existing?.releases ?? const []);
    await _enrichArtists([accumulator]);
    final profile = accumulator.toProfile();
    DemoArtistData.registerProfiles([profile]);
    return profile;
  }

  Future<Map<String, String>> fetchArtistImageUrls(
    Iterable<String> artistNames,
  ) async {
    final names = artistNames
        .map((name) => name.trim())
        .where((name) => name.isNotEmpty)
        .toSet();
    final entries = await Future.wait(
      names.map((name) async {
        var profile = DemoArtistData.find(name);
        if (profile?.imageUrl?.trim().isNotEmpty != true) {
          try {
            profile = await fetchEnrichedArtistProfile(name);
          } catch (error) {
            debugPrint('Artist image lookup unavailable for $name: $error');
          }
        }
        final url = profile?.imageUrl?.trim();
        return url?.isNotEmpty == true ? MapEntry(_key(name), url!) : null;
      }),
    );
    return Map.unmodifiable({
      for (final entry in entries.whereType<MapEntry<String, String>>())
        entry.key: entry.value,
    });
  }

  Future<String?> lookupArtistArtwork(String artistName) {
    final key = _key(artistName);
    if (key.isEmpty) return Future.value(null);
    return _artworkLookupCache.putIfAbsent(key, () async {
      final tracks = await _safeSource(
        () => _fetchItunesTracks(query: artistName, limit: 8),
        const <IndieCatalogTrack>[],
      );
      final normalized = _key(artistName);
      final match =
          tracks
              .where((track) => _key(track.artistName) == normalized)
              .firstOrNull ??
          tracks.firstOrNull;
      return _validArtworkUrl(match?.artworkUrl);
    });
  }

  Future<IndieCatalogTrack?> lookupIndonesianRepresentativeTrack(
    String artistName, {
    String genre = 'Indie',
  }) async {
    final tracks = await _safeSource(
      () => _fetchItunesTracks(query: artistName, limit: 8),
      const <IndieCatalogTrack>[],
    );
    final key = _key(artistName);
    return tracks.where((track) => _key(track.artistName) == key).firstOrNull ??
        tracks.firstOrNull;
  }

  Future<IndieCatalogSnapshot> searchIndonesianGenre(
    String genre, {
    int limit = 20,
    Iterable<String> allowedArtists = const [],
  }) async {
    final snapshot = await searchCatalog(genre, limit: limit);
    final allowed = allowedArtists.map(_key).toSet();
    final artists = snapshot.artists
        .where((artist) => allowed.contains(_key(artist.name)))
        .toList(growable: false);
    final names = artists.map((artist) => _key(artist.name)).toSet();
    final tracks = snapshot.tracks
        .where((track) => names.contains(_key(track.artistName)))
        .toList(growable: false);
    return IndieCatalogSnapshot(artists: artists, tracks: tracks);
  }

  static String? _validArtworkUrl(String? value) {
    final raw = value?.trim() ?? '';
    final uri = Uri.tryParse(raw);
    return uri != null && (uri.scheme == 'https' || uri.scheme == 'http')
        ? raw
        : null;
  }

  Future<List<_SearchArtist>> _fetchJamendoArtists({
    required String query,
    required int limit,
  }) async {
    if (_jamendoClientId.trim().isEmpty) return const [];
    final json = await _getJson(
      _uri(_jamendoBaseUrl, 'artists/', {
        'client_id': _jamendoClientId,
        'format': 'json',
        'limit': '$limit',
        'namesearch': query,
        'imagesize': '400',
      }),
    );
    final results = json?['results'];
    if (results is! List) return const [];
    return results
        .whereType<Map>()
        .map((row) {
          final item = Map<String, dynamic>.from(row);
          return _SearchArtist(
            id: _nonEmpty(item['id']),
            name: _string(item['name']),
            genre: _nonEmpty(item['genre']) == null
                ? null
                : normalizeCatalogGenre(item['genre']),
            origin: _nonEmpty(item['location'] ?? item['country']),
            imageUrl: _nonEmpty(item['image']),
          );
        })
        .where((artist) => artist.name.isNotEmpty)
        .toList(growable: false);
  }

  Future<List<_SearchArtist>> _fetchItunesArtists({
    required String query,
    required int limit,
  }) async {
    if (kIsWeb) return const [];
    final json = await _getJson(
      _uri(_itunesBaseUrl, 'search', {
        'term': query,
        'entity': 'musicArtist',
        'country': 'ID',
        'limit': '$limit',
      }),
    );
    final results = json?['results'];
    if (results is! List) return const [];
    return results
        .whereType<Map>()
        .map((row) {
          final item = Map<String, dynamic>.from(row);
          return _SearchArtist(
            id: _string(item['artistId']),
            name: _string(item['artistName']),
            genre: _nonEmpty(item['primaryGenreName']) == null
                ? null
                : normalizeCatalogGenre(item['primaryGenreName']),
          );
        })
        .where((artist) => artist.name.isNotEmpty)
        .toList(growable: false);
  }

  Future<List<IndieCatalogTrack>> _fetchDeezerTracks({
    required String query,
    required int limit,
  }) async {
    final json = await _getDeezerJson(
      _uri(_deezerBaseUrl, 'search/track', {'q': query, 'limit': '$limit'}),
    );
    return parseDeezerTracksPayload(json ?? const {});
  }

  Future<List<_SearchArtist>> _fetchDeezerArtists({
    required String query,
    required int limit,
  }) async {
    final json = await _getDeezerJson(
      _uri(_deezerBaseUrl, 'search/artist', {'q': query, 'limit': '$limit'}),
    );
    return parseDeezerArtistPayload(json ?? const {})
        .map(
          (artist) => _SearchArtist(
            id: artist.artistId,
            name: artist.name,
            genre: artist.genre,
            origin: artist.origin,
            imageUrl: artist.imageUrl,
          ),
        )
        .toList(growable: false);
  }

  @visibleForTesting
  static List<IndieCatalogTrack> parseDeezerTracksPayload(
    Map<String, dynamic> json,
  ) {
    final rows = json['data'];
    if (rows is! List) return const [];
    return rows
        .whereType<Map>()
        .map((row) {
          final item = Map<String, dynamic>.from(row);
          final artist = _map(item['artist']);
          final album = _map(item['album']);
          final artistName = _string(artist['name']);
          final trackName = _string(item['title']);
          if (artistName.isEmpty || trackName.isEmpty) return null;
          return IndieCatalogTrack(
            id: 'deezer:${_string(item['id'], fallback: '$artistName:$trackName')}',
            title: trackName,
            artistName: artistName,
            albumName: _string(album['title']),
            genre: 'Indie',
            artworkUrl:
                _nonEmpty(album['cover_xl']) ?? _nonEmpty(album['cover_big']),
            audioUrl: _nonEmpty(item['preview']),
            duration: _seconds(item['duration']),
            artistId: _nonEmpty(artist['id']),
            artistImageUrl:
                _nonEmpty(artist['picture_xl']) ??
                _nonEmpty(artist['picture_big']),
            source: 'Deezer',
          );
        })
        .whereType<IndieCatalogTrack>()
        .toList(growable: false);
  }

  @visibleForTesting
  static List<DemoArtistProfile> parseDeezerArtistPayload(
    Map<String, dynamic> json,
  ) {
    final rows = json['data'];
    if (rows is! List) return const [];
    return rows
        .whereType<Map>()
        .map((row) {
          final item = Map<String, dynamic>.from(row);
          final name = _string(item['name']);
          if (name.isEmpty) return null;
          return DemoArtistProfile(
            name: name,
            imageUrl:
                _nonEmpty(item['picture_xl']) ?? _nonEmpty(item['picture_big']),
            genre: 'Indie',
            location: null,
            bio: null,
            releases: const [],
            gallery: const [],
            similar: const [],
            artistId: _nonEmpty(item['id']),
          );
        })
        .whereType<DemoArtistProfile>()
        .toList(growable: false);
  }

  List<_ArtistAccumulator> _mergeSearchArtists(
    List<IndieCatalogTrack> tracks,
    List<_SearchArtist> searchArtists,
  ) {
    final artists = _mergeArtists(tracks, const []);
    final byName = {for (final artist in artists) _key(artist.name): artist};
    for (final result in searchArtists) {
      final artist = byName.putIfAbsent(
        _key(result.name),
        () => _ArtistAccumulator(name: result.name),
      );
      artist.artistId ??= result.id;
      artist.genre ??= result.genre;
      artist.origin ??= result.origin;
      if (result.imageUrl?.trim().isNotEmpty == true) {
        artist.imageUrl = result.imageUrl;
        artist.hasDedicatedImage = true;
      }
    }
    return byName.values.toList(growable: true);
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
      _safeSource(_fetchMusicBrainzArtistsCached, const <_MusicBrainzArtist>[]),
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
    final imageByArtist = {
      for (final profile in profiles) _key(profile.name): profile.imageUrl,
    };
    final tracksWithArtistImages = uniqueTracks
        .map(
          (track) => track.copyWith(
            artistImageUrl: imageByArtist[_key(track.artistName)],
          ),
        )
        .toList(growable: false);
    DemoArtistData.registerProfiles(profiles);
    return IndieCatalogSnapshot(
      artists: List.unmodifiable(profiles),
      tracks: List.unmodifiable(tracksWithArtistImages),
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
    final json = await _getJson(_uri(_jamendoBaseUrl, 'tracks/', params));
    final results = json?['results'];
    if (results is! List) return const [];
    return results
        .whereType<Map>()
        .map((row) {
          final item = Map<String, dynamic>.from(row);
          final musicInfo = _map(item['musicinfo']);
          final tags = _map(musicInfo['tags']);
          return IndieCatalogTrack(
            id: 'jamendo:${_string(item['id'])}',
            title: _string(item['name'], fallback: 'Tanpa judul'),
            artistName: _string(
              item['artist_name'],
              fallback: 'Artis independen',
            ),
            albumName: _string(item['album_name']),
            genre: normalizeCatalogGenre(
              _firstTag(tags['genres']) ?? _firstTag(tags['instruments']),
            ),
            artworkUrl: _nonEmpty(item['image']),
            audioUrl: _nonEmpty(item['audio']),
            duration: _seconds(item['duration']),
            artistId: _nonEmpty(item['artist_id']),
            source: 'Jamendo',
            releaseDate: _date(item['releasedate'] ?? item['album_date']),
          );
        })
        .toList(growable: false);
  }

  Future<List<IndieCatalogTrack>> _fetchItunesTracks({
    required String query,
    required int limit,
  }) async {
    if (kIsWeb) return const [];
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
    return results
        .whereType<Map>()
        .map((row) {
          final item = Map<String, dynamic>.from(row);
          final trackId = _string(item['trackId']);
          return IndieCatalogTrack(
            id: 'itunes:$trackId',
            title: _string(item['trackName'], fallback: 'Tanpa judul'),
            artistName: _string(
              item['artistName'],
              fallback: 'Artis independen',
            ),
            albumName: _string(item['collectionName']),
            genre: normalizeCatalogGenre(
              _string(item['primaryGenreName'], fallback: 'Indie'),
            ),
            artworkUrl: _upscaleArtwork(_nonEmpty(item['artworkUrl100'])),
            audioUrl: _nonEmpty(item['previewUrl']),
            duration: _milliseconds(item['trackTimeMillis']),
            artistId: _nonEmpty(item['artistId']),
            source: 'iTunes',
            releaseDate: _date(item['releaseDate']),
          );
        })
        .toList(growable: false);
  }

  Future<List<_MusicBrainzArtist>> _fetchMusicBrainzArtists() async {
    final lastRequest = _lastMusicBrainzRequest;
    if (lastRequest != null) {
      final wait =
          const Duration(seconds: 1) - DateTime.now().difference(lastRequest);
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
    return results
        .whereType<Map>()
        .map((row) {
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
            genre: tagNames.isEmpty
                ? null
                : normalizeCatalogGenre(tagNames.first),
          );
        })
        .where((artist) => artist.name.isNotEmpty)
        .toList(growable: false);
  }

  Future<List<_MusicBrainzArtist>> _fetchMusicBrainzArtistsCached() =>
      _musicBrainzCache ??= _fetchMusicBrainzArtists();

  Future<void> _enrichArtists(List<_ArtistAccumulator> artists) async {
    final candidates = artists
        .where((artist) => artist.bio == null || !artist.hasDedicatedImage)
        .take(6)
        .toList();
    await Future.wait(
      candidates.map((artist) async {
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
          artist.genre ??= _nonEmpty(data['strGenre']) == null
              ? null
              : normalizeCatalogGenre(data['strGenre']);
        }, false);
        final wiki = await _fetchWikipediaArtist(artist.name);
        if (wiki != null) {
          artist.bio = _nonEmpty(wiki['extract']) ?? artist.bio;
          if (!artist.hasDedicatedImage) {
            final thumbnail = _nonEmpty(_map(wiki['thumbnail'])['source']);
            artist.imageUrl = thumbnail ?? artist.imageUrl;
            artist.hasDedicatedImage =
                thumbnail != null || artist.hasDedicatedImage;
          }
        }
      }),
    );
  }

  Future<Map<String, dynamic>?> _fetchWikipediaArtist(String artistName) async {
    for (final language in const ['id', 'en']) {
      final json = await _getJson(
        _uri('https://$language.wikipedia.org/w', 'api.php', {
          'action': 'query',
          'generator': 'search',
          'gsrsearch': '$artistName musik OR band OR penyanyi',
          'gsrlimit': '8',
          'prop': 'pageimages|extracts',
          'exintro': '1',
          'explaintext': '1',
          'exsentences': '4',
          'pithumbsize': '800',
          'format': 'json',
          'origin': '*',
        }),
      );
      final pages = _map(_map(json?['query'])['pages']);
      final candidates =
          pages.values
              .whereType<Map>()
              .map((page) => Map<String, dynamic>.from(page))
              .where(
                (page) =>
                    _wikipediaTitleMatches(artistName, _string(page['title'])),
              )
              .toList()
            ..sort(
              (a, b) => _wikipediaTitleScore(artistName, _string(a['title']))
                  .compareTo(
                    _wikipediaTitleScore(artistName, _string(b['title'])),
                  ),
            );
      if (candidates.isEmpty) continue;
      final selected = candidates.first;
      if (_nonEmpty(selected['extract']) != null ||
          _nonEmpty(_map(selected['thumbnail'])['source']) != null) {
        return selected;
      }
    }
    return null;
  }

  Future<Map<String, dynamic>?> _getDeezerJson(Uri uri) async {
    if (!kIsWeb) return _getJson(uri);
    try {
      return await jsonp.fetchJsonp(uri, requestTimeout);
    } on Object catch (error) {
      if (kDebugMode) debugPrint('Deezer JSONP request failed: $error');
      return null;
    }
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
      final key = '${_key(track.title)}|${_key(track.artistName)}';
      final current = merged[key];
      if (current == null) {
        merged[key] = track;
      } else {
        final preferIncomingDeezer =
            _isPlayableDeezerPreview(track) &&
            !_isPlayableDeezerPreview(current);
        final preferredAudioTrack = preferIncomingDeezer ? track : current;
        merged[key] = IndieCatalogTrack(
          id: current.id,
          title: current.title,
          artistName: current.artistName,
          albumName: current.albumName,
          genre: current.genre == 'Indie' ? track.genre : current.genre,
          artworkUrl: current.artworkUrl ?? track.artworkUrl,
          audioUrl:
              preferredAudioTrack.audioUrl ??
              current.audioUrl ??
              track.audioUrl,
          duration:
              preferredAudioTrack.duration ??
              current.duration ??
              track.duration,
          artistId: current.artistId ?? track.artistId,
          artistImageUrl: current.artistImageUrl ?? track.artistImageUrl,
          releaseDate: current.releaseDate ?? track.releaseDate,
          source: preferredAudioTrack.source,
        );
      }
    }
    return merged.values.toList(growable: false);
  }

  static bool _isPlayableDeezerPreview(IndieCatalogTrack track) =>
      track.source.toLowerCase() == 'deezer' &&
      track.audioUrl?.trim().isNotEmpty == true;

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
      artist.releases.add(
        DemoArtistRelease(
          track.title,
          [
            track.albumName,
            track.genre,
          ].where((value) => value.isNotEmpty).join(' · '),
          track.artworkUrl,
          audioUrl: track.audioUrl,
          duration: track.duration,
        ),
      );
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
    return Uri.parse(
      normalizedBase,
    ).resolve(path).replace(queryParameters: query);
  }

  static String _key(String value) =>
      value.trim().toLowerCase().replaceAll(RegExp(r'\s+'), ' ');

  static bool _isGenericGenreName(String value) => const {
    'indie',
    'indie rock',
    'indie pop',
    'folk',
    'alternative',
    'electronic',
    'lo-fi',
    'shoegaze',
    'pop',
    'rock',
    'dangdut',
  }.contains(_key(value));

  static bool _wikipediaTitleMatches(String artistName, String title) {
    final artist = _key(artistName);
    final page = _key(title);
    return artist.isNotEmpty &&
        (page == artist ||
            page.startsWith('$artist ') ||
            (artist.length > 4 && page.contains(artist)));
  }

  static int _wikipediaTitleScore(String artistName, String title) {
    final artist = _key(artistName);
    final page = _key(title);
    if (page == artist) return 0;
    if (page.startsWith('$artist ')) return 1;
    return 2;
  }

  static DateTime? _date(Object? value) {
    final raw = _nonEmpty(value);
    return raw == null ? null : DateTime.tryParse(raw)?.toLocal();
  }

  static int _compareSearch(
    String query,
    String aTitle,
    String aArtist,
    String bTitle,
    String bArtist,
    String aId,
    String bId,
  ) {
    final aScore = _matchScore(query, aTitle, aArtist);
    final bScore = _matchScore(query, bTitle, bArtist);
    if (aScore != bScore) return aScore.compareTo(bScore);
    final artistCompare = _key(aArtist).compareTo(_key(bArtist));
    if (artistCompare != 0) return artistCompare;
    final titleCompare = _key(aTitle).compareTo(_key(bTitle));
    return titleCompare != 0 ? titleCompare : aId.compareTo(bId);
  }

  static int _compareArtistSearch(String query, String aName, String bName) {
    final aScore = _artistMatchScore(query, aName);
    final bScore = _artistMatchScore(query, bName);
    final scoreCompare = aScore.compareTo(bScore);
    return scoreCompare != 0
        ? scoreCompare
        : _key(aName).compareTo(_key(bName));
  }

  static int _matchScore(String query, String title, String artist) {
    final queryKey = _key(query);
    final titleKey = _key(title);
    final artistKey = _key(artist);
    if (artistKey == queryKey || titleKey == queryKey) return 0;
    if (artistKey.startsWith(queryKey) || titleKey.startsWith(queryKey))
      return 1;
    if (artistKey.contains(queryKey) || titleKey.contains(queryKey)) return 2;
    return 3;
  }

  static int _artistMatchScore(String query, String name) {
    final queryKey = _key(query);
    final nameKey = _key(name);
    if (nameKey == queryKey) return 0;
    if (nameKey.startsWith(queryKey)) return 1;
    if (nameKey.contains(queryKey)) return 2;
    return 3;
  }

  static String _string(Object? value, {String fallback = ''}) =>
      value?.toString().trim().isNotEmpty == true
      ? value.toString().trim()
      : fallback;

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

class _SearchArtist {
  const _SearchArtist({
    required this.id,
    required this.name,
    this.genre,
    this.origin,
    this.imageUrl,
  });

  final String? id;
  final String name;
  final String? genre;
  final String? origin;
  final String? imageUrl;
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
    genre: normalizeCatalogGenre(genre),
    location: origin,
    origin: origin,
    bio: bio,
    artistId: artistId,
    releases: List.unmodifiable(releases),
    gallery: const [],
    similar: const [],
  );
}
