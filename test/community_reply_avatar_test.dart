import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:indie_frequency/features/community/widgets/community_reply_avatar.dart';

void main() {
  testWidgets('community reply avatar prefers the local profile photo', (tester) async {
    final bytes = base64Decode(
      'iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAQAAAC1HAwCAAAAC0lEQVR42mP8/x8AAwMCAO+/T8kAAAAASUVORK5CYII=',
    );
    await tester.pumpWidget(MaterialApp(
      home: Scaffold(
        body: CommunityReplyAvatar(
          userId: 'current-user',
          displayName: 'Sora Nada',
          avatarUrl: 'https://profile.example/avatar.jpg',
          avatarBytes: bytes,
        ),
      ),
    ));

    final avatar = find.byKey(const ValueKey('community-reply-avatar-current-user'));
    expect(avatar, findsOneWidget);
    final image = tester.widget<Image>(find.descendant(
      of: avatar,
      matching: find.byType(Image),
    ));
    expect(image.image, isA<MemoryImage>());
    expect((image.image as MemoryImage).bytes, bytes);
    expect(find.text('SN'), findsNothing);
  });

  testWidgets('community reply avatar uses the Supabase photo URL when available', (tester) async {
    await tester.pumpWidget(const MaterialApp(
      home: Scaffold(
        body: CommunityReplyAvatar(
          userId: 'other-user',
          displayName: 'Ruang Sore',
          avatarUrl: 'https://profile.example/avatar.jpg',
        ),
      ),
    ));

    final image = tester.widget<Image>(find.byType(Image));
    expect(image.image, isA<NetworkImage>());
    expect(find.text('RS'), findsNothing);
  });
}
