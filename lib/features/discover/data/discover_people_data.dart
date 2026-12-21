import 'package:flutter/material.dart';

import '../../../core/services/taste_recommendation_service.dart';

class DiscoverPerson {
  const DiscoverPerson({required this.profile, this.match});
  final UserTasteProfile profile;
  final FriendMatchResult? match;

  String get id => profile.id;
  String get name => profile.displayName;
  String get username => profile.username;
  String get initials => name.trim().isEmpty
      ? '♫'
      : name
            .trim()
            .split(RegExp(r'\s+'))
            .take(2)
            .map((part) => part[0])
            .join()
            .toUpperCase();
  Color get avatarColor => const Color(0xFFF1EEE8);
  String get group => (match?.sharedArtists.isNotEmpty ?? false)
      ? 'ARTIS YANG SAMA'
      : 'SELERA SERUPA';
  String get reasonArtist => match?.sharedArtists.isNotEmpty == true
      ? match!.sharedArtists
            .map(
              (artist) =>
                  'Sama-sama mengikuti ${FriendMatchResult.displayArtistName(artist)}',
            )
            .join(', ')
      : 'Belum ada artis yang sama';
  String get reasonGenre => match?.sharedGenres.isNotEmpty == true
      ? match!.sharedGenres
            .map((genre) => 'Genre cocok: ${genre.trim()}')
            .join(', ')
      : 'Genre favorit berbeda';
  List<String> get genres => profile.preferredGenres;
  List<String> get followedArtists => profile.followedArtists;
  String get listeningVibe => profile.bio?.trim().isNotEmpty == true
      ? profile.bio!
      : 'Pendengar musik independen';
  String? get avatarUrl => profile.avatarUrl;
  String? get bio => profile.bio;
  int get score => match?.matchPercentage ?? 0;
}

const discoverPeople = <DiscoverPerson>[];
