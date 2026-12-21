import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../app/router/router_names.dart';
import '../../app/theme/app_colors.dart';
import '../../core/auth/auth_gate.dart';
import '../../core/services/indie_catalog_api_service.dart';
import '../../core/services/indie_concert_service.dart';
import '../../core/services/in_app_audio_player_service.dart';
import '../../core/services/music_genres.dart';
import '../profile/data/local_profile_store.dart';
import '../../shared/widgets/app_feedback_popup.dart';
import '../../shared/widgets/catalog_empty_state.dart';
import '../../shared/widgets/catalog_music_widgets.dart';
import 'data/demo_artist_data.dart';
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
  static const _collectionOptions = <String>[
    'The Midnight Echoes',
    'Gitar Fuzz Larut Malam',
    'Malam di Tepi Laut',
    'Folk untuk Perjalanan',
  ];
  bool _loading = true;
  bool _followed = false;
  bool _saved = false;
  List<IndieCatalogTrack> _artistTracks = const [];
  List<ConcertEvent> _artistEvents = const [];

  String get _artistKey => widget.name.trim().toLowerCase();

  DemoArtistProfile get _artist =>
      demoArtistProfiles[_artistKey] ??
      DemoArtistProfile(
        name: widget.name,
        image: null,
        genre: normalizeCatalogGenre(widget.genre),
        location: null,
        bio: null,
        releases: const [],
        gallery: const [],
        similar: const [],
      );

  @override
  void initState() {
    super.initState();
    _loadState();
  }

  Future<void> _loadState() async {
    final followedArtists = await LocalProfileStore().loadFollowedArtistNames();
    final prefs = await SharedPreferences.getInstance();
    final artistProfile = await IndieCatalogApiService.instance
        .fetchEnrichedArtistProfile(widget.name, fallbackGenre: widget.genre);
    final catalog = await IndieCatalogApiService.instance.searchCatalog(
      widget.name,
      limit: 25,
    );
    var tracks =
        catalog.tracks
            .where(
              (track) =>
                  track.artistName.trim().toLowerCase() ==
                  widget.name.trim().toLowerCase(),
            )
            .toList()
          ..sort(
            (a, b) => (b.releaseDate ?? DateTime(0)).compareTo(
              a.releaseDate ?? DateTime(0),
            ),
          );
    if (tracks.isEmpty && artistProfile.releases.isNotEmpty) {
      tracks = [
        for (var index = 0; index < artistProfile.releases.length; index++)
          IndieCatalogTrack(
            id: 'release:$_artistKey:$index',
            title: artistProfile.releases[index].title,
            artistName: artistProfile.name,
            albumName: artistProfile.releases[index].subtitle,
            genre: artistProfile.genre,
            artworkUrl: artistProfile.releases[index].coverUrl,
            audioUrl: artistProfile.releases[index].audioUrl,
            duration: artistProfile.releases[index].duration,
            source: 'Catalog release',
            artistId: artistProfile.artistId,
          ),
      ];
    }
    final events = await IndieConcertService.instance.fetchConcertsForArtist(
      widget.name,
    );
    if (!mounted) return;
    setState(() {
      _artistTracks = tracks;
      _artistEvents = events;
      _followed = followedArtists.contains(_artistKey);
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
    if (!requireAuthPrompt(context)) return;
    final nextFollowed = !_followed;
    await LocalProfileStore().setArtistFollowed(
      widget.name,
      followed: nextFollowed,
    );
    if (mounted) setState(() => _followed = nextFollowed);
  }

  Future<void> _saveToCollection(String collection) async {
    if (!requireAuthPrompt(context)) return;
    final prefs = await SharedPreferences.getInstance();
    final key = _artistCollectionKey(collection);
    final artists = (prefs.getStringList(key) ?? []).toSet()
      ..add(widget.name.trim());
    await prefs.setStringList(key, artists.toList());
    if (!mounted) return;
    setState(() => _saved = true);
    Navigator.pop(context);
    AppFeedbackPopup.success(
      context,
      title: 'Tersimpan',
      message: '${widget.name} disimpan ke $collection (demo).',
    );
  }

  void _showCollections() {
    if (!requireAuthPrompt(context)) return;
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
      AppFeedbackPopup.error(
        context,
        title: 'Tautan Gagal Dibuka',
        message: 'Tautan tidak dapat dibuka di perangkat ini.',
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final artist = _artist;
    final events =
        _artistEvents
            .where((event) => !event.dateTime.isBefore(DateTime.now()))
            .toList()
          ..sort((a, b) => a.dateTime.compareTo(b.dateTime));
    final releases = _albumReleases(artist);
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
              child: Padding(
                padding: EdgeInsets.all(20),
                child: CatalogLoadingState(),
              ),
            )
          : ListView(
              padding: EdgeInsets.only(
                bottom: MediaQuery.of(context).padding.bottom + 96,
              ),
              children: [
                const SizedBox(height: 8),
                _hero(artist),
                Padding(
                  padding: const EdgeInsets.fromLTRB(20, 22, 20, 0),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      _linerNotesSection(_editorialBio(artist)),
                      _section(
                        'LAGU POPULER',
                        child: _artistTracks.isEmpty
                            ? const CatalogEmptyState(
                                title: 'Belum Ada Lagu di Katalog',
                              )
                            : Column(
                                children: [
                                  for (final track in _artistTracks.take(5))
                                    CatalogTrackTile(
                                      title: track.title,
                                      artist: track.artistName,
                                      album: track.albumName,
                                      artworkUrl: track.artworkUrl,
                                      artistImageUrl: track.artistImageUrl,
                                      audioUrl: track.audioUrl,
                                      duration: track.duration,
                                      source: track.source,
                                      textFreeArtworkFallback: true,
                                    ),
                                ],
                              ),
                      ),
                      _section(
                        'RILISAN / ALBUM',
                        child: releases.isEmpty
                            ? const CatalogEmptyState(
                                title: 'Belum Ada Album di Katalog',
                              )
                            : _releasesSection(releases),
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
                            ? Text(
                                'Belum ada jadwal konser mendatang untuk ${widget.name}.',
                                style: _bodyStyle,
                              )
                            : Column(
                                children: [
                                  for (final event in events) _eventCard(event),
                                ],
                              ),
                      ),
                      if (artist.gallery.isNotEmpty)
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
                                child: Image.network(
                                  artist.gallery[index],
                                  width: 146,
                                  height: 116,
                                  fit: BoxFit.cover,
                                  loadingBuilder: (_, child, progress) =>
                                      progress == null
                                      ? child
                                      : CatalogImagePlaceholder(
                                          label: artist.name,
                                        ),
                                  errorBuilder: (_, _, _) =>
                                      CatalogImagePlaceholder(
                                        label: artist.name,
                                      ),
                                ),
                              ),
                            ),
                          ),
                        ),
                      if (artist.similar.isNotEmpty)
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

  Widget _hero(DemoArtistProfile artist) {
    final badgeText = [
      artist.genre,
      artist.location,
    ].whereType<String>().map((value) => value.toUpperCase()).join('  Â·  ');
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(14),
        child: SizedBox(
          height: 356,
          child: Stack(
            fit: StackFit.expand,
            children: [
              if (artist.image?.trim().isNotEmpty ?? false)
                Image.network(
                  artist.image!,
                  fit: BoxFit.cover,
                  loadingBuilder: (_, child, progress) => progress == null
                      ? child
                      : CatalogImagePlaceholder(label: artist.name),
                  errorBuilder: (_, _, _) =>
                      CatalogImagePlaceholder(label: artist.name),
                )
              else
                CatalogImagePlaceholder(label: artist.name),
              const DecoratedBox(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    colors: [Color(0x1417171D), Color(0xEA17171D)],
                    stops: [0.28, 1],
                  ),
                ),
              ),
              Positioned(
                left: 18,
                right: 18,
                bottom: 18,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 4,
                      ),
                      decoration: BoxDecoration(
                        color: const Color(0x33FFFAF6),
                        borderRadius: BorderRadius.circular(999),
                        border: Border.all(color: const Color(0x55FFFAF6)),
                      ),
                      child: Text(
                        badgeText,
                        style: const TextStyle(
                          color: Color(0xFFFFFAF6),
                          fontSize: 10,
                          fontWeight: FontWeight.w700,
                          letterSpacing: .6,
                        ),
                      ),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      widget.name.toUpperCase(),
                      style: GoogleFonts.oswald(
                        color: const Color(0xFFFFFAF6),
                        fontSize: 36,
                        height: 1.05,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 14),
                    Row(
                      children: [
                        Expanded(
                          child: FilledButton.icon(
                            onPressed: _toggleFollow,
                            style: FilledButton.styleFrom(
                              backgroundColor: _followed
                                  ? const Color(0xFFFFFAF6)
                                  : AppColors.primary,
                              foregroundColor: _followed
                                  ? AppColors.ink950
                                  : const Color(0xFFFFFAF6),
                              minimumSize: const Size(0, 42),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(999),
                              ),
                            ),
                            icon: Icon(
                              _followed ? Icons.check : Icons.add,
                              size: 18,
                            ),
                            label: Text(_followed ? 'Mengikuti' : '+ Ikuti'),
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: OutlinedButton.icon(
                            onPressed: _showCollections,
                            style: OutlinedButton.styleFrom(
                              foregroundColor: const Color(0xFFFFFAF6),
                              backgroundColor: const Color(0x28FFFAF6),
                              side: const BorderSide(color: Color(0x88FFFAF6)),
                              minimumSize: const Size(0, 42),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(999),
                              ),
                            ),
                            icon: Icon(
                              _saved
                                  ? Icons.bookmark
                                  : Icons.bookmark_add_outlined,
                              size: 18,
                            ),
                            label: Text(_saved ? 'Tersimpan' : 'Simpan'),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _linerNotesSection(String bio) => Padding(
    padding: const EdgeInsets.only(bottom: 24),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Text('TENTANG', style: _sectionTitle),
            const Spacer(),
            const Text(
              'CATATAN SAMPUL',
              style: TextStyle(
                color: AppColors.homeSecondaryText,
                fontSize: 10,
                fontWeight: FontWeight.w700,
                letterSpacing: .8,
              ),
            ),
          ],
        ),
        const SizedBox(height: 10),
        const Divider(height: 1, thickness: 1, color: AppColors.border),
        Padding(
          padding: const EdgeInsets.symmetric(vertical: 14),
          child: Text(
            bio,
            style: const TextStyle(
              color: AppColors.homePrimaryText,
              fontSize: 13.5,
              height: 1.65,
            ),
          ),
        ),
        const Divider(height: 1, thickness: 1, color: AppColors.border),
      ],
    ),
  );

  String _editorialBio(DemoArtistProfile artist) {
    final supplied = artist.bio?.trim();
    if (supplied?.isNotEmpty == true) return supplied!;
    final area = (artist.origin ?? artist.location)?.trim();
    final genres = <String>{
      normalizeCatalogGenre(artist.genre),
      ..._artistTracks.map((track) => normalizeCatalogGenre(track.genre)),
    }.toList(growable: false);
    final albums = _albumReleases(artist);
    final notable = _artistTracks
        .take(3)
        .map((track) => track.title.trim())
        .where((title) => title.isNotEmpty)
        .toList(growable: false);
    final origin = area?.isNotEmpty == true ? ' dari $area' : '';
    final releaseSummary = albums.isEmpty
        ? 'Rilisan albumnya belum tercatat di katalog.'
        : 'Katalog saat ini mencatat ${albums.length} rilisan atau album.';
    final trackSummary = notable.isEmpty
        ? ''
        : ' Lagu yang tercatat antara lain ${notable.join(', ')}.';
    return '${artist.name}$origin tercatat di katalog musik independen dengan warna ${genres.join(' dan ')}. $releaseSummary$trackSummary Data ini dirangkum dari metadata katalog yang tersedia.';
  }

  List<DemoArtistRelease> _albumReleases(DemoArtistProfile artist) {
    final albums = <String, DemoArtistRelease>{};
    for (final track in _artistTracks) {
      final title = track.albumName.trim();
      if (title.isEmpty) continue;
      albums.putIfAbsent(
        title.toLowerCase(),
        () => DemoArtistRelease(
          title,
          normalizeCatalogGenre(track.genre),
          track.artworkUrl,
        ),
      );
    }
    if (albums.isEmpty) {
      for (final release in artist.releases) {
        final album = release.subtitle.split(' · ').first.trim();
        final title = album.isEmpty ? release.title.trim() : album;
        if (title.isEmpty) continue;
        albums.putIfAbsent(
          title.toLowerCase(),
          () => DemoArtistRelease(
            title,
            normalizeCatalogGenre(artist.genre),
            release.coverUrl,
          ),
        );
      }
    }
    return List.unmodifiable(albums.values.take(25));
  }

  Widget _releasesSection(List<DemoArtistRelease> releases) {
    final gridReleases = releases.take(25).toList();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        GridView.builder(
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          itemCount: gridReleases.length,
          gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
            crossAxisCount: 3,
            crossAxisSpacing: 10,
            mainAxisSpacing: 10,
            childAspectRatio: 0.68,
          ),
          itemBuilder: (context, index) =>
              _releaseCard(gridReleases[index], featured: index == 0),
        ),
        const SizedBox(height: 16),
        const Divider(height: 1, thickness: 1, color: AppColors.border),
        for (var i = 0; i < gridReleases.length; i++) ...[
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 11),
            child: Row(
              children: [
                SizedBox(
                  width: 28,
                  child: Text(
                    '0${i + 1}.',
                    style: GoogleFonts.oswald(
                      color: AppColors.primary,
                      fontSize: 14,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
                Expanded(
                  child: Text(
                    gridReleases[i].title,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      color: AppColors.homePrimaryText,
                      fontSize: 13.5,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                Flexible(
                  child: Text(
                    gridReleases[i].subtitle,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      color: AppColors.homeSecondaryText,
                      fontSize: 11.5,
                    ),
                  ),
                ),
                if (gridReleases[i].audioUrl?.trim().isNotEmpty ?? false)
                  IconButton(
                    tooltip: 'Putar cuplikan ${gridReleases[i].title}',
                    onPressed: () => InAppAudioPlayerService.instance.playTrack(
                      TrackItem(
                        id: '${widget.name}:${gridReleases[i].title}',
                        title: gridReleases[i].title,
                        artist: widget.name,
                        album: gridReleases[i].subtitle,
                        artworkUrl: gridReleases[i].coverUrl,
                        audioUrl: gridReleases[i].audioUrl!,
                        duration: gridReleases[i].duration,
                      ),
                    ),
                    icon: const Icon(Icons.play_circle_outline_rounded),
                    color: AppColors.homeAccent,
                  )
                else
                  const Tooltip(
                    message: 'Pratinjau audio tidak tersedia',
                    child: Icon(
                      Icons.music_off_outlined,
                      color: AppColors.homeSecondaryText,
                      size: 20,
                    ),
                  ),
              ],
            ),
          ),
          const Divider(height: 1, thickness: 1, color: AppColors.border),
        ],
      ],
    );
  }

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

  Widget _releaseCard(DemoArtistRelease release, {bool featured = false}) =>
      Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(
            child: Stack(
              fit: StackFit.expand,
              children: [
                ClipRRect(
                  borderRadius: BorderRadius.circular(10),
                  child: (release.image?.trim().isNotEmpty ?? false)
                      ? Image.network(
                          release.image!,
                          fit: BoxFit.cover,
                          loadingBuilder: (_, child, progress) =>
                              progress == null
                              ? child
                              : const CatalogImagePlaceholder(),
                          errorBuilder: (_, _, _) =>
                              const CatalogImagePlaceholder(),
                        )
                      : const CatalogImagePlaceholder(),
                ),
                if (featured)
                  Positioned(
                    top: 6,
                    left: 6,
                    right: 6,
                    child: Align(
                      alignment: Alignment.topLeft,
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 6,
                          vertical: 2,
                        ),
                        decoration: BoxDecoration(
                          color: AppColors.primary,
                          borderRadius: BorderRadius.circular(4),
                        ),
                        child: const Text(
                          'PILIHAN EDITOR',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            color: Color(0xFFFFFAF6),
                            fontSize: 8,
                            fontWeight: FontWeight.w700,
                            letterSpacing: .3,
                          ),
                        ),
                      ),
                    ),
                  ),
              ],
            ),
          ),
          const SizedBox(height: 6),
          Text(
            release.title,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(
              color: AppColors.homePrimaryText,
              fontSize: 12,
              fontWeight: FontWeight.w600,
            ),
          ),
          Text(
            release.subtitle,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(
              color: AppColors.homeSecondaryText,
              fontSize: 10.5,
            ),
          ),
        ],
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
        '${event.dateLabel} Â· ${event.venue}, ${event.location}',
        style: const TextStyle(color: AppColors.homeSecondaryText),
      ),
      trailing: const Icon(Icons.chevron_right, color: AppColors.homeAccent),
    ),
  );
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
