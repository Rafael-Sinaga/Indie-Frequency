import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:indie_frequency/core/services/indie_catalog_api_service.dart';
import 'package:indie_frequency/core/services/indie_concert_service.dart';
import 'package:indie_frequency/features/concerts/data/concert_demo_data.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUp(() {
    liveConcerts.clear();
    IndieCatalogApiService.instance = IndieCatalogApiService(
      client: MockClient((_) async => http.Response('{}', 503)),
    );
  });

  test('explicit empty or historical source stays empty', () async {
    final service = IndieConcertService(useSupabase: false, fetchOverride: () async => [
      ConcertEvent(id: 'past', title: 'Past', artist: 'Artist', genre: 'Indie', dateLabel: 'past', dateTime: DateTime.now().subtract(const Duration(days: 5)), venue: 'Venue', location: 'Jakarta'),
    ]);
    expect(await service.fetchConcerts(), isEmpty);
    expect(liveConcerts, isEmpty);
  });

  test('Supabase row parser accepts known concert fields and rejects incomplete rows', () {
    final event = IndieConcertService.fromSupabaseRow({
      'id': 7, 'title': 'Indie Night', 'artist_name': 'Reality Club',
      'genre': 'Indie Rock', 'event_date': '2027-01-15T19:30:00Z',
      'venue': 'M Bloc Live House', 'location': 'Jakarta, Indonesia', 'price': 250000,
    });
    expect(event, isNotNull);
    expect(event!.id, 'supabase:7');
    expect(event.artist, 'Reality Club');
    expect(event.venue, 'M Bloc Live House');
    expect(event.price, 250000);
    expect(IndieConcertService.fromSupabaseRow({'title': 'Missing date'}), isNull);
  });

  test('empty Supabase response is filled by dynamic Indonesian curated schedule', () async {
    final service = IndieConcertService(useSupabase: false);
    final events = await service.fetchConcerts();
    expect(events, hasLength(6));
    expect(events.map((event) => event.artist), containsAll(['Hindia', 'The Lantis', 'Perunggu', 'Reality Club', '.Feast', 'Nadin Amizah']));
    expect(events.every((event) => event.isDemoSchedule && event.dateTime.isAfter(DateTime.now())), isTrue);
    expect(events.every((event) => event.location.contains('Indonesia') && event.price > 0), isTrue);
    expect(events.every((event) => event.description!.contains('ilustratif')), isTrue);
    expect(liveConcerts, hasLength(6));
  });

  test('artist query filters upcoming exact lineup matches and retains curated artist events', () async {
    final service = IndieConcertService(useSupabase: false);
    final events = await service.fetchConcertsForArtist('Reality Club');
    expect(events, hasLength(1));
    expect(events.single.artist, 'Reality Club');
    expect(events.single.isDemoSchedule, isTrue);
  });
}
