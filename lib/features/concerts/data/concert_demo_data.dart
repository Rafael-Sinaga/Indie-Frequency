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
    required this.price,
    required this.artwork,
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
  final int price;
  final String artwork;
  final String? doorsOpen;
  final String? ageLimit;
  final String? description;
  final String? artistDescription;
}

final demoConcerts = <ConcertEvent>[
  ConcertEvent(
    id: 'midnight-echoes',
    title: 'The Midnight Echoes',
    artist: 'The Midnight Echoes',
    genre: 'Psych Rock',
    dateLabel: '24 MAR 2027 \u00B7 20.00',
    dateTime: DateTime(2027, 3, 24, 20),
    venue: 'The Basement',
    location: 'Jakarta Selatan',
    price: 180000,
    artwork: 'assets/images/concert-midnight-echoes.png',
  ),
  ConcertEvent(
    id: 'ellis-wren',
    title: 'Ellis Wren: Intimate Set',
    artist: 'Ellis Wren',
    genre: 'Alternative Folk',
    dateLabel: '02 APR 2027 \u00B7 19.30',
    dateTime: DateTime(2027, 4, 2, 19, 30),
    venue: 'Neon Club',
    location: 'Jakarta Pusat',
    price: 150000,
    artwork: 'assets/images/concert-ellis-wren.png',
  ),
  ConcertEvent(
    id: 'soren',
    title: 'Soren After Dark',
    artist: 'Soren',
    genre: 'Indie Pop',
    dateLabel: '17 APR 2027 \u00B7 20.00',
    dateTime: DateTime(2027, 4, 17, 20),
    venue: 'Ruang Rilis',
    location: 'Bandung',
    price: 125000,
    artwork: 'assets/images/concert-ellis-wren.png',
  ),
];

ConcertEvent? concertById(String id) {
  for (final concert in demoConcerts) {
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
