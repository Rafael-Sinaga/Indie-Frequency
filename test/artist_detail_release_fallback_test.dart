import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:indie_frequency/core/services/indie_catalog_api_service.dart';
import 'package:indie_frequency/core/services/indie_concert_service.dart';
import 'package:indie_frequency/features/discover/artist_detail_screen.dart';
import 'package:indie_frequency/features/discover/data/demo_artist_data.dart'
    show DemoArtistData, DemoArtistProfile, DemoArtistRelease;
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() {
    SharedPreferences.setMockInitialValues({});
    DemoArtistData.clear();
    IndieCatalogApiService.instance = IndieCatalogApiService(
      client: MockClient((_) async => http.Response('{}', 200)),
      jamendoClientId: '',
      requestTimeout: const Duration(milliseconds: 100),
    );
    IndieConcertService.instance = IndieConcertService(
      useSupabase: false,
      fetchOverride: () async => const [],
    );
  });

  testWidgets('Artist Detail builds Popular Tracks from profile releases when search is empty', (tester) async {
    DemoArtistData.registerProfiles([
      DemoArtistProfile(
        name: 'Hindia',
        genre: 'Indie Pop',
        location: 'Indonesia',
        bio: 'Catatan biografi.',
        releases: const [
          DemoArtistRelease(
            'Secukupnya',
            'Menari dengan Bayangan · Indie Pop',
            'https://images.example/album.jpg',
            audioUrl: 'https://audio.example/preview.mp3',
          ),
        ],
        gallery: const [],
        similar: const [],
      ),
    ]);

    await tester.pumpWidget(const MaterialApp(
      home: ArtistDetailScreen(name: 'Hindia', genre: 'Indie Pop'),
    ));
    await tester.pumpAndSettle();

    expect(find.text('LAGU POPULER'), findsOneWidget);
    expect(find.text('Secukupnya'), findsOneWidget);
    expect(find.text('Belum Ada Lagu di Katalog'), findsNothing);
    expect(tester.takeException(), isNull);
  });
}
