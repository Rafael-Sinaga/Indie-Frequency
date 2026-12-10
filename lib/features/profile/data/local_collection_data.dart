class LocalMusicCollection {
  const LocalMusicCollection({
    required this.id,
    required this.name,
    required this.owner,
    required this.genre,
    required this.itemCount,
    required this.items,
  });

  final String id;
  final String name;
  final String owner;
  final String genre;
  final int itemCount;
  final List<String> items;
}

const localMusicCollections = <LocalMusicCollection>[];
