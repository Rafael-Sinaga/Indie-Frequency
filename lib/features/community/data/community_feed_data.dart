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
    this.trackId,
  });
  final CommunityAttachmentKind kind;
  final String title;
  final String subtitle;
  final String meta;
  /// Remote artwork URL. Null when the source provided no artwork.
  final String? coverAsset;
  final String? trackId;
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
  final String id, ownerId, userName, timestamp, trackTitle, artistName, caption;
  final String? avatar, imageUrl;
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
    required this.timestamp,
    required this.caption,
    required this.isFollowed,
    required this.likes,
    required this.comments,
    this.avatarAsset,
    this.mediaAsset,
    this.mediaTitle,
    this.attachment,
    this.authorHandle,
    this.trackId,
  });
  final String id;
  final CommunityPostKind kind;
  final String author;
  final String timestamp;
  final String caption;
  final bool isFollowed;
  final int likes, comments;
  /// Optional remote URL, never a bundled fixture image.
  final String? avatarAsset, mediaAsset, mediaTitle, authorHandle;
  final String? trackId;
  final CommunityPostAttachment? attachment;

  String get handle => authorHandle ??
      '@${author.trim().toLowerCase().replaceAll(RegExp(r'\s+'), '.')}';

  Map<String, dynamic>? toSavedMusicRecord() {
    final item = attachment;
    if (item == null) return null;
    return {
      'postId': id,
      'trackId': item.trackId ?? trackId,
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

/// Empty by design; the community is populated only by connected services.
const communityMembers = <CommunityStory>[];
const communityPosts = <CommunityPost>[];
