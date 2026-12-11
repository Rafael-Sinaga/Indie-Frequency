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
    this.artistImageUrl,
    this.doorsOpen,
    this.ageLimit,
    this.description,
    this.artistDescription,
    this.maxTicketsPerUser = 5,
    this.isDemoSchedule = false,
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
  final String? artistImageUrl;
  final String? doorsOpen;
  final String? ageLimit;
  final String? description;
  final String? artistDescription;
  final int maxTicketsPerUser;
  final bool isDemoSchedule;

  bool get hasTicketPrice => price > 0;

  ConcertEvent copyWith({String? posterUrl, String? artistImageUrl}) => ConcertEvent(
    id: id,
    title: title,
    artist: artist,
    genre: genre,
    dateLabel: dateLabel,
    dateTime: dateTime,
    venue: venue,
    location: location,
    price: price,
    posterUrl: posterUrl ?? this.posterUrl,
    artistImageUrl: artistImageUrl ?? this.artistImageUrl,
    doorsOpen: doorsOpen,
    ageLimit: ageLimit,
    description: description,
    artistDescription: artistDescription,
    maxTicketsPerUser: maxTicketsPerUser,
    isDemoSchedule: isDemoSchedule,
  );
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
