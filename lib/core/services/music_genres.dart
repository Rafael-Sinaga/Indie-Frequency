const supportedMusicGenres = <String>[
  'Indie',
  'Indie Pop',
  'Indie Rock',
  'Bedroom Pop',
  'Dream Pop',
  'Shoegaze',
  'Alternative',
  'Folk',
  'Acoustic',
  'Post-Punk',
  'Midwest Emo',
  'City Pop',
  'Lo-Fi',
  'R&B',
  'Soul',
  'Jazz',
  'Synth-Pop',
  'Electronic',
  'Pop Lokal',
  'Alt-Rock',
  'Math Rock',
  'Ambient',
  'Ska',
  'Reggae',
  'Punk',
];

/// Maps catalog tags into the genre vocabulary shared by profile and discovery.
String normalizeCatalogGenre(Object? value) {
  final raw = value?.toString().trim() ?? '';
  final key = raw.toLowerCase().replaceAll(RegExp(r'\s+'), ' ');
  for (final genre in supportedMusicGenres) {
    if (genre.toLowerCase() == key) return genre;
  }
  if (key.contains('shoegaze')) return 'Shoegaze';
  if (key.contains('lo-fi') || key.contains('lofi') || key.contains('chillhop')) {
    return 'Lo-Fi';
  }
  if (key.contains('electronic') || key.contains('electronica') || key == 'edm') {
    return 'Electronic';
  }
  if (key.contains('folk') || key.contains('acoustic')) return 'Folk';
  if (key.contains('indie pop') || key.contains('dream pop') || key == 'pop') {
    return 'Indie Pop';
  }
  if (key.contains('indie rock') || key.contains('psych rock') || key == 'rock') {
    return 'Indie Rock';
  }
  if (key.contains('alternative') || key.contains('post-punk')) return 'Alternative';
  return 'Indie';
}
