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

const localMusicCollections = <LocalMusicCollection>[
  LocalMusicCollection(
    id: '0',
    name: 'The Midnight Echoes',
    owner: 'Mia Laurent',
    genre: 'Psych Rock',
    itemCount: 18,
    items: ['Low Hums', 'After the Signal', 'Blue Hour Reprise'],
  ),
  LocalMusicCollection(
    id: '1',
    name: 'Gitar Fuzz Larut Malam',
    owner: 'Alex Rivera',
    genre: 'Psych Rock',
    itemCount: 12,
    items: ['Static Bloom', 'Velvet Static', 'Night Circuit'],
  ),
  LocalMusicCollection(
    id: '2',
    name: 'Dream Pop Tepi Laut',
    owner: 'Noa Reed',
    genre: 'Dream Pop',
    itemCount: 15,
    items: ['Saltwater Tape', 'Soft Horizon', 'Last Ferry Home'],
  ),
  LocalMusicCollection(
    id: '3',
    name: 'Folk untuk Perjalanan',
    owner: 'Jules Park',
    genre: 'Alternative Folk',
    itemCount: 9,
    items: ['Map of Small Towns', 'Passenger Window', 'Quiet Mile'],
  ),
];
