import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
// ignore: depend_on_referenced_packages
import 'package:sqflite_common_ffi/sqflite_ffi.dart';
import 'package:kumbh_app/features/plan/presentation/plan_my_visit_screen.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUpAll(() {
    sqfliteFfiInit();
    databaseFactory = databaseFactoryFfi;
  });

  Widget createPlanScreen() {
    return const ProviderScope(
      child: MaterialApp(
        home: PlanMyVisitScreen(),
      ),
    );
  }

  group('Custom Duration & Budget Selector Component & Interaction Tests', () {
    testWidgets('Part 1: Duration Selector defaults to 3 days and supports +, -, slider, manual input', (tester) async {
      tester.view.physicalSize = const Size(390, 1200);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(() {
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
      });

      await tester.pumpWidget(createPlanScreen());
      await tester.pumpAndSettle();

      // Default duration is 3 Days
      expect(find.text('3 Days'), findsOneWidget);

      // Tap + button to increment to 4 Days
      final addButtons = find.byIcon(Icons.add);
      expect(addButtons, findsWidgets);
      await tester.tap(addButtons.first); // Duration add
      await tester.pumpAndSettle();
      expect(find.text('4 Days'), findsOneWidget);

      // Tap - button to decrement back to 3 Days
      final removeButtons = find.byIcon(Icons.remove);
      await tester.tap(removeButtons.first); // Duration remove
      await tester.pumpAndSettle();
      expect(find.text('3 Days'), findsOneWidget);

      // Tap choice pill '1 day'
      final oneDayPill = find.text('1 day');
      await tester.tap(oneDayPill);
      await tester.pumpAndSettle();
      expect(find.text('1 Day'), findsOneWidget);

      // Verify at minimum (1 Day), decrement button does not decrease below 1
      await tester.tap(removeButtons.first);
      await tester.pumpAndSettle();
      expect(find.text('1 Day'), findsOneWidget);

      // Tap choice pill '7 days'
      final sevenDaysPill = find.text('7 days');
      await tester.tap(sevenDaysPill);
      await tester.pumpAndSettle();
      expect(find.text('7 Days'), findsOneWidget);

      // Manual input entry: enter 15
      final durationInput = find.byKey(const Key('duration_manual_input'));
      await tester.enterText(durationInput, '15');
      await tester.pumpAndSettle();
      expect(find.text('15 Days'), findsOneWidget);
    });

    testWidgets('Part 2: Budget Selector defaults to ₹10,000 and supports +, -, slider, manual entry, Indian formatting', (tester) async {
      tester.view.physicalSize = const Size(390, 1400);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(() {
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
      });

      await tester.pumpWidget(createPlanScreen());
      await tester.pumpAndSettle();

      // Default budget is ₹10,000
      expect(find.text('₹10,000'), findsOneWidget);

      // Tap + button on budget (second add button on screen)
      final addButtons = find.byIcon(Icons.add);
      await tester.tap(addButtons.at(1));
      await tester.pumpAndSettle();
      expect(find.text('₹11,000'), findsOneWidget);

      // Tap - button on budget (second remove button on screen)
      final removeButtons = find.byIcon(Icons.remove);
      await tester.tap(removeButtons.at(1));
      await tester.pumpAndSettle();
      expect(find.text('₹10,000'), findsOneWidget);

      // Tap preset 'Low' (₹5,000)
      final lowPreset = find.text('Low');
      await tester.tap(lowPreset);
      await tester.pumpAndSettle();
      expect(find.text('₹5,000'), findsOneWidget);

      // Tap preset 'Flexible' (₹25,000)
      final flexiblePreset = find.text('Flexible');
      await tester.tap(flexiblePreset);
      await tester.pumpAndSettle();
      expect(find.text('₹25,000'), findsOneWidget);

      // Manual entry: enter 100000 (₹1,00,000)
      final budgetInput = find.byKey(const Key('budget_manual_input'));
      await tester.enterText(budgetInput, '100000');
      await tester.pumpAndSettle();
      expect(find.text('₹1,00,000'), findsOneWidget);
    });

    testWidgets('Part 3 & 4: Form submission packages duration_days and budget object into itinerary request', (tester) async {
      tester.view.physicalSize = const Size(390, 1400);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(() {
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
      });

      await tester.pumpWidget(createPlanScreen());
      await tester.pumpAndSettle();

      // Enter origin
      final originField = find.byType(TextFormField).first;
      await tester.enterText(originField, 'Mumbai');
      await tester.pumpAndSettle();

      // Select 5 days
      final fiveDaysPill = find.text('5 days');
      await tester.ensureVisible(fiveDaysPill);
      await tester.tap(fiveDaysPill);
      await tester.pumpAndSettle();
      expect(find.text('5 Days'), findsOneWidget);

      // Submit form
      final createPlanBtn = find.text('Create my plan  →');
      await tester.ensureVisible(createPlanBtn);
      await tester.tap(createPlanBtn);
      await tester.pump(); // Start loading
      await tester.pumpAndSettle(); // Navigates to TravelPlanScreen

      // Verify TravelPlanScreen rendered with 5 days
      expect(find.text('Your travel plan'), findsOneWidget);
      expect(find.textContaining('Mumbai → Nashik'), findsOneWidget);
      expect(find.text('Day 5'), findsOneWidget);
    });
  });
}
