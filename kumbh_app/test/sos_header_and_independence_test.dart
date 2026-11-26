import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
// ignore: depend_on_referenced_packages
import 'package:sqflite_common_ffi/sqflite_ffi.dart';
import 'package:kumbh_app/features/emergency/presentation/emergency_screen.dart';
import 'package:kumbh_app/l10n/app_localizations.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUpAll(() {
    sqfliteFfiInit();
    databaseFactory = databaseFactoryFfi;
  });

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

  group('SOS Header and Service Selection Independence Tests', () {
    testWidgets('Header displays correct static titles and does not change on service selection', (tester) async {
      tester.view.physicalSize = const Size(390, 900);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(() {
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
      });

      await tester.pumpWidget(createEmergencyScreen());
      await tester.pumpAndSettle();

      // 1. Confirm heading displays "Emergency help needed?"
      expect(find.text('Emergency help needed?'), findsOneWidget);

      // 2. Confirm subtitle displays "Just hold the button to call"
      expect(find.text('Just hold the button to call'), findsOneWidget);

      // 3. Confirm main button displays "SOS"
      expect(find.text('SOS'), findsWidgets);

      // 4. Confirm instruction displays "Press and hold for 5 seconds"
      expect(find.text('Press and hold for 5 seconds'), findsOneWidget);

      // 5. Select Firefighters card
      final firefightersCard = find.text('Firefighters');
      expect(firefightersCard, findsOneWidget);
      await tester.ensureVisible(firefightersCard);
      await tester.tap(firefightersCard);
      await tester.pump();

      // Confirm top heading remains "Emergency help needed?"
      expect(find.text('Emergency help needed?'), findsOneWidget);
      expect(find.text('Just hold the button to call'), findsOneWidget);
      if (find.text('Cancel').evaluate().isNotEmpty) {
        await tester.tap(find.text('Cancel'));
        await tester.pumpAndSettle();
      }

      // 6. Select Police Helpline card
      final policeCard = find.text('Police Helpline');
      expect(policeCard, findsOneWidget);
      await tester.ensureVisible(policeCard);
      await tester.tap(policeCard);
      await tester.pump();

      // Confirm top heading remains unchanged
      expect(find.text('Emergency help needed?'), findsOneWidget);
      expect(find.text('Just hold the button to call'), findsOneWidget);
      if (find.text('Cancel').evaluate().isNotEmpty) {
        await tester.tap(find.text('Cancel'));
        await tester.pumpAndSettle();
      }

      // 7. Select Ambulance Service card
      final ambulanceCard = find.text('Ambulance Service');
      expect(ambulanceCard, findsOneWidget);
      await tester.ensureVisible(ambulanceCard);
      await tester.tap(ambulanceCard);
      await tester.pump();

      // Confirm top heading remains unchanged
      expect(find.text('Emergency help needed?'), findsOneWidget);
      expect(find.text('Just hold the button to call'), findsOneWidget);
      if (find.text('Cancel').evaluate().isNotEmpty) {
        await tester.tap(find.text('Cancel'));
        await tester.pumpAndSettle();
      }

      // 8. Select Women Helpline card
      final womenCard = find.text('Women Helpline');
      expect(womenCard, findsOneWidget);
      await tester.ensureVisible(womenCard);
      await tester.tap(womenCard);
      await tester.pump();

      // Confirm top heading remains unchanged
      expect(find.text('Emergency help needed?'), findsOneWidget);
      expect(find.text('Just hold the button to call'), findsOneWidget);
      if (find.text('Cancel').evaluate().isNotEmpty) {
        await tester.tap(find.text('Cancel'));
        await tester.pumpAndSettle();
      }
    });

    testWidgets('General SOS hold interaction triggers general SOS workflow independently', (tester) async {
      tester.view.physicalSize = const Size(390, 900);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(() {
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
      });

      await tester.pumpWidget(createEmergencyScreen());
      await tester.pumpAndSettle();

      // Find the SOS gesture detector
      final sosButton = find.text('SOS');
      expect(sosButton, findsWidgets);

      // Perform long press on SOS button
      final gesture = await tester.startGesture(tester.getCenter(sosButton.first));
      await tester.pump(const Duration(milliseconds: 500));
      await gesture.up();
      // Pump past Geolocator timeLimit (5s)
      await tester.pump(const Duration(seconds: 6));
      await tester.pumpAndSettle();

      // Header remains strictly "Emergency help needed?"
      expect(find.text('Emergency help needed?'), findsOneWidget);
      expect(find.text('Just hold the button to call'), findsOneWidget);
    });
  });
}
