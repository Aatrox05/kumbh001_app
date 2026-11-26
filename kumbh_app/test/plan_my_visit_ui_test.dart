import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:kumbh_app/features/chat/presentation/chat_screen.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  Widget createChatScreen() {
    return const ProviderScope(
      child: MaterialApp(
        home: ChatScreen(),
      ),
    );
  }

  group('Plan My Visit UI & Workflow Tests', () {
    testWidgets('Form renders with clean sections, titles, and inputs', (tester) async {
      await tester.pumpWidget(createChatScreen());
      await tester.pumpAndSettle();

      expect(find.text('Plan My Visit'), findsOneWidget);
      expect(find.text('Personalized Kumbh Itinerary'), findsOneWidget);
      expect(find.text('Journey Route'), findsOneWidget);
      expect(find.text('Dates & Duration'), findsOneWidget);
      expect(find.text('Travel & Budget Preferences'), findsOneWidget);
      expect(find.text('Pilgrim Interests'), findsOneWidget);
      expect(find.text('Accessibility & Return'), findsOneWidget);
      expect(find.text('Generate Itinerary'), findsOneWidget);
    });

    testWidgets('Validation error is triggered when required origin is empty', (tester) async {
      await tester.pumpWidget(createChatScreen());
      await tester.pumpAndSettle();

      final originField = find.widgetWithText(TextFormField, 'Traveling from (City/Town)');
      expect(originField, findsOneWidget);

      // Scroll to button
      final generateBtn = find.text('Generate Itinerary');
      await tester.ensureVisible(generateBtn);
      await tester.pumpAndSettle();

      // Tap generate without typing origin
      await tester.tap(generateBtn);
      await tester.pumpAndSettle();

      expect(find.text('Please enter your departure city'), findsOneWidget);
    });

    testWidgets('Successful form completion generates structured itinerary with revise & copy actions', (tester) async {
      await tester.pumpWidget(createChatScreen());
      await tester.pumpAndSettle();

      // Enter origin
      final originField = find.widgetWithText(TextFormField, 'Traveling from (City/Town)');
      await tester.enterText(originField, 'Pune');
      await tester.pumpAndSettle();

      // Tap 2 Days choice chip
      final twoDaysChip = find.text('2 Days');
      expect(twoDaysChip, findsOneWidget);
      await tester.tap(twoDaysChip);
      await tester.pumpAndSettle();

      // Scroll to generate button and tap
      final generateBtn = find.text('Generate Itinerary');
      await tester.ensureVisible(generateBtn);
      await tester.tap(generateBtn);
      await tester.pump(); // Start loading
      await tester.pumpAndSettle(); // Finish generation

      // Assert Overview Card & Day Cards
      expect(find.text('Pilgrimage Plan Overview'), findsOneWidget);
      expect(find.textContaining('Pune → Nashik'), findsOneWidget);
      expect(find.textContaining('DAY 1'), findsOneWidget);
      expect(find.text('Revise Details'), findsOneWidget);
      expect(find.text('Copy Plan'), findsOneWidget);

      // Tap Revise Details — should return to form with preserved input 'Pune'
      final reviseBtn = find.text('Revise Details');
      await tester.ensureVisible(reviseBtn);
      await tester.tap(reviseBtn);
      await tester.pumpAndSettle();

      expect(find.text('Journey Route'), findsOneWidget);
      expect(find.text('Pune'), findsOneWidget);
    });

    testWidgets('Small-screen mobile responsiveness without layout overflows (360x640)', (tester) async {
      tester.view.physicalSize = const Size(360, 640);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(() {
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
      });

      await tester.pumpWidget(createChatScreen());
      await tester.pumpAndSettle();

      // Enter origin and scroll through small screen
      final originField = find.widgetWithText(TextFormField, 'Traveling from (City/Town)');
      await tester.enterText(originField, 'Nagpur');
      await tester.pumpAndSettle();

      final generateBtn = find.text('Generate Itinerary');
      await tester.scrollUntilVisible(generateBtn, 200, scrollable: find.byType(Scrollable).first);
      await tester.pumpAndSettle();

      expect(generateBtn, findsOneWidget);
      await tester.tap(generateBtn);
      await tester.pumpAndSettle();

      expect(find.text('Pilgrimage Plan Overview'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });
  });
}
