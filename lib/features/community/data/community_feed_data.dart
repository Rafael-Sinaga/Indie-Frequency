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
    this.audioUrl,
  });
  final CommunityAttachmentKind kind;
  final String title;
  final String subtitle;
  final String meta;
  /// Remote artwork URL. Null when the source provided no artwork.
  final String? coverAsset;
  final String? trackId;
  final String? audioUrl;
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
    this.createdAt,
    this.expiresAt,
    this.authorRole = 'user',
    this.trackAttachment,
    this.viewCount = 0,
    this.isOwnStory = false,
    this.isSessionOnly = false,
  });
  final String id, ownerId, userName, timestamp, trackTitle, artistName, caption;
  final String? avatar, imageUrl;
  final bool isViewed;
  final Uint8List? imageBytes;
  final DateTime? createdAt;
  final DateTime? expiresAt;
  final String authorRole;
  final Map<String, dynamic>? trackAttachment;
  final int viewCount;
  final bool isOwnStory;
  final bool isSessionOnly;
  bool get isActive => (expiresAt ?? (createdAt ?? DateTime.now()).add(const Duration(hours: 24))).isAfter(DateTime.now());
  CommunityStory copyWith({bool? isViewed, int? viewCount, bool? isOwnStory, bool? isSessionOnly}) => CommunityStory(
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
    createdAt: createdAt,
    expiresAt: expiresAt,
    authorRole: authorRole,
    trackAttachment: trackAttachment,
    viewCount: viewCount ?? this.viewCount,
    isOwnStory: isOwnStory ?? this.isOwnStory,
    isSessionOnly: isSessionOnly ?? this.isSessionOnly,
  );
}

class CommunityStoryView {
  const CommunityStoryView({required this.viewerId, required this.viewerName, required this.viewedAt, this.avatarUrl});
  final String viewerId;
  final String viewerName;
  final DateTime viewedAt;
  final String? avatarUrl;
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
    this.audioUrl,
    this.ownerId,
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
  final String? audioUrl;
  final String? ownerId;
  final CommunityPostAttachment? attachment;

  String get handle => authorHandle ??
      '@${author.trim().toLowerCase().replaceAll(RegExp(r'\s+'), '.')}';

  Map<String, dynamic>? toSavedMusicRecord() {
    final item = attachment;
    if (item == null) return null;
    return {
      'postId': id,
      'trackId': item.trackId ?? trackId,
      'audioUrl': item.audioUrl ?? audioUrl,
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
