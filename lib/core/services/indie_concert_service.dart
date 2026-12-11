import 'dart:async';
import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../features/concerts/data/concert_demo_data.dart';
import '../services/indie_catalog_api_service.dart';
import '../services/music_genres.dart';
import '../supabase/supabase_service.dart';

/// Loads public event metadata from MusicBrainz and the optional Supabase
/// `concerts` catalog. If those sources have no upcoming events, screens use
/// a clearly labeled local showcase schedule for demo browsing.
class IndieConcertService {
  IndieConcertService({
    http.Client? httpClient,
    SupabaseClient? supabaseClient,
    bool useSupabase = true,
    this.timeout = const Duration(seconds: 8),
    String? musicBrainzBaseUrl,
    String? userAgent,
    this.fetchOverride,
  }) : _http = httpClient ?? http.Client(),
       _ownsHttp = httpClient == null,
       _supabaseClient = supabaseClient,
       _useSupabase = useSupabase,
       _musicBrainzBaseUrl = musicBrainzBaseUrl ?? IndieCatalogApiService.defaultMusicBrainzBaseUrl,
       _userAgent = userAgent ?? IndieCatalogApiService.defaultUserAgent;

  static IndieConcertService instance = IndieConcertService();

  final http.Client _http;
  final bool _ownsHttp;
  final SupabaseClient? _supabaseClient;
  final bool _useSupabase;
  final Duration timeout;
  final String _musicBrainzBaseUrl;
  final String _userAgent;
  final Map<String, List<ConcertEvent>> _artistShowcases = {};
  /// Optional source override for deterministic tests.
  final Future<List<ConcertEvent>> Function()? fetchOverride;
  Future<List<ConcertEvent>>? _request;

  Future<List<ConcertEvent>> fetchConcerts({bool forceRefresh = false}) {
    if (!forceRefresh && _request != null) return _request!;
    final request = _fetch();
    _request = request;
    return request;
  }

  Future<List<ConcertEvent>> _fetch() async {
    if (fetchOverride != null) {
      final events = await fetchOverride!();
      return _publishUpcomingSchedule(events);
    }
    final sources = await Future.wait<List<ConcertEvent>>([
      _fetchSupabase(),
      _fetchMusicBrainz(),
    ]);
    final merged = await _enrichConcertArtistImages(
      mergeConcerts(sources[0], sources[1]),
    );
    return _publishUpcomingSchedule(merged);
  }

  Future<List<ConcertEvent>> fetchConcertsForArtist(String artistName) async {
    final needle = _key(artistName);
    if (needle.isEmpty) return const [];
    final schedule = await fetchConcerts();
    final matching = schedule.where((event) =>
        _key(event.artist) == needle || _key(event.artist).contains(needle) || needle.contains(_key(event.artist))).toList()
      ..sort((a, b) => a.dateTime.compareTo(b.dateTime));
    if (matching.isNotEmpty) return List.unmodifiable(matching);
    final localShowcases = _artistShowcases.putIfAbsent(
      needle,
      () => curatedShowcases(DateTime.now(), artistName: artistName),
    );
    _publishUpcomingSchedule(schedule);
    return List.unmodifiable(localShowcases);
  }

  List<ConcertEvent> _publishUpcomingSchedule(Iterable<ConcertEvent> source) {
    final today = _dateOnly(DateTime.now());
    final upcoming = source.where((event) => !_dateOnly(event.dateTime).isBefore(today)).toList();
    final schedule = upcoming.isEmpty ? curatedShowcases(DateTime.now()) : upcoming;
    for (final artistEvents in _artistShowcases.values) {
      schedule.addAll(artistEvents.where((event) => !_dateOnly(event.dateTime).isBefore(today)));
    }
    final unique = <String, ConcertEvent>{};
    for (final event in schedule) {
      unique.putIfAbsent(event.id, () => event);
    }
    schedule
      ..clear()
      ..addAll(unique.values);
    schedule.sort((a, b) => a.dateTime.compareTo(b.dateTime));
    liveConcerts
      ..clear()
      ..addAll(schedule);
    return List.unmodifiable(schedule);
  }

  static List<ConcertEvent> curatedShowcases(DateTime now, {String? artistName}) {
    final names = artistName?.trim().isNotEmpty == true
        ? List<String>.filled(5, artistName!.trim())
        : const ['Kolektif Skena', 'Kolektif Skena', 'Kolektif Skena', 'Kolektif Skena', 'Kolektif Skena'];
    const days = [3, 7, 14, 21, 30];
    const titles = [
      'Panggung Skena Jakarta',
      'Malam Indie Bandung',
      'Sesi Akustik Yogyakarta',
      'Ruang Musik Surabaya',
      'Nada Kota Denpasar',
    ];
    const cities = ['Jakarta', 'Bandung', 'Yogyakarta', 'Surabaya', 'Denpasar'];
    const venues = ['Ruang Skena Jakarta', 'Panggung Kolektif Bandung', 'Pendopo Musik Jogja', 'Ruang Suara Surabaya', 'Teras Musik Bali'];
    const genres = ['Indie Rock', 'Indie Pop', 'Folk', 'Alternative', 'Electronic'];
    return List.generate(days.length, (index) {
      final date = now.add(Duration(days: days[index]));
      final eventDate = DateTime(date.year, date.month, date.day, 19);
      final slug = artistName?.trim().isNotEmpty == true
          ? Uri.encodeComponent(artistName!.trim().toLowerCase())
          : 'community';
      final id = 'demo-showcase-$slug-${_dateKey(eventDate)}';
      return ConcertEvent(
        id: id,
        title: artistName?.trim().isNotEmpty == true
            ? 'Showcase Lokal: ${artistName!.trim()}' : titles[index],
        artist: names[index],
        genre: genres[index],
        dateLabel: _dateLabel(eventDate),
        dateTime: eventDate,
        venue: venues[index],
        location: cities[index],
        price: 150000,
        description: 'Jadwal ilustratif untuk demo lokal Indie Frequency. Konfirmasi jadwal, lokasi, dan harga kepada penyelenggara sebelum hadir.',
        maxTicketsPerUser: 5,
        isDemoSchedule: true,
      );
    });
  }

  static DateTime _dateOnly(DateTime value) => DateTime(value.year, value.month, value.day);
  static String _key(String value) => value.trim().toLowerCase().replaceAll(RegExp(r'\s+'), ' ');
  static String _dateKey(DateTime value) => '${value.year}${value.month.toString().padLeft(2, '0')}${value.day.toString().padLeft(2, '0')}';

  Future<List<ConcertEvent>> _enrichConcertArtistImages(
    List<ConcertEvent> events,
  ) async {
    final missing = events
        .where((event) => event.posterUrl?.trim().isEmpty != false && event.artistImageUrl?.trim().isEmpty != false)
        .toList(growable: false);
    final names = missing.map((event) => event.artist.trim()).where((name) => name.isNotEmpty).toSet().take(3);
    final images = <String, String>{};
    await Future.wait(names.map((name) async {
      final result = await IndieCatalogApiService.instance.searchCatalog(name, limit: 5);
      final profile = result.artists.where((artist) => artist.name.trim().toLowerCase() == name.toLowerCase()).firstOrNull;
      final image = profile?.imageUrl ?? result.tracks.map((track) => track.artistImageUrl ?? track.artworkUrl).whereType<String>().firstOrNull;
      if (image?.trim().isNotEmpty == true) images[name.toLowerCase()] = image!;
    }));
    return events.map((event) {
      if (event.posterUrl?.trim().isNotEmpty == true || event.artistImageUrl?.trim().isNotEmpty == true) return event;
      final image = images[event.artist.trim().toLowerCase()];
      return image == null ? event : event.copyWith(artistImageUrl: image);
    }).toList(growable: false);
  }

  Future<List<ConcertEvent>> _fetchSupabase() async {
    final client = _useSupabase ? (_supabaseClient ?? SupabaseService.client) : null;
    if (client == null) return const [];
    try {
      final rows = await client
          .from('concerts')
          .select('*')
          .order('event_date', ascending: true)
          .timeout(timeout);
      return rows.whereType<Map>().map((row) => fromSupabaseRow(Map<String, dynamic>.from(row))).whereType<ConcertEvent>().toList();
    } catch (error) {
      debugPrint('Supabase concerts unavailable: $error');
      return const [];
    }
  }

  Future<List<ConcertEvent>> _fetchMusicBrainz() async {
    try {
      final base = _musicBrainzBaseUrl.endsWith('/')
          ? _musicBrainzBaseUrl
          : '$_musicBrainzBaseUrl/';
      final uri = Uri.parse('${base}event/').replace(queryParameters: {
        'query': 'type:Concert AND (area:Indonesia OR tag:indie)',
        'fmt': 'json',
        'limit': '15',
      });
      final response = await _http.get(uri, headers: {'User-Agent': _userAgent}).timeout(timeout);
      if (response.statusCode < 200 || response.statusCode >= 300) return const [];
      final decoded = jsonDecode(response.body);
      if (decoded is! Map || decoded['events'] is! List) return const [];
      return (decoded['events'] as List)
          .whereType<Map>()
          .map((row) => fromMusicBrainzRow(Map<String, dynamic>.from(row)))
          .whereType<ConcertEvent>()
          .toList();
    } catch (error) {
      debugPrint('MusicBrainz events unavailable: $error');
      return const [];
    }
  }

  static List<ConcertEvent> mergeConcerts(
    Iterable<ConcertEvent> supabaseEvents,
    Iterable<ConcertEvent> musicBrainzEvents,
  ) {
    final result = <String, ConcertEvent>{};
    for (final event in [...supabaseEvents, ...musicBrainzEvents]) {
      final key = _eventKey(event);
      result.putIfAbsent(key, () => event);
    }
    final merged = result.values.toList()
      ..sort((a, b) => a.dateTime.compareTo(b.dateTime));
    return merged;
  }

  static ConcertEvent? fromSupabaseRow(Map<String, dynamic> row) {
    final id = _string(row['id'] ?? row['event_id']);
    final title = _string(row['title'] ?? row['name']);
    final date = _date(row['event_date'] ?? row['date'] ?? row['start_time'] ?? row['begin']);
    if (id.isEmpty || title.isEmpty || date == null) return null;
    final artist = _string(row['artist_name'] ?? row['artist']);
    return ConcertEvent(
      id: 'supabase:$id',
      title: title,
      artist: artist.isEmpty ? 'Pengisi acara belum tersedia' : artist,
      genre: normalizeCatalogGenre(row['genre']),
      dateLabel: _dateLabel(date),
      dateTime: date,
      venue: _string(row['venue'] ?? row['venue_name'], fallback: 'Lokasi belum tersedia'),
      location: _string(row['location'] ?? row['city'], fallback: 'Indonesia'),
      price: _integer(row['price'] ?? row['ticket_price']),
      posterUrl: _url(row['poster_url'] ?? row['image_url'] ?? row['artwork_url']),
      artistImageUrl: _url(row['artist_image_url'] ?? row['performer_image_url']),
      doorsOpen: _stringOrNull(row['doors_open']),
      ageLimit: _stringOrNull(row['age_limit']),
      description: _stringOrNull(row['description']),
      artistDescription: _stringOrNull(row['artist_description']),
      maxTicketsPerUser: _integer(row['max_tickets_per_user']).clamp(2, 5),
    );
  }

  static ConcertEvent? fromMusicBrainzRow(Map<String, dynamic> row) {
    final id = _string(row['id']);
    final title = _string(row['name']);
    final lifeSpan = row['life-span'] is Map ? row['life-span'] as Map : const {};
    final begin = _string(lifeSpan['begin']);
    final time = _string(row['time']);
    final date = _date(begin.isEmpty ? null : time.isEmpty ? begin : '${begin}T$time');
    if (id.isEmpty || title.isEmpty || date == null) return null;
    final relations = row['relations'] is List ? row['relations'] as List : const [];
    var artist = '';
    for (final value in relations.whereType<Map>()) {
      final relation = Map<String, dynamic>.from(value);
      final entity = relation['artist'];
      if (entity is Map && _string(entity['name']).isNotEmpty) {
        artist = _string(entity['name']);
        break;
      }
    }
    final place = row['place'] is Map ? Map<String, dynamic>.from(row['place'] as Map) : const <String, dynamic>{};
    final area = place['area'] is Map ? Map<String, dynamic>.from(place['area'] as Map) : const <String, dynamic>{};
    return ConcertEvent(
      id: 'musicbrainz:$id',
      title: title,
      artist: artist.isEmpty ? 'Pengisi acara belum tersedia' : artist,
      genre: normalizeCatalogGenre(row['disambiguation']),
      dateLabel: _dateLabel(date),
      dateTime: date,
      venue: _string(place['name'], fallback: 'Lokasi belum tersedia'),
      location: _string(area['name'], fallback: 'Indonesia'),
      posterUrl: null,
      description: _stringOrNull(row['disambiguation']),
    );
  }

  static String _eventKey(ConcertEvent event) =>
      '${event.title.trim().toLowerCase()}|${event.dateTime.toIso8601String().substring(0, 10)}|${event.venue.trim().toLowerCase()}';

  static String _string(Object? value, {String fallback = ''}) =>
      value?.toString().trim().isNotEmpty == true ? value.toString().trim() : fallback;

  static String? _stringOrNull(Object? value) => _string(value).isEmpty ? null : _string(value);
  static String? _url(Object? value) {
    final raw = _string(value);
    final uri = Uri.tryParse(raw);
    return uri != null && (uri.scheme == 'https' || uri.scheme == 'http') ? raw : null;
  }
  static int _integer(Object? value) => value is num ? value.round() : int.tryParse(_string(value)) ?? 0;
  static DateTime? _date(Object? value) {
    final raw = _string(value);
    return raw.isEmpty ? null : DateTime.tryParse(raw)?.toLocal();
  }
  static String _dateLabel(DateTime date) =>
      '${date.day.toString().padLeft(2, '0')} ${_months[date.month - 1]} ${date.year} · ${date.hour.toString().padLeft(2, '0')}.${date.minute.toString().padLeft(2, '0')}';
  static const _months = ['JAN', 'FEB', 'MAR', 'APR', 'MEI', 'JUN', 'JUL', 'AGU', 'SEP', 'OKT', 'NOV', 'DES'];

  void dispose() {
    if (_ownsHttp) _http.close();
  }
}
