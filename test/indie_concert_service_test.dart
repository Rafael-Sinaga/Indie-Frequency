import 'package:flutter_test/flutter_test.dart';
import 'package:indie_frequency/core/services/indie_concert_service.dart';
import 'package:indie_frequency/features/concerts/data/concert_demo_data.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('empty or historical sources publish a sorted upcoming showcase calendar', () async {
    final service = IndieConcertService(
      useSupabase: false,
      fetchOverride: () async => [
        ConcertEvent(id: 'past', title: 'Past', artist: 'Artist', genre: 'Indie',
          dateLabel: 'past', dateTime: DateTime.now().subtract(const Duration(days: 5)),
          venue: 'Venue', location: 'Jakarta'),
      ],
    );
    final before = DateTime.now();
    final events = await service.fetchConcerts();
    expect(events, hasLength(5));
    expect(events.every((event) => event.isDemoSchedule), isTrue);
    expect(events, orderedEquals([...events]..sort((a, b) => a.dateTime.compareTo(b.dateTime))));
    expect(events.first.dateTime.difference(before).inDays, inInclusiveRange(2, 3));
    expect(liveConcerts.map((event) => event.id), events.map((event) => event.id));
    service.dispose();
  });

  test('artist with no live events gets interactive future showcase records', () async {
    final service = IndieConcertService(useSupabase: false, fetchOverride: () async => const []);
    final events = await service.fetchConcertsForArtist('Reality Club');
    expect(events, hasLength(5));
    expect(events.every((event) => event.artist == 'Reality Club'), isTrue);
    expect(events.every((event) => event.isDemoSchedule && event.hasTicketPrice), isTrue);
    expect(concertById(events.first.id), isNotNull);
    service.dispose();
  });

  test('artist showcase records survive refreshes alongside the full calendar', () async {
    final service = IndieConcertService(
      useSupabase: false,
      fetchOverride: () async => const [],
    );
    for (final artist in ['Reality Club', 'Barasuara', 'Mocca']) {
      await service.fetchConcertsForArtist(artist);
    }

    final events = await service.fetchConcerts(forceRefresh: true);
    expect(events, hasLength(20));
    expect(events.map((event) => event.artist).toSet(), containsAll([
      'Kolektif Skena', 'Reality Club', 'Barasuara', 'Mocca',
    ]));
    expect(events.every((event) => !event.dateTime.isBefore(DateTime.now().subtract(const Duration(days: 1)))), isTrue);
    expect(liveConcerts.map((event) => event.id), events.map((event) => event.id));
    service.dispose();
  });
}
