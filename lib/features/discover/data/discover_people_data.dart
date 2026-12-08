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
  });

  final String name;
  final String username;
  final String initials;
  final Color avatarColor;
  final String group;
  final String reasonArtist;
  final String reasonGenre;
  final List<String> genres;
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
  ),
];
