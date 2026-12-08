import 'package:flutter/material.dart';

class DiscoverPerson {
  const DiscoverPerson({
    required this.name,
    required this.username,
    required this.initials,
    required this.avatarColor,
    required this.group,
    required this.reasonArtist,
    required this.reasonGenre,
    required this.genres,
    this.followedArtists = const [],
    this.listeningVibe = 'Pendengar rilisan independen',
  });

  final String name;
  final String username;
  final String initials;
  final Color avatarColor;
  final String group;
  final String reasonArtist;
  final String reasonGenre;
  final List<String> genres;
  final List<String> followedArtists;
  final String listeningVibe;
}

const discoverPeople = <DiscoverPerson>[
  DiscoverPerson(
    name: 'Jules Park',
    username: '@jules.onrepeat',
    initials: 'JP',
    avatarColor: Color(0xFFE1E5D8),
    group: 'ARTIS YANG SAMA',
    reasonArtist: '2 artis sama: LOW HUMS, SOREN',
    reasonGenre: '2 genre sama: Psych Rock, Dream Pop',
    genres: ['Psych Rock', 'Dream Pop'],
    followedArtists: ['Low Hums', 'Soren'],
    listeningVibe: 'Kolektor vinyl psych rock',
  ),
  DiscoverPerson(
    name: 'Ari Bell',
    username: '@ari.fuzz',
    initials: 'AB',
    avatarColor: Color(0xFF555257),
    group: 'ARTIS YANG SAMA',
    reasonArtist: 'Sama-sama mengikuti LOW HUMS',
    reasonGenre: '1 genre sama: Psych Rock',
    genres: ['Psych Rock'],
    followedArtists: ['Low Hums'],
    listeningVibe: 'Kolektor gitar fuzz',
  ),
  DiscoverPerson(
    name: 'Noa Reed',
    username: '@noa.afterhours',
    initials: 'NR',
    avatarColor: Color(0xFFE4E8EF),
    group: 'SELERA SERUPA',
    reasonArtist: 'Belum ada artis yang sama',
    reasonGenre: '2 genre sama: Dream Pop, Alternative Folk',
    genres: ['Dream Pop', 'Alternative Folk'],
    followedArtists: ['Mara Vane'],
    listeningVibe: 'Kolektor vinyl lo-fi',
  ),
];

class MusicAffinityMatch {
  const MusicAffinityMatch({
    required this.person,
    required this.score,
    required this.sharedGenres,
    required this.sharedArtists,
    required this.reason,
  });

  final DiscoverPerson person;
  final int score;
  final List<String> sharedGenres;
  final List<String> sharedArtists;
  final String reason;
}

List<MusicAffinityMatch> buildMusicAffinitySuggestions({
  required List<String> favoriteGenres,
  required List<String> followedArtists,
}) {
  final genres = favoriteGenres.map((value) => value.trim().toLowerCase()).toSet();
  final artists = followedArtists.map((value) => value.trim().toLowerCase()).toSet();
  final matches = discoverPeople.map((person) {
    final sharedGenres = person.genres
        .where((genre) => genres.contains(genre.trim().toLowerCase()))
        .toList(growable: false);
    final sharedArtists = person.followedArtists
        .where((artist) => artists.contains(artist.trim().toLowerCase()))
        .toList(growable: false);
    final score = (52 + sharedGenres.length * 12 + sharedArtists.length * 9)
        .clamp(52, 99)
        .toInt();
    final reason = sharedArtists.isNotEmpty
        ? 'SAMA-SAMA MENGIKUTI ${sharedArtists.join(', ').toUpperCase()}'
        : sharedGenres.isNotEmpty
        ? '${sharedGenres.length} GENRE SAMA • ${sharedGenres.join(' & ').toUpperCase()}'
        : person.listeningVibe.toUpperCase();
    return MusicAffinityMatch(
      person: person,
      score: score,
      sharedGenres: sharedGenres,
      sharedArtists: sharedArtists,
      reason: reason,
    );
  }).toList();
  matches.sort((first, second) => second.score.compareTo(first.score));
  return matches;
}
