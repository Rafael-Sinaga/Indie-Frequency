import 'dart:typed_data';

import 'package:flutter/material.dart';

import '../../../shared/widgets/profile_avatar.dart';

class CommunityReplyAvatar extends StatelessWidget {
  const CommunityReplyAvatar({
    required this.userId,
    required this.displayName,
    this.avatarUrl,
    this.avatarBytes,
    super.key,
  });

  final String userId;
  final String displayName;
  final String? avatarUrl;
  final Uint8List? avatarBytes;

  @override
  Widget build(BuildContext context) => ProfileAvatar(
    key: ValueKey('community-reply-avatar-$userId'),
    size: 34,
    displayName: displayName,
    avatarUrl: avatarUrl,
    avatarBytes: avatarBytes,
  );
}
