/// Concert metadata from Supabase or a clearly labeled local curated example.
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
  /// True when a user's submission could only be kept in this runtime session.

  bool get hasTicketPrice => price > 0;

  /// A clearly demo-only amount used to exercise checkout when a source omits
  /// ticket pricing. This is not a source price or an offer to purchase.
  int get effectiveDemoPrice => hasTicketPrice ? price : 150000;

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

/// Local editorial examples to keep the Indonesia-first calendar discoverable
/// when the remote catalog is empty. These are not verified gig announcements.
List<ConcertEvent> get curatedIndonesianIndieConcerts {
  final now = DateTime.now();
  final candidates = <(String, String, String, String, String, int, int)>[
    ('Hindia', 'Sampai Jadi Debu: Live', 'Indie Pop', 'M Bloc Live House', 'Jakarta Selatan, Indonesia', 18, 250000),
    ('The Lantis', 'Malam Biru', 'Indie Pop', 'Taman Ismail Marzuki', 'Jakarta Pusat, Indonesia', 27, 180000),
    ('Perunggu', 'Pendar Tur', 'Indie Rock', 'Bumi Sangkuriang', 'Bandung, Indonesia', 36, 200000),
    ('Reality Club', 'Anything You Want: Live', 'Indie Rock', 'Balai Sarbini', 'Jakarta Selatan, Indonesia', 45, 300000),
    ('.Feast', 'Konser Dalam Ruang', 'Alternative', 'Taman Budaya Yogyakarta', 'Yogyakarta, Indonesia', 54, 225000),
    ('Nadin Amizah', 'Panggung Untuk Hati', 'Indie Folk', 'Taman Ismail Marzuki', 'Jakarta Pusat, Indonesia', 63, 275000),
  ];
  return candidates.map((item) {
    final date = now.add(Duration(days: item.$6));
    final dateTime = DateTime(date.year, date.month, date.day, 19, 30);
    return ConcertEvent(
      id: 'curated:${item.$1.toLowerCase().replaceAll(RegExp(r'[^a-z0-9]+'), '-')}',
      title: item.$2,
      artist: item.$1,
      genre: item.$3,
      dateLabel: '${dateTime.day.toString().padLeft(2, '0')} ${_concertMonths[dateTime.month - 1]} ${dateTime.year} · 19.30',
      dateTime: dateTime,
      venue: item.$4,
      location: item.$5,
      price: item.$7,
      description: 'Jadwal kurasi ilustratif. Konfirmasi tanggal dan harga langsung kepada penyelenggara.',
      isDemoSchedule: true,
    );
  }).toList(growable: false);
}

const _concertMonths = ['JAN', 'FEB', 'MAR', 'APR', 'MEI', 'JUN', 'JUL', 'AGU', 'SEP', 'OKT', 'NOV', 'DES'];

/// Live events are populated by [IndieConcertService] at runtime.
final liveConcerts = <ConcertEvent>[];

void registerConcertEvents(Iterable<ConcertEvent> events) {
  final byId = <String, ConcertEvent>{
    for (final event in liveConcerts) event.id: event,
  };
  for (final event in events) {
    byId[event.id] = event;
  }
  liveConcerts
    ..clear()
    ..addAll(byId.values);
}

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
