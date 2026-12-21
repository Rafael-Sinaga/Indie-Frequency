import 'package:flutter/foundation.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../features/concerts/data/concert_demo_data.dart';
import '../services/indie_catalog_api_service.dart';
import '../services/music_genres.dart';
import '../supabase/supabase_service.dart';

class IndieConcertService {
  IndieConcertService({
    SupabaseClient? supabaseClient,
    bool useSupabase = true,
    this.timeout = const Duration(seconds: 8),
    this.fetchOverride,
  }) : _supabaseClient = supabaseClient,
       _useSupabase = useSupabase;

  static IndieConcertService instance = IndieConcertService();
  static const requestCacheDuration = Duration(minutes: 5);

  final SupabaseClient? _supabaseClient;
  final bool _useSupabase;
  final Duration timeout;
  final Future<List<ConcertEvent>> Function()? fetchOverride;
  Future<List<ConcertEvent>>? _request;
  DateTime? _requestCreatedAt;
  int lastSupabaseEventCount = 0;
  bool get usesFetchOverride => fetchOverride != null;

  Future<List<ConcertEvent>> fetchConcerts({bool forceRefresh = false}) {
    final cacheIsFresh =
        _requestCreatedAt != null &&
        DateTime.now().difference(_requestCreatedAt!) < requestCacheDuration;
    if (!forceRefresh && _request != null && cacheIsFresh) return _request!;
    final request = _fetch();
    _request = request;
    _requestCreatedAt = DateTime.now();
    return request;
  }

  Future<List<ConcertEvent>> _fetch() async {
    if (fetchOverride != null) {
      final events = await fetchOverride!();
      return _publishUpcomingSchedule(events);
    }
    final events = await _fetchSupabase();
    lastSupabaseEventCount = events.length;
    final source = events.isEmpty ? curatedIndonesianIndieConcerts : events;
    final merged = await _enrichConcertArtistImages(source);
    return _publishUpcomingSchedule(merged);
  }

  Future<List<ConcertEvent>> fetchConcertsForArtist(String artistName) async {
    if (_key(artistName).isEmpty) return const [];
    final fetched = await (fetchOverride?.call() ?? _fetchSupabase());
    final source = fetched.isEmpty && fetchOverride == null
        ? curatedIndonesianIndieConcerts
        : fetched;
    final today = _dateOnly(DateTime.now());
    final matches =
        mergeConcerts(source, const <ConcertEvent>[])
            .where(
              (event) =>
                  !_dateOnly(event.dateTime).isBefore(today) &&
                  _artistMatches(event.artist, artistName),
            )
            .toList()
          ..sort((a, b) => a.dateTime.compareTo(b.dateTime));
    registerConcertEvents(matches);
    return List.unmodifiable(matches);
  }

  static bool _artistMatches(String lineup, String artistName) {
    final needle = _key(artistName);
    return lineup
        .split(RegExp(r'\s*(?:,|;|\||\band\b|\bwith\b|\bfeat(?:uring)?\.?)\s*'))
        .any((name) => _key(name) == needle);
  }

  List<ConcertEvent> _publishUpcomingSchedule(Iterable<ConcertEvent> source) {
    final today = _dateOnly(DateTime.now());
    final unique = <String, ConcertEvent>{};
    for (final event in source) {
      if (_dateOnly(event.dateTime).isBefore(today)) {
        continue;
      }
      unique.putIfAbsent(event.id, () => event);
    }
    final schedule = unique.values.toList()
      ..sort((a, b) => a.dateTime.compareTo(b.dateTime));
    liveConcerts
      ..clear()
      ..addAll(schedule);
    return List.unmodifiable(schedule);
  }

  static DateTime _dateOnly(DateTime value) =>
      DateTime(value.year, value.month, value.day);
  static String _key(String value) =>
      value.trim().toLowerCase().replaceAll(RegExp(r'\s+'), ' ');

  Future<List<ConcertEvent>> _enrichConcertArtistImages(
    List<ConcertEvent> events,
  ) async {
    final missing = events
        .where(
          (event) =>
              event.posterUrl?.trim().isEmpty != false &&
              event.artistImageUrl?.trim().isEmpty != false,
        )
        .toList(growable: false);
    final names = missing
        .map((event) => event.artist.trim())
        .where((name) => name.isNotEmpty)
        .toSet()
        .take(3);
    final images = <String, String>{};
    await Future.wait(
      names.map((name) async {
        final result = await IndieCatalogApiService.instance.searchCatalog(
          name,
          limit: 5,
        );
        final profile = result.artists
            .where(
              (artist) =>
                  artist.name.trim().toLowerCase() == name.toLowerCase(),
            )
            .firstOrNull;
        final image =
            profile?.imageUrl ??
            result.tracks
                .map((track) => track.artistImageUrl ?? track.artworkUrl)
                .whereType<String>()
                .firstOrNull;
        if (image?.trim().isNotEmpty == true)
          images[name.toLowerCase()] = image!;
      }),
    );
    return events
        .map((event) {
          if (event.posterUrl?.trim().isNotEmpty == true ||
              event.artistImageUrl?.trim().isNotEmpty == true)
            return event;
          final image = images[event.artist.trim().toLowerCase()];
          return image == null ? event : event.copyWith(artistImageUrl: image);
        })
        .toList(growable: false);
  }

  Future<List<ConcertEvent>> _fetchSupabase() async {
    final client = _useSupabase
        ? (_supabaseClient ?? SupabaseService.client)
        : null;
    if (client == null) return const [];
    try {
      final rows = await client
          .from('concerts')
          .select('*')
          .order('event_date', ascending: true)
          .timeout(timeout);
      return rows
          .whereType<Map>()
          .map((row) => fromSupabaseRow(Map<String, dynamic>.from(row)))
          .whereType<ConcertEvent>()
          .toList();
    } catch (error) {
      debugPrint('Supabase concerts unavailable: $error');
      return const [];
    }
  }

  static List<ConcertEvent> mergeConcerts(
    Iterable<ConcertEvent> supabaseEvents,
    Iterable<ConcertEvent> additionalEvents,
  ) {
    final result = <String, ConcertEvent>{};
    for (final event in [...supabaseEvents, ...additionalEvents]) {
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
    final date = _date(
      row['event_date'] ?? row['date'] ?? row['start_time'] ?? row['begin'],
    );
    if (id.isEmpty || title.isEmpty || date == null) return null;
    final artist = _string(row['artist_name'] ?? row['artist']);
    return ConcertEvent(
      id: 'supabase:$id',
      title: title,
      artist: artist.isEmpty ? 'Pengisi acara belum tersedia' : artist,
      genre: normalizeCatalogGenre(row['genre']),
      dateLabel: _dateLabel(date),
      dateTime: date,
      venue: _string(
        row['venue'] ?? row['venue_name'],
        fallback: 'Lokasi belum tersedia',
      ),
      location: _string(row['location'] ?? row['city'], fallback: 'Indonesia'),
      price: _integer(row['price'] ?? row['ticket_price']),
      posterUrl: _url(
        row['poster_url'] ?? row['image_url'] ?? row['artwork_url'],
      ),
      artistImageUrl: _url(
        row['artist_image_url'] ?? row['performer_image_url'],
      ),
      doorsOpen: _stringOrNull(row['doors_open']),
      ageLimit: _stringOrNull(row['age_limit']),
      description: _stringOrNull(row['description']),
      artistDescription: _stringOrNull(row['artist_description']),
      maxTicketsPerUser: _integer(row['max_tickets_per_user']).clamp(2, 5),
    );
  }

  static String _eventKey(ConcertEvent event) =>
      '${_key(event.title)}|${_key(event.artist)}|${event.dateTime.toIso8601String().substring(0, 10)}';

  static String _string(Object? value, {String fallback = ''}) =>
      value?.toString().trim().isNotEmpty == true
      ? value.toString().trim()
      : fallback;

  static String? _stringOrNull(Object? value) =>
      _string(value).isEmpty ? null : _string(value);
  static String? _url(Object? value) {
    final raw = _string(value);
    final uri = Uri.tryParse(raw);
    return uri != null && (uri.scheme == 'https' || uri.scheme == 'http')
        ? raw
        : null;
  }

  static int _integer(Object? value) =>
      value is num ? value.round() : int.tryParse(_string(value)) ?? 0;
  static DateTime? _date(Object? value) {
    final raw = _string(value);
    return raw.isEmpty ? null : DateTime.tryParse(raw)?.toLocal();
  }

  static String _dateLabel(DateTime date) =>
      '${date.day.toString().padLeft(2, '0')} ${_months[date.month - 1]} ${date.year} · ${date.hour.toString().padLeft(2, '0')}.${date.minute.toString().padLeft(2, '0')}';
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
}
