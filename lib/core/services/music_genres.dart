const primaryMusicGenres = <String>[
  'Pop Indonesia',
  'Dangdut / Koplo',
  'Indie Pop',
  'Indie Rock',
  'Alternative Rock',
  'Pop Jawa',
  'Pop Ballad',
  'Hip-Hop / Rap',
  'R&B',
  'Folk / Akustik',
  'K-Pop',
  'J-Pop / City Pop',
  'Pop Punk',
  'Emo',
  'Shoegaze',
  'Dream Pop',
  'Lo-Fi',
  'Jazz',
  'EDM / Electronic',
  'Metal / Hardcore',
];

const musicGenreSubgenres = <String, List<String>>{
  'Pop Indonesia': [
    'Indo Pop',
    'Teen Pop',
    'Dance Pop',
    'Synth Pop',
    'Pop Melayu',
  ],
  'Dangdut / Koplo': [
    'Dangdut Klasik',
    'Dangdut Koplo',
    'Dangdut Remix / DJ Koplo',
    'Dangdut Rock',
  ],
  'Indie Pop': [
    'Bedroom Pop',
    'Twee Pop',
    'Chamber Pop',
    'Jangle Pop',
    'Art Pop',
  ],
  'Indie Rock': [
    'Garage Rock',
    'Post-Punk Revival',
    'Math Rock',
    'Noise Rock',
    'Lo-Fi Rock',
  ],
  'Alternative Rock': [
    'Grunge',
    'Britpop',
    'Post-Grunge',
    'Indie Alternative',
    'Space Rock',
  ],
  'Pop Jawa': [
    'Campursari',
    'Jawa Koplo',
    'Pop Daerah / Nusantara',
    'Pop Sunda',
  ],
  'Pop Ballad': [
    'Acoustic Ballad',
    'Piano Ballad',
    'Power Ballad',
    'Melancholic Pop',
  ],
  'Hip-Hop / Rap': [
    'Indo Hip-Hop',
    'Trap',
    'Boom Bap',
    'Conscious Rap',
    'Jazz Rap',
  ],
  'R&B': [
    'Contemporary R&B',
    'Neo-Soul',
    'Alternative R&B',
    'Soul',
    'Quiet Storm',
  ],
  'Folk / Akustik': [
    'Indie Folk',
    'Acoustic Pop',
    'Singer-Songwriter',
    'Chamber Folk',
    'Folk Nusantara',
  ],
  'K-Pop': ['K-Pop Dance', 'K-R&B', 'K-Hip-Hop', 'K-Ballad', 'K-Indie'],
  'J-Pop / City Pop': [
    'City Pop',
    'Shibuya-kei',
    'J-Rock',
    'Anime Song (Anisong)',
    'J-Indie',
  ],
  'Pop Punk': ['Easycore', 'Skate Punk', 'Neon Pop Punk', 'Melodic Punk'],
  'Emo': ['Midwest Emo', 'Screamo', 'Emo Pop', 'Post-Emo'],
  'Shoegaze': ['Dreamgaze', 'Blackgaze', 'Noise Pop', 'Nu-Gaze'],
  'Dream Pop': ['Ethereal Wave', 'Chillwave', 'Ambient Pop', 'Psych-Pop'],
  'Lo-Fi': ['Lo-Fi Hip-Hop', 'Lo-Fi Beats', 'Chillhop', 'Bedroom Lo-Fi'],
  'Jazz': ['Smooth Jazz', 'Nu-Jazz', 'Jazz Fusion', 'Bossa Nova', 'Indie Jazz'],
  'EDM / Electronic': [
    'House',
    'Deep House',
    'Future Bass',
    'Synthwave',
    'Breakbeat / Funkot',
  ],
  'Metal / Hardcore': [
    'Heavy Metal',
    'Metalcore',
    'Hardcore Punk',
    'Post-Hardcore',
    'Thrash Metal',
  ],
};

const legacyMusicGenres = <String>[
  'Indie',
  'Alternative',
  'Folk',
  'Acoustic',
  'Post-Punk',
  'Synth-Pop',
  'Pop Lokal',
  'Alt-Rock',
  'Ambient',
  'Ska',
  'Reggae',
  'Punk',
];

const supportedMusicGenres = <String>[
  ...primaryMusicGenres,
  'Indo Pop',
  'Teen Pop',
  'Dance Pop',
  'Synth Pop',
  'Pop Melayu',
  'Dangdut Klasik',
  'Dangdut Koplo',
  'Dangdut Remix / DJ Koplo',
  'Dangdut Rock',
  'Bedroom Pop',
  'Twee Pop',
  'Chamber Pop',
  'Jangle Pop',
  'Art Pop',
  'Garage Rock',
  'Post-Punk Revival',
  'Math Rock',
  'Noise Rock',
  'Lo-Fi Rock',
  'Grunge',
  'Britpop',
  'Post-Grunge',
  'Indie Alternative',
  'Space Rock',
  'Campursari',
  'Jawa Koplo',
  'Pop Daerah / Nusantara',
  'Pop Sunda',
  'Acoustic Ballad',
  'Piano Ballad',
  'Power Ballad',
  'Melancholic Pop',
  'Indo Hip-Hop',
  'Trap',
  'Boom Bap',
  'Conscious Rap',
  'Jazz Rap',
  'Contemporary R&B',
  'Neo-Soul',
  'Alternative R&B',
  'Soul',
  'Quiet Storm',
  'Indie Folk',
  'Acoustic Pop',
  'Singer-Songwriter',
  'Chamber Folk',
  'Folk Nusantara',
  'K-Pop Dance',
  'K-R&B',
  'K-Hip-Hop',
  'K-Ballad',
  'K-Indie',
  'City Pop',
  'Shibuya-kei',
  'J-Rock',
  'Anime Song (Anisong)',
  'J-Indie',
  'Easycore',
  'Skate Punk',
  'Neon Pop Punk',
  'Melodic Punk',
  'Midwest Emo',
  'Screamo',
  'Emo Pop',
  'Post-Emo',
  'Dreamgaze',
  'Blackgaze',
  'Noise Pop',
  'Nu-Gaze',
  'Ethereal Wave',
  'Chillwave',
  'Ambient Pop',
  'Psych-Pop',
  'Lo-Fi Hip-Hop',
  'Lo-Fi Beats',
  'Chillhop',
  'Bedroom Lo-Fi',
  'Smooth Jazz',
  'Nu-Jazz',
  'Jazz Fusion',
  'Bossa Nova',
  'Indie Jazz',
  'House',
  'Deep House',
  'Future Bass',
  'Synthwave',
  'Breakbeat / Funkot',
  'Heavy Metal',
  'Metalcore',
  'Hardcore Punk',
  'Post-Hardcore',
  'Thrash Metal',
];

const allSupportedMusicGenres = <String>[
  ...supportedMusicGenres,
  ...legacyMusicGenres,
];

String normalizeCatalogGenre(Object? value) {
  final raw = value?.toString().trim() ?? '';
  final key = raw.toLowerCase().replaceAll(RegExp(r'\s+'), ' ');
  for (final genre in supportedMusicGenres) {
    if (genre.toLowerCase() == key) return genre;
  }
  for (final genre in legacyMusicGenres) {
    if (genre.toLowerCase() == key) return genre;
  }
  if (key.contains('shoegaze')) return 'Shoegaze';
  if (key.contains('lo-fi') ||
      key.contains('lofi') ||
      key.contains('chillhop')) {
    return 'Lo-Fi';
  }
  if (key.contains('electronic') ||
      key.contains('electronica') ||
      key == 'edm') {
    return 'Electronic';
  }
  if (key.contains('folk')) return 'Folk';
  if (key.contains('acoustic')) return 'Acoustic';
  if (key.contains('indie pop') || key.contains('dream pop') || key == 'pop') {
    return 'Indie Pop';
  }
  if (key.contains('indie rock') ||
      key.contains('psych rock') ||
      key == 'rock') {
    return 'Indie Rock';
  }
  if (key.contains('alternative') || key.contains('post-punk')) {
    return 'Alternative';
  }
  return 'Indie';
}
