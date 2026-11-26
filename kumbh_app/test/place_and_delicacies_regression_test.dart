import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kumbh_app/app/providers.dart';
import 'package:kumbh_app/features/common/common_widgets.dart';
import 'package:kumbh_app/features/explore/data/place_model.dart';
import 'package:kumbh_app/features/explore/data/place_repository.dart';
import 'package:kumbh_app/features/explore/presentation/explore_screen.dart';
import 'package:kumbh_app/features/explore/presentation/place_detail_screen.dart';
import 'package:kumbh_app/l10n/app_localizations.dart';

void main() {
  test('missing place image stays empty instead of using shared placeholder',
      () {
    final place = Place.fromMap({
      'name': 'Trimbakeshwar Jyotirlinga Temple',
      'category': 'TEMPLE',
      'image_url': '',
    });

    expect(place.imageUrl, isEmpty);
  });

  test('Trimbakeshwar record keeps its temple-specific image mapping', () {
    const templeImage =
        'https://upload.wikimedia.org/wikipedia/commons/thumb/3/38/Trimbakeshwar_temple2.JPG/800px-Trimbakeshwar_temple2.JPG';
    final place = Place.fromMap({
      'name': 'Trimbakeshwar Jyotirlinga Temple',
      'category': 'TEMPLE',
      'image_url': templeImage,
    });

    expect(place.name, 'Trimbakeshwar Jyotirlinga Temple');
    expect(place.imageUrl, templeImage);
  });

  testWidgets('place and food image fallbacks use category-appropriate icons',
      (tester) async {
    await tester.pumpWidget(const MaterialApp(
      home: Column(
        children: [
          SizedBox(width: 100, height: 100, child: SmartImage(source: '')),
          SizedBox(
            width: 100,
            height: 100,
            child: SmartImage(
              source: '',
              fallback: PlaceImageFallback(isFood: true),
            ),
          ),
        ],
      ),
    ));

    expect(find.byIcon(Icons.temple_hindu), findsOneWidget);
    expect(find.byIcon(Icons.restaurant_menu), findsOneWidget);
  });

  testWidgets('Nashik delicacy card opens the existing place detail screen',
      (tester) async {
    final restaurant = Place(
      id: 42,
      name: 'Shree Ambika',
      imageUrl: '',
      distanceKm: 0,
      crowdLevel: 'UNKNOWN',
      category: 'RESTAURANTS',
      description: 'Misal pav · Panchavati, Nashik',
      latitude: 0,
      longitude: 0,
    );

    await tester.pumpWidget(ProviderScope(
      overrides: [
        placeRepositoryProvider
            .overrideWithValue(_FakePlaceRepository([restaurant])),
        placesListProvider.overrideWith((ref) async => [restaurant]),
      ],
      child: const MaterialApp(
        localizationsDelegates: [
          AppLocalizations.delegate,
          GlobalMaterialLocalizations.delegate,
          GlobalWidgetsLocalizations.delegate,
          GlobalCupertinoLocalizations.delegate,
        ],
        supportedLocales: AppLocalizations.supportedLocales,
        home: ExploreScreen(),
      ),
    ));

    await tester.pumpAndSettle();
    await tester.ensureVisible(find.text('Misal pav · Panchavati, Nashik'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Shree Ambika').last);
    await tester.pumpAndSettle();

    expect(find.byType(PlaceDetailScreen), findsOneWidget);
    expect(find.text('Misal pav · Panchavati, Nashik'), findsOneWidget);
  });
}

class _FakePlaceRepository implements PlaceRepository {
  _FakePlaceRepository(this.places);

  final List<Place> places;

  @override
  Future<List<Place>> getPlaces({
    String? query,
    String? category,
    String? crowdLevel,
    bool? verifiedOnly,
  }) async =>
      places;
}
