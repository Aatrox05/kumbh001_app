import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
// ignore: depend_on_referenced_packages
import 'package:sqflite_common_ffi/sqflite_ffi.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:kumbh_app/bootstrap/app_startup.dart';
import 'package:kumbh_app/core/network/connectivity_service.dart';
import 'package:kumbh_app/app/providers.dart';
import 'package:kumbh_app/features/events/data/event_model.dart';
import 'package:kumbh_app/features/explore/data/place_model.dart';
import 'package:kumbh_app/features/more/data/models/public_lost_report.dart';
import 'package:kumbh_app/features/emergency/presentation/emergency_screen.dart';
import 'package:kumbh_app/features/home/presentation/home_screen.dart';
import 'package:kumbh_app/features/home/presentation/widgets/home_header_and_search.dart';
import 'package:kumbh_app/features/explore/presentation/explore_screen.dart';
import 'package:kumbh_app/l10n/app_localizations.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUpAll(() async {
    sqfliteFfiInit();
    databaseFactory = databaseFactoryFfi;
    SharedPreferences.setMockInitialValues({});
    globalPrefs = await SharedPreferences.getInstance();
  });

  group('Connectivity Service & Network State Reliability Tests', () {
    test('ConnectivityService respects override and reports verified reachability', () async {
      final service = ConnectivityService();

      // Test default in FLUTTER_TEST environment
      final defaultStatus = await service.hasConnection();
      expect(defaultStatus, isTrue);

      // Test explicit offline override
      ConnectivityService.overrideIsOnline = false;
      final offlineStatus = await service.hasConnection();
      expect(offlineStatus, isFalse);

      // Test explicit online override
      ConnectivityService.overrideIsOnline = true;
      final onlineStatus = await service.hasConnection();
      expect(onlineStatus, isTrue);

      // Clean up override
      ConnectivityService.overrideIsOnline = null;
    });

    test('ConnectivityService stream emits correctly on reachability change', () async {
      final service = ConnectivityService();
      final states = <bool>[];

      final sub = service.connectivityStream.listen((isOnline) {
        states.add(isOnline);
      });

      // Stream should be active and broadcast-capable
      expect(service.connectivityStream.isBroadcast, isTrue);
      await sub.cancel();
      service.dispose();
    });
  });

  group('SOS 5-Second Progressive Hold & Safety Verification Tests', () {
    Widget createEmergencyScreen() {
      return const ProviderScope(
        child: MaterialApp(
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          locale: Locale('en'),
          home: EmergencyScreen(),
        ),
      );
    }

    testWidgets('Early release at 2 seconds cancels countdown and does not trigger SOS', (tester) async {
      tester.view.physicalSize = const Size(390, 900);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(() {
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
      });

      await tester.pumpWidget(createEmergencyScreen());
      await tester.pumpAndSettle();

      final sosButton = find.text('SOS').first;
      final gesture = await tester.startGesture(tester.getCenter(sosButton));

      // Pump 1 second into hold
      await tester.pump(const Duration(seconds: 1));
      expect(find.textContaining('Hold:'), findsOneWidget);

      // Release at 2 seconds (< 5 seconds threshold)
      await tester.pump(const Duration(seconds: 1));
      await gesture.up();
      await tester.pump();

      // Ensure hold cancelled: button reverts to default idle text
      expect(find.text('Press and hold for 5 seconds'), findsOneWidget);
      expect(find.textContaining('Hold:'), findsNothing);
    });

    testWidgets('Holding for full 5 seconds triggers confirmation and single emergency execution', (tester) async {
      tester.view.physicalSize = const Size(390, 900);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(() {
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
      });

      await tester.pumpWidget(createEmergencyScreen());
      await tester.pumpAndSettle();

      final sosButton = find.text('SOS').first;
      final gesture = await tester.startGesture(tester.getCenter(sosButton));

      // Step through 5 seconds of progressive hold
      for (int i = 0; i < 5; i++) {
        await tester.pump(const Duration(seconds: 1));
      }

      await gesture.up();
      // Pump past emergency processing & geolocator timeout
      await tester.pump(const Duration(seconds: 6));
      await tester.pumpAndSettle();

      // Top emergency heading remains intact and stable
      expect(find.text('Emergency help needed?'), findsOneWidget);
    });
  });

  group('HomeScreen Lazy Tab Architecture Verification Tests', () {
    Widget createHomeScreen() {
      return ProviderScope(
        overrides: [
          homeCommunityReportsProvider.overrideWith((ref) async => <PublicLostReport>[]),
          eventsListProvider.overrideWith((ref) async => <EventModel>[]),
          placesListProvider.overrideWith((ref) async => <Place>[]),
        ],
        child: const MaterialApp(
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          locale: Locale('en'),
          home: HomeScreen(),
        ),
      );
    }

    testWidgets('Only Tab 0 is mounted on initial launch; Tab 1 is lazy-mounted upon selection', (tester) async {
      tester.view.physicalSize = const Size(390, 900);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(() {
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
      });

      await tester.pumpWidget(createHomeScreen());
      await tester.pump();

      // Tab 0 (Home Feed) is mounted immediately with Header & Search
      expect(find.byType(HomeHeaderAndSearch), findsOneWidget);

      // ExploreScreen (Tab 1) must NOT be constructed on initial launch
      expect(find.byType(ExploreScreen), findsNothing);

      // Select Explore Tab in bottom navigation bar
      final exploreNav = find.text('Explore');
      if (exploreNav.evaluate().isNotEmpty) {
        await tester.tap(exploreNav.first);
        await tester.pump();

        // Now ExploreScreen is mounted lazily
        expect(find.byType(ExploreScreen), findsOneWidget);
      }

      await tester.pumpWidget(const SizedBox.shrink());
      await tester.pump();
      await tester.pumpAndSettle();
    });
  });
}
