class DemoArtistProfile {
  const DemoArtistProfile({
    required this.name,
    String? image,
    String? imageUrl,
    required this.genre,
    required this.location,
    required this.bio,
    required this.releases,
    required this.gallery,
    required this.similar,
    this.artistId,
    this.origin,
  }) : image = imageUrl ?? image;

  final String name;
  /// Optional remote image URL supplied by a connected catalog.
  final String? image;
  String? get imageUrl => image;
  final String genre;
  final String? location;
  final String? bio;
  final List<DemoArtistRelease> releases;
  final List<String> gallery;
  final List<String> similar;
  final String? artistId;
  final String? origin;
}

class DemoArtistRelease {
  const DemoArtistRelease(
    this.title,
    this.subtitle,
    String? image, {
    String? coverUrl,
    this.audioUrl,
    this.duration,
  }) : image = coverUrl ?? image,
       coverUrl = coverUrl ?? image;

  final String title;
  final String subtitle;
  /// Optional remote cover URL supplied by a connected catalog.
  final String? image;
  final String? coverUrl;
  final String? audioUrl;
  final Duration? duration;
}

class DemoArtistData {
  DemoArtistData._();

  static final Map<String, DemoArtistProfile> profiles = {};

  static void registerProfiles(Iterable<DemoArtistProfile> values) {
    for (final profile in values) {
      profiles[profile.name.trim().toLowerCase()] = profile;
    }
  }

  static DemoArtistProfile? find(String name) =>
      profiles[name.trim().toLowerCase()];

  static void clear() => profiles.clear();
}

final Map<String, DemoArtistProfile> demoArtistProfiles = DemoArtistData.profiles;

List<DemoArtistProfile> resolveFollowedDemoArtists(
  Iterable<String> names, {
  Iterable<DemoArtistProfile>? profiles,
}) {
  final followedNames = names
      .map((name) => name.trim().toLowerCase())
      .where((name) => name.isNotEmpty)
      .toSet();
  return (profiles ?? demoArtistProfiles.values)
      .where((artist) => followedNames.contains(artist.name.trim().toLowerCase()))
      .toList(growable: false);
}
