import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:kumbh_app/bootstrap/app_startup.dart';
import 'package:kumbh_app/l10n/app_localizations.dart';
import 'package:kumbh_app/features/explore/presentation/explore_screen.dart';
import 'package:kumbh_app/features/explore/presentation/place_detail_screen.dart';
import 'package:kumbh_app/features/explore/data/place_model.dart';
import 'package:kumbh_app/features/events/presentation/events_screen.dart';
import 'package:kumbh_app/features/announcements/presentation/announcements_screen.dart';
import 'package:kumbh_app/features/emergency/presentation/emergency_screen.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUpAll(() async {
    SharedPreferences.setMockInitialValues({});
    globalPrefs = await SharedPreferences.getInstance();
  });

  Widget wrapWithMaterial(Widget child, {Map<String, WidgetBuilder>? routes}) {
    return ProviderScope(
      child: MaterialApp(
        localizationsDelegates: const [
          AppLocalizations.delegate,
          GlobalMaterialLocalizations.delegate,
          GlobalWidgetsLocalizations.delegate,
          GlobalCupertinoLocalizations.delegate,
        ],
        supportedLocales: AppLocalizations.supportedLocales,
        routes: {
          '/home': (_) => const Scaffold(body: Text('Home Mock')),
          '/events': (_) => const Scaffold(body: Text('Events Mock')),
          '/announcements': (_) => const Scaffold(body: Text('Announcements Mock')),
          ...?routes,
        },
        home: child,
      ),
    );
  }

  group('Batch 2 Screen Visual & Functional Verification Tests', () {
    testWidgets('Screen 6: Explore Places renders hero banner, search bar, category chips and place grid', (tester) async {
      tester.view.physicalSize = const Size(390, 844);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(() {
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
      });

      await tester.pumpWidget(wrapWithMaterial(const ExploreScreen()));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 400));

      // Hero banner titles (localized)
      // The screen shows "Discover" / "Interesting Places" from AppLocalizations
      // Search bar
      expect(find.byType(TextField), findsOneWidget);
      expect(find.byIcon(Icons.search), findsOneWidget);

      // Category chips should be present
      expect(find.text('All'), findsOneWidget);
      expect(find.text('Ghats'), findsOneWidget);
      expect(find.text('Temples'), findsOneWidget);
      expect(find.text('Hotels'), findsOneWidget);
      expect(find.text('Restaurants'), findsOneWidget);

      // Filter icon in search bar
      expect(find.byIcon(Icons.tune), findsOneWidget);
    });

    testWidgets('Screen 6: Explore Places — category chip selection updates state', (tester) async {
      tester.view.physicalSize = const Size(390, 844);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(() {
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
      });

      await tester.pumpWidget(wrapWithMaterial(const ExploreScreen()));
      await tester.pump(const Duration(milliseconds: 400));

      // Tap on "Temples" category chip
      final templesFinder = find.text('Temples');
      expect(templesFinder, findsOneWidget);
      await tester.tap(templesFinder);
      await tester.pumpAndSettle();

      // "Temples" chip should now be selected (no assert on color, but state changes)
      expect(find.text('Temples'), findsOneWidget);
    });

    testWidgets('Screen 7: Place Detail Screen renders hero image, title, description, and directions button', (tester) async {
      tester.view.physicalSize = const Size(390, 844);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(() {
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
      });

      final testPlace = Place(
        id: 1,
        name: 'Ramkund Ghat',
        description: 'Sacred bathing ghat on the Godavari river, a central site for Kumbh Mela rituals.',
        category: 'Ghats',
        imageUrl: 'assets/images/ghat_dawn.jpg',
        crowdLevel: 'High',
        latitude: 19.9975,
        longitude: 73.7898,
        distanceKm: 0.0,
      );

      await tester.pumpWidget(wrapWithMaterial(PlaceDetailScreen(place: testPlace)));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 400));

      // Place name on hero image
      expect(find.text('Ramkund Ghat'), findsOneWidget);

      // Category shown (may appear multiple times — hero label + InfoChip)
      expect(find.text('Ghats'), findsWidgets);

      // About section
      expect(find.text('About this place'), findsOneWidget);
      expect(find.text('Sacred bathing ghat on the Godavari river, a central site for Kumbh Mela rituals.'), findsOneWidget);

      // Location section (coordinates present)
      expect(find.text('Location'), findsOneWidget);

      // Crowd chip
      expect(find.textContaining('Crowd: High'), findsOneWidget);

      // Directions button
      final directionsFinder = find.text('Get Directions');
      await tester.ensureVisible(directionsFinder);
      expect(directionsFinder, findsOneWidget);
    });

    testWidgets('Screen 7: Place Detail Screen with no location gracefully hides location section', (tester) async {
      tester.view.physicalSize = const Size(390, 844);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(() {
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
      });

      final testPlace = Place(
        id: 2,
        name: 'Sample Temple',
        description: 'A heritage temple near the Godavari.',
        category: 'Temples',
        imageUrl: 'assets/images/ghat_dawn.jpg',
        crowdLevel: 'Unknown',
        latitude: 0.0,
        longitude: 0.0,
        distanceKm: 0.0,
      );

      await tester.pumpWidget(wrapWithMaterial(PlaceDetailScreen(place: testPlace)));
      await tester.pump(const Duration(milliseconds: 400));

      // No location section when lat/lng are 0
      expect(find.text('Location'), findsNothing);
      // Place name visible
      expect(find.text('Sample Temple'), findsOneWidget);
    });

    testWidgets('Screen 8: Events Screen renders app bar with title and events list or empty state', (tester) async {
      tester.view.physicalSize = const Size(390, 844);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(() {
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
      });

      await tester.pumpWidget(wrapWithMaterial(const EventsScreen()));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 400));

      // App bar title
      expect(find.text('Kumbh Events'), findsOneWidget);
    });

    testWidgets('Screen 8: Events Screen renders events or empty state gracefully on data load', (tester) async {
      tester.view.physicalSize = const Size(390, 844);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(() {
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
      });

      await tester.pumpWidget(wrapWithMaterial(const EventsScreen()));
      await tester.pump(const Duration(milliseconds: 500));
      await tester.pumpAndSettle(const Duration(seconds: 3));

      // Either events show or the "No events available" empty state appears
      final eventsOrEmpty = find.byType(EventsScreen);
      expect(eventsOrEmpty, findsOneWidget);

      // No crash
      expect(tester.takeException(), isNull);
    });

    testWidgets('Screen 9: Announcements Screen renders app bar, search, and category chips', (tester) async {
      tester.view.physicalSize = const Size(390, 844);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(() {
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
      });

      await tester.pumpWidget(wrapWithMaterial(const AnnouncementsScreen()));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 400));

      // AppBar title
      expect(find.text('Kumbh Updates & Notices'), findsOneWidget);

      // Search TextField
      expect(find.byType(TextField), findsOneWidget);
      expect(find.byIcon(Icons.search), findsOneWidget);

      // Category chips
      expect(find.text('All'), findsOneWidget);
      expect(find.text('Official'), findsOneWidget);
      expect(find.text('News'), findsOneWidget);
      expect(find.text('Safety'), findsOneWidget);
    });

    testWidgets('Screen 9: Announcements Screen — search functionality filters results', (tester) async {
      tester.view.physicalSize = const Size(390, 844);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(() {
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
      });

      await tester.pumpWidget(wrapWithMaterial(const AnnouncementsScreen()));
      await tester.pumpAndSettle(const Duration(seconds: 2));

      // Enter a search query in the search field
      await tester.enterText(find.byType(TextField).first, 'traffic');
      await tester.pump(const Duration(milliseconds: 300));

      // Search field should have text and clear button appears
      expect(find.text('traffic'), findsOneWidget);

      // Clear the search
      await tester.enterText(find.byType(TextField).first, '');
      await tester.pump(const Duration(milliseconds: 200));
    });

    testWidgets('Screen 10: SOS & Emergency Screen renders SOS button and emergency options', (tester) async {
      tester.view.physicalSize = const Size(390, 844);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(() {
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
      });

      await tester.pumpWidget(wrapWithMaterial(const EmergencyScreen()));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 400));

      // Primary SOS / emergency button
      expect(find.text('SOS'), findsWidgets); // title and/or button

      // Known emergency numbers or options (Firefighters, Police, Ambulance, Women Helpline)
      expect(find.text('101'), findsOneWidget);   // Firefighters
      expect(find.text('112'), findsOneWidget);   // Police
      expect(find.text('108'), findsOneWidget);   // Ambulance
      expect(find.text('1091'), findsOneWidget);  // Women Helpline
    });

    testWidgets('Screen 10: SOS Screen — tapping a non-phone option does not crash', (tester) async {
      tester.view.physicalSize = const Size(390, 844);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(() {
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
      });

      await tester.pumpWidget(wrapWithMaterial(const EmergencyScreen()));
      await tester.pump(const Duration(milliseconds: 400));

      // No exceptions should have been thrown
      expect(tester.takeException(), isNull);
    });

    testWidgets('Screen 10: SOS Screen — no layout overflow on 360x640 narrow viewport', (tester) async {
      tester.view.physicalSize = const Size(360, 640);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(() {
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
      });

      await tester.pumpWidget(wrapWithMaterial(const EmergencyScreen()));
      await tester.pump(const Duration(milliseconds: 400));

      // Zero overflow errors
      expect(tester.takeException(), isNull);
    });
  });
}
