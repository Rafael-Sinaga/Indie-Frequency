/// Normalized public concert event from MusicBrainz or the Supabase catalog.
class ConcertEvent {
  const ConcertEvent({
    required this.id,
    required this.title,
    required this.artist,
    required this.genre,
    required this.dateLabel,
    required this.dateTime,
    required this.venue,
    required this.location,
    this.price = 0,
    this.posterUrl,
    this.doorsOpen,
    this.ageLimit,
    this.description,
    this.artistDescription,
  });

  final String id;
  final String title;
  final String artist;
  final String genre;
  final String dateLabel;
  final DateTime dateTime;
  final String venue;
  final String location;
  /// Zero means the source did not provide verified ticket pricing.
  final int price;
  final String? posterUrl;
  final String? doorsOpen;
  final String? ageLimit;
  final String? description;
  final String? artistDescription;

  bool get hasTicketPrice => price > 0;
}

/// Live events are populated by [IndieConcertService] at runtime.
final liveConcerts = <ConcertEvent>[];

ConcertEvent? concertById(String id) {
  for (final concert in liveConcerts) {
    if (concert.id == id) return concert;
  }
  return null;
}

String formatRupiah(int amount) {
  final digits = amount.toString();
  final grouped = digits.replaceAllMapped(
    RegExp(r'\B(?=(\d{3})+(?!\d))'),
    (_) => '.',
  );
  return 'Rp$grouped';
}
