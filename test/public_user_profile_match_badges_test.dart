import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:indie_frequency/core/services/taste_recommendation_service.dart';
import 'package:indie_frequency/features/discover/data/discover_people_data.dart';
import 'package:indie_frequency/features/discover/public_user_profile_screen.dart';

void main() {
  testWidgets('public profile shows explicit shared artist and genre badges', (tester) async {
    const match = FriendMatchResult(
      profile: UserTasteProfile(
        id: 'artist-friend',
        displayName: 'Music Friend',
        username: '@friend',
      ),
      matchPercentage: 12,
      sharedArtists: ['Hindia'],
      sharedGenres: ['Indie Rock'],
      sharedTrackIds: [],
    );
    await tester.pumpWidget(MaterialApp(
      home: PublicUserProfileScreen(
        person: DiscoverPerson(profile: match.profile, match: match),
      ),
    ));
    await tester.pumpAndSettle();

    expect(find.text('12% KECOCOKAN SELERA'), findsOneWidget);
    expect(find.text('Sama-sama mengikuti Hindia'), findsOneWidget);
    expect(find.text('Genre cocok: Indie Rock'), findsOneWidget);
  });
}
