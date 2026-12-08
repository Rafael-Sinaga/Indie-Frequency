import 'dart:typed_data';

enum CommunityPostKind { album, concert, thought, collection }

enum CommunityAttachmentKind { musicTrack, collection }

class CommunityPostAttachment {
  const CommunityPostAttachment({
    required this.kind,
    required this.title,
    required this.subtitle,
    required this.meta,
    required this.coverAsset,
  });

  final CommunityAttachmentKind kind;
  final String title;
  final String subtitle;
  final String meta;
  final String coverAsset;
}

class CommunityStory {
  const CommunityStory({
    required this.id,
    required this.ownerId,
    required this.userName,
    required this.avatar,
    required this.timestamp,
    required this.imageUrl,
    required this.trackTitle,
    required this.artistName,
    required this.caption,
    this.isViewed = false,
    this.imageBytes,
  });
  final String id,
      ownerId,
      userName,
      avatar,
      timestamp,
      imageUrl,
      trackTitle,
      artistName,
      caption;
  final bool isViewed;
  final Uint8List? imageBytes;
  CommunityStory copyWith({bool? isViewed}) => CommunityStory(
    id: id,
    ownerId: ownerId,
    userName: userName,
    avatar: avatar,
    timestamp: timestamp,
    imageUrl: imageUrl,
    trackTitle: trackTitle,
    artistName: artistName,
    caption: caption,
    isViewed: isViewed ?? this.isViewed,
    imageBytes: imageBytes,
  );
}

class CommunityPost {
  const CommunityPost({
    required this.id,
    required this.kind,
    required this.author,
    required this.avatarAsset,
    required this.timestamp,
    required this.caption,
    required this.mediaAsset,
    required this.mediaTitle,
    required this.isFollowed,
    required this.likes,
    required this.comments,
    this.attachment,
    this.authorHandle,
  });

  final String id;
  final CommunityPostKind kind;
  final String author;
  final String avatarAsset;
  final String timestamp;
  final String caption;
  final String? mediaAsset;
  final String? mediaTitle;
  final bool isFollowed;
  final int likes;
  final int comments;
  final CommunityPostAttachment? attachment;
  final String? authorHandle;

  String get handle => authorHandle ??
      '@${author.trim().toLowerCase().replaceAll(RegExp(r'\s+'), '.')}';

  Map<String, dynamic>? toSavedMusicRecord() {
    final item = attachment;
    if (item == null) return null;
    return {
      'postId': id,
      'title': item.title,
      'subtitle': item.subtitle,
      'meta': item.meta,
      'coverAsset': item.coverAsset,
      'attachmentKind': item.kind.name,
      'sharedBy': author,
      'sharedByHandle': handle,
      'caption': caption,
    };
  }

  String get category => switch (kind) {
    CommunityPostKind.album => 'TEMUAN ALBUM',
    CommunityPostKind.concert => 'PENGALAMAN KONSER',
    CommunityPostKind.thought => 'PIKIRAN MUSIK',
    CommunityPostKind.collection => 'BAGIKAN KOLEKSI',
  };
}

class CommunityMember {
  const CommunityMember({
    required this.id,
    required this.name,
    required this.avatarAsset,
  });
  final String id;
  final String name;
  final String avatarAsset;
}

const communityMembers = <CommunityMember>[
  CommunityMember(
    id: 'member-mia',
    name: 'Mia',
    avatarAsset: 'assets/images/avatar-mia.png',
  ),
  CommunityMember(
    id: 'member-alex',
    name: 'Alex',
    avatarAsset: 'assets/images/avatar-alex.png',
  ),
  CommunityMember(
    id: 'member-ellis',
    name: 'Ellis',
    avatarAsset: 'assets/images/artist-ellis-wren.png',
  ),
  CommunityMember(
    id: 'member-soren',
    name: 'Soren',
    avatarAsset: 'assets/images/artist-soren.png',
  ),
];

const communityPosts = <CommunityPost>[
  CommunityPost(
    id: 'album-mia',
    kind: CommunityPostKind.album,
    author: 'Mia',
    avatarAsset: 'assets/images/avatar-mia.png',
    timestamp: '2 jam lalu',
    caption:
        'Fuzz hangat, bass tebal. Album ini bikin jalan pulang terasa terlalu singkat.',
    mediaAsset: 'assets/images/wild-archive.png',
    mediaTitle: 'Wild Archive',
    isFollowed: true,
    likes: 24,
    comments: 6,
    authorHandle: '@mia.tapes',
    attachment: CommunityPostAttachment(
      kind: CommunityAttachmentKind.musicTrack,
      title: 'Wild Archive',
      subtitle: 'Low Hums',
      meta: '03:42 • SINGLE',
      coverAsset: 'assets/images/wild-archive.png',
    ),
  ),
  CommunityPost(
    id: 'concert-alex',
    kind: CommunityPostKind.concert,
    author: 'Alex',
    avatarAsset: 'assets/images/avatar-alex.png',
    timestamp: '5 jam lalu',
    caption:
        'Telinga masih berdenging. Low Hums semalam: panggung kecil, energi luar biasa.',
    mediaAsset: 'assets/images/concert-ellis-wren.png',
    mediaTitle: 'Low Hums — panggung semalam',
    isFollowed: false,
    likes: 38,
    comments: 9,
    authorHandle: '@alex.afterhours',
  ),
  CommunityPost(
    id: 'thought-ellis',
    kind: CommunityPostKind.thought,
    author: 'Ellis',
    avatarAsset: 'assets/images/artist-ellis-wren.png',
    timestamp: 'Kemarin',
    caption:
        'Ada lagu yang baru terasa pas setelah didengar sendirian. Buatku, itu Blue Hour. Kalau kalian?',
    mediaAsset: null,
    mediaTitle: null,
    isFollowed: true,
    likes: 17,
    comments: 4,
    authorHandle: '@ellis.wren',
  ),
  CommunityPost(
    id: 'collection-soren',
    kind: CommunityPostKind.collection,
    author: 'Soren',
    avatarAsset: 'assets/images/artist-soren.png',
    timestamp: 'Kemarin',
    caption:
        'Kumpulan gitar fuzz buat nemenin malam. Mulai dari Low Hums, lalu biarkan sisanya mengalir.',
    mediaAsset: 'assets/images/velvet-static.png',
    mediaTitle: 'Gitar Fuzz Larut Malam',
    isFollowed: false,
    likes: 31,
    comments: 8,
    authorHandle: '@soren.static',
    attachment: CommunityPostAttachment(
      kind: CommunityAttachmentKind.collection,
      title: 'Gitar Fuzz Larut Malam',
      subtitle: 'Koleksi Soren',
      meta: '6 RILISAN • KOLEKSI',
      coverAsset: 'assets/images/velvet-static.png',
    ),
  ),
];
