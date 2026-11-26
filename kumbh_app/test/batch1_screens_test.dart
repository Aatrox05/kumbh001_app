import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:kumbh_app/app/providers.dart';
import 'package:kumbh_app/features/more/data/lost_found_report_model.dart';
import 'package:kumbh_app/bootstrap/app_startup.dart';
import 'package:kumbh_app/l10n/app_localizations.dart';
import 'package:kumbh_app/features/splash/presentation/splash_screen.dart';
import 'package:kumbh_app/features/language/presentation/language_selection_screen.dart';
import 'package:kumbh_app/features/home/presentation/home_screen.dart';
import 'package:kumbh_app/features/plan/presentation/plan_my_visit_screen.dart';
import 'package:kumbh_app/features/plan/presentation/travel_plan_screen.dart';

class MockLostFoundNotifier extends StateNotifier<List<LostFoundReport>>
    implements LostFoundNotifier {
  MockLostFoundNotifier(super.state);

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUpAll(() async {
    SharedPreferences.setMockInitialValues({});
    globalPrefs = await SharedPreferences.getInstance();
  });

  Widget wrapWithMaterial(Widget child) {
    return ProviderScope(
      overrides: [
        lostFoundNotifierProvider.overrideWith((ref) => MockLostFoundNotifier([])),
      ],
      child: MaterialApp(
        localizationsDelegates: const [
          AppLocalizations.delegate,
          GlobalMaterialLocalizations.delegate,
          GlobalWidgetsLocalizations.delegate,
          GlobalCupertinoLocalizations.delegate,
        ],
        supportedLocales: AppLocalizations.supportedLocales,
        routes: {
          '/language': (_) => const Scaffold(body: Text('Language Screen Mock')),
          '/home': (_) => const Scaffold(body: Text('Home Screen Mock')),
          '/language_selected': (_) => const Scaffold(body: Text('Language Selected Mock')),
          '/plan_my_visit': (_) => const Scaffold(body: Text('Plan My Visit Mock')),
        },
        home: child,
      ),
    );
  }

  group('Batch 1 Screen Visual & Functional Verification Tests', () {
    testWidgets('Screen 1: Splash Screen renders title, subtitle, emblem and footer', (tester) async {
      await tester.pumpWidget(wrapWithMaterial(const SplashScreen()));
      await tester.pump(const Duration(milliseconds: 100));

      expect(find.text('NASHIK'), findsOneWidget);
      expect(find.text('Kumbh Sahyak'), findsOneWidget);
      expect(find.text('Power by IronPixel'), findsOneWidget);

      // Advance clock past timer to allow graceful transition
      await tester.pump(const Duration(milliseconds: 3000));
      await tester.pumpAndSettle();
    });

    testWidgets('Screen 2: Language Selection renders emblem, title, 8 languages, and footer', (tester) async {
      await tester.pumpWidget(wrapWithMaterial(const LanguageSelectionScreen()));
      await tester.pumpAndSettle();

      expect(find.text('Choose your Language'), findsOneWidget);
      expect(find.text('English'), findsOneWidget);
      expect(find.text('हिंदी'), findsOneWidget);
      expect(find.text('मराठी'), findsOneWidget);
      expect(find.text('ગુજરાતી'), findsOneWidget);
      expect(find.text('ಕನ್ನಡ'), findsOneWidget);
      expect(find.text('বাংলা'), findsOneWidget);
      expect(find.text('മലയാളം'), findsOneWidget);
      expect(find.text('తెలుగు'), findsOneWidget);
      expect(find.text('Power by IronPixel'), findsOneWidget);

      // Verify selecting a language works
      await tester.tap(find.text('मराठी'));
      await tester.pump();
      await tester.pumpAndSettle();
    });

    testWidgets('Screen 3: Home Screen renders header, search, hero banner, plan card, 2x3 grid, and bottom nav', (tester) async {
      tester.view.physicalSize = const Size(390, 1200);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(() {
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
      });

      await tester.pumpWidget(wrapWithMaterial(const HomeScreen()));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 400));

      // Header
      expect(find.text('Welcome to Nashik'), findsOneWidget);
      expect(find.text('Simhastha Nashik Guide'), findsOneWidget);
      expect(find.text('Plan simply. Travel safely.'), findsOneWidget);

      // Search Bar
      expect(find.text('Search Temples, ghats, hotels. . .'), findsOneWidget);

      // Plan My Visit Card
      expect(find.text('Plan My Visit  →'), findsOneWidget);
      expect(find.text('Get your plan ready today.'), findsOneWidget);

      // 2x3 Shortcut Grid Items
      expect(find.text('Place to visit'), findsOneWidget);
      expect(find.text('Events'), findsOneWidget);
      expect(find.text('Maps'), findsOneWidget);
      expect(find.text('SOS'), findsWidgets); // on grid card and bottom nav bar
      expect(find.text('Lost & Found'), findsOneWidget);
      expect(find.text('Best Delicacies'), findsOneWidget);

      // Bottom Nav Items
      expect(find.text('Home'), findsOneWidget);
      expect(find.text('Explore'), findsOneWidget);
      expect(find.text('Map'), findsOneWidget);
      expect(find.text('More'), findsOneWidget);

      // FAB Voice Assistant
      expect(find.byIcon(Icons.mic), findsOneWidget);
    });

    testWidgets('Screen 4: Plan My Visit (Step 1 of 2) renders stepper, inputs, pills, and cta', (tester) async {
      tester.view.physicalSize = const Size(390, 844);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(() {
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
      });

      await tester.pumpWidget(wrapWithMaterial(const PlanMyVisitScreen()));
      await tester.pumpAndSettle();

      expect(find.text('Plan My Visit'), findsOneWidget);
      expect(find.text('Tell us the basics. Adjust details later.'), findsOneWidget);
      expect(find.text('STEP 1 OF 2'), findsOneWidget);

      // Questions
      expect(find.text('Where are you travelling from?'), findsOneWidget);
      expect(find.text('How long will you stay?'), findsOneWidget);
      expect(find.text('Who is travelling?'), findsOneWidget);
      expect(find.text('Preferred transport (optional)'), findsOneWidget);
      expect(find.text('Budget'), findsOneWidget);

      // Choice Pills
      expect(find.text('1 day'), findsOneWidget);
      expect(find.text('2 days'), findsOneWidget);
      expect(find.text('3 days'), findsOneWidget);
      expect(find.text('Solo'), findsOneWidget);
      expect(find.text('Family'), findsOneWidget);
      expect(find.text('Group'), findsOneWidget);
      expect(find.text('Train'), findsOneWidget);
      expect(find.text('Bus'), findsOneWidget);
      expect(find.text('Car'), findsOneWidget);
      expect(find.text('Low'), findsOneWidget);
      expect(find.text('Medium'), findsOneWidget);
      expect(find.text('Flexible'), findsOneWidget);

      // Info callout & CTA
      expect(find.text('Your details personalize a suggested itinerary.'), findsOneWidget);
      final ctaFinder = find.text('Create my plan  →');
      await tester.ensureVisible(ctaFinder);
      await tester.pumpAndSettle();
      expect(ctaFinder, findsOneWidget);

      expect(find.text('Suggested plans are not bookings.'), findsOneWidget);

      // Test validation when origin is empty
      await tester.tap(ctaFinder);
      await tester.pumpAndSettle();
      expect(find.text('Please enter where you are travelling from'), findsOneWidget);

      // Enter origin and select 2 days
      await tester.enterText(find.byType(TextFormField), 'Mumbai');
      final twoDaysPill = find.text('2 days');
      await tester.ensureVisible(twoDaysPill);
      await tester.tap(twoDaysPill);
      await tester.pumpAndSettle();
    });

    testWidgets('Screen 5: Travel Plan Screen renders itinerary timeline, day tabs, save and share buttons', (tester) async {
      tester.view.physicalSize = const Size(390, 844);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(() {
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
      });

      await tester.pumpWidget(
        wrapWithMaterial(
          const TravelPlanScreen(
            planData: {},
            origin: 'Nashik',
            durationDays: 2,
            stayLabel: '2 days',
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Your travel plan'), findsOneWidget);
      expect(find.text('A suggested itinerary you can edit or save.'), findsOneWidget);
      expect(find.text('Nashik visit • 2 days'), findsOneWidget);
      expect(find.text('Review access and transport before leaving.'), findsOneWidget);

      // Day tabs
      expect(find.text('Day 1'), findsOneWidget);
      expect(find.text('Day 2'), findsOneWidget);

      // Timeline Schedule
      expect(find.text('Suggested schedule'), findsOneWidget);
      expect(find.text('Morning'), findsOneWidget);
      expect(find.text('Visit selected temple'), findsOneWidget);
      expect(find.text('Check access details'), findsOneWidget);

      expect(find.text('Late morning'), findsOneWidget);
      expect(find.text('Explore nearby ghat'), findsOneWidget);
      expect(find.text('Allow walking time'), findsOneWidget);

      expect(find.text('Afternoon'), findsOneWidget);
      expect(find.text('Lunch break'), findsOneWidget);
      expect(find.text('Choose verified local options'), findsOneWidget);

      expect(find.text('Evening'), findsOneWidget);
      expect(find.text('Continue or return'), findsOneWidget);
      expect(find.text('Check transport options'), findsOneWidget);

      // Action Buttons
      expect(find.text('Save itinerary'), findsOneWidget);
      expect(find.text('Share'), findsOneWidget);
      expect(find.text('Suggested content only • confirm locally'), findsOneWidget);

      // Test Save Itinerary Action
      await tester.tap(find.text('Save itinerary'));
      await tester.pumpAndSettle();
      expect(find.text('Saved ✓'), findsOneWidget);
      expect(find.text('Itinerary saved to your saved plans!'), findsOneWidget);

      // Test Share Action
      await tester.tap(find.text('Share'));
      await tester.pumpAndSettle();
      expect(find.text('Itinerary details copied to clipboard!'), findsOneWidget);
    });
  });
}
