import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../app/router/router_names.dart';
import '../../app/theme/app_colors.dart';
import '../concerts/data/concert_demo_data.dart';

class ArtistDetailScreen extends StatefulWidget {
  const ArtistDetailScreen({
    required this.name,
    required this.genre,
    super.key,
  });

  final String name;
  final String genre;

  @override
  State<ArtistDetailScreen> createState() => _ArtistDetailScreenState();
}

class _ArtistDetailScreenState extends State<ArtistDetailScreen> {
  static const _followKey = 'followed_demo_artists';
  static const _collectionOptions = <String>[
    'The Midnight Echoes',
    'Gitar Fuzz Larut Malam',
    'Dream Pop Tepi Laut',
    'Folk untuk Perjalanan',
  ];
  bool _loading = true;
  bool _followed = false;
  bool _saved = false;

  String get _artistKey => widget.name.trim().toLowerCase();

  _ArtistData get _artist =>
      _artistData[_artistKey] ??
      _ArtistData(
        image: 'assets/images/radar-hero.png',
        genre: widget.genre,
        location: 'Lokasi belum tercatat',
        bio:
            'Bio artis belum tersedia di katalog lokal. Informasi ini akan dilengkapi saat data artis tersedia.',
        releases: const [
          _Release(
            'Pilihan editor',
            'Rilisan katalog',
            'assets/images/velvet-static.png',
          ),
        ],
        gallery: const [
          'assets/images/radar-hero.png',
          'assets/images/wild-archive.png',
        ],
        similar: const ['Soren', 'Ellis Wren'],
      );

  @override
  void initState() {
    super.initState();
    _loadState();
  }

  Future<void> _loadState() async {
    final prefs = await SharedPreferences.getInstance();
    if (!mounted) return;
    setState(() {
      _followed = (prefs.getStringList(_followKey) ?? []).contains(_artistKey);
      _saved = _collectionOptions.any(
        (collection) =>
            (prefs.getStringList(_artistCollectionKey(collection)) ?? []).any(
              (artist) => artist.toLowerCase() == _artistKey,
            ),
      );
      _loading = false;
    });
  }

  String _artistCollectionKey(String collection) =>
      'demo_artist_collection_${Uri.encodeComponent(collection)}';

  Future<void> _toggleFollow() async {
    final prefs = await SharedPreferences.getInstance();
    final names = (prefs.getStringList(_followKey) ?? []).toSet();
    if (!names.add(_artistKey)) names.remove(_artistKey);
    await prefs.setStringList(_followKey, names.toList());
    if (mounted) setState(() => _followed = names.contains(_artistKey));
  }

  Future<void> _saveToCollection(String collection) async {
    final prefs = await SharedPreferences.getInstance();
    final key = _artistCollectionKey(collection);
    final artists = (prefs.getStringList(key) ?? []).toSet()
      ..add(widget.name.trim());
    await prefs.setStringList(key, artists.toList());
    if (!mounted) return;
    setState(() => _saved = true);
    Navigator.pop(context);
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text('${widget.name} disimpan ke $collection (demo).')),
    );
  }

  void _showCollections() {
    showModalBottomSheet<void>(
      context: context,
      backgroundColor: AppColors.homeSurface,
      showDragHandle: true,
      builder: (sheetContext) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 4, 20, 20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text('SIMPAN KE KOLEKSI', style: _sectionTitle),
              const SizedBox(height: 12),
              for (final collection in _collectionOptions)
                ListTile(
                  contentPadding: EdgeInsets.zero,
                  title: Text(
                    collection,
                    style: const TextStyle(color: AppColors.homePrimaryText),
                  ),
                  trailing: const Icon(Icons.add, color: AppColors.homeAccent),
                  onTap: () => _saveToCollection(collection),
                ),
              const Text(
                'Penyimpanan lokal demo.',
                style: TextStyle(
                  color: AppColors.homeSecondaryText,
                  fontSize: 12,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Future<void> _openListening(String service) async {
    final query = Uri.encodeQueryComponent(widget.name);
    final uri = service == 'Spotify'
        ? Uri.parse('https://open.spotify.com/search/$query')
        : Uri.parse('https://music.youtube.com/search?q=$query');
    if (!await launchUrl(uri, mode: LaunchMode.externalApplication) &&
        mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Tautan tidak dapat dibuka di perangkat ini.'),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final artist = _artist;
    final events = demoConcerts
        .where((event) => event.artist.toLowerCase().contains(_artistKey))
        .toList();
    return Scaffold(
      backgroundColor: AppColors.homeBackground,
      appBar: AppBar(
        title: const Text(
          'PROFIL ARTIS',
          style: TextStyle(color: AppColors.homePrimaryText, fontSize: 15),
        ),
        backgroundColor: AppColors.homeBackground,
        iconTheme: const IconThemeData(color: AppColors.homePrimaryText),
      ),
      body: _loading
          ? const Center(
              child: CircularProgressIndicator(color: AppColors.homeAccent),
            )
          : ListView(
              padding: EdgeInsets.zero,
              children: [
                _hero(artist),
                Padding(
                  padding: const EdgeInsets.fromLTRB(20, 18, 20, 32),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Expanded(
                            child: OutlinedButton.icon(
                              onPressed: _toggleFollow,
                              icon: Icon(_followed ? Icons.check : Icons.add),
                              label: Text(_followed ? 'MENGIKUTI' : 'IKUTI'),
                            ),
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: OutlinedButton.icon(
                              onPressed: _showCollections,
                              icon: Icon(
                                _saved
                                    ? Icons.bookmark
                                    : Icons.bookmark_add_outlined,
                              ),
                              label: Text(_saved ? 'TERSIMPAN' : 'SIMPAN'),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 24),
                      _section(
                        'TENTANG',
                        child: Text(artist.bio, style: _bodyStyle),
                      ),
                      _section(
                        'MUSIK & RILISAN',
                        child: SizedBox(
                          height: 174,
                          child: ListView.separated(
                            scrollDirection: Axis.horizontal,
                            itemCount: artist.releases.length,
                            separatorBuilder: (context, index) =>
                                const SizedBox(width: 12),
                            itemBuilder: (context, index) =>
                                _releaseCard(artist.releases[index]),
                          ),
                        ),
                      ),
                      _section(
                        'DENGARKAN',
                        child: Wrap(
                          spacing: 10,
                          children: [
                            _listenButton('Spotify', Icons.play_circle_outline),
                            _listenButton(
                              'YouTube Music',
                              Icons.music_note_outlined,
                            ),
                          ],
                        ),
                      ),
                      _section(
                        'KONSER MENDATANG',
                        child: events.isEmpty
                            ? const Text(
                                'Belum ada konser di katalog lokal.',
                                style: _bodyStyle,
                              )
                            : Column(
                                children: [
                                  for (final event in events) _eventCard(event),
                                ],
                              ),
                      ),
                      _section(
                        'GALERI',
                        child: SizedBox(
                          height: 116,
                          child: ListView.separated(
                            scrollDirection: Axis.horizontal,
                            itemCount: artist.gallery.length,
                            separatorBuilder: (context, index) =>
                                const SizedBox(width: 10),
                            itemBuilder: (_, index) => ClipRRect(
                              borderRadius: BorderRadius.circular(12),
                              child: Image.asset(
                                artist.gallery[index],
                                width: 146,
                                height: 116,
                                fit: BoxFit.cover,
                              ),
                            ),
                          ),
                        ),
                      ),
                      _section(
                        'ARTIS SERUPA',
                        child: Wrap(
                          spacing: 8,
                          runSpacing: 8,
                          children: [
                            for (final similar in artist.similar)
                              ActionChip(
                                label: Text(similar),
                                onPressed: () => context.push(
                                  '${RouteNames.artistDetails}?name=${Uri.encodeQueryComponent(similar)}&genre=Indie',
                                ),
                              ),
                          ],
                        ),
                      ),
                      OutlinedButton.icon(
                        onPressed: () => context.go(
                          '${RouteNames.discover}?q=${Uri.encodeQueryComponent(artist.genre)}',
                        ),
                        icon: const Icon(Icons.search),
                        label: const Text('JELAJAHI GENRE INI'),
                      ),
                    ],
                  ),
                ),
              ],
            ),
    );
  }

  Widget _hero(_ArtistData artist) => SizedBox(
    height: 370,
    child: Stack(
      fit: StackFit.expand,
      children: [
        Image.asset(artist.image, fit: BoxFit.cover),
        const DecoratedBox(
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: [Color(0x00F3EAE3), Color(0xF2F3EAE3)],
              stops: [0.35, 1],
            ),
          ),
        ),
        Positioned(
          left: 20,
          right: 20,
          bottom: 22,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                widget.name.toUpperCase(),
                style: const TextStyle(
                  color: AppColors.homePrimaryText,
                  fontSize: 32,
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                '${artist.genre.toUpperCase()}  ·  ${artist.location.toUpperCase()}',
                style: const TextStyle(
                  color: AppColors.homeAccent,
                  fontSize: 11,
                  fontWeight: FontWeight.w700,
                  letterSpacing: .5,
                ),
              ),
            ],
          ),
        ),
      ],
    ),
  );

  Widget _section(String title, {required Widget child}) => Padding(
    padding: const EdgeInsets.only(bottom: 24),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(title, style: _sectionTitle),
        const SizedBox(height: 12),
        child,
      ],
    ),
  );

  Widget _releaseCard(_Release release) => SizedBox(
    width: 132,
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        ClipRRect(
          borderRadius: BorderRadius.circular(10),
          child: Image.asset(
            release.image,
            width: 132,
            height: 124,
            fit: BoxFit.cover,
          ),
        ),
        const SizedBox(height: 7),
        Text(
          release.title,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: const TextStyle(
            color: AppColors.homePrimaryText,
            fontWeight: FontWeight.w600,
          ),
        ),
        Text(
          release.subtitle,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: const TextStyle(
            color: AppColors.homeSecondaryText,
            fontSize: 11,
          ),
        ),
      ],
    ),
  );

  Widget _listenButton(String service, IconData icon) => OutlinedButton.icon(
    onPressed: () => _openListening(service),
    icon: Icon(icon),
    label: Text(service),
  );

  Widget _eventCard(ConcertEvent event) => Card(
    color: AppColors.homeSurface,
    child: ListTile(
      onTap: () => context.push(RouteNames.concertDetailsPath(event.id)),
      title: Text(
        event.title,
        style: const TextStyle(color: AppColors.homePrimaryText),
      ),
      subtitle: Text(
        '${event.dateLabel} · ${event.venue}, ${event.location}',
        style: const TextStyle(color: AppColors.homeSecondaryText),
      ),
      trailing: const Icon(Icons.chevron_right, color: AppColors.homeAccent),
    ),
  );
}

class _ArtistData {
  const _ArtistData({
    required this.image,
    required this.genre,
    required this.location,
    required this.bio,
    required this.releases,
    required this.gallery,
    required this.similar,
  });
  final String image, genre, location, bio;
  final List<_Release> releases;
  final List<String> gallery, similar;
}

class _Release {
  const _Release(this.title, this.subtitle, this.image);
  final String title, subtitle, image;
}

const _sectionTitle = TextStyle(
  color: AppColors.homePrimaryText,
  fontSize: 14,
  fontWeight: FontWeight.w700,
  letterSpacing: .25,
);
const _bodyStyle = TextStyle(
  color: AppColors.homeSecondaryText,
  fontSize: 13,
  height: 1.55,
);

const _artistData = <String, _ArtistData>{
  'soren': _ArtistData(
    image: 'assets/images/artist-soren.png',
    genre: 'Indie Pop',
    location: 'Bandung, ID',
    bio:
        'Soren merangkai melodi indie pop dengan suasana malam dan tekstur soul. Profil, rilisan, dan detail biografi pada layar ini menggunakan konten lokal demo.',
    releases: [
      _Release('After Dark', 'EP · 2026', 'assets/images/artist-soren.png'),
      _Release('Blue Hour', 'Single · 2025', 'assets/images/velvet-static.png'),
    ],
    gallery: [
      'assets/images/artist-soren.png',
      'assets/images/concert-ellis-wren.png',
      'assets/images/radar-hero.png',
    ],
    similar: ['Ellis Wren', 'Low Hums'],
  ),
  'ellis wren': _ArtistData(
    image: 'assets/images/artist-ellis-wren.png',
    genre: 'Alternative Folk',
    location: 'Jakarta, ID',
    bio:
        'Ellis Wren adalah nama dalam katalog demo Indie Frequency. Deskripsi dan rilisan contoh ini bukan metadata backend atau klaim biografi terverifikasi.',
    releases: [
      _Release(
        'Passenger Window',
        'Album · 2026',
        'assets/images/artist-ellis-wren.png',
      ),
      _Release('Quiet Mile', 'Single · 2025', 'assets/images/wild-archive.png'),
    ],
    gallery: [
      'assets/images/artist-ellis-wren.png',
      'assets/images/concert-ellis-wren.png',
      'assets/images/wild-archive.png',
    ],
    similar: ['Soren', 'Low Hums'],
  ),
  'low hums': _ArtistData(
    image: 'assets/images/radar-hero.png',
    genre: 'Psych Rock',
    location: 'Seattle, WA',
    bio:
        'Low Hums ditampilkan di katalog lokal sebagai proyek psych rock. Catatan ini memakai konten rekomendasi demo.',
    releases: [
      _Release(
        'The Midnight Echoes',
        'Album · 2026',
        'assets/images/velvet-static.png',
      ),
      _Release(
        'Night Circuit',
        'Single · 2025',
        'assets/images/wild-archive.png',
      ),
    ],
    gallery: [
      'assets/images/radar-hero.png',
      'assets/images/velvet-static.png',
      'assets/images/wild-archive.png',
    ],
    similar: ['Soren', 'Ellis Wren'],
  ),
};
