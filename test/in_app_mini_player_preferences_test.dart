import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:indie_frequency/core/services/in_app_audio_player_service.dart';
import 'package:indie_frequency/features/profile/data/local_profile_store.dart';

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues({});
    LocalProfileStore.savedCommunityMusicPosts.value = const [];
  });

  test('player likes and collection saves share Profile music records', () async {
    const track = TrackItem(
      id: 'itunes:42',
      title: 'Signal Fire',
      artist: 'Reality Club',
      album: 'Single',
      artworkUrl: 'https://music.test/cover.jpg',
      audioUrl: 'https://music.test/preview.m4a',
    );
    final store = LocalProfileStore();

    await store.setCatalogTrackPreference(track, liked: true);
    await store.setCatalogTrackPreference(track, saved: true);
    var records = await store.loadSavedCommunityMusicPosts();
    expect(records, hasLength(1));
    expect(records.single['title'], 'Signal Fire');
    expect(records.single['subtitle'], 'Reality Club');
    expect(records.single['isLiked'], isTrue);
    expect(records.single['isSaved'], isTrue);
    expect(records.single['coverAsset'], 'https://music.test/cover.jpg');
    expect(LocalProfileStore.savedCommunityMusicPosts.value, hasLength(1));

    await store.setCatalogTrackPreference(track, liked: false);
    records = await store.loadSavedCommunityMusicPosts();
    expect(records.single['isLiked'], isFalse);
    expect(records.single['isSaved'], isTrue);

    await store.setCatalogTrackPreference(track, saved: false);
    expect(await store.loadSavedCommunityMusicPosts(), isEmpty);
  });
}
