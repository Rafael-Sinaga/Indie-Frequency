import 'package:flutter_test/flutter_test.dart';
import 'dart:typed_data';

import 'package:shared_preferences/shared_preferences.dart';
import 'package:indie_frequency/core/services/indie_story_service.dart';
import 'package:indie_frequency/features/community/data/community_feed_data.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() => SharedPreferences.setMockInitialValues({}));

  test('created story persists locally with a strict 24-hour expiry', () async {
    final service = IndieStoryService();
    final story = await service.createStory(
      authorId: 'listener-1',
      authorName: 'Pendengar',
      authorAvatar: null,
      authorRole: 'user',
      caption: 'Malam ini.',
      trackTitle: 'Ruang Sendiri',
      artistName: 'Hindia',
      imageBytes: Uint8List.fromList([1, 2, 3]),
    );
    expect(story.createdAt, isNotNull);
    expect(story.expiresAt!.difference(story.createdAt!), const Duration(hours: 24));
    expect(story.trackAttachment, {'title': 'Ruang Sendiri', 'artist': 'Hindia'});
    final restored = await service.fetchActiveStories(viewerId: 'listener-1');
    expect(restored.single.id, story.id);
    expect(restored.single.imageBytes, [1, 2, 3]);
    expect(restored.single.isOwnStory, isTrue);
  });

  test('stories older than 24 hours are removed from persistent storage', () async {
    final store = LocalStoryStore();
    final created = DateTime.now().subtract(const Duration(hours: 23));
    final story = CommunityStory(
      id: 'expired-story', ownerId: 'listener-1', userName: 'Listener', avatar: null,
      timestamp: 'one day ago', imageUrl: null, trackTitle: '', artistName: '',
      caption: 'Old', createdAt: created, expiresAt: created.add(const Duration(hours: 24)),
    );
    await store.save(story);
    expect(await store.loadActiveStories(now: created.add(const Duration(hours: 23))), hasLength(1));
    expect(await store.loadActiveStories(now: created.add(const Duration(hours: 24))), isEmpty);
  });

  test('story views persist once and produce a viewer list', () async {
    final service = IndieStoryService();
    final story = CommunityStory(
      id: 'friend-story', ownerId: 'friend-1', userName: 'Teman', avatar: null,
      timestamp: 'baru', imageUrl: null, trackTitle: '', artistName: '', caption: '',
      createdAt: DateTime.now(), expiresAt: DateTime.now().add(const Duration(hours: 24)),
    );
    expect(await service.recordView(story, viewerId: 'listener-1', viewerName: 'Listener'), isTrue);
    expect(await service.recordView(story, viewerId: 'listener-1', viewerName: 'Listener'), isFalse);
    final viewers = await service.fetchViewers(story);
    expect(viewers, hasLength(1));
    expect(viewers.single.viewerName, 'Listener');
  });

  test('story parser rejects expired rows and supplies the 24-hour default', () {
    final now = DateTime.utc(2026, 1, 2);
    final expired = IndieStoryService.parseStory({
      'id': 'old', 'author_id': 'user-1', 'author_name': 'Listener',
      'created_at': now.subtract(const Duration(hours: 25)).toIso8601String(),
    }, now: now);
    expect(expired, isNull);
    final active = IndieStoryService.parseStory({
      'id': 'new', 'author_id': 'user-1', 'author_name': 'Listener',
      'created_at': now.subtract(const Duration(hours: 2)).toIso8601String(),
    }, now: now);
    expect(active!.expiresAt!.difference(active.createdAt!), const Duration(hours: 24));
  });
}
