class CuratedStory {
  const CuratedStory({
    required this.id,
    required this.eyebrow,
    required this.title,
    required this.description,
    required this.imagePath,
  });

  final String id;
  final String eyebrow;
  final String title;
  final String description;
  final String imagePath;
}

const curatedStories = <CuratedStory>[
  CuratedStory(
    id: 'psychedelic-underground',
    eyebrow: 'SESI LANGSUNG / PORTLAND',
    title: 'THE PSYCHEDELIC UNDERGROUND',
    description: 'Sesi langsung dari ruang tersembunyi di kota · 3 mnt',
    imagePath: 'assets/images/editorial-psychedelic-underground.png',
  ),
  CuratedStory(
    id: 'songs-written-in-the-margin',
    eyebrow: 'PROFIL ARTIS / OAKLAND',
    title: 'SONGS WRITTEN IN THE MARGIN',
    description: 'Catatan penulis lagu yang merekam saat sepi · 2 mnt',
    imagePath: 'assets/images/editorial-songs-written-in-margin.png',
  ),
  CuratedStory(
    id: 'night-drives-synthetic-dreams',
    eyebrow: 'MIXTAPE / BERLIN',
    title: 'NIGHT DRIVES AND SYNTHETIC DREAMS',
    description: 'Racikan musik malam seusai kereta terakhir · 2 mnt',
    imagePath: 'assets/images/editorial-night-drives.png',
  ),
];

enum CuratedStoryFilter {
  editorial('Pilihan Redaksi'),
  latest('Terbaru'),
  popular('Terpopuler');

  const CuratedStoryFilter(this.label);
  final String label;

  bool get isAvailable => this == CuratedStoryFilter.editorial;
}
